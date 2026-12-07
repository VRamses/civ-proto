# A árvore de pesquisa desenhada como o Civ V desenha

> **Pesquisa e proposta feitas em 07/12/2026.** Repositório `VRamses/civ-proto`, branch
> `main`, no commit `a001680`. Não houve mudança de código nesta rodada: o pedido foi
> entender por que a tela de pesquisa confunde e como o Civilization V resolve o mesmo
> problema.
>
> **Rodada 49:** o dono apontou que a forma atual está confusa e pediu a pesquisa no Civ V.
> A pesquisa foi feita nos arquivos do próprio jogo instalado nesta máquina (Steam, app
> 8930), não em blog nem em vídeo. Este documento mostra o que o Civ V faz e por que
> funciona (seção 1), o que está confuso na nossa tela, medido (seção 2), a proposta em
> números, com maquete (seção 3), o custo de implementação (seção 4) e o que depende de
> decisão do dono (seção 5).

Arquivos do Civ V lidos, todos em
`C:\Program Files (x86)\Steam\steamapps\common\Sid Meier's Civilization V\Assets`:

- `UI\InGame\TechTree\TechTree.lua` (831 linhas);
- `DLC\Expansion2\UI\InGame\TechTree\TechTree.xml` (279 linhas, que é a tela que roda: o
  Brave New World não traz `.lua` próprio, então o Lua da base é o que executa);
- `DLC\Expansion2\UI\InGame\TechTree\TechHelpInclude.lua` (71 linhas);
- `Gameplay\XML\Technologies\CIV5Technologies.xml` e a cópia de `DLC\Expansion2`, que
  sobrepõe a base por `Type`.

## 1. O que o Civ V faz

### 1.1 A grade e a era

O mapa de tecnologias do Civ V não é um grafo desenhado: é uma **grade fixa** declarada nos
dados. Cada tecnologia tem `GridX` e `GridY` no XML, e `TechTree.lua` só posiciona o botão em
`GridX * blockSpacingX + 64` por `(GridY - 5) * blockSpacingY + extraYOffset` (linhas 455 a
460). Somando as duas cópias do XML, o jogo tem 83 tecnologias em 18 colunas (X de 0 a 17) e
10 linhas (Y de 0 a 9).

As eras são **faixas horizontais**, mas o jogo não usa um X fixo por era: cada bloco de era
calcula o próprio intervalo a partir do `GridX` das suas tecnologias (`minGridX` e `maxGridX`,
`TechTree.lua:351-431`) e estica a largura do bloco para
`(maxGridX - minGridX + 1) * blockSpacingX`. Na prática: antiga ocupa 3 colunas (X 0 a 2, 12
tecnologias), clássica 2, medieval 2, renascentista 2, industrial 3, moderna 2, pós-moderna 2
e futuro 3 (X 15 a 17, 13 tecnologias). A grade inteira dá 6492 px de largura por 612 de
altura.

Duas consequências interessam para nós:

- **A era é uma faixa de fundo com nome, não uma coluna anônima.** O bloco de era é um `Box`
  de 1650x740 com um divisor de 4 px na direita, e o cabeçalho do bloco muda conforme a era
  esteja no passado, no presente ou no futuro: `OldBar` (era já pesquisada, barra dourada com
  o nome da era em serifa), `CurrentBlock` mais `CurrentTop` (era da pesquisa atual, fundo
  pulsando entre 0,25 e 0,75 de alfa e cabeçalho entre 0,25 e 0,99) e `FutureBlock` (só o
  cabeçalho escuro, sem fundo). É a informação de "você está aqui" que a nossa tela não dá.
- **O vão entre eras é largo de propósito: 96 px** (`blockSpacingX = 270 + 96`). A ligação de
  pré-requisito passa por esse vão, nunca por cima de um nó.

### 1.2 O nó

O botão de tecnologia mede **270 por 60** e tem **seis desenhos de fundo**, um por estado, no
XML (`TechTree.xml:101-240`):

| estado | fundo | como o jogador lê |
|---|---|---|
| já pesquisada | `Grid9Gold8`, nome com gradiente dourado | moldura dourada |
| em pesquisa | `Grid9DarkBlue8Button` mais animação `Bubbles` pulsando | azul com bolhas |
| disponível | `Grid9Green8` | verde |
| bloqueada | `Grid9Red8` | vermelho |
| tecnologia grátis | `Grid9Production8` | laranja |
| na fila | selo `GridBlack8` de 42x30 com "LOCKED" | selo |

O Lua não pinta nada: `RefreshDisplayOfSpecificTech` (linhas 564 a 620) mostra **exatamente
um** desses seis e esconde os outros cinco. A cor nunca é calculada em tempo de desenho; ela é
um recurso trocado.

Dentro do nó cabem quatro coisas, e só quatro:

1. o **ícone** da tecnologia, 64 px à esquerda (o botão de 270 já reserva esse canto);
2. o **nome**, truncado por `Locale.TruncateString` no limite de 22 caracteres menos o tamanho
   da palavra "turnos" no idioma (`maxTechNameLength`, linha 59), porque a linha do nome
   divide espaço com a contagem de turnos;
3. os **turnos restantes**, alinhados à direita;
4. até **cinco íconezinhos** do que a tecnologia libera (`AddSmallButtonsToTechButton`, com
   `maxSmallButtons = 5` e passo de 45 px).

Custo em ciência, requisitos e texto de sabor **não ficam no nó**: vão no tooltip, montado por
`GetHelpTextForTech` em `TechHelpInclude.lua` (nome em maiúscula, `Cost: N Science` ou
`Progress: X of N`, `Leads to: A, B` e o texto de sabor). O próprio tooltip não lista o que a
tecnologia libera: essa informação é só dos íconezinhos.

### 1.3 A ligação

As ligações são **tubos texturizados** colocados no vão de 96 px, com peças retas e cotovelos
(`hTexture`, `vTexture`, `right1Texture`, `bottomRightTexture`, com deslocamento de 72 por 72,
`TechTree.lua:153-214`). O ponto que mais importa: **não existe uma única chamada de
`SetColor` nesse arquivo**. O tubo não muda de cor conforme o estado do nó. A cor carrega só o
estado do nó; a linha carrega só a topologia. Quem quer saber "o que falta" lê a cor do nó, não
a linha.

### 1.4 A legenda, a barra e a rolagem

- **Legenda sempre visível**, no canto inferior esquerdo: uma grade de 230x200 com quatro
  amostras de 200x32 (não disponível, disponível, em pesquisa, pesquisada), cada uma com o
  texto do estado ao lado (`TechTree.xml:19-91`). Não há estado que se aprenda por hover.
- **Barra de rolagem com setas**: 900 px de comprimento ancorada em `R,B`, com botões de subir
  e descer de 100x32 e o botão de fechar ao lado (`TechTree.xml:94-97`). O jogador vê que há
  mais árvore para os lados antes de tentar rolar.
- **A tela não abre rolada.** Não há `SetScroll` nem `SetScrollValue` em nenhum lugar do
  `TechTree.lua`: a vista abre na era antiga, e o jogador anda com a barra ou com as setas.
- **Escolher é um clique só.** `TechSelected` chama `Network.SendResearch` direto (linhas 433 a
  438), sem diálogo de confirmação. O que existe é o estado "em pesquisa" desenhado no nó.

### 1.5 Por que isso funciona

Três decisões carregam a legibilidade, e nenhuma delas é decoração:

1. **Um estado, uma cor de fundo, e uma legenda que ensina a cor.** Quatro tons distintos e
   saturados sobre um fundo escuro.
2. **O nó é um cartão curto, com ícone à esquerda e um número à direita.** A varredura do olho
   acha o ícone e os turnos sem ler a frase.
3. **A linha é estrutura, não sinal.** Tinta neutra, grossura constante, rota no vão, e a era é
   uma faixa de fundo que dá profundidade ao mapa.

## 2. O que está confuso na nossa tela

Medido no código (`scripts/ui/fluxo_pesquisa.gd`, 868 linhas) e na captura
`capturas/tecnologia-oito-eras.png`, de 1600x900.

### 2.1 São cinco linhas de texto por cartão

Cada nó desenha, de cima para baixo: nome, `Custo 22 · 8 turnos`, a palavra do estado alinhada
à direita, `Outra era` (em 40 e poucos cartões bloqueados) e `Libera: ...`. São 48 cartões com
cinco linhas, o que dá 240 linhas de texto numa tela que precisa ser varrida em dois segundos.

`Outra era` é o pior deles: é jargão de implementação (o requisito está em era anterior)
escrito dentro de todo cartão bloqueado. Não muda decisão nenhuma, porque o cartão já diz
`Falta X` e já está apagado.

### 2.2 Três estados usam a mesma cor

`_cores()` devolve, para `em_pesquisa`, `confirmar` e `disponivel`, exatamente o mesmo desenho:
borda de 2 px em `T.AMBAR` sobre `T.CARTAO_ALTO`. A diferença está só na tinta do nome e do
custo. Concluída é verde, bloqueada é cinza, e **todo o resto é âmbar**. Ou seja: a informação
mais importante da tela (o que eu posso escolher agora) tem a mesma cara do que já está em
andamento.

### 2.3 Não existe legenda

A cor só tem significado se alguém contou. Hoje o jogador aprende que âmbar quer dizer três
coisas diferentes, e aprende isso errando.

### 2.4 Dezoito das 81 ligações são dentro da mesma era

Contei no catálogo: 81 ligações de pré-requisito, 18 delas entre tecnologias da mesma era
(`agricultura` para `ceramica` para `escrita`, `computacao` para `satelite` para `internet` para
`globalizacao`, `viagem_espacial` para `colonia_orbital`, e mais). Como a nossa coluna é
vertical e a ligação sai pela direita, toda ligação interna a uma era faz um cotovelo que
contorna a coluna inteira pelo canal de 12 px e volta pela esquerda, atravessando o vão e
cruzando as ligações das eras vizinhas. É o desenho de uma corrente sendo apresentado como se
fosse um grafo.

### 2.5 A linha compete com o nó

Toda ligação é âmbar: 1 px a 0,75 de alfa quando o destino está fechado, 2 px cheio quando está
aberto. Resultado: as ligações abertas (poucas) e as fechadas (muitas) formam um tecido de
traços claros em cima de um fundo claro, e as 3 eras fora da vista ficam cheias desse tecido.

### 2.6 A era é um rótulo de 13 px e nada mais

Os oito cabeçalhos de era são iguais: `T.TEXTO_LEGENDA`, cor `T.FRACO`, 13 px, no alto de cada
coluna, em cima da linha de ligação. Nada no fundo diz qual é a era atual, quais já passaram e
quais nem estão na tela. As oito colunas são caixas bege idênticas.

### 2.7 Três eras ficam fora da tela e nada avisa

O conteúdo mede 2270 px numa vista de 1440: **830 px escondidos**, que são exatamente as eras
moderna, contemporânea e futuro. O único sinal é a barra de rolagem de 10 px, creme, no rodapé.
A árvore abre na rolagem zero, sem `follow_focus`, e a primeira coisa que o jogador vê é uma
tela que parece terminar na industrial.

### 2.8 Quatorze tecnologias têm a linha `Libera` vazia

Quatorze das 48 não liberam nada (são degrau puro), e hoje o cartão delas ainda reserva a
linha. Uma linha em branco num cartão é ruído com o mesmo peso de uma linha com informação.

## 3. A proposta

A maquete (`capturas/arvore-proposta.png`, 1600x900) usa os dados reais do catálogo, a paleta
real de `scripts/ui/tokens.gd` e as mesmas medidas de coluna da tela de hoje. Ela não muda a
aritmética da tela: 8 colunas de 248, passo de 282, conteúdo de 2270, vista de 1440.

A imagem não é a tela: é um desenho de conferência, feito fora do repositório com as fontes do
sistema (Segoe UI e Georgia) porque a fonte variável do jogo abre no peso errado fora do Godot.
Os retângulos, as cores, as posições e os textos são os da proposta.

### 3.1 O cartão: 248 por 80, quatro linhas

- `nome` em 16 px, peso 600, no alto;
- `22 ciência · 8 turnos` em 12 px, cor `T.FRACO`;
- `Libera: Celeiro, Colono, Granja` em 12 px, `T.FRACO`; quando não libera nada, `Só abre
  caminho` em itálico (a linha fica, mas deixa de ser um vazio);
- só nos bloqueados, `Falta: Matemática, Metalurgia` em 12 px, `T.VERMELHO`;
- dentro da área do cartão, uma **barra de estado de 4 px na lateral esquerda**, que é a mancha
  de cor que o olho pega antes de ler qualquer palavra.

Sai o `Outra era`. Sai o `Custo` no formato antigo. Entram os turnos sempre, porque turno é a
unidade em que o jogador decide. Tudo com truncamento por reticência no limite de 218 px, que é
o que hoje falta em dois ou três cartões de nome longo.

### 3.2 Um estado, uma cor, e um preenchimento

| estado | fundo | borda | barra | nome |
|---|---|---|---|---|
| concluída | `T.CARTAO` com 10% de `T.VERDE` | 2 px `T.VERDE` | verde | `T.VERDE` |
| em pesquisa | `T.CARTAO` com 12% de `T.AZUL` | 2 px `T.AZUL` | azul | `T.AZUL` |
| disponível | `T.CARTAO_ALTO` | 2 px `T.AMBAR` | âmbar | `T.TEXTO` |
| bloqueada | `T.CARTAO` com 3% de `T.TEXTO` | 1 px `T.BORDA` | borda | 60% de `T.TEXTO` |

Azul entra porque já existe na paleta (`T.AZUL`) e porque separa "em andamento" de "pode
escolher" sem inventar cor nova. O estado em pesquisa ganha também a **barrinha de progresso**
de 4 px no pé do cartão, que hoje não existe em lugar nenhum da tela.

### 3.3 A legenda

Uma linha de legenda no rodapé, acima da dica de teclado: quatro barras de 4 por 14 com
`concluída`, `em pesquisa`, `disponível` e `bloqueada` ao lado. Sem hover, sem descobrir por
tentativa, e ela serve também para quem chega por teclado e para o leitor de tela.

### 3.4 A era vira faixa

Cada era ganha uma **faixa de altura inteira** atrás dos seus cartões, com 1 px de divisor
entre faixas, o nome da era em 12 px peso 600 e a contagem `2 de 6` alinhada à direita. A faixa
da era atual recebe 10% de `T.AMBAR` e uma regra de 2 px em âmbar no topo; as eras já
concluídas ficam com 3,5% de tinta; as futuras ficam no papel limpo. O nome da era atual sai em
`T.TEXTO`, com um marcador quadrado âmbar de 4 por 12 antes dele.

A faixa resolve de uma vez o que hoje é um rótulo de 13 px: onde eu estou, o que já passou, o
que vem depois, e qual coluna é qual.

### 3.5 A ligação volta a ser tinta neutra

- Uma grossura só: 2 px.
- Uma cor só: `T.BORDA` a 55%. Nada de âmbar, nada de alfa diferente por estado.
- Rota: sai pela direita do nó de origem, corre no **vão de 34 px entre colunas** (com
  deslocamento de 4 em 4 px para as rotas não se sobreporem num risco grosso), atravessa o vão
  entre duas linhas de cartões quando precisa pular mais de uma era, e entra pela esquerda do
  destino.
- Ligação **dentro da mesma era** deixa de contornar a coluna: vira um **trilho na margem
  esquerda** da coluna, 8 px para fora, com um toco reto para cada cartão. É o desenho de uma
  corrente, que é o que ela é, e não atravessa cartão nenhum.
- Toda ligação é desenhada antes dos cartões, então ela nunca cobre texto.

### 3.6 Onde está a vista dentro da árvore

No canto direito do cabeçalho, uma tira de oito quadradinhos numerados com `ERAS 1 A 6 DE 8`
ao lado: a era atual em âmbar cheio, as eras visíveis com 14% de âmbar, as invisíveis com 7% de
tinta. É a informação que hoje a tela esconde: existem oito eras, você está vendo seis, e falta
rolar.

A barra de rolagem ganha setas (`<` e `>`) nas pontas e passa a ter 1336 px de trilho, contra a
barra de 10 px de altura de hoje, sem seta nenhuma.

### 3.7 O que fica de fora, e por quê

**Ícone por tecnologia.** É o que mais aproxima do Civ V e é o que não dá para fazer agora: o
projeto não tem arte de tecnologia nenhuma. `scripts/ui/icones.gd` desenha sete glifos de tinta
(`moeda`, `ciencia`, `cultura`, `cidade`, `povo`, `avancar`, `aviso`) e não existe um oitavo
lugar com desenho de edifício ou de unidade. Fazer 48 ícones desenhados em código é um turno
inteiro de arte e não resolve confusão de mapa, que é o problema apontado. A proposta acima
chega à legibilidade do Civ V por fundo, faixa e legenda, sem ícone. Fica registrado como o
próximo degrau possível.

**Tooltip rica como a do Civ V.** O texto de ajuda do Civ V mora no hover e não no cartão. A
nossa tela não tem hover de cartão hoje, e a proposta mantém a informação no cartão justamente
para não depender dele.

## 4. O que precisa ser feito

Uma tela, dois arquivos de teste, uma doc e uma captura.

- `scripts/ui/fluxo_pesquisa.gd`: reescrever `_montar_no()` (cinco `Label` viram quatro mais a
  barra), `_cores()` e `_caixa()` (fundo, borda e barra por estado), `_texto_do_custo()`,
  `_marca_do_estado()` (vira a barra, com o texto do estado indo para a legenda),
  `_ligar_arestas()` e `_rota()` (tinta única, trilho para a mesma era, deslocamento no vão),
  `_draw()` (faixas e legenda antes das ligações), e acrescentar `_faixas_das_eras()` e
  `_legenda()`. São umas 400 das 868 linhas.
- `tools/teste_pesquisa.gd`: das 121 provas, as que contam filhos por nó, as que leem a palavra
  do estado no cartão e as que medem a caixa do nó passam a ler a barra e a legenda. A prova da
  janela de oito eras continua valendo e ganha a tira de eras.
- `tools/teste_acessibilidade.gd`: o nó continua sendo um `Button` focável, então o alvo mínimo
  de 32 px e o anel de foco ficam; a legenda entra na conta de rótulos.
- `docs/estudio/15-painel-tecnologia.md`: a descrição do cartão muda.
- `capturas/tecnologia-oito-eras.png`: recapturar depois.

Custo: um turno de implementação mais a bateria completa (13 minutos) e a medição de contraste
que a suíte já faz.

## 5. O que depende de decisão do dono

1. **Implementar esta proposta agora?** Ela mexe em 400 linhas de uma tela que já tem 121
   provas e troca a linguagem visual dela: depois disso a tela de pesquisa não se parece mais
   com as outras telas de lista do jogo. A alternativa é fazer só a parte de cor mais legenda
   mais faixa, sem mexer no cartão.
2. **Aceitar o azul para "em pesquisa"?** Hoje a tela não usa azul em cartão nenhum, e o token
   `T.AZUL` já existe e já é usado no gráfico do HUD (`scripts/hud.gd:2692`). A alternativa é
   manter âmbar para "em pesquisa" e deixar só "disponível" em âmbar claro, mas aí a cor deixa
   de ser o sinal principal.
3. **Ícone de tecnologia: vale o turno de arte?** Se valer, a tela chega no desenho do Civ V em
   dois turnos em vez de um.
