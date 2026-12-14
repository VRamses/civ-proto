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

- Topo, 32 px de altura, fundo escuro opaco, texto claro.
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
  do combate no lugar das ações.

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
  `tools/teste_acessibilidade.gd` (831 provas): o cartão existe, tem os 25 atalhos, cada um com
  retângulo medido e nenhum fora do cartão.
- O botão do trabalhador passou a dizer o resultado: «Construir Fazenda M» em vez de
  «Construir M». Provas em `tools/teste_acoes.gd` (219 provas), incluindo a largura de duas
  colunas do botão.
- A grade de ações da unidade passou a honrar o número de colunas de cada botão, em vez de força
  três por linha. É o que deixa o botão de nome comprido caber.
- A placa da vez entrou no centro inferior, com o nome de quem está jogando e o botão de passar o
  turno (ressalva 4 do dono).
- A dica flutuante deixou de aparecer nos quatro lugares em que ela competia com o cartão.

## 8. O que falta, em fatias

Cada fatia é uma entrega provada na tela, nesta ordem:

1. **Faixa**. Barra superior refeita com os cinco números e a era, sem os rótulos longos de hoje.
   Prova: `teste_acessibilidade` com a altura da faixa, a ordem dos números e nenhum texto fora da
   faixa.
2. **Cartão único**. Os doze painéis viram um cartão só, com o conteúdo trocando por seleção.
   Prova: selecionar unidade e depois cidade nunca deixa dois cartões na tela.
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
