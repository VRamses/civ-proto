# Telas desenhadas

Seis imagens de 1600 por 900, uma por tela do Sprint 0. São o mesmo conteúdo de `03-ux-wireframes.md`, só que desenhado com a paleta de `02-arte.md`: fundo `#1B1F24`, cartão `#242A31`, destaque `#D9A441`, texto `#E8E6E1`.

## O que cada imagem mostra

| Arquivo | Tela | O que está resolvido nela |
|---|---|---|
| `T01-mapa.png` | Mapa e HUD | barra de recursos no topo, cartão da unidade selecionada no canto inferior esquerdo, botão de turno no canto inferior direito e nada mais em cima do mapa |
| `T04-cidade.png` | Cidade, aba produção | fila com duas posições e barra de progresso, lista de disponíveis com custo e turnos, rendimento no rodapé |
| `T06-tecnologia.png` | Árvore de tecnologia | cinco colunas de era, três estados de nó (pesquisada, em pesquisa, bloqueada), ficha de detalhe embaixo com o botão de pesquisar |
| `T07-diplomacia.png` | Encontro com líder | retrato, opinião em barra, fala do líder e os quatro blocos de contexto que sustentam a agenda |
| `T08-notificacoes.png` | Fila de avisos | três cartões com prioridade, texto e ação, mais o contador do turno |
| `T15-menu.png` | Menu principal | título, quatro itens e a versão, com o mapa hexagonal só como textura de fundo |

`contato.png` junta as seis numa folha só, para comparar de uma olhada.

## Como foram geradas

Nada de editor de imagem: as telas são desenhadas por script, o que deixa o layout versionado em texto.

```powershell
.\tools\telas.ps1
```

O script usa `tools/gerar-telas.ps1` como biblioteca de desenho (cartão, botão, chip, hexágono, terreno) e grava os PNG nesta pasta. O terreno do fundo vem da mesma fórmula de altura do mapa do jogo, com o continente centrado na tela.

## O que estas imagens não são

Não são capturas do jogo. São maquetes de layout: mostram onde cada elemento fica e como o texto se comporta, não como o terreno 3D ou o cel-shading vão ficar. A captura do protótipo em 3D é outra, feita com o próprio Godot.

## As capturas de verdade

Seis destes arquivos são o contrário disso: capturas do jogo rodando em `2560x1440`, tiradas de partidas jogadas até o fim, com a IA comandando os dois lados. `fim-jogado-vitoria.png` e `fim-jogado-derrota.png` são a tela inteira de duas partidas de `24x18`, `fim-jogado-vitoria-grande.png` é a tela inteira de uma partida de `34x24` com os seis donos, e `-painel.png` é o recorte do painel de fim de cada uma. As inteiras guardam o mapa e a barra superior; os recortes existem para ler o texto do painel. O roteiro e os números estão em `docs/estudio/98-a-partida-inteira-ate-o-painel-de-fim.md`.

## As imagens de antes e depois da HUD

Sete arquivos comparam a HUD de antes e a de agora. Nas duplas 6, 7 e 8 o antes fica em cima e o
depois embaixo, e é a mesma janela, o mesmo turno e a mesma partida; a dupla 9 é a HUD sozinha, com
os mesmos textos, porque o que ela mede é o corte do texto e o cartão, não o mapa. O T10 tem quatro
faixas em vez de duas, também com a HUD sozinha, porque o estado com busca só existe com lista acima
de 30 atalhos e o HUD antigo não aceitava outra lista. O roteiro, as medidas e as provas estão em
`docs/estudio/96-a-hud-depois-do-rework.md`.

| Arquivo | Tamanho | O que compara |
|---|---|---|
| `T6-faixa-antes-depois.png` | 1000 x 200 | a faixa do topo, com os cinco rótulos em caixa alta antes e os quatro números com era por extenso depois |
| `T7-previa-antes-depois.png` | 1296 x 776 | a prévia do ataque sozinha e o cartão da unidade escondido antes, e os dois lado a lado, com os cinco botões à vista, depois |
| `T7-cidade-antes-depois.png` | 1280 x 1448 | o painel da cidade aberto com o cartão da unidade atrás antes, e o painel sozinho depois |
| `T8-avisos-antes-depois.png` | 424 x 488 | sete avisos no mesmo turno: antes o quarto empurrava o mais antigo para fora e quatro sumiam calados, depois a coluna guarda três na tela e diz «+4» na fila |
| `T9-nome-cidade-antes-depois.png` | 820 x 768 | o painel da cidade com o nome de 68 letras: antes o nome cortava sem dica, depois o corte continua e a dica do ponteiro devolve a frase inteira |
| `T9-fim-antes-depois.png` | 820 x 1128 | o motivo do fim de 1.079 letras: antes corria 171 px para fora do cartão de 520 x 340, depois para em sete linhas dentro dele |
| `T10-atalhos-antes-depois.png` | 1020 x 1904 | o cartão do F1 em quatro faixas: os 25 atalhos de antes e os de agora, iguais ao pixel, e o estado de 36 linhas com o campo de busca e o contador «36 de 36», depois filtrado por «tec» com «1 de 36» |

As duplas dos avisos e do texto e as quatro faixas dos atalhos são as únicas que não têm partida
atrás: é a HUD sozinha sobre o fundo do tema, porque o que elas comparam é a coluna do canto
superior direito, os cartões e o cartão do F1, e não o mapa.

A fatia 6, a divisão do `hud.gd` em cinco arquivos, não tem imagem nesta pasta: é um corte de
arquivo sem mudança visível. A prova dela são 22 retratos do jogo antes e depois, iguais byte a
byte, com a tabela de sha256 no §16 do doc 96.

