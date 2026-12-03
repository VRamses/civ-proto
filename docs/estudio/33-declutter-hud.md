# 33 - Declutter do HUD e a fonte única de tokens

Aberto em 03/12/2026, na fase 18, para a frente `interface`. O autor pediu duas coisas numa
mensagem: passar o pente fino na interface inteira com a disciplina de declutter e trocar as
constantes soltas do HUD por uma fonte única de tokens, com a arquitetura do Radix Themes.

Dono: `interface`. Arquivos desta frente: `scripts/hud.gd`, `scripts/ui/tokens.gd` (novo),
`tools/teste_acessibilidade.gd` e este documento. O lead integra, commita e faz o push.

## O que foi olhado

Onze telas, todas as que o jogador vê hoje:

| Tela | Como foi capturada | Arquivo |
|---|---|---|
| Jogo no turno 1 | `build\capturar.ps1` sem flag | `build\depois-hud.png` |
| Jogo com painel da cidade aberto | `--cidade` | `build\depois-cidade.png` |
| Tela de tecnologia | `--tecnologia` | `build\depois-tecnologia.png` |
| Tela de diplomacia | `--diplomacia` | `build\depois-diplomacia.png` |
| Menu (F10) | `--menu` | `build\depois-menu.png` |
| Partida nova (T17) | `--partida-nova` | `build\depois-partida-nova.png` |
| Fim de partida | `--fim` | `build\depois-fim.png` |
| Aviso repetido, HUD de HEAD contra o de agora | `--script res://build/avisos_antes_depois.gd` | `build\avisos-antes-recorte.png`, `build\avisos-depois-recorte.png` |

As capturas de antes desta rodada estão em `build\antes-*.png`. `build\` é ignorado pelo git:
as imagens não entram no commit, e quem quiser reconferir roda `build\capturar.ps1 -Prefixo
depois` e o script dos avisos de novo.

O contador automático da skill de declutter foi rodado e **não serve para este projeto**: as
heurísticas dele miram web (CSS, TSX, classes utilitárias, `!important`, camadas de `div`), e o
HUD é GDScript com `Control` posicionado a mão. Deu perto de zero sinal, sem nada acionável. As
medidas foram feitas à mão, com três instrumentos:

1. **Contagem de literal no arquivo.** `Color(` aparecia 45 vezes em `scripts/hud.gd` e agora
   aparece 3; `_rotulo("texto", 12, ...)` com tamanho literal aparecia 69 vezes e agora aparece
   63; leitura de token `T.*` era 0 e é 106.
2. **Largura de texto medida na fonte do tema.** `label.get_theme_font("font")` mais
   `get_string_size()` com o tamanho real do rótulo, para saber se o texto cabe no espaço que a
   tela reserva. Foi assim que a sobreposição da barra do topo foi provada e remedida.
3. **As provas que já existem.** 503 provas de cena em `scripts\main.gd` e 265 provas na suíte de
   acessibilidade. Elas são o contrato geométrico do HUD: cada mudança de posição foi conferida
   contra elas, e nenhuma precisou de número novo (ver a seção de números).

## O que estava errado, por impacto

### IMPEDE (o jogador não consegue usar ou ler)

**1. A barra do topo se sobrepunha quando o ouro ficava negativo.** Cada recurso nascia em x
fixo (`20`, `150`, `320`, `500`, `670` em `scripts\hud.gd` na versão de HEAD). O texto do ouro
não é fixo: quando a manutenção passa do rendimento o cartão escreve
`Ouro  26   (manutenção 4, sobra -3)`, que mede 254 px em fonte 15. Começando em x=150, ele
terminava em x=404, em cima do `Ciência 3/turno` que nascia em x=320. Os dois textos ficavam
ilegíveis no momento em que o número mais importa, que é quando o ouro está no vermelho.

Correção: a barra passou a distribuir os rótulos em fluxo. Cada um mede a própria largura e o
próximo começa `T.ESPACO_5` (24 px) depois, em `_reflow_da_barra()` (`scripts/hud.gd:404`) com
`_largura_do_texto()` (`scripts/hud.gd:425`). A dica de teclas passou a ter coluna mínima
própria, `DICA_X := 780.0` (`scripts/hud.gd:61`), e a largura dela é o que sobra até o resumo do
rival, não mais um 520 fixo.

**2. Cabeçalho de era da tela de tecnologia em 11 px.** A suíte de acessibilidade tem piso de 12
px (`TEXTO_MINIMO`) e não pegava este caso: a varredura de tamanho pula rótulo com texto vazio, e
o cabeçalho `ANTIGA 0 de 6` nasce vazio e só recebe o texto quando a tela abre. Eram os únicos 11
px do jogo, justo no rótulo que ordena a tela inteira em colunas: quem joga em 1080p não lê.
Agora lê `T.TEXTO_LEGENDA` (12) com altura 18.

**3. A cortina das telas de tecnologia e diplomacia deixava o HUD aparecer.** Eram alfa 0.78 e
0.82 sobre um fundo de alfa 0.94: os cartões do canto e a barra do topo continuavam legíveis
atrás do modal, competindo com a tela que o jogador tinha acabado de abrir. As três telas
(fim, tecnologia, diplomacia) passaram a usar `T.CORTINA_DA_TELA` (0.92), que ainda deixa o mapa
aparecer como contexto, mas apaga o texto. O menu continua com cortina opaca,
`T.CORTINA_DO_MENU` (1.0), que é o que a prova de cena exige.

### CONFUDE (o jogador lê a coisa errada ou não sabe o que fazer)

**1. Parede de 15 atalhos em duas linhas de 12 px.** A dica da barra listava
`Direito move · B funda · C abre a cidade · I casa · N turno · P para a rota · T pesquisa` e mais
oito na segunda linha. Três delas (`B`, `C`, `N`) já estão escritas no botão que as usa
(`Fundar cidade  B`, `Fechar  Esc  C`, `Próximo turno  N`), então na barra elas eram ruído puro.
A dica ficou com 12 itens, duas linhas medidas em 372 px e 412 px, em `TEXTO_LEGENDA` e na cor
`FRACO`, que é a mais apagada que ainda passa em contraste: o atalho é a última coisa que o
jogador precisa ler, não a primeira.

**2. Os nós da tecnologia eram todos iguais.** Disponível, em pesquisa, concluída, bloqueada e
fora do alcance tinham o mesmo fundo e a mesma borda. O jogador só descobria o que dava para
clicar lendo o texto pequeno no meio do nó. Agora cada estado tem forma própria em
`_estilo_do_no()` (`scripts/hud.gd:3240`): disponível e em pesquisa com fundo `CARTAO_ALTO` e
borda âmbar de 2 px, concluída com borda verde de 1 px, bloqueada e fora do alcance sem fundo e
com um fio embaixo, que é o que separa uma linha da lista da seguinte. Ponteiro em cima clareia
o fundo, e o foco do teclado desenha borda de 2 px na cor do texto.

**3. Aviso repetido empilhava quatro cartões iguais.** Achado do autor, na captura dele: quatro
cartões seguidos com `Movimento recusado: unidade sem movimentos`, um embaixo do outro, comendo
quase um terço da altura da tela. Apertar B quatro vezes sem casa livre produzia exatamente isso,
e a pilha ainda tem teto de quatro cartões, então o quarto aviso diferente expulsava o que o
jogador ainda não tinha lido. Agora o mesmo texto no topo da pilha não cria cartão novo: ele
reescreve o cartão que já está lá com a contagem (`Movimento recusado: unidade sem movimentos
(4x)`) e continua no topo, como o aviso mais recente. Aviso de outro assunto no meio encerra a
série e o mesmo texto depois dele volta a ser cartão novo, com contagem própria, porque aí o
jogador já leu outra coisa.

Medido nas duas capturas: 4 cartões de 36 px mais 3 separações de 6 px dão 162 px de altura,
contra 36 px de um cartão só com a contagem, ou seja 126 px de tela devolvidos na situação em que
o jogador mais está tentando clicar em outra coisa. A prova `aviso repetido nao empilha dois
cartoes iguais` está na suíte de acessibilidade.

### ACABAMENTO (a lista que fica)

Estes não foram aplicados, cada um com o motivo na seção de tarefas.

- Todo rótulo que ainda escolhe tamanho por conta própria, 63 chamadas de `_rotulo` com número
  literal em vez de passo da escala.
- O menu não tem cortina: o mapa fica no brilho cheio atrás do cartão.
- Os cartões de aviso não compartilham largura, a borda direita treme de um para o outro.
- O cartão da unidade repete `Botão direito move`, que a barra do topo já diz.
- O cartão da pesquisa diz `Aperte T para escolher` e o botão diz `Escolher pesquisa  T`, e a
  barra diz `T pesquisa`: três vezes a mesma tecla.
- A tela de tecnologia repete `Fora do alcance desta era` em 24 dos 30 nós no começo da partida.

## Tokens: uma fonte só

`scripts/ui/tokens.gd`, 119 linhas, `RefCounted` sem `class_name`, lido com
`const T := preload("res://scripts/ui/tokens.gd")` (`scripts/hud.gd:40`). Constante de `preload`
resolve em tempo de compilação, então o HUD não ganha nenhuma indireção em tempo de execução:
`const TEXTO := T.TEXTO` continua sendo uma cor literal depois de compilada.

A arquitetura é a do Radix Themes (MIT, https://www.radix-ui.com/themes/docs/theme/color):
escala de cinza de 12 passos com papel fixo por passo, mais escalas separadas de espaço, tipo e
raio, e apelidos semânticos por cima. **Os valores são os da paleta escura deste jogo, não os do
Radix**: o que veio de lá é a organização, não a cor. Os componentes web do devlibs não rodam
dentro do Godot, então nada de componente foi copiado, só a arquitetura de token.

O que existe hoje no arquivo:

| Grupo | Tokens |
|---|---|
| Espaços | `ESPACO_1` 4, `ESPACO_2` 8, `ESPACO_3` 12, `ESPACO_4` 16, `ESPACO_5` 24, `ESPACO_6` 32, `MARGEM_CARTAO`, `MARGEM_TELA` |
| Tipografia | `TEXTO_1` 12, `TEXTO_2` 13, `TEXTO_3` 16, `TEXTO_4` 18, `TEXTO_5` 22, `TEXTO_6` 26, com papéis `TEXTO_LEGENDA`, `TEXTO_NOTA`, `TEXTO_CORPO`, `TEXTO_DESTAQUE`, `TEXTO_TITULO`, `TEXTO_MARCA` |
| Raios | `RAIO_BARRA` 2, `RAIO_CONTROLE` 6, `RAIO_CARTAO` 10, `RAIO_TELA` 12 |
| Cores | `CINZA_1` a `CINZA_12`, mais `AMBAR`, `VERDE`, `VERMELHO`, `AZUL`, `ROXO` |
| Elevação | `ELEVACAO_MAPA` 0, `ELEVACAO_CARTAO` 1, `ELEVACAO_TELA` 2, `CORTINA_DA_TELA` 0.92, `CORTINA_DO_MENU` 1.0, `SOMBRA_DA_TELA` 18 |
| Interação | `APAGADO` 0.45, `RECUADO` 0.55, `TINTA_SOBRE_COR` |
| Apelidos | `FUNDO`, `CARTAO`, `CARTAO_ALTO`, `CONTROLE`, `CONTROLE_ALTO`, `BORDA`, `BORDA_FORTE`, `BORDA_DE_FOCO`, `FRACO`, `TEXTO_SECUNDARIO`, `TEXTO`, `SEM_BORDA`, `SEM_FUNDO` |

O papel de cada passo da escala de cinza, que é o que o Radix documenta e o que faz a escala
servir para alguma coisa (1 é o fundo, 2 e 3 são superfícies, 6 a 8 são bordas, 9 a 12 são
texto):

| Passo | Papel | Valor |
|---|---|---|
| 1 | Fundo da tela e da barra do topo | 0.106, 0.122, 0.141, alfa 0.94 |
| 2 | Superfície de cartão | 0.141, 0.165, 0.192, alfa 0.96 |
| 3 | Superfície de cartão sobreposto | 0.161, 0.188, 0.220, alfa 0.97 |
| 4 | Fundo de controle (botão neutro, trilho de barra) | 0.180, 0.212, 0.251 |
| 5 | Controle em repouso mais claro | 0.208, 0.243, 0.286 |
| 6 | Borda de cartão | branco, alfa 0.09 |
| 7 | Borda de controle | branco, alfa 0.14 |
| 8 | Borda de foco e de destaque | branco, alfa 0.24 |
| 9 | Texto terciário, o mais apagado que passa em contraste | 0.585, 0.617, 0.657 |
| 10 | Realce de superfície sob o ponteiro | 0.660, 0.694, 0.737 |
| 11 | Texto secundário | 0.725, 0.755, 0.795 |
| 12 | Texto primário | 0.910, 0.902, 0.882 |

O `hud.gd` mantém os apelidos `FUNDO`, `CARTAO`, `CONTROLE`, `BORDA`, `TEXTO`, `SECUNDARIO`,
`FRACO`, `AMBAR`, `VERDE` e `VERMELHO` como `const X := T.X`, porque a suíte de acessibilidade lê
`hud.TEXTO` e companhia para calcular contraste. O valor agora existe num lugar só.

## O que mudou, arquivo e linha

| Arquivo | Linha | O que mudou |
|---|---|---|
| `scripts/ui/tokens.gd` | 1 a 119 | Arquivo novo: as cinco escalas e os apelidos |
| `scripts/hud.gd` | 40 a 51 | `preload` dos tokens e os dez apelidos |
| `scripts/hud.gd` | 61 | `DICA_X`, a coluna mínima da dica |
| `scripts/hud.gd` | 163 | `_recursos`, a lista que a barra mede para distribuir |
| `scripts/hud.gd` | 351 a 425 | Barra do topo em fluxo, `_reflow_da_barra` e `_largura_do_texto` |
| `scripts/hud.gd` | 602 | Cortina do fim de partida no token |
| `scripts/hud.gd` | 1084 a 1130 | `avisar()` com contagem de aviso repetido |
| `scripts/hud.gd` | 1488 | Cortina da tecnologia no token |
| `scripts/hud.gd` | 1649 e 1750 a 1775 | Cabeçalho de era e rótulos dos nós na escala de tipo |
| `scripts/hud.gd` | 1818 | Cortina da diplomacia no token |
| `scripts/hud.gd` | 2185 | `repeticoes_do_ultimo_aviso()`, lido pela prova |
| `scripts/hud.gd` | 2334 | Cortina do menu no token |
| `scripts/hud.gd` | 3170 a 3307 | `_painel`, `_botao`, `_estilo_do_no` e `_botao_linha` com raio, borda e margem de token |
| `tools/teste_acessibilidade.gd` | 337 a 450 | Tabela de teclas separada em "anunciada na barra" e "escrita no controle" |
| `tools/teste_acessibilidade.gd` | 488 a 540 | Prova nova dos avisos repetidos |

Contagem final: `scripts/hud.gd` 3307 linhas (249 acrescentadas, 130 removidas contra HEAD),
`scripts/ui/tokens.gd` 119 linhas novas, `tools/teste_acessibilidade.gd` 540 linhas
(79 acrescentadas, 4 removidas).

## Números para as provas de `scripts/main.gd`

**Nenhuma prova de cena precisa de número novo.** O diff foi rodado contra as 503 provas com
`--autotest` e todas as provas de HUD passaram com os mesmos números de antes. O que mudou de
geometria é o retângulo da dica, e as provas dele medem em tempo de execução, não por literal:
`_autotest_dica_da_barra` lê `retangulo_da_dica()`, `linhas_da_dica()`, `altura_minima_da_dica()`
e `largura_das_linhas_da_dica()`, e compara com a posição do resumo do rival. Os valores de hoje,
impressos pela própria prova:

- fundo da barra termina em y=56 e a base da dica fica em y=47;
- a dica começa em x=780, mede 502 px de largura e termina em x=1282, antes do resumo do rival
  em x=1290;
- são 2 linhas, cada uma cabe nos 502 px com folga (372 px e 412 px medidos na fonte do tema).

O que o lead precisa saber, e só ele pode decidir mexer:

1. `scripts/main.gd:1521` escreve o detalhe `Fora do alcance desta era` em 24 dos 30 nós quando
   a partida começa. Encurtar para `Outra era` é uma linha, mas o texto nasce no arquivo do lead.
2. `scripts/main.gd:3342` comenta que fim, tecnologia e diplomacia usam "a mesma receita com
   alfa menor" que o menu. Continua verdade: 0.92 contra 1.0, agora um token só.
3. A prova `_autotest_avisos` (`scripts/main.gd:2975`) mede a pilha por posição e largura, e lê o
   texto do último cartão. Ela não conta cartões, então a contagem entre parênteses passa por
   ela sem mudar nada. As três provas que comparam o texto do último aviso por igualdade
   (`scripts/main.gd:3864`, `4539`, `4645`) também passam, porque nos três casos a ação provada
   não gera aviso nenhum.

## Provas rodadas

| Bateria | Resultado |
|---|---|
| Suíte de acessibilidade | `provas: 265`, `falhas: 0`, `ACESSIBILIDADE OK` (eram 255 provas) |
| Suítes headless, `rodar_testes.cmd` | `suites com falha: 1` de 19, 3.551 provas no total, 3.484 delas sem falha |
| Provas de cena, `--autotest` | `provas_ok=502 falhas=1`, sobra a prova de textura, que não é desta frente |

A única falha da árvore inteira neste momento é
`toda cor de vértice sai da cor do bioma, a textura só multiplica por cima`
(`tools/teste_textura.gd`, suíte `textura`), mais a prova de cena
`o terreno com textura tem mais variação fina que o mesmo terreno chapado`
(`scripts/main.gd:6149`, mediu `variacao fina=1.192` contra o limite de 1.3). As duas são da
frente de terreno (`scripts/hex_grid.gd`, `shaders/terreno.gdshader`, `tools/teste_textura.gd`),
que está em edição agora. Nenhuma toca em `scripts/hud.gd`.

Numa rodada anterior, com dois Godot rodando ao mesmo tempo, a prova
`comecar o arrasto apaga a linha da rota` também falhou; ela passou sozinha nas rodadas seguintes,
então era disputa de CPU, não regressão. Fica registrado porque a árvore é compartilhada e
qualquer número medido com outro agente rodando teste ao mesmo tempo vale menos.

## Tarefas que ficam

- [ ] `scripts/hud.gd:545` e as outras 62 chamadas de `_rotulo` com tamanho literal  Regra:
  trocar por `T.TEXTO_*` só depois de remedir, porque 15 vira 16 muda a largura de todo rótulo e
  cada prova geométrica de `scripts/main.gd` precisa de número novo na mesma rodada.
- [ ] `scripts/hud.gd:2333`  Regra: o menu não tem cortina e o mapa fica no brilho cheio atrás
  do cartão; usar `T.CORTINA_DA_TELA` com alfa 0.55 e conferir a prova de foco do menu.
- [ ] `scripts/hud.gd:486`  Regra: os cartões de aviso não têm largura comum, a borda direita
  treme; fixar a largura da pilha nos 544 px que ela já ocupa.
- [ ] `scripts/hud.gd:982`  Regra: `Botão direito move` no cartão da unidade repete `Direito
  move` da barra; fica um dos dois.
- [ ] `scripts/hud.gd:1004`  Regra: a tecla T aparece três vezes na mesma tela (barra, cartão da
  pesquisa e botão); o cartão pode dizer só o que falta, sem a tecla.
- [ ] `scripts/main.gd:1521`  Regra: `Fora do alcance desta era` em 24 dos 30 nós vira `Outra era`.
  Arquivo do lead.
- [ ] `scripts/hud.gd:1698`  Regra: o nó concluído ainda não diz em que era a tecnologia foi
  concluída, e a coluna já diz; quando a legenda de era virar cabeçalho fixo, o detalhe do nó
  pode sair.

## Olhos novos

Releitura das capturas depois das mudanças, procurando o que a pressa de implementar escondeu:

- A dica da barra ficou legível, mas ainda é a primeira coisa que o olho encontra na barra
  porque está centralizada. Em uma próxima rodada ela pode encostar à direita, junto do resumo do
  rival, e liberar o centro para o que muda a cada turno.
- A tela de tecnologia com os três nós âmbar funciona, mas os três ficam na mesma coluna (a era
  atual), então a leitura é uma coluna acesa contra quatro apagadas. É o desenho certo para uma
  árvore em eras, e não vale inventar categoria horizontal agora.
- A cortina de 0.92 fecha a tela sem esconder o mapa, mas o texto da barra do topo ainda aparece
  um tom acima do fundo. Se incomodar em jogo, o caminho é 0.96, um número no token, sem tocar
  em nenhuma prova.
- O aviso com contagem resolve o empilhamento, mas o cartão não tem como decair sozinho: ele fica
  até outro aviso chegar. Um tempo de vida de 6 segundos com o texto esmaecendo no fim é o passo
  seguinte, e precisa de prova nova porque envolve relógio.
