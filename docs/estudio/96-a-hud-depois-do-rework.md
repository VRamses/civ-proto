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
- Centro inferior: a placa da vez, com o nome do jogador e o botão de passar o turno. É o único
  elemento do rodapé que fica sempre.
- Canto inferior esquerdo: minimapa, 180 x 180, sem moldura grossa, que abre em tela cheia no M.

## 4. O cartão (nível 2)

- Um cartão só, ancorado no canto inferior direito, largura fixa de 360 px, altura pelo conteúdo
  com teto de 420 px e rolagem depois disso.
- Cabeçalho de uma linha: nome e o que ele é. Corpo com os números que importam, sempre com a
  unidade certa. Rodapé com as ações, em grade de até três colunas, cada botão com a tecla ao
  lado.
- **O botão diz o resultado, não o comando.** «Construir Fazenda (+2 de alimento)», não
  «Construir». Quando o botão está desabilitado, o motivo fica no próprio botão e não numa dica
  flutuante: «Fazenda: falta Agricultura».
- Nada de dica flutuante por cima do cartão. O que precisava de dica virou linha do cartão.
- O cartão da prévia (o que acontece se eu atacar) é o mesmo cartão, no mesmo lugar, com o número
  do combate no lugar das ações. **Na prática virou uma faixa ao lado do cartão**, e não no lugar
  dele: o `main` segura a prévia na tela depois que o ponteiro sai do inimigo, justamente para o
  jogador levar o número até o botão, e trocar as ações pelo número deixava o jogador sem ação no
  instante em que ele decidia. A medida está em §12.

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
- A dica flutuante deixou de aparecer nos quatro lugares em que ela competia com o cartão.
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
   contador. Prova: 7 avisos no mesmo turno mostram 3 e «+4».
4. **Texto que não vaza**. Reticências com dica depois de duas linhas e teto de altura em todo
   cartão. Prova: o painel de cidade estrangeira com o nome mais longo do catálogo não vaza.
5. **Atalhos com busca**. F1 com busca por tecla quando passar de 30 linhas.
6. **Divisão do arquivo**. `hud.gd` partido em `hud/faixa.gd`, `hud/cartao.gd`, `hud/telas.gd` e
   `hud/atalhos.gd`, com a HUD como fachada. É a fatia que não muda nada na tela e existe para as
   outras cinco serem baratas.

As fatias 1 a 4 mudam o que o dono vê. A 5 e a 6 são dívida, e por isso vêm depois.

## 9. O que não resolveu, para não repetir

- Aumentar a caixa da legenda: ela cresceu até 420 px e continuou cortada. O problema não era
  tamanho, era o nível errado.
- Esconder a dica flutuante só quando havia cartão: ela continuou aparecendo por cima do cartão da
  cidade. Virou regra: dica flutuante não existe mais na tela do jogo.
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

### O que fica para o dono decidir

- Se o cartão único deve mesmo descer para o canto inferior direito em 360 px, com o reflow do painel
  da cidade e da coluna de avisos que ele arrasta junto.
- Se a prévia deve continuar sendo um cartão de leitura com três linhas, ou voltar a ser um resumo de
  uma linha colado no botão de atacar.
- Se a prévia deve ficar ao lado do cartão, como ficou, ou voltar para dentro dele no lugar das ações,
  aceitando que o clique morre e só a tecla funciona. A entrega atual escolheu os botões, e o custo é
  um segundo retângulo de 380 px no rodapé.