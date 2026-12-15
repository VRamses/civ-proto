# 96. A HUD depois do rework

Ressalva 8 do dono, palavra por palavra: «A HUD precisa de um MAJOR rework e redesign». A mesma
ressalva pede duas coisas diferentes e este documento trata as duas: a explicação do botão
Construir na carta do trabalhador, que já entrou, e o desenho da HUD inteira, que é o que este
documento propõe em fatias.

Este documento é de desenho, não de código. Ele diz o que existe hoje com número medido, o que
muda, em que ordem, e como cada fatia se prova na tela.

## 1. O que existe hoje, medido

- `scripts/hud.gd`: 6.931 linhas, 319 funções, um arquivo só.
- Doze painéis e cartões desenhados sobre o mapa: barra superior, cartão de pesquisa, cartão da
  unidade, painel de promoções, cartão da prévia, placa da vez, painel de atalhos, minimapa,
  painel do fim, painel do progresso, painel da cidade, painel da casa.
- Cinco telas cheias: tecnologia, diplomacia, escolhas, menu e partida nova.
- Tokens em `scripts/ui/tokens.gd` (181 linhas): seis tamanhos de texto (13 a 28), seis espaços
  (4 a 32), quatro raios, fundo, cartão, três bordas, texto e texto secundário.
- Área lógica fixa de 1.600 x 900, escalada para a janela.
- 25 atalhos de teclado, 14 de mapa e 11 de tela, que antes viviam numa caixa fixa no rodapé.

O que o dono viu na tela, com o defeito por trás:

1. A legenda de atalhos ocupava 420 px de altura e ficava cortada na janela dele (3.439 x 126 e
   3.174 x 1.321): informação permanente que ninguém lê depois do turno 3.
2. O painel de cidade estrangeira vazava do cartão, porque o cartão cresce sem teto e sem
   reticências.
3. Dois cartões disputando o rodapé ao mesmo tempo (pesquisa à esquerda, unidade à direita) e uma
   dica flutuante por cima dos dois.
4. Botão que nomeia o comando, não o resultado: «Construir» não diz o que vai ser construído.

O diagnóstico é sempre o mesmo: **o que é referência ficou permanente e o que é do momento ficou
espalhado**.

## 2. A regra dos três níveis

Toda informação da HUD passa a pertencer a um dos três níveis, e nenhuma informação aparece em
dois deles ao mesmo tempo.

| nível | o que é | onde vive | some quando |
|---|---|---|---|
| 1. Faixa | o que o jogador confere de relance, todo turno: ouro, ciência, cultura, felicidade, era, de quem é a vez | bordas da tela, faixa de 32 px | nunca |
| 2. Cartão | o que é do momento: unidade selecionada, cidade aberta, casa inspecionada, aviso | um cartão por vez, no canto inferior direito | ao desfazer a seleção |
| 3. Tela | o que é consulta: árvore de tecnologias, diplomacia, escolhas, atalhos, menu | tela cheia com cortina | ao fechar |

A consequência dura: **nada de nível 3 fica na tela**. A lista de atalhos sai do rodapé e passa a
viver no F1, que já existe. A árvore de tecnologias não ganha miniatura permanente. O painel do
progresso não fica aberto.

A segunda consequência: **um cartão por vez**. Selecionar uma unidade fecha o painel da cidade;
abrir a cidade fecha o cartão da unidade. Os avisos do turno não são cartão, são fila: aparecem no
canto superior direito, empilhados, e cada um some sozinho depois de alguns segundos.

## 3. A faixa (nível 1)

- Topo, 32 px de altura, fundo escuro opaco, texto claro. **A 14/12/2026 a faixa entrou com 56 px,
  não com 32**, e a diferença está medida em §11: a dica de duas linhas que as provas medem nasce
  dentro da faixa, e baixar para 32 px quebraria quatro provas de encaixe antes de a faixa estar
  pronta. A altura é a última coisa a mudar, não a primeira.
- Da esquerda para a direita: era e turno, ouro com o saldo do turno entre parênteses, ciência,
  cultura, felicidade. Cada número com a cor do seu papel, e só isso.
- Canto superior direito: os avisos, empilhados, com no máximo três na tela e um contador «+2».
- Centro inferior: a placa da vez, com o nome do jogador. É o único elemento do rodapé que fica
  sempre.
- Canto inferior esquerdo: a pilha do rodapé, de baixo para cima: minimapa de 280 x 190, botão de
  próximo turno de 280 x 52 e, quando aberto, o painel do progresso de 360 x 104. O minimapa e o botão
  nascem a 20 px da borda esquerda, na mesma coluna; o painel do progresso, mais largo, nasce a 16 px.
  O minimapa abre em tela cheia no M. Em 15/12/2026 a pilha passou do canto
  direito para o esquerdo para liberar o canto inferior direito ao cartão único de 360 px; a medida e
  o motivo estão em §12.

## 4. O cartão (nível 2)

- Um cartão só, ancorado no canto inferior direito, largura fixa de 360 px, altura pelo conteúdo
  com teto de 420 px e rolagem depois disso. Em 15/12/2026 o cartão da unidade passou para 360 px e
  a prévia do combate entrou nele; o painel da cidade continua com 420 px.
- Cabeçalho de uma linha: nome e o que ele é. Corpo com os números que importam, sempre com a
  unidade certa. Rodapé com as ações, em grade de até três colunas, cada botão com a tecla ao
  lado.
- **O botão diz o resultado, não o comando.** «Construir Fazenda (+2 de alimento)», não
  «Construir». Quando o botão está desabilitado, o motivo fica no próprio botão e não numa dica
  flutuante: «Fazenda: falta Agricultura».
- Nada de dica flutuante própria por cima do cartão. O que precisava de dica virou linha do cartão.
  A dica nativa do Godot, que não é caixa da HUD e só abre com o ponteiro parado, voltou na fatia 4
  para o texto cortado; ver §14.
- A prévia do combate (o que acontece se eu atacar) é uma faixa interna de 88 px dentro do cartão
  da unidade, entre o detalhe e a grade de ações. O cartão cresce para cima e mantém o pé, então os
  botões continuam no mesmo lugar e clicáveis. A prévia nunca substitui as ações: o `main` segura o
  número na tela depois que o ponteiro sai do inimigo, justamente para o jogador levar o número até
  o botão. Esse desenho substitui a faixa ao lado de 380 px de 14/12/2026; a história e as medidas
  estão em §12.

## 5. A tela (nível 3)

- Cortina de 0,92 de opacidade, cartão central com sombra, fechar no Esc e no botão.
- Cinco telas, cada uma com uma tarefa só: tecnologia, diplomacia, escolhas, atalhos (F1) e menu.
- A tela de atalhos é a antiga caixa do rodapé, agora em duas colunas, com busca por tecla quando
  a lista passar de 30 linhas.

## 6. Regras de composição

Estas são as regras que o rework usa para decidir caso a caso, e que valem para toda tela nova:

1. Grade de 8. Todo espaço é múltiplo de 8, tirado de `tokens.gd`. Nenhum número solto.
2. Três tamanhos de texto na tela do jogo: 13 (legenda), 17 (corpo), 23 (título). Os outros três
   existem para tela cheia.
3. Três cores de acento com papel fixo: âmbar é ação e seleção, verde é ganho, vermelho é perda.
   Cor não é decoração.
4. Contraste mínimo 3:1 para texto grande e 4,5:1 para texto pequeno, medido no token, não no
   olho.
5. Nada de texto cortado: reticências com dica depois de duas linhas, e o cartão nunca cresce sem
   teto.
6. Toda ação tem tecla, e a tecla aparece no botão.
7. O mapa é o herói: a HUD ocupa no máximo 18% da área lógica quando nada está selecionado.

## 7. O que já entrou nesta entrega

Estas coisas já estão no jogo e provadas, e são a primeira fatia do rework:

- A lista de atalhos saiu do rodapé e virou o painel do F1: 25 atalhos, 14 de mapa e 11 de tela,
  em cartão de 420 px, e a caixa fixa do rodapé deixou de existir. Provas em
  `tools/teste_acessibilidade.gd` (831 provas na entrega, 841 depois da faixa): o cartão existe, tem os 25 atalhos, cada um com
  retângulo medido e nenhum fora do cartão.
- O botão do trabalhador passou a dizer o resultado: «Construir Fazenda M» em vez de
  «Construir M». Provas em `tools/teste_acoes.gd` (219 provas), incluindo a largura de duas
  colunas do botão.
- A grade de ações da unidade passou a honrar o número de colunas de cada botão, em vez de força
  três por linha. É o que deixa o botão de nome comprido caber.
- A placa da vez entrou no centro inferior, com o nome de quem está jogando e o botão de passar o
  turno (ressalva 4 do dono).
- A dica flutuante própria deixou de aparecer nos quatro lugares em que ela competia com o cartão.
  A nativa do Godot voltou na fatia 4, só para o texto cortado; ver §14.
- **A faixa (fatia 1 do §8) foi refeita na madrugada de 14/12/2026**: quatro números numa linha só,
  sem os cinco rótulos em caixa alta, com a era escrita por extenso e a felicidade somada do
  império. O detalhe, o antes e o depois e as provas estão em §11. `tools/teste_acessibilidade.gd`
  passou de 831 para 841 provas, todas verdes.
- **A regra do cartão único (fatia 2 do §8) entrou na mesma madrugada**: um cartão por vez, com o
  painel de leitura na frente, e a prévia do combate com lugar fixo ao lado do cartão, sem esconder
  os botões dele, em vez de nascer solta no mapa. O detalhe, o antes e o depois e as provas estão em
  §12. `tools/teste_acessibilidade.gd` passou de 841 para 861 provas e `tools/teste_titulo.gd` de
  304 para 310, todas verdes.

## 8. O que falta, em fatias

Cada fatia é uma entrega provada na tela, nesta ordem:

1. **Faixa**. Barra superior refeita com os cinco números e a era, sem os rótulos longos de hoje.
   Prova: `teste_acessibilidade` com a altura da faixa, a ordem dos números e nenhum texto fora da
   faixa. **Feita na madrugada de 14/12/2026**: ver §7 e §11. Ficou em quatro números, não em
   cinco, e a razão está em §11.
2. **Cartão único**. Os doze painéis viram um cartão só, com o conteúdo trocando por seleção.
   Prova: selecionar unidade e depois cidade nunca deixa dois cartões na tela. **Feita em parte na
   madrugada de 14/12/2026**: a regra de um cartão por vez está no jogo e provada, e a prévia do
   combate já tem lugar fixo ao lado do cartão, sem esconder os botões dele; o que falta é o reflow
   do §4, com o cartão único no canto inferior direito em 360 px. Ver §12.
3. **Avisos em fila**. Os avisos do turno viram fila no canto superior direito, com três na tela e
   contador. Prova: 7 avisos no mesmo turno mostram 3 e «+4». **Feita em 14/12/2026**: ver §13.
4. **Texto que não vaza**. Reticências com dica depois de duas linhas e teto de altura em todo
   cartão. Prova: o painel de cidade estrangeira com o nome mais longo do catálogo não vaza.
   **Feita em 14/12/2026**: ver §14.
5. **Atalhos com busca**. F1 com busca por tecla quando passar de 30 linhas.
   **Feita em 14/12/2026**: ver §15.
6. **Divisão do arquivo**. `hud.gd` partido em `hud/faixa.gd`, `hud/cartao.gd`, `hud/telas.gd` e
   `hud/atalhos.gd`, com a HUD como fachada. É a fatia que não muda nada na tela e existe para as
   outras cinco serem baratas. **Feita em 14/12/2026**: ver §16.

As fatias 1 a 4 mudam o que o dono vê. A 5 e a 6 são dívida, e por isso vêm depois.

Os feedbacks que o amigo do dono mandou em 14/12/2026 ficaram registrados no doc 100 e não entram
nesta lista: eles cruzam com estas fatias e com as ressalvas do doc 94, mas só viram trabalho
quando o dono escolher.

## 9. O que não resolveu, para não repetir

- Aumentar a caixa da legenda: ela cresceu até 420 px e continuou cortada. O problema não era
  tamanho, era o nível errado.
- Esconder a dica flutuante própria só quando havia cartão: ela continuou aparecendo por cima do
  cartão da cidade. Virou regra: a caixa flutuante da HUD não existe mais na tela do jogo. A dica
  nativa do Godot, que voltou na fatia 4 para o texto cortado, é outra coisa e está em §14.
- Diminuir a fonte para caber: caberia mais texto e menos leitura. O caminho é cortar informação,
  não encolher.

## 10. Como se prova

Toda fatia fecha com três provas, e as três ficam no repositório:

1. Prova de suíte: o que é medível em número (altura, largura, ordem, contagem, visibilidade).
2. Prova de tela: `navegador_print` ou o autoteste com janela, com o antes e o depois no mesmo
   relatório.
3. Prova de teclado: a fatia só fecha se a ação nova tiver tecla e a tecla estiver no botão.

Sem as três, a fatia está feita pela metade e não entra no changelog.

## 11. A faixa, fatia 1: o que decidiu a tela

Entregue na madrugada de 14/12/2026. A imagem é a mesma janela, 2560 x 1440, o mesmo turno 1 de
300 e o mesmo adversário; em cima a faixa de antes, embaixo a de agora:
`docs/estudio/telas/T6-faixa-antes-depois.png`.

### O que a faixa mostra agora

Da esquerda para a direita, numa linha só:

1. A placa do turno, que já existia (TURNO, 1/300).
2. A era do dono por extenso, em caixa alta: ANTIGA, CLÁSSICA, MEDIEVAL e assim por diante. O nome
   vem de `Tecnologias.nome_da_era`, o mesmo que a tela de tecnologia usa, então a faixa não
   inventa vocabulário.
3. Ouro com o saldo do turno ao lado (20 +2).
4. Ciência com o ganho por turno (3 /turno).
5. Cultura no formato placar/meta com o ganho (0/1 +1).
6. Felicidade somada do império, em verde, com o número de cidades infelizes ao lado quando há
   alguma (2 infelizes), e em vermelho quando há.

Cada grupo é glifo mais número, com o valor em 19 px e a conta em 13 px. Nenhum grupo tem rótulo:
o glifo diz o assunto e a dica do ponteiro carrega a palavra e a frase inteira.

### O que saiu, e por quê

- **OURO, CIÊNCIA, CULTURA, CIDADES, PESQUISA**: os cinco rótulos em caixa alta saíram. Eles
  ocupavam a linha de cima de cada grupo e eram o que fazia a faixa ter duas alturas de leitura. O
  glifo já identifica o assunto, e a palavra continua na dica.
- **CIDADES**: o número de cidades do dono saiu da faixa. Ele não muda de turno para turno e o
  cartão do império já o mostra; na faixa era um número caro em espaço e barato em informação.
- **PESQUISA**: saiu pelo mesmo motivo, e porque o cartão de pesquisa mostra nome, fração e trilho
  de progresso com o dobro do espaço que a faixa daria.
- O que entrou no lugar: a era e a felicidade. A era muda de poucas em poucas dezenas de turnos e
  diz onde o jogador está; a felicidade é o único número da faixa que muda de sinal e que pede ação
  no mesmo turno.

### A altura: 56 px, não 32

O plano do §3 pedia 32 px. A faixa entrou com os 56 px que já tinha, e a razão é medida: a dica de
duas linhas que a barra esconde para as provas geométricas nasce dentro da faixa, e o autoteste
`_autotest_dica_da_barra` mede a dica contra o retângulo da barra e contra o resumo do adversário.
Baixar a fita para 32 px antes de mover a dica quebraria quatro provas de encaixe de uma vez, e
quebrar prova para caber desenho é o atalho que o §9 condena. A ordem certa é a inversa: primeiro a
faixa fica com o conteúdo novo, depois a dica sai de dentro dela, e só então a altura baixa. Isso é
a fatia 2 ou 3, não esta.

Com 56 px a faixa ocupa 6,2% dos 900 px lógicos de altura, abaixo do teto de 18% do §6.

### O glifo e a cor da felicidade

- Glifo `felicidade` em `scripts/ui/icones.gd`: anel, dois olhos cheios e o arco da boca. É o único
  glifo do conjunto com cara, e é o que o distingue da moeda, que também é um anel. O comentário do
  glifo de aviso dizia que o ponto cheio da exclamação era o único preenchimento do conjunto; passou
  a dividir o posto com os olhos do rosto, e o comentário foi corrigido.
- Tinta `T.FELICIDADE_DO_TOPO` em `scripts/ui/tokens.gd`: verde claro, 11,72:1 contra o fundo
  escuro da fita. Os vizinhos medem 11,31 (ouro), 11,03 (ciência) e 10,68 (cultura), então a
  felicidade entrou na mesma faixa de contraste em vez de virar um verde apagado.

### Por que a soma do império, e não a função pronta

`felicidade_do_imperio(dono)` devolve -1 tanto para "sem cidade" quanto para "há cidade infeliz".
Serviria para pintar o número, não para escrevê-lo. A faixa usa
`felicidade_da_cidade(id)` cidade por cidade, soma, e conta quantas estão na faixa infeliz por
`faixa_da_felicidade(id)`; com isso ela pode mostrar 2, 7, -4 e dizer quantas cidades estão
infelizes. Sem cidade nenhuma ela escreve 0 sem cidade em vez de um zero solto que pareceria
felicidade neutra.

### As provas

- `tools/teste_acessibilidade.gd`, 841 provas, todas verdes. Quinze são novas e medem a faixa:
  altura de 56 px, era igual ao nome que o modelo dá em caixa alta, quatro números na ordem ouro,
  ciência, cultura, felicidade, cada glifo e cada número dentro do retângulo da fita, nenhum número
  invadindo o grupo seguinte, a soma da felicidade igual à soma das cidades do dono, o vermelho e o
  extra "infeliz" quando uma cidade fica infeliz, e a faixa sem as legendas de cidades e pesquisa.
- A prova da felicidade funda a cidade do colono antes de medir. Sem isso ela somaria zero sobre
  zero cidades e passaria mesmo com a conta quebrada: zero é o resultado de não ter cidade e o de
  ter cidade contente.
- `FELICIDADE_DO_TOPO sobre FUNDO` entrou na tabela de contraste WCAG do mesmo arquivo.
- Prova de tela: `docs/estudio/telas/T6-faixa-antes-depois.png`, com o antes e o depois na mesma
  imagem.
- Os oito portões de `tools/portoes.ps1` verdes depois da mudança.

### O que fica para o dono decidir

- Se a altura deve mesmo cair para 32 px, agora que o conteúdo está no lugar: é uma fatia de
  movimento da dica, não um ajuste de número.
- Se a felicidade deve abrir em lista de cidades ao clique, como o ouro abre em tesouro.
- Se "sem cidade" no turno 1 deve virar outro texto (por exemplo, a instrução de fundar a primeira
  cidade), já que é a primeira coisa que o jogador lê na faixa na primeira partida.
## 12. O cartão único, fatia 2: um cartão por vez

Entregue na madrugada de 14/12/2026, mesma máquina (Ryzen 5 5500, RX 7600, 3440 x 1440), mesma
partida e mesmo turno 2 de 300 nas quatro fotos. Em cada imagem o antes está em cima e o depois
embaixo:

- `docs/estudio/telas/T7-previa-antes-depois.png`, a prévia do ataque.
- `docs/estudio/telas/T7-cidade-antes-depois.png`, o painel da cidade.

### O defeito, medido antes de mexer

O cartão da unidade nascia em 16, 734 e a prévia do combate em 412, 734, os dois com 380 x 150 e os
dois a vista ao mesmo tempo. Com a cidade aberta eram três painéis: a cidade em 1204, 72, o cartão
da unidade em 16, 734 e a prévia em 412, 734. A prévia ainda cortava o mapa no meio e não tinha
relação nenhuma com o cartão que ela complementava.

A medida saiu de uma sonda descartável que monta o HUD e conta o que está visível, nos cinco
estados que interessam: só unidade, unidade e prévia, unidade e cidade, unidade e casa, e prévia com
a cidade aberta. Antes: 2 cartões em três desses estados. Depois: 1 em todos.

### A regra que entrou

O HUD guarda qual é o cartão do momento numa variável só, `_cartao_ativo`, com cinco valores: vazio,
`unidade`, `previa`, `cidade` e `casa`. Quem abre pede a vez, e a leitura ganha da seleção:

1. **Abrir cidade ou casa fecha o cartão do momento**, unidade ou prévia, e o painel fica sozinho.
2. **Fechar cidade ou casa devolve o cartão da unidade**, com a unidade que estava selecionada. O id
   guardado não é zerado quando outro painel esconde o cartão: quem manda no cartão é a simulação, e
   zerar o id aqui deixaria o `main` com uma peça selecionada e sem cartão na tela.
3. **O `mostrar_unidade` que o `main` chama a cada atualização não fura a regra.** Com a casa aberta
   ele não desenha um segundo cartão por cima do painel de leitura.
4. **A prévia não esconde o cartão.** Ela é uma faixa de 380 x 150 com o mesmo pé do cartão em 884 e
   a 16 px da borda direita dele (x = 16 + 380 + 16 = 412): o número do combate e os botões que o
   aplicam ficam na mesma linha de olho. Prévia sem alvo nenhum não aparece, como antes.

O lugar da prévia deixou de ser o literal 412, 734 e passou a sair das constantes do cartão da
unidade (`UNIDADE_X`, `UNIDADE_LARGURA`, `UNIDADE_ALTURA`) mais o token de 16 px, que é o que impede
os dois de divergirem de novo.

### A primeira tentativa, e o que o autoteste pegou

A leitura literal do §4 era pôr a prévia no lugar das ações, dentro do mesmo cartão. Entrou assim, e o
portão 3 reprovou com `AUTOTEST FALHOU` e 898 provas de 901. As três que faltavam eram as da rota, e
a mensagem dizia o essencial: o clique no Parar do cartão zerava a rota na simulação, o controle sumia
porque não havia mais rota para parar, e o aviso de rota cancelada não aparecia.

A causa foi medida com uma sonda que imprime o estado no instante do clique: `cartao=previa vis=false`,
ou seja, a prévia já estava na tela e o cartão da unidade estava escondido, então o botão Parar não
existia mais embaixo do ponteiro. Não era artefato de teste: o `main` segura a prévia do alvo único na
tela de propósito, para o jogador sair do inimigo e chegar ao botão com o número ainda à vista
(`_atualizar_previa`). Com a prévia no lugar das ações, esse mesmo comportamento tirava as ações do
mapa.

A correção separou as duas coisas: a prévia fica ao lado, o cartão fica com as ações. Acima do cartão
não cabia: naquela altura do canto esquerdo mora o painel do progresso, medido em 16..376 por
468..579 na captura do turno 2, e uma faixa de 150 px acima do cartão (532..682) bateria nele em
47 px. Ao lado, ela cabe no vão de 16 px que já separa um cartão do outro.

### O que a fatia não fez, e por quê

O §4 pede o cartão único no canto inferior direito, com 360 px de largura. Esse reflow muda o painel
da cidade e a coluna de avisos junto: as provas de encaixe medem a cidade em 828 quando os avisos
estão abertos, o vão de 16 px entre a coluna e o painel e o retorno da coluna ao pixel fechado. Fazer
o reflow nesta fatia seria quebrar prova medida para caber desenho, que é o atalho condenado no §9.
A fatia entrega a regra que o dono vê (nunca dois cartões) e deixa o reflow como decisão dele.

### As provas

- `tools/teste_acessibilidade.gd`, 861 provas, todas verdes: vinte são novas e medem a regra nos
  cinco estados, o canto da prévia (x 412, pé em 884, 16 px de vão e nenhum pixel sobre o cartão), a
  volta do cartão da unidade ao fechar cidade e casa, o id da unidade preservado, a prévia que não
  rouba a vez da cidade e o `mostrar_unidade` que não desenha segundo cartão.
- `tools/teste_titulo.gd`, 310 provas, todas verdes: seis são novas e provam a fatia pelo teclado, na
  cena de verdade. Com a unidade selecionada e a cidade aberta, o cartão da unidade sai; o Esc do
  jogo fecha o painel e o cartão volta sozinho, com a mesma unidade selecionada; o Esc seguinte
  solta a peça, como antes da fatia.
- Prova de tela: as duas imagens desta seção, com o antes e o depois na mesma imagem.
- Os oito portões de `tools/portoes.ps1` verdes depois da mudança.

### O que ficou para o dono decidir (14/12/2026)

- Se o cartão único deve mesmo descer para o canto inferior direito em 360 px, com o reflow do painel
  da cidade e da coluna de avisos que ele arrasta junto.
- Se a prévia deve continuar sendo um cartão de leitura com três linhas, ou voltar a ser um resumo de
  uma linha colado no botão de atacar.
- Se a prévia deve ficar ao lado do cartão, como ficou, ou voltar para dentro dele no lugar das ações,
  aceitando que o clique morre e só a tecla funciona. A entrega atual escolheu os botões, e o custo é
  um segundo retângulo de 380 px no rodapé.

### O resultado em 15/12/2026

O dono respondeu às três perguntas com o pedido "Prosiga com o que falta": cartão único de 360 px no
canto inferior direito, prévia dentro dele e botões preservados. A entrega saiu assim:

- **Um cartão só, de 360 px, no canto inferior direito.** Em tela cheia de 3440 x 1440 (lógica
  1887,952 x 790,306, escala 1,14), com a prévia aberta, o papel mede 360 x 294 em unidades lógicas,
  com o pé e a direita a 16 px das bordas. Na captura, a caixa de papel ocupa x 2757..3408 e
  y 877..1407, 652 x 531 pixels. A imagem é `capturas/hud-cartao-360-previa.png`.
- **A prévia é uma faixa interna de 88 px**, entre o detalhe e a grade de ações, com 12 px de vão. O
  cartão cresce para cima e mantém o pé: a grade de ações desce inteira e nenhum botão some. O
  `Parar` da rota, que a tentativa de 14/12 tinha perdido, continua no mesmo lugar.
- **O canto esquerdo virou a coluna do turno.** Minimapa de 280 x 190 e botão de próximo turno de
  280 x 52 a 20 px da borda esquerda, na mesma coluna; o painel do progresso, de 360 x 104, nasce a
  16 px. O botão fica 8 px acima do minimapa e o progresso, 30 px acima do botão. O canto direito
  ficou livre para o cartão.
- **Fim da faixa ao lado.** As constantes `UNIDADE_X`, `UNIDADE_Y`, `UNIDADE_PREVIA_Y`,
  `UNIDADE_PREVIA_ALTURA` e `UNIDADE_PREVIA_VAO` agora descrevem um cartão só; a prévia deixou de ter
  lombada própria, e as famílias de lombada voltaram a ser duas: âmbar na pesquisa e verde na
  unidade.
- **Provas:** `tools/teste_acessibilidade.gd` 988, `tools/teste_painel_cidade.gd` 158 (três cartões
  com lombada, duas famílias, nenhuma lombada vermelha solta), `tools/teste_acoes.gd` 219 e o
  autoteste com 1.008 provas de cena. A bateria completa fechou 52 suítes e 15.872 provas, sem
  falha. O detalhe da rodada está na [nota 104](104-o-que-faltava-depois-da-1-2-0.md).

## 13. Os avisos em fila, fatia 3: a quarta nota não some mais

Entregue em 14/12/2026, na mesma máquina (Ryzen 5 5500, RX 7600, 3440 x 1440). A prova de tela é
`docs/estudio/telas/T8-avisos-antes-depois.png`, 424 x 488, um recorte do canto superior direito com
o antes em cima e o depois embaixo: mesma janela de 1600 x 900, os mesmos sete textos de aviso e
nenhuma partida rodando, só a HUD sobre o fundo do tema, porque o que a imagem compara é a coluna.

### O defeito, medido antes de mexer

O teto de três avisos existe desde o documento 36, e o quarto empurrava o mais antigo para fora num
laço que removia o primeiro filho da pilha. Sete avisos no mesmo turno deixavam na tela o quinto, o
sexto e o sétimo, e os quatro primeiros sumiam sem contador, sem risco, sem nada dizendo que tinham
existido. Quem some são justamente as primeiras: o Monumento aos Deuses, o bárbaro na fronteira, a
Cerâmica pronta e a produção recusada. As três notas que ficam na imagem são as mesmas nas duas
metades, porque o teto de três sempre mostrou as últimas que chegaram. O que muda entre elas é
embaixo: a metade de baixo tem o «+4» em âmbar, e é ele que diz que as quatro primeiras existiram e
esperam a vez.

### A regra que entrou

1. **Três cartões na tela, o resto numa fila.** O aviso que chega sempre vira cartão e entra na
   pilha. Se a pilha já tem três, quem sai da tela é o cartão mais antigo, e ele vai para o fim de
   `_fila_avisos` guardando texto, cor da lombada e casa, para voltar desenhado igual.
2. **O contador é a promessa do resto.** Um rótulo em âmbar, alinhado à direita, escreve «+N» com o
   tamanho da fila, e o tooltip diz quantos avisos esperam. Ele é o último filho da mesma coluna da
   pilha, então fica sempre 8 px abaixo do último cartão, sem conta de posição escrita à mão. Com a
   fila vazia ele some, em vez de mostrar «+0».
3. **Cada cartão tem o próprio relógio.** Dez segundos (`segundos_do_aviso`, variável e não
   constante, para a prova encurtar o relógio sem dormir dez segundos de verdade). Quando um cartão
   expira, o mais antigo da fila entra no pé da coluna e o contador cai de um.
4. **O clique direito continua removendo na hora**, e agora puxa o mais antigo da fila para o pé da
   coluna em vez de deixar o buraco.
5. **A contagem de repetição não mente.** O «(Nx)» só conta quando o cartão repetido é o último da
   pilha, que é sempre a nota que acabou de chegar, e o texto contado vai junto se esse cartão sair
   para a fila.
6. **A coluna anda com o painel da cidade.** 360 x 300 em (1224, 72) com o mapa limpo; com a cidade
   aberta ela desliza para (828, 72) e mantém 16 px de vão até o painel, que fica em 1204.

### A primeira tentativa, e o que a suíte pegou

A primeira versão deixou a pilha onde estava e pôs o contador como irmão dela, com a posição em Y
calculada à mão a partir do retângulo do último cartão, num `call_deferred` para esperar o desenho. A
suíte reprovou com `o contador fica um respiro de 8 px abaixo do último cartão: 891.0 contra 132.0`.

A sonda impressa mostrou que a conta não era o problema, era a fonte dela: em headless os filhos da
VBox ainda não tinham sido arrumados quando o adiado rodou, e o diagnóstico leu
`PanelContainer pos (0.0, 0.0) size (25.0, 289.0)`, um cartão de 25 px de largura em cima do zero.

A correção tirou a conta do código: entrou uma VBox `_coluna_avisos` que guarda a pilha e o
contador como filhos, e é o container que põe o rótulo no lugar. A função que recalculava a posição
do contador foi apagada, junto com o adiado.

### A fila pelo lado errado, e o que o autoteste pegou

A primeira fila que entrou era primeiro a entrar, primeiro a sair: do quarto aviso em diante era o
novo que ia para o fim da fila, e a tela continuava com os três mais antigos. A suíte de
acessibilidade passou inteira, porque as contagens fechavam e ninguém tinha perguntado qual dos três
estava na tela. O portão do autoteste reprovou com `achou proibido [AUTOTEST FALHOU]; provas 875 <
901`, e as 26 asserções que caíram diziam todas a mesma coisa, cada uma com a sua ação:
`tecla B com unidade morta avisa que ela nao existe mais`, `clique com o turno em andamento avisa e
nao muda a pesquisa`, `C sem cidade em foco mostra um aviso na tela`. O aviso é a resposta da ação
que o jogador acabou de fazer; se ele nasce na fila, a ação fica sem resposta na tela e o jogador
jura que o jogo não escutou. A regra certa é a que está acima: o mais novo entra na tela, o mais
antigo é que espera. Com ela o autoteste voltou a 901 provas verdes.

### As provas

- `tools/teste_acessibilidade.gd`, 884 provas, todas verdes: 23 são novas e provam a fila pelo
  caminho do código. Sete avisos no mesmo turno dão três cartões na tela, fila de quatro e «+4»; a
  coluna mostra as três últimas e o sétimo aviso, o que acabou de chegar, é o último deles; a fila
  guarda os quatro primeiros em ordem, do mais antigo para o mais novo; o contador fica 8 px abaixo
  do último cartão, na mesma separação da coluna; cada cartão tem o relógio de dez segundos e dispara
  uma vez só; depois de uma expiração o mais antigo da fila entra no pé da coluna e o contador cai
  para «+3»; depois de seis expirações a coluna esvazia e o contador some; um conjunto de quatro
  avisos deixa três na tela e um na fila; o clique direito no primeiro cartão puxa o que esperava; e
  a limpeza zera os dois lados.
- `tools/teste_titulo.gd`, 317 provas, todas verdes: 7 são novas e são a prova de teclado, na cena de
  verdade. Com sete avisos na tela, o contador e os cartões não entram na ordem de foco do teclado, e
  a tecla F10 continua chegando na cena e abrindo o menu; o Esc fecha o menu e a coluna continua
  inteira; a limpeza tira os cartões e o contador, sem sobrar «+0».
- Prova de tela: a imagem desta seção, com o antes e o depois no mesmo arquivo, e a leitura dela
  acima: mesmas três notas nas duas metades, e o «+4» só na de baixo.
- Os oito portões de `tools/portoes.ps1` verdes depois da mudança.

### O que a fatia não fez, e por quê

O §10 pede que a fatia só feche se a ação nova tiver tecla e a tecla estiver no botão. Esta fatia
não cria ação nenhuma para o jogador: a fila anda sozinha no relógio e o cartão sai no clique
direito, que já existia. Então a prova de teclado honesta é a inversa, e é a que está na suíte de
título: a coluna não tomou nenhuma tecla e não entrou na ordem de foco. Inventar uma tecla só para
cumprir a regra seria ação nova sem função.

O reflow do §4 continua fora: o cartão único no canto inferior direito em 360 px é decisão do dono, e
ele arrasta o painel da cidade e esta coluna junto.

### O que fica para o dono decidir

- Se três cartões na tela é o número certo, ou se dois já bastam com a fila segurando o resto.
- Se dez segundos por aviso é tempo demais para quem está olhando o mapa, ou de menos para quem está
  lendo.
- Se o «+N» deve abrir a fila no clique, para ler o que espera, ou continuar só como número e tooltip.
- Se a nota que volta da fila precisa de marca dizendo que é antiga: ela entra no pé da coluna com o
  mesmo desenho de uma nota nova.

## 14. O texto que não vaza, fatia 4: a frase inteira depois das reticências

Entregue em 14/12/2026, na mesma máquina. A prova de tela são duas duplas em
`docs/estudio/telas/`: `T9-nome-cidade-antes-depois.png`, 820 x 768, e
`T9-fim-antes-depois.png`, 820 x 1128. As duas são a HUD sozinha sobre o fundo do tema, com o antes
e o depois no mesmo processo e na mesma janela de 1600 x 900, montadas por `build/montar_t9.py` a
partir de `build/captura_fatia4_texto.gd`, que desenha o HUD de antes da fatia ao lado do de agora.

### O defeito, medido antes de mexer

O painel da cidade com o nome de 68 letras cortava em «Piedras Negras do Sul, a cid...» e não tinha
dica; a linha de informações, que já tinha dica, não recebia o ponteiro (`mouse_filter = IGNORE`).
O cartão de fim com um motivo de 1.079 letras crescia até y 791, 171 px abaixo do fundo do cartão em
620, e passava por cima do botão «Nova partida». O resto era o mesmo mecanismo sem freio: a promessa
da diplomacia, o texto do progresso e os cartões de casa, unidade, pesquisa e fila cresciam com o
texto, e onde havia dica ela nem sempre chegava ao ponteiro. O ouro, que já tinha a frase do grupo
na dica, ficava sem nenhuma em partida normal: o ramo `else` de `atualizar` zerava as duas.

### A regra que entrou

1. **Um caminho só para o texto de cartão.** `_por_texto(rotulo, texto, linhas)` escreve o texto,
   liga `OVERRUN_TRIM_ELLIPSIS` e põe a frase inteira em `tooltip_text`. Com mais de uma linha
   liga `AUTOWRAP_WORD_SMART`, limita a `linhas` e deixa o Label medir a própria altura pelo teto
   (mínimo de duas linhas), então nenhum contêiner colapsa; com uma linha desliga o autowrap, tira
   o teto e liga o `clip_text`, que obriga o texto a caber na largura que o cartão deu. Nenhum
   rótulo de cartão escreve o texto e decide o corte por conta própria.
2. **Teto de linhas por tipo de texto.** Duas linhas para o corpo dos cartões (nome, aviso, motivo
   da casa, promessa), três para a nota do aviso, quatro para o progresso e sete para o motivo do
   fim; uma linha para o resto. Os números moram em constantes nomeadas ao lado de
   `TETO_DE_AVISOS`.
3. **Teto de altura no cartão.** O cartão do fim mede o motivo em sete linhas antes de decidir a
   altura, e o motivo de 1.079 letras para em 148 px de caixa dentro do cartão de 520 x 340. O
   cartão do progresso para em 132 px. O cartão cresce com o conteúdo até o teto e não mais.
4. **A dica agora tem dono.** O rótulo solto aceita o ponteiro (`PASS`) e a dica mora nele; o
   rótulo dentro de um botão segue `IGNORE` e a dica vai para o botão que o contém, com o nome e o
   detalhe juntos. A linha de opção continua com o realce e o clique valendo na linha inteira.
5. **O ouro não perde a dica no turno em dia.** Em dívida, a dica do grupo é a conta da manutenção;
   em dia, volta a ser «Ouro no tesouro, e o saldo que sobra por turno».

### A primeira tentativa, e o que a suíte pegou

A primeira prova do corte da casa com o nome de 68 letras perguntava ao rótulo quantas linhas
estavam visíveis, e o rótulo respondia 1: uma linha, que é justamente o que o desenho faz. A suíte
reprovou com `o motivo da casa com o nome de 68 letras corta em uma linha visível de 1`, porque a
pergunta não distinguia caber de estar cortado. A prova passou a medir o que importa: a largura do
texto maior que a largura do rótulo, o `clip_text` ligado e o `OVERRUN_TRIM_ELLIPSIS` no lugar do
`NO_TRIMMING`.

### As provas

- **Acessibilidade, 949 provas, 65 novas.** `_conferir_texto_que_nao_vaza` tem 49 provas: o nome de
  68 letras inteiro no texto e na dica e cortado só no desenho, sem rótulo fora do painel; a
  promessa de 149 letras em duas linhas e a de 299 cortada em duas com o bloco de baixo subindo; o
  progresso de nove linhas em quatro e o cartão em 132 px; o motivo de 1.079 letras em sete linhas
  e 148 px, dentro do cartão; casa, unidade, pesquisa, fila, aviso do renomeio e a linha de opção
  "Universidade de Oxford" com nome e detalhe no botão. `_conferir_dica_do_ponteiro` tem 16 provas
  em execução e uma de falha para a linha de opção que não montar: varre os rótulos com dica em
  menu, cidade, diplomacia, fim, tutorial e barra do topo, em dia e em dívida.
- **Título, 330 provas, 13 novas.** A prova de teclado é a do §10: nenhum rótulo com dica do painel
  da cidade entra na ordem do Tab; o botão da linha segue `FOCUS_ALL`; o foco chega nele; Enter dá
  exatamente um `pedido_produzir`; a simulação responde "Produção recusada"; F10 com o painel aberto
  abre o menu e o painel sai de cena; Esc fecha o menu.
- **Tela.** As duas duplas do topo e a leitura delas em `docs/estudio/telas/LEIA.md`.
- **Portões.** 15.511 provas com 0 falhas, `--autotest` 901, e os oito portões de `tools/portoes.ps1`
  com `RESULTADO: ok`. Os saves do dono conferem por sha256 contra `build/save_backup`.

### O que a fatia não fez, e por quê

A dica que entrou é a nativa do Godot: um `tooltip_text`, que abre com o ponteiro parado e não
quebra linha. A frase inteira está nele em todas as provas, mas um motivo de 1.079 letras abriria
numa caixa muito larga; a imagem prova a dica só no nome da cidade. Não existe tecla para abrir o
texto inteiro, e a suíte de título prova a linha focável e o Enter, não a dica por teclado: quem
joga só de teclado vê as reticências e não a frase. A caixa flutuante própria da HUD continua
aposentada; o que voltou é a nativa do Godot.

Ficaram fora do corte os rótulos de tela cheia: a árvore de tecnologia, a tela de liderança e os
textos corridos da diplomacia, que não são cartão. O reflow do §4 continua fora: o cartão único no
canto inferior direito em 360 px é decisão do dono, e ele arrasta o painel da cidade junto. A
prévia do combate dentro do cartão, o formato do save, o desgaste de guerra e os preços da paz
também seguem reservados.

### O que fica para o dono decidir

- Se a dica nativa basta, ou se o texto cortado precisa de uma tecla que abra a frase inteira para
  quem joga de teclado.
- Se os tetos por cartão estão certos: duas linhas no corpo, três na nota, quatro no progresso e
  sete no fim. Subir um deles é um número em `hud/faixa.gd` (era `hud.gd` antes do §16); mudar o
  desenho do cartão para caber mais é a fatia do reflow.
- Se um motivo de fim de 1.079 letras precisa de dica que caiba na tela: a nativa não quebra linha,
  e a solução (caixa própria, rolamento, tela cheia) é desenho novo.

## 15. A busca nos atalhos, fatia 5: o campo que só aparece acima de 30

Entregue em 14/12/2026, na mesma máquina. A prova de tela é
`docs/estudio/telas/T10-atalhos-antes-depois.png`, 1020 x 1904, em quatro faixas da HUD sozinha sobre
o fundo do tema, na mesma janela de 1600 x 900 e no mesmo processo, montadas por
`build/montar_t10.py` a partir de `build/captura_fatia5_atalhos.gd`. As duas primeiras faixas são o
cartão de 25 atalhos de antes da fatia e o de agora; a terceira e a quarta são o estado que só existe
com lista acima de 30: 36 atalhos com o campo de busca e a mesma lista filtrada por «tec».

### O defeito, medido antes de mexer

O F1 abria um cartão de 25 atalhos em duas colunas, 672 x 420, com 14 linhas em «MAPA E UNIDADE» e
11 em «TELAS E PARTIDA». O cartão não aceitava outra lista: o conteúdo vinha fixo de
`ATALHOS_DE_MAPA` e `ATALHOS_DE_TELA`, e não havia função para remontá-lo, nem campo, nem contador,
nem frase de vazio. A régua da entrega pede busca quando a lista passar de 30 linhas, e o cartão de
420 não aguentava a régua: a 16ª linha de uma coluna começa em y 416 e termina em 434, 14 px abaixo
do fundo. Do lado da tecla, o `_unhandled_input` do main não tinha trava para o cartão aberto: o ramo
do `KEY_T` continuava alcançável atrás dele e chamava `_alternar_tecnologia()`.

### A regra que entrou

1. **O limiar é 30.** Com até 30 linhas o cartão é o de sempre, sem campo; da 31ª em diante ele abre
   o modo busca. A lista que decide é a que o painel vai desenhar, não o catálogo fixo.
2. **No modo busca o cartão alarga para 980** e ganha o campo «Buscar por tecla ou ação», de 820 x 32
   em (16, 52) dentro do cartão, o contador «N de M» à direita e as linhas em três colunas. Sem
   resultado, uma frase no lugar da lista: «Nenhum atalho com esse texto». Com a busca o cartão perde
   os dois cabeçalhos de grupo, porque o filtro mistura mapa e tela numa lista só.
3. **O filtro é por trecho, sem caixa e sem acento**, na tecla e na ação: «salva» acha o F5,
   «promocao» acha «Promoção da unidade» pelo V, «cidade» acha três linhas e «tec» deixa só o T de
   Tecnologia.
4. **O modo sem busca não derrama.** A altura passa a ser a da coluna mais longa, 86 + 22 por linha +
   16, com piso de 420. Até 28 linhas o cartão fica em 672 x 420; 29 sobe a 432 e 30 a 454. Os 25 de
   hoje continuam em 672 x 420, com os mesmos pixels.
5. **Lista curta não estoura o índice.** Com menos de 14 itens a coluna da esquerda para no tamanho
   da lista; 5 linhas desenham 5, em 672 x 420.
6. **Teclado.** O F1 abre o cartão com o campo focado e vazio, as letras vão para a busca em vez de
   abrir tela atrás, o Esc fecha e solta o foco. Com o cartão aberto, o main só deixa passar F1, Esc e
   F10. O Esc com o cursor no campo é atendido no `gui_input` do próprio campo, com `accept_event()`:
   o `LineEdit` (o campo de texto do Godot) consome o cancelamento antes de o evento chegar à cena.

### A régua literal de 30, e o cartão que não cabia

A primeira versão da regra estava certa no limiar e errada no desenho: o modo sem busca continuava
com os 420 fixos. A prova da fronteira, com 30 linhas, reprovou duas asserções: `com 30 linhas o
cartao cresce para caber em vez de derramar (672 x 420)` e `as 30 linhas caem dentro do cartao
crescido (caixas=30, dentro=29)`. A 16ª fileira da direita ia de 416 a 434, contra o fundo em 420. A
correção foi deixar o cartão sem busca crescer com a coluna mais longa, e não abrir a busca mais
cedo: a régua do §8 é literal, e com 30 linhas ainda não há busca. A sonda de geometria
`build/sonda_limite.gd` mediu depois 5, 13, 14, 25, 26, 27 e 28 linhas em 672 x 420, 29 em 672 x 432,
30 em 672 x 454, com todas as teclas dentro, e 31 já no modo busca.

### As tentativas que o autoteste pegou

O `--autotest` reprovou duas vezes antes de fechar, as duas na prova de teclado. A primeira foi o
filtro: digitar «te» achava duas linhas, T Tecnologia e Z Dorme até acordar, porque «até» sem acento
casa com «te»; a prova passou a digitar «tec» e a exigir o T sozinho, com «1 de 36». A segunda foi o
Esc: com o campo focado, o `LineEdit` engolia o `ui_cancel` e o cartão ficava aberto com o foco
preso, `fechado=false, foco=true`. A correção foi a que o campo de renomear já usa: atender o Esc no
`gui_input` do campo e chamar `accept_event()`. As sondas headless não reproduziam o defeito; quem
pegou foi o autoteste, com a janela de verdade.

### As provas

- **Acessibilidade, 973 provas, 24 novas.** `_conferir_busca_dos_atalhos` tem 23 provas: 3 do
  catálogo de 25 (25 itens, sem busca, 672 x 420), 15 do modo busca (as 36 linhas em 980 x 420, o
  campo dentro, as teclas sem cruzamento e as frases dentro da coluna, o contador «36 de 36», «salva»
  acha o F5, «esc» acha uma, «cidade» acha três, «promocao» acha o V, «zzz» deixa a lista vazia com a
  frase e «0 de 36», limpar devolve os 36, e o catálogo de volta), 4 da fronteira (30 linhas: sem
  busca, o cartão cresce e as 30 teclas caem dentro; 31 linhas: busca e cartão em 980) e 1 da lista
  curta de 5. A 24ª é o rótulo «Nenhum atalho com esse texto», que a varredura de corte passou a
  medir: 196 de texto em 196 de largura. A prova da fronteira reprovou antes do conserto com 29 das
  30 teclas dentro do cartão.
- **Autoteste, 919 provas, 0 falhas.** Eram 901; as 18 novas são `_autotest_atalhos_com_busca`, que
  tem 19 chamadas de prova (uma é o ramo de falha de não haver HUD) e 8 `_tecla_de_prova`. Com 25
  atalhos o cartão não mostra campo e mede 672 x 420; com 36 ele vai a 980, o campo cabe, as 36
  teclas caem dentro, o contador diz «36 de 36», «salva» acha o F5, «promocao» acha o V, «zzz» mostra
  a frase e «0 de 36». O F1 abre com o campo focado; t, e, c escrevem «tec» sem abrir a tecnologia; o
  filtro deixa só o T com «1 de 36»; o Esc fecha e solta o foco. De volta ao catálogo: 25 atalhos,
  sem busca, 672 x 420. Com o cartão de 25 aberto, o T não abre a tecnologia e o Esc fecha.
- **Título, 330 provas, todas verdes:** não mudou nesta fatia.
- **Tela.** A imagem desta seção e a leitura dela em `docs/estudio/telas/LEIA.md`. Os recortes de
  1020 x 444 do cartão de 25 de antes e do de agora são o mesmo arquivo, 54.644 bytes, sha256
  `8e4fdc7d6e199311`: o estado que o dono vê ficou idêntico ao pixel.
- **Portões.** 15.535 provas com 0 falhas nas 51 suítes, `--autotest` 919, e os oito portões de
  `tools/portoes.ps1` com `RESULTADO: ok`. Os saves do dono conferem por sha256 contra
  `build/save_backup`: os seis byte por byte iguais.

### O que a fatia não fez, e por quê

O estado de busca está dormindo hoje: o catálogo tem 25 atalhos e só passa de 30 quando alguém
acrescentar atalhos. Por isso a prova monta listas sintéticas de 30, 31 e 36, e a imagem mostra o
antes e o depois de 25 e depois o estado de 36; não existe antes de 36 porque o HUD antigo não
aceitava outra lista. O reflow do §4 continua fora: o cartão único no canto inferior direito em 360
px é decisão do dono, e ele arrasta o painel da cidade junto. A prévia do combate dentro do cartão,
o formato do save, o desgaste de guerra e os preços da paz também seguem reservados.

### O que fica para o dono decidir

- Se 30 é a régua certa ou se a busca deve entrar antes; o número é uma constante em
  `hud/faixa.gd` (era `hud.gd` antes do §16).
- Se o cartão deve crescer para 29 e 30 linhas, como passou a fazer (432 e 454), ou se é melhor abrir
  a busca já em 29 e manter 420 sempre.
- Se o filtro por trecho sem acento basta, ou se precisa de busca por início de palavra e por apelido.
- Se o contador «N de M» e a frase de vazio são o texto certo, e se o campo deve vir focado (como
  está) ou só com um clique.
- Se vale acrescentar atalhos ao catálogo para a busca sair do estado dormindo.

## 16. A divisão do hud.gd, fatia 6: a mesma HUD em cinco arquivos

Entregue em 14/12/2026, na mesma máquina. É a fatia do §8 que não muda nada na tela: o
`scripts/hud.gd` de 7.629 linhas, 357 funções e 428 declarações virou fachada de 214 linhas, e o
corpo foi para quatro arquivos em `scripts/hud/`. A prova de que a tela não mudou é o retrato: 22
estados do jogo, antes e depois, em 22 PNGs de 1600 x 900 byte por byte iguais, e a sonda de
teclado com 26 teclas e a mesma linha em cada passo.

### O que entrou

1. **Os cinco arquivos.** O corpo seguiu a área de cada função, não o tamanho:

   | Arquivo | Linhas | Funções | O que mora nele |
   |---|---|---|---|
   | `scripts/hud/faixa.gd` | 2.514 | 89 | a base: barra de recursos e cartão de pesquisa, avisos em fila, botão do turno, placa da vez, minimapa, medidas e ferramentas, mais as 428 declarações |
   | `scripts/hud/cartao.gd` | 2.068 | 87 | o cartão da unidade, a prévia do ataque, o painel de promoção, o painel da cidade, o painel da casa e o renomeio |
   | `scripts/hud/telas.gd` | 2.520 | 155 | menu, configurações, partida nova, tecnologia, diplomacia, escolhas, tutorial e progresso, fim de partida e ajuste de tela |
   | `scripts/hud/atalhos.gd` | 351 | 24 | o cartão do F1, a busca acima de 30 linhas e a legenda |
   | `scripts/hud.gd` | 214 | 4 | a fachada: `montar`, `atualizar`, `mostrar_cidade` e `mostrar_casa` |

2. **A cadeia.** `faixa.gd` é a base e herda de `CanvasLayer`; `cartao.gd` herda de `faixa.gd`,
   `telas.gd` de `cartao.gd`, `atalhos.gd` de `telas.gd` e `hud.gd` de `atalhos.gd`. Godot 4 não tem
   classe parcial, ou seja, não existe «metade de uma classe» em outro arquivo, então a divisão usa
   herança em cadeia: cada camada enxerga o que está nela e nas anteriores e chama as funções
   delas direto. O `main.gd` não mudou: o `preload("res://scripts/hud.gd")` continua igual e a HUD
   inteira segue sendo uma instância só.
3. **As declarações ficam todas na base.** As 428 declarações (constantes, sinais, variáveis e
   enums) estão em `faixa.gd`, com lead e bloco iguais ao original. É o que deixa qualquer camada
   ver `T`, os tokens, os sinais e os campos de estado sem repetir nada. Os divisores de seção
   originais foram mantidos: 3 na faixa, 5 no cartão, 7 nas telas, e 2 em `hud.gd` («atualização» e
   «fachada»).
4. **As chamadas que voltavam.** Só duas funções mudaram de corpo: `mostrar_cidade` e
   `mostrar_casa`, porque fechavam telas de outra camada. Das chamadas de fechamento, quatro
   voltavam do cartão para as telas (`esconder_diplomacia` e `esconder_tecnologia`, nas duas
   funções) e uma, `esconder_cidade` no `mostrar_casa`, é da mesma camada mas subiu junto. Elas
   moram agora na fachada, que fecha antes de chamar o `super`:

   - `mostrar_cidade`: trava em `_painel_cidade == null`, fecha diplomacia e tecnologia, chama
     `super.mostrar_cidade(detalhe)`; o cartão fecha a casa e depois o cartão do momento.
   - `mostrar_casa`: trava em `_painel_casa == null`, fecha cidade, diplomacia e tecnologia, chama
     `super.mostrar_casa(dados)`; o cartão fecha o cartão do momento.

   A ordem é a de antes: abrir cidade fecha diplomacia, tecnologia, casa e o cartão; abrir casa
   fecha cidade, diplomacia, tecnologia e o cartão. E painel nulo continua não fechando nada,
   porque a trava está na fachada, antes de qualquer fechamento.

### O que o gerador conferiu

`build/fatia6_gera.py` (fora do git) regenera a divisão a partir de `build/hud_fatia6_antes.gd`,
cópia do `hud.gd` original com sha256
`15c22757fada80f33e0b5123652bbd7047c28a2a8b8a54dcb82e669362602af8`, e reprova se qualquer coisa
divergir. As 355 funções que não são as duas sobreposições ficaram com lead e corpo byte a byte
iguais ao original; `mostrar_cidade` e `mostrar_casa` perderam a trava, as chamadas e o comentário
antigo (4 linhas líquidas cada uma, 8 no total) e ganharam o comentário novo; as 428 declarações
estão todas em `faixa.gd`, com lead e bloco idênticos. A conta das linhas não brancas: o original
tem 6.615 (4 de cabeçalho e 6.611 de itens); o gerado tem 6.649 (25 de cabeçalho nos cinco
arquivos e 6.624 de itens, que são 6.611 menos 8 do patch mais 21 do bloco novo da fachada). Os
cinco arquivos passam `--check-only` sem imprimir nada além do banner. Os sha256 dos cinco, na
ordem da tabela de cima: `faixa.gd`
`1ef5c6f6f59c9cb43ef08e24edf34cabb3786524dc1966e0316da69e60564d91`, `cartao.gd`
`fbd8a55b3d7a067bb93fd7280f628735e67a51875fc9c5a5f5ddd38948722259`, `telas.gd`
`e2c7e6a68384c6aeb9ccb9298a528b608d22f70c004f430ec4a7852c17ba2503`, `atalhos.gd`
`13188b3e09aad5db79c9f979f44dbcf543e6320807e923c36accb20418965985` e `hud.gd`
`a5ed0ae864cb8fae41e070c5287f0e71a96f5558b0289a7362c9a24306edebf0`.

### A prova de tela

`build/captura_fatia6.gd` abre a cena de verdade numa janela de 1600 x 900, semente 7, e monta 22
estados da HUD antes e depois da divisão, em `build/fatia6-antes/` e `build/fatia6-depois/`. Os 22
pares saem com o mesmo tamanho e o mesmo sha256 nos dois lados: o antes e o depois são o mesmo
arquivo, 22 de 22.

| Estado | Bytes | sha256 (antes = depois) |
|---|---|---|
| 01-base-unidade | 374.946 | `37ad4abd543a5f3a` |
| 02-previa | 384.355 | `36d3bfd9ecaa3479` |
| 03-cidade | 384.379 | `addbd6115208c4a1` |
| 04-cidade-renomeio | 385.858 | `4667fcb1ce5c9a64` |
| 05-casa | 370.298 | `22dd5bdd4503f786` |
| 06-tecnologia | 205.585 | `d99f0515e65831da` |
| 07-casa-sobre-tecnologia | 370.298 | `22dd5bdd4503f786` |
| 08-diplomacia | 141.087 | `0d173e74fac1d596` |
| 09-cidade-sobre-diplomacia | 384.379 | `addbd6115208c4a1` |
| 10-escolhas-politicas | 154.039 | `38b272bdfa019da7` |
| 11-escolhas-doutrinas | 133.773 | `62218647939a2a94` |
| 12-menu | 26.652 | `c7bcf6fd5cc08704` |
| 13-configuracoes | 56.624 | `5d387f07b0e70b55` |
| 14-partida-nova | 123.588 | `e05df98e020f84f5` |
| 15-progresso | 374.065 | `9896d7c7be66327e` |
| 16-meta | 360.501 | `cccd5ed298489c33` |
| 17-fim | 104.793 | `4b4aa165dd87ee74` |
| 18-atalhos-25 | 166.142 | `ef681bd44d4bcede` |
| 19-atalhos-36 | 157.876 | `6b0998cfd230a23f` |
| 20-atalhos-busca-tec | 102.128 | `a84d5b6d996ab553` |
| 21-atalhos-busca-vazia | 103.885 | `e25d484a6d8d0e3a` |
| 22-atalhos-31 | 152.968 | `2802a95e4d2d7241` |

O sha256 completo de cada retrato, com o nome e os bytes, está em `build/fatia6_retratos.sha256`.
Os registros `build/fatia6-antes.log` e `build/fatia6-depois.log` têm 52 linhas não brancas cada um:
29 são idênticas, incluindo as 22 leituras de estado, e as outras 23 diferem só no nome da pasta
(«antes» ou «depois»). Dois pares coincidem de propósito: a casa aberta por cima da tecnologia tem
o mesmo PNG da casa sozinha (05 e 07), e a cidade por cima da diplomacia o mesmo da cidade (03 e
09), porque o painel cobre a tela de trás; os estados existem para provar que abrir um fecha o
outro sem sobra.

### A prova de teclado

`build/teclado_fatia6.gd` abre a mesma cena e aperta 26 teclas pelo caminho do jogador (aperta e
solta, como o autoteste faz), imprimindo a cada passo o estado da HUD: cartão, cidade, casa, tela
de tecnologia, diplomacia, escolhas, menu, atalhos, legenda, progresso, avisos, contador, seleção e
renomeio. O percurso: F1 abre e fecha (com a legenda junto), T abre e o Esc fecha, D abre e o Esc
fecha, C abre o cartão da cidade, F2 abre o renomeio e o Esc cancela, o Esc seguinte fecha o
cartão e volta ao da unidade, I abre e fecha a casa, O, L e K abrem as três placas de escolhas e o
Esc fecha, F10 abre o menu e o Esc fecha, F1 abre o cartão, o T fica bloqueado atrás dele, o Esc
fecha o cartão, o Esc limpa a seleção, o Esc abre o menu e o último Esc fecha o menu. As 29 linhas
`teclado 6:` de antes e de depois são iguais, uma a uma, e as duas terminam em «26 teclas em 26
passos».

### A prova de suíte

- **Acessibilidade, 973 provas, 0 falhas**, o mesmo total de antes. É a única suíte que lia o texto
  do `hud.gd`: ela passou a ler os cinco arquivos por `_ler_fonte_do_hud()`, e as duas chamadas que
  liam `res://scripts/hud.gd` passaram a usar o ajudante. Na primeira rodada, antes do ajuste, 28
  das 973 provas falharam, todas de texto (13 da dica da barra, 13 dos sinais de tecla e 2 do foco
  do menu); as 945 de comportamento passaram. O total esperado não mudou: 973.
- **Título, 330 provas, 0 falhas**; não mudou nesta fatia.
- **Autoteste, 919 provas, 0 falhas**, `AUTOTEST OK`; não mudou nesta fatia.
- **Bateria completa:** 51 suítes, **15.535 provas, 0 falhas**, o mesmo total da rodada 85.
- **Os oito portões:** `RESULTADO: ok` no fim de `tools/portoes.ps1`. O de refs varreu 130 arquivos
  com 0 referência com número de linha, o de travessões 398 arquivos com 0 travessão, o de fontes
  fechou `ok`, o de silhuetas 14 peças e 0 falhas, o `validar.cmd` 0 aviso e o estado 200 turnos
  com 20 de 20 pontos de controle iguais. Log em `build/portoes_fatia6.log`.

### O que a fatia não fez, e por quê

A divisão é só de arquivo: nenhum desenho, texto, tecla, medida ou regra mudou, e por isso ela não
tem imagem nova em `docs/estudio/telas/`. O reflow do §4 (o cartão único no canto inferior direito
em 360 px, com a prévia do combate dentro dele) continua fora, assim como o formato do save, o
desgaste de guerra e os preços da paz, todos reservados ao dono. As duas sondas de janela rodam a
cena de verdade e avançam turnos pelo `_next_turn()`; sem `--autotest`, `em_prova` fica falso e o
`_salvar_automatico` grava o autosave no `user://` do dono. A sonda de teclado deixou
`autosave.json` e `autosave.json.bak` com o estado dela; os dois foram restaurados byte a byte de
`build/save_backup` e os seis saves voltaram a ficar iguais ao backup, conferidos por sha256.

### O que fica para o dono decidir

- Se a fronteira das camadas é a que ele quer (`faixa`, `cartão`, `telas`, `atalhos`), ou se o F1
  deve morar dentro de `telas` e o cartão da unidade junto do painel da cidade. Mudar depois é
  barato: é mover função e ajustar o `extends`.
- Se os nomes dos arquivos servem como estão, já que `hud.gd` continua sendo a porta de entrada.
- Se, antes do reflow do §4, quer que o painel da cidade vire camada própria: hoje o cartão da
  unidade, a prévia, o painel da cidade e o painel da casa moram todos em `hud/cartao.gd`.
