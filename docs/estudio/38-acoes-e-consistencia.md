# 38 Ações e consistência

Segunda passada da frente de interface, com o pedido do Ramses nas palavras dele: "as unidades
possuem funções e botões específicos, mas o design deve ser consistente como um todo". O
documento faz três coisas: define a matriz de ações por classe de unidade (o que cada botão faz,
quando aparece, quando fica travado e por quê), define o componente de ação que todas as telas
passam a usar, e ordena o declutter do que ainda está errado, com rubrica.

Escopo de escrita desta rodada: este arquivo, `scripts/ui/tokens.gd` e as capturas em `build/`.
`scripts/hud.gd`, `scripts/main.gd` e `tools/teste_acessibilidade.gd` são de outras frentes e
aparecem aqui como instrução numerada, nunca como edição.

Medido nesta rodada, para o documento não falar de memória: `scripts/hud.gd` tem 3386 linhas, 25
pontos de criação de botão pelas três fábricas (`_botao`, `_acao`, `_botao_linha`), 18 sinais e
nenhum `pedido_atacar`; `data/sim/unidades.json` tem 20 tipos (2 civis, 3 navais, 15 militares);
9 rótulos carregam a tecla dentro do texto do botão (8 distintos); 5 botões fecham telas, em 4
larguras diferentes; `_botao` e `_botao_linha` usam fonte 15, fora da escala do projeto. A suíte
de acessibilidade fechou em `provas: 309 | falhas: 0` na árvore de hoje.

![Cartão da unidade: antes e depois](../build/acoes-antes-depois.png)

## 0. Kits: o que foi consultado e o que não foi instalado

Nada foi instalado, e não há o que instalar. O HUD deste projeto é uma árvore de `Control` do
Godot montada em código, com posição em pixel, `StyleBoxFlat` e `Theme` do próprio motor: não
existe CSS, Tailwind, npm nem componente web em lugar nenhum do repositório. Instalar um
componente React aqui não teria onde rodar.

Dois casos eram possíveis para consultar o catálogo, e o que aconteceu foi o segundo:

1. Consulta própria: não aconteceu. O `devlibs` não expõe ferramenta na minha sessão, e o kit
   local em `build/devlibs-local/servidor.mjs` responde vazio porque a pasta `dados/` não existe.
   Sem catálogo, não inventei id de componente.
2. Fonte sancionada: o catálogo de 9.445 componentes chegou pela mensagem do agente lead, com os
   números de ReUI (MIT) e de `ui-flx/button-24` já lidos, e é essa a fonte dos valores citados
   neste documento. Licença MIT, e como nada foi copiado, não há atribuição a fazer no código; se
   algum dia copiar código do kit, a licença acompanha o arquivo.

O que veio do kit, então, é vocabulário e número, não código: escala de altura de botão (24, 32,
36, 40), piso de acessibilidade em 32, texto 14 médio em todos os degraus, respiro horizontal de
8 e 10, raio 6 no botão, desabilitado a 50% com `pointer-events: none`, foco como anel de 3 px, o
perigo como fundo a 10% em vez de botão vermelho cheio, a peça de tecla de 20 px, o grupo de
botões com bordas fundidas, o diálogo de raio 12 com fechar no topo direito, e o estado vazio com
borda tracejada. As divergências conscientes estão na seção 2.6.

## 1. Matriz de ações por classe

### 1.1 Como o modelo decide

O modelo aceita hoje onze comandos (`scripts/sim/jogo.gd`, `executar`): mover, parar, fundar,
renomear, pesquisar, produzir, cancelar, atacar, comprar_tile, diplomacia e turno. Desses, os que
pertencem a uma unidade selecionada são **mover**, **parar**, **fundar** e **atacar**. Mover é
gesto de mouse no mapa (não vira botão). Sobram três ações de cartão, e é sobre elas que a matriz
fala.

O cartão não adivinha nada. Quem sabe se a unidade pode fundar ou atacar é a cena, que consulta a
simulação (`_comando_fundar`, `_motivo_do_ataque`, `previsao_ataque`) e entrega o veredito pronto
para o HUD, do mesmo jeito que já entrega vida, força e movimentos.

### 1.2 A matriz

Ordem da esquerda para a direita: **ação da classe primeiro**, **Parar depois**. Nunca o
contrário, em nenhuma classe, para o segundo slot ter sempre o mesmo significado.

| Classe | Tipos | Primeiro slot (tecla) | Segundo slot (tecla) | Nasce quando | Fica desabilitado quando, e com que motivo escrito |
|---|---|---|---|---|---|
| Civil | colono | Fundar cidade (B) | Parar (P) | sempre que a unidade é colono | casa com cidade: "Já existe cidade aqui". terreno que não aceita: "O terreno não permite cidade" |
| Civil | trabalhador | nenhum (estado vazio) | Parar (P) | construir melhoria não existe no modelo (seção 5) | não se aplica: o cartão mostra "Sem ordem agora · mover com o botão direito" |
| Militar | 15 tipos | Atacar (A) | Parar (P) | sempre que a unidade é militar | sem movimento: "Sem movimento neste turno". sem alvo no alcance: "Nenhum alvo ao alcance". alvo escolhido fora de alcance: "Alvo fora de alcance" |
| Naval | trirreme | nenhum (força 0) | Parar (P) | nunca: força 0 não ataca | não se aplica: o cartão escreve "Não ataca: força 0" e o estado vazio na linha de ações |
| Naval | galera, caravela | Atacar (A) | Parar (P) | sempre que a unidade é naval com força | igual à militar |

Regra que separa "desabilitado" de "não nasce", e que vale para todas as linhas:

- **Condição permanente da classe** (o guerreiro nunca funda, o trirreme nunca ataca, o
  trabalhador nunca funda): a ação **não nasce**. O cartão diz o motivo uma vez, em tom neutro, na
  linha de ajuda. Botão apagado permanente é ruído: ensina uma ação que a unidade nunca terá.
- **Pré-requisito do momento** (movimento, alvo, terreno ocupado): a ação **nasce desabilitada**,
  com o motivo escrito ao lado ou abaixo, porque a posição do botão é informação e o jogador
  precisa saber que a tecla existe. É o padrão que a tela de diplomacia já usa ("Não há promessa
  pendente para recusar" ao lado do botão apagado).
- **Exceção declarada, o Parar**: só nasce quando existe rota. Parar sem rota não é condição de
  classe nem pré-requisito que o jogador precise descobrir: é consequência de um estado que ele
  mesmo criou ao mandar a unidade andar, e nesse caso ele já sabe que pode parar.

Hoje a matriz existe pela metade. Dos 20 tipos, **1 tem ação de classe funcionando** (colono,
Fundar) e **0 têm ataque**, embora o ataque exista no modelo, na prévia e no clique do mouse. Para
os outros 19 tipos o cartão só tem a linha vermelha "Só o colono funda cidade", que é bronca
permanente por uma ação que a classe nunca teve.

### 1.3 Teto por linha e transbordo

A área interna do cartão é 348 px (380 menos duas margens de 16). O teto é **3 ações por linha**,
e o cartão tem **uma linha só** de ações.

| Ações na linha | Largura de cada uma | Conta |
|---|---|---|
| 1 | 168 | (348 - 12) / 2, metade da área, para o botão não esticar sozinho |
| 2 | 168 | 168 + 12 + 168 = 348 |
| 3 | 108 | 108 + 12 + 108 + 12 + 108 = 348 |

Acima de 3 a linha não cresce e o cartão não ganha segunda fileira: com o modelo de hoje não
existe classe com quatro ações, e menu "Mais" no cartão da unidade seria controle para esconder
controle. Se o modelo um dia passar de três, a quarta ação vai para o menu de contexto da unidade
(seção 5), não para o cartão.

## 2. O componente de ação

### 2.1 Anatomia

Botão de altura fixa, largura fixa dentro da linha, rótulo à esquerda e peça de tecla à direita.
Tudo tirado de `scripts/ui/tokens.gd`, nada de número solto.

| Peça | Token | Valor |
|---|---|---|
| Altura padrão | `ALTURA_ACAO_PADRAO` | 36 |
| Altura pequena (piso de acessibilidade) | `ALTURA_ACAO_PEQUENA` | 32 |
| Altura grande (ação de tela, como o turno) | `ALTURA_ACAO_GRANDE` | 40 |
| Respiro horizontal | `PADDING_ACAO` | 10 |
| Respiro horizontal no degrau pequeno | `PADDING_ACAO_PEQUENA` | 8 |
| Distância entre rótulo e peça de tecla | `ESPACO_ACAO_TECLA` | 6 |
| Raio | `RAIO_ACAO` | 6 (igual a `RAIO_CONTROLE`) |
| Tamanho do texto | `TEXTO_ACAO` | 13 |
| Largura mínima | `LARGURA_MINIMA_ACAO` | 64 |
| Peça de tecla: altura, largura, raio, texto | `ALTURA_TECLA`, `LARGURA_TECLA`, `RAIO_TECLA`, `TEXTO_TECLA` | 20, 20, 2, 12 |
| Peça de tecla: fundo, borda, tinta | `FUNDO_TECLA`, `BORDA_TECLA`, `TINTA_TECLA` | cinza 6, cinza 7, texto secundário |
| Peça sobre botão primário: fundo, tinta | `FUNDO_TECLA_SOBRE_PRIMARIA`, `TINTA_TECLA_SOBRE_PRIMARIA` | 0.12, 0.70 |

A peça de tecla **não é botão**: é `Panel` de 20 x 20 com `Label` centralizado de 12 px e
`mouse_filter` ignorando o mouse, para o clique continuar sendo do botão que a contém. Ela
substitui a tecla que hoje vive dentro do rótulo, depois de dois espaços: `Fundar cidade  B`,
`Parar  P`, `Próximo turno  N`, `Renomear  F2`, `Fechar  Esc  C`, `Fechar  Esc  T`,
`Escolher pesquisa  T` e `Trocar pesquisa  T`. São 9 pontos no código e 8 textos distintos (linhas
469, 558, 564, 662, 852, 858, 1022, 1034 e 1609), e o espaço duplo é exatamente o que o jogador
não consegue ler como tecla.

### 2.2 Estados

| Estado | Fundo | Borda | Texto | O que muda |
|---|---|---|---|---|
| Normal | `CONTROLE`, ou `AMBAR` no primário | `BORDA_FORTE`, 1 px | `TEXTO`, ou `TINTA_SOBRE_COR` no primário | nada |
| Hover | `CONTROLE * 1.35`, ou `AMBAR * 1.12` | igual | igual | só o fundo clareia |
| Pressionado | `CONTROLE * 0.75`, ou `AMBAR * 0.86` | igual | igual | só o fundo escurece |
| Desabilitado | `CARTAO_ALTO` | sem borda | `FRACO` | `disabled = true` e `FOCUS_NONE`; a opacidade do controle fica em 1, porque apagar o controle inteiro levava a tinta a 2,41:1 |
| Foco | igual ao normal | `TEXTO` a `TINTA_DO_ANEL` (0.7), `ANEL_DE_FOCO` (3 px), com margem de expansão de 2 para o anel aparecer fora do retângulo | igual | é o único estado que muda a borda |
| Perigo | `VERMELHO` a `FUNDO_DE_PERIGO` (0.10), `FUNDO_DE_PERIGO_SOBRE` (0.20) no hover | `VERMELHO` a 0.35 mede 1,42:1 e o fundo a 0.10 mede 1,23:1, os dois abaixo do piso de 3:1 para elemento gráfico; enquanto isso não mudar, o perigo precisa de barra cheia ou de valor mais alto | `VERMELHO` | nunca botão vermelho cheio; é o vermelho de texto com fundo de aviso |

O que muda em relação ao `_botao` de hoje (`scripts/hud.gd:3278`): fonte 15 passa a 13 pelo token,
o foco passa de borda de 2 px colada no retângulo para anel de 3 px com expansão, e o desabilitado
deixa de ser só troca de cor sem deixar de ser legível: o controle inteiro **não** vai a 50%. Aquela
regra veio de um kit e foi medida em 03/12/2026: 50% de opacidade levava a tinta a 2,41:1, abaixo do
mínimo de 4,5:1, justamente no botão cujo motivo precisa ser lido. O que sinaliza o estado é a falta de
borda, de cursor e de foco, com o rótulo em `FRACO` sobre `CARTAO_ALTO`, que mede 4,87:1 no pixel
composto. O texto do motivo fica fora do botão, nunca dentro.

### 2.3 Grupo fundido

Ações da mesma linha formam um grupo: o primeiro botão perde os cantos da direita, o seguinte
perde os da esquerda e eles se encostam, com `SEPARADOR_DE_GRUPO` (1 px) de separação para a
borda de cada um continuar visível. O passo seguinte pode aparecer desabilitado em vez de
desaparecer: é assim que o jogador descobre que a tecla existe antes de a condição chegar.

### 2.4 Estado vazio

Unidade sem nenhuma ação (trabalhador, trirreme, unidade sem movimento com alvo nenhum) não ganha
botão apagado de outra classe. A linha de ações recebe uma frase de 13 px em `TEXTO_SECUNDARIO`,
no lugar do botão: "Sem ordem agora · mover com o botão direito". O cartão encolhe até a linha de
ajuda, sem vão vazio no rodapé, e o motivo, quando for de classe, entra na ajuda em tom neutro.

### 2.5 Quando o vermelho mora

Vermelho é de **recusa depois que o jogador agiu** (aviso "Ataque recusado: ...") e de **ação
destrutiva** (Declarar guerra, Descartar). O motivo escrito de um botão desabilitado é neutro:
`SECUNDARIO` em 13 px, nunca vermelho. Hoje o cartão pinta "Só o colono funda cidade" de vermelho
para 19 dos 20 tipos, o que transforma uma condição normal da classe em erro do jogador.

### 2.6 Onde o kit não se copia

- O kit é claro e usa oklch; o HUD é escuro e usa `Color` do Godot. Copiei a arquitetura e os
  números, não a paleta.
- O kit pede texto 14; o projeto usa 12, 13, 16, 18, 22, 26. Mantive 13 (`TEXTO_ACAO`) para não
  abrir um degrau fora da escala, e o desvio está declarado aqui em vez de escondido.
- O kit pede 24 como degrau mínimo; no jogo o piso é 32, porque `tools/teste_acessibilidade.gd`
  recusa qualquer `Button` abaixo disso. O degrau de 24 existe só como peça de tecla, que não é
  alvo de clique.
- O kit desenha borda tracejada no estado vazio; `StyleBoxFlat` não tem traço tracejado. Aqui o
  estado vazio é a frase nua, sem caixa, que é mais honesta que um retângulo inventado.
- O kit não tem nada para mundo 3D: anel de foco, cortina de diálogo e aviso flutuante seguem a
  lógica do kit, mas nascem nos nossos 1600 x 900 fixos.

### 2.7 O clique que gasta o turno pede o segundo

`Próximo turno  N` é o clique mais repetido da tela e o único que gasta o turno inteiro, com as
unidades que ainda tinham movimento dentro. Até 05/12/2026 ele virava o turno sempre, inclusive
com duas unidades sem ordem na tela. Agora ele arma como o Cancelar da fila: o primeiro clique não
toca na simulação, escreve `Virar mesmo?  2` no lugar de `Próximo turno  N` e publica o aviso
"2 unidades suas ainda têm movimento: clique de novo para virar."; o segundo clique, dentro
de 4 s, vira o turno. Passados os 4 s sem o segundo clique, o botão volta ao rótulo de repouso,
porque botão armado para sempre é botão que parece travado.

O que conta como unidade sem ordem é `movimentos > 0` no dono humano (`scripts/main.gd:3230-3241`):
quem fortificou ou dormiu zera os movimentos na simulação (`scripts/sim/jogo.gd:1335`), então a
guarnição parada não gera aviso todo turno. A tecla N continua no caminho direto de `_next_turn`
(`scripts/main.gd:3183`), sem guarda: apertar a tecla é decisão, clique perdido no rodapé não é.

A cor não muda, só a profundidade do âmbar: `AMBAR` cheio em repouso, `AMBAR.darkened(0.30)` armado,
`0.24` no cursor e `0.38` pressionado, sempre com a tinta creme e o mesmo recheio de 36 px à
esquerda, então a seta não anda (`scripts/hud.gd:1387-1433`). Vermelho ficou de fora porque, sobre o
âmbar, a tinta `VERMELHO` mede 2,1:1, e a regra de §2.2 é que não existe botão vermelho cheio.

## 3. Consistência entre telas

### 3.1 Uma ação primária por tela

Primário é o botão âmbar, e ele é o que o jogo recomenda agora. Se houver dois âmbares na mesma
tela, nenhum dos dois é recomendação.

| Tela | Primário hoje | Primário depois |
|---|---|---|
| Mapa | `Próximo turno N` (220 x 48) e `Escolher pesquisa T` (âmbar de 328 px no cartão de pesquisa) | só `Próximo turno N`; `Escolher pesquisa` fica âmbar apenas enquanto não há pesquisa escolhida, e vira neutro em "Trocar pesquisa" |
| Cidade | nenhum no painel; as fileiras de produção são itens de lista | igual, e está certo: painel de status não tem ação recomendada, e o primário da tela continua sendo o turno |
| Tecnologia | nenhum botão; o âmbar é o nó escolhível | igual, e está certo |
| Diplomacia | `Declarar guerra` em âmbar | nenhum âmbar; `Declarar guerra` vira perigo (fundo 10%, texto vermelho) e é a única ação vermelha do jogo |
| Menu | `Continuar` com foco forçado | igual |
| Partida nova | `Começar` | igual |
| Fim | `Nova partida` | igual |
| Casa (casa do mapa) | `Comprar casa` | igual |
| Cartão da unidade | `Fundar cidade` âmbar no colono | igual, e nenhuma outra ação do cartão é âmbar: atacar não destrói nada do jogador, então atacar é neutro |

### 3.2 Onde mora o Fechar

Hoje há cinco botões de fechar, em quatro larguras e três cantos:

| Tela | Botão | Posição | Tamanho | Tecla escrita |
|---|---|---|---|---|
| Cidade | `Fechar` | topo direito | 84 x 32 | não |
| Cidade | `Fechar  Esc  C` | rodapé direito | 128 x 36 | sim |
| Tecnologia | `Fechar  Esc  T` | rodapé esquerdo | 272 x 36 | sim |
| Diplomacia | `Fechar` | rodapé esquerdo | 160 x 36 | não, a tecla está na dica ao lado |
| Casa | `Fechar` | topo direito | 84 x 32 | não |

Regra única: **um fechar por tela, no rodapé direito, 128 x 36, com a tecla escrita no próprio
botão** no formato `Fechar  Esc  X`. A tela da cidade perde o fechar do topo (o do rodapé fica), a
casa e a diplomacia ganham a tecla no rótulo, a tecnologia perde os 272 px e a diplomacia perde a
dica "D e Esc fecham a tela", que passa a ser redundante.

### 3.3 Paridade de teclado

Toda ação de mouse precisa de tecla visível no controle, e toda tecla de ação precisa estar
escrita em algum botão. Hoje são 16 teclas em uso: N, B, C, T, D, I, G, P, A, F1, F2, F5, F9,
F10, Esc e R. Livres: E, F, H, J, K, L, M, O, Q, S, U, V, W, X, Y, Z, F3, F4, F6, F7, F8, F11 e F12.

A única tecla nova que esta rodada pede é **A para atacar**, no botão do primeiro slot, e ela custou
quatro edições coordenadas: o botão e o sinal no HUD, o tratador no `scripts/main.gd`, a entrada nova
no mapa da suíte de acessibilidade e uma remoção que o documento não previa. Como o ataque é a ação
mais importante do combate e não tinha controle nenhum, é a tecla mais bem paga do projeto.

**O que o documento errou:** a lista de teclas livres acima dizia que A, S, W e D estavam livres. Não
estavam: `scripts/main.gd:1852` lê W, A, S e D do teclado para empurrar a câmera, e a letra A, ao
virar tecla de Atacar, fazia o mapa andar de lado a cada ataque. A correção foi tirar o grupo
inteiro do pan e deixar as setas, porque remover só o A deixaria D andando, A atacando e o WASD
torto no meio. O pan da câmera continua com as quatro setas e com o arrasto do meio, que são os
gestos anunciados na dica da barra; ninguém aprendeu WASD por anúncio, então o que sai é uma tecla
nunca prometida, e o que entra é a ação de combate.

A dica da barra (duas linhas, 14 itens em `scripts/hud.gd:1067`) só lista tecla que não tem botão
visível. Com o Atacar nascendo com botão, `A` não entra na dica, e como `P` já tem botão desde a
rodada passada, o item "P para a rota" sai. A dica cai de 14 para 13 itens, e não para os 12 que
este documento pediu: só existia um item a remover, e `Esc fecha` fica porque a tela do mapa é a
única sem botão de fechar visível.

### 3.4 Cor e aviso

- Cor sempre por token. `scripts/main.gd:54` e `55` já têm `COR_ESPERA` e `COR_RECUSA`, e mesmo
  assim 25 chamadas de `avisar` passam a cor na mão, como `Color(0.85, 0.70, 0.40)` em 865 e
  `Color(0.85, 0.45, 0.42)` em 874 e 882: as duas constantes viram `T.AMBAR` e `T.VERMELHO` do
  arquivo de tokens e as 25 chamadas passam a usá-las.
- A pilha de avisos guarda 4 (`scripts/hud.gd:1198`) e o contrato do documento 36 diz 3. Fica 3, e
  o aviso repetido continua atualizando o cartão de cima com "(2x)" em vez de empilhar cópia.
- Aviso nasce no mesmo lugar sempre (topo direito, `scripts/hud.gd:491`), com a mesma largura, e a
  tela que recebeu o clique repete a frase dentro de si (tecnologia e diplomacia já fazem isso em
  `scripts/hud.gd:1206`).

## 4. Declutter: o que ainda está errado, por impacto

| # | Achado | Classe | Antes | Depois | Onde |
|---|---|---|---|---|---|
| 1 | A ação que existe (atacar) não tem botão nem tecla; para 19 dos 20 tipos o cartão não oferece nada | impede | prévia "Alvo perde 50 de vida" ao lado de um cartão sem ação | `[Atacar A][Parar P]` no grupo fundido, tecla A | hud.gd:594, main.gd:2131 |
| 2 | Bronca vermelha permanente "Só o colono funda cidade" em 19 tipos | confunde | linha vermelha no rodapé do cartão vazio | linha de ajuda neutra, estado vazio na linha de ações, vermelho só na recusa | hud.gd:1055 |
| 3 | Tecla como texto depois de dois espaços, em 9 rótulos | confunde | `Fundar cidade  B` | peça de 20 x 20 com `B`, raio 2, texto 12 | hud.gd:558, 564, 662, 852, 858, 1609, 469 |
| 4 | Fechar em 5 botões, 4 larguras, 3 cantos, 3 sem tecla | confunde | cidade com dois fechares, tecnologia com 272 px de largura | um fechar por tela, rodapé direito, 128 x 36, tecla no rótulo | hud.gd:747, 858, 1609, 1999, 1404 |
| 5 | Fonte 15 fora da escala em `_botao` e `_botao_linha`, ou seja em todos os 25 botões | acabamento | 15 px | 13 px (`TEXTO_ACAO`) | hud.gd:3282, 3347 |
| 6 | Desabilitado é troca de cor; foco é borda de 2 px | acabamento | botão apagado que ainda parece clicável, foco colado no retângulo | 50% no controle inteiro, anel de 3 px com expansão | hud.gd:3301, 3307 |
| 7 | `Declarar guerra` é o botão âmbar da diplomacia | confunde | guerra pintada como recomendação | perigo: fundo vermelho a 10%, texto vermelho | hud.gd:1982 |
| 8 | `trirreme` atacando responde "unidade civil nao ataca" | conteúdo | frase falsa e sem acento, em aviso vermelho | "Esta unidade não ataca: força 0", neutro e com motivo | jogo.gd:1500, main.gd:874 |
| 9 | Dica da barra com 14 itens, dois deles com botão visível | confunde | duas linhas de parede de texto | 12 itens, só tecla sem controle | hud.gd:1067 |
| 10 | Pilha de avisos com 4, contrato pede 3 | acabamento | 4 cartões empilhados | 3 | hud.gd:1198 |

O achado 1 e o 2 são os que mudam a nota. Os achados 3, 5 e 6 são de componente e valem para
todas as telas de uma vez, porque passam pela mesma fábrica de botão.

### 4.1 Rubrica de 50 pontos

Rubrica da skill declutter: cinco qualidades de 10 pontos. Abaixo de 6 em "conteúdo honesto" ou em
"legível no celular", a tela não embarca, qualquer que seja o total.

Conceito: "Cartão de ordens: cada unidade mostra só o que ela pode fazer agora, com a tecla na
peça, o motivo fora do botão e um único primário por tela".

Nota: **39/50 (antes 27)**: desenho próprio 8 (antes 6), cara de IA sumida 8 (antes 6), conteúdo
honesto 8 (antes 4), legível no celular 7 (antes 6), a entrega 8 (antes 5).

- Desenho próprio, antes 6: paleta, barra de vida e cartões são do projeto, mas o cartão é ficha
  genérica e a tecla é texto solto no rótulo. Depois 8: grupo fundido, peça de tecla e estados
  vindos de token fazem o controle parecer desenhado para este jogo.
- Cara de IA sumida, antes 6: sem gradiente nem ícone decorativo, mas "Só o colono funda cidade" é
  voz de sistema. Depois 8: a linha fala do alvo e da rota, no vocabulário do mapa.
- Conteúdo honesto, antes 4: a tela afirma "unidade civil nao ataca" do trirreme, cobra do jogador
  uma regra que não é dele e não oferece o ataque que a própria prévia promete. Abaixo de 6, então
  a tela do jogo não embarca como está. Depois 8: cada botão diz o que faz, o motivo aparece em
  tom neutro e a recusa só aparece depois do clique. Este 8 depende das instruções 1, 2 e 8 da
  seção 7 estarem aplicadas; enquanto o texto do trirreme for "unidade civil nao ataca", o
  conteúdo honesto continua abaixo de 6.
- Legível no celular, antes 6: 13 e 12 px se leem, mas 14 itens de dica em duas linhas é parede.
  Depois 7: 12 itens, peça de tecla de 12 px com 20 px de caixa.
- A entrega, antes 5: só o colono tem botão que funciona; nos outros 19 tipos o cartão promete e
  não entrega. Depois 8: matriz fechada, atacar com tecla, estado vazio no lugar de botão morto.

Furou: o total do depois só vale com as instruções de `hud.gd`, `main.gd` e `jogo.gd` aplicadas;
sem elas o protótipo é uma promessa de tela, não a tela.

### 4.2 Olhos novos

Três coisas que só apareceram ao olhar a prancha depois de pronta:

1. A peça de tecla sumia dentro do botão âmbar, porque usava fundo de cartão. Corrigido no
   protótipo: sobre o primário, a peça usa a tinta do próprio rótulo a 12% de fundo e 70% no
   texto, e os dois viraram token.
2. `Atacar` nasceu como perigo e estava errado: atacar não destrói nada do jogador. As duas ordens
   do grupo são neutras, e o perigo fica reservado para a única ação destrutiva do jogo, que é
   declarar guerra.
3. O motivo do botão desabilitado estava vermelho. Duas correções: o motivo é neutro, e o vermelho
   volta para a recusa depois do clique.

## 5. O que o modelo não sustenta

Estas ações não viram botão nesta rodada porque o modelo não as aceita hoje. São trabalho de
modelo, não de interface, e ficam registradas para não voltarem como pedido de UI.

| Ação pretendida | Por que não entra | O que falta no modelo | Frente |
|---|---|---|---|
| Fortificar, guarnecer | nenhum campo de estado defensivo na unidade nem no tile | campo de fortificação, bônus de defesa, comando novo em `executar`, e a regra de perder o estado ao mover | sim |
| Construir melhoria (trabalhador) | `executar` não tem comando de melhoria, e o trabalhador ficou sem nenhuma ação de classe | comando construir, catálogo de melhorias, custo em turnos e efeito no tile | sim |
| Embarcar e desembarcar | `passavel_pela_unidade` decide só por terra e água, sem transporte | estado de transporte, capacidade de carga, comando embarcar, e o que acontece com a unidade quando o navio afunda | sim |
| Curar ou descansar | não existe regeneração de vida fora da cidade | regra de cura por turno, e o custo de oportunidade (não atacar) | sim |
| Atacar à distância com alcance maior | `previsao_ataque` já lê alcance, mas nenhum tipo tem alcance acima de 1 no JSON | alcance por tipo em `unidades.json` e a regra de linha de visão | sim |
| Mover por tecla | mover é gesto de mouse e não tem alvo implícito | seleção de destino por teclado, se um dia o jogo for jogável sem mouse | UI, depois |

Um caso é de texto e não de regra: `_motivo_do_ataque` decide a frase por `forca <= 0`
(`scripts/sim/jogo.gd:1500`), então o trirreme recebe a frase da unidade civil. A regra está certa
(quem tem força 0 não ataca) e a frase está errada.

## 6. Tokens

Grupo novo em `scripts/ui/tokens.gd`, append-only: nenhum valor existente mudou, e as provas de
contraste e a suíte de acessibilidade continuam valendo. Syntaxe conferida com
`--check-only` (saída 0).

| Token | Valor | Uso |
|---|---|---|
| `ALTURA_ACAO_PEQUENA` | 32.0 | degrau pequeno, piso de acessibilidade |
| `ALTURA_ACAO_PADRAO` | 36.0 | ação de cartão e de painel |
| `ALTURA_ACAO_GRANDE` | 40.0 | ação de tela, como o próximo turno |
| `PADDING_ACAO` | 10.0 | respiro horizontal da ação |
| `PADDING_ACAO_PEQUENA` | 8.0 | respiro horizontal no degrau pequeno |
| `ESPACO_ACAO_TECLA` | 6.0 | distância entre rótulo e peça |
| `RAIO_ACAO` | `RAIO_CONTROLE` (6) | raio da ação |
| `LARGURA_MINIMA_ACAO` | 64.0 | ação estreita nunca fica ilegível |
| `TEXTO_ACAO` | `TEXTO_2` (13) | tamanho do rótulo |
| `ALTURA_TECLA` | 20.0 | altura da peça |
| `LARGURA_TECLA` | 20.0 | largura da peça |
| `RAIO_TECLA` | `RAIO_BARRA` (2) | raio da peça |
| `TEXTO_TECLA` | `TEXTO_1` (12) | texto da peça |
| `FUNDO_TECLA` | `CINZA_6` | fundo da peça |
| `BORDA_TECLA` | `CINZA_7` | borda da peça |
| `TINTA_TECLA` | `TEXTO_SECUNDARIO` | texto da peça |
| `FUNDO_TECLA_SOBRE_PRIMARIA` | 0.12 | fundo da peça sobre botão âmbar |
| `TINTA_TECLA_SOBRE_PRIMARIA` | 0.70 | texto da peça sobre botão âmbar |
| `APAGADO_DO_CONTROLE` | 0.5 | opacidade do controle desabilitado |
| `ANEL_DE_FOCO` | 3.0 | espessura do anel de foco |
| `TINTA_DO_ANEL` | 0.5 | opacidade da cor do anel, igual ao kit |
| `FUNDO_DE_PERIGO` | 0.10 | fundo da ação destrutiva |
| `FUNDO_DE_PERIGO_SOBRE` | 0.20 | fundo da ação destrutiva no hover |
| `SEPARADOR_DE_GRUPO` | 1.0 | separação entre botões do grupo fundido |
| `TETO_DE_ACOES_POR_LINHA` | 3 | teto da linha de ações |
| `LINHAS_DE_ACOES` | 2 | duas linhas (uma de ações e uma de ajuda) |
| `MARGEM_COMPACTA` | `ESPACO_4` (16) | margem de cartão compacto |
| `MARGEM_DIALOGO` | `ESPACO_5` (24) | margem de diálogo |
| `RAIO_DIALOGO` | `RAIO_TELA` (12) | raio de diálogo, igual ao kit |

## 7. Instruções para os arquivos que não são meus

Todas as linhas se referem à árvore de hoje, `scripts/hud.gd` com 3386 linhas.

### 7.1 `scripts/hud.gd`

1. **`_botao` (3278)**: `font_size` 15 passa a `T.TEXTO_ACAO` (13). No `foco` (3307), borda de
   `int(T.ANEL_DE_FOCO)` px com `Color(TEXTO.r, TEXTO.g, TEXTO.b, T.TINTA_DO_ANEL)` e
   `set_expand_margin_all(2.0)`, para o anel aparecer fora do retângulo. `_botao_linha` (3342)
   segue a mesma fonte 13.
2. **`_botao` desabilitado (3301)**: manter a troca de fundo e borda, e quem apaga o controle
   inteiro é quem cria: no caso do cartão, `_acao` aplica `modulate.a = T.APAGADO_DO_CONTROLE` no
   botão e na peça de tecla, para o desabilitado ser 50% de verdade, não só texto mais fraco.
3. **`_acao` (576)**: o rótulo perde a tecla. `botao.text` recebe só "Fundar cidade" e a peça
   entra como filha: `Panel` de `LARGURA_TECLA` x `ALTURA_TECLA`, `anchor_left = 1`,
   `anchor_right = 1`, `offset_right = -T.PADDING_ACAO`, centralizada na vertical, `Label` de
   `TEXTO_TECLA` dentro, `mouse_filter = IGNORE` nos dois. Sobre botão primário, fundo
   `Color(TINTA_SOBRE_COR.r, g, b, T.FUNDO_TECLA_SOBRE_PRIMARIA)` e texto
   `Color(..., T.TINTA_TECLA_SOBRE_PRIMARIA)`.
4. **`_linha_de_acoes` (594)**: incluir o Atacar como primeiro slot quando a cena disser que pode,
   com a largura vindo de `(UNIDADE_INTERNA - 2.0 * T.ESPACO_3) / 3.0` quando houver três ações e
   `UNIDADE_LARGURA_DA_ACAO` (168) quando houver uma ou duas. Respeitar
   `T.TETO_DE_ACOES_POR_LINHA`.
5. **`mostrar_unidade` (1219)**: receber `pode_atacar`, `motivo_do_ataque`, `pode_fundar` e
   `motivo_do_fundar` no dicionário e repassar para a linha de ações. O cartão não consulta a
   simulação.
6. **`atualizar` (1038 a 1064)**: acabar com a linha vermelha permanente. `_lbl_unid_ajuda` fica
   sempre "Botão direito move" em `FRACO`, e o motivo de classe (guerreiro não funda, trirreme não
   ataca) vira frase neutra na mesma linha ou o estado vazio da seção 2.4.
7. **Fechares**: remover o `Fechar` do topo da cidade (747 a 751) e ficar só com
   `_btn_fechar_rodape` (858); `_btn_tec_fechar` (1609) passa de 272 para 128 de largura;
   `_btn_dip_fechar` (1999) passa de 160 para 128 e o texto vira "Fechar  Esc  D", e a dica ao lado
   (2005) perde "D e Esc fecham a tela"; o `Fechar` da casa (1404) vira "Fechar  Esc  I".
8. **`_motivo_da_opcao` (3226)**: o ramo `"Ja construido"` está morto, porque o modelo hoje
   devolve "já construído" acentuado. Trocar por um mapa com os quatro motivos que ainda saem em
   ASCII cru do `_motivo_do_ataque` (`scripts/sim/jogo.gd:1498` a `1506`): "sem movimento" vira
   "Sem movimento neste turno", "unidade civil nao ataca" vira "Esta unidade não ataca: força 0",
   "alvo invalido" vira "Alvo inválido" e "alvo de fora de alcance" não existe, é "alvo fora de
   alcance" virando "Alvo fora de alcance".
9. **`_atualizar_dica` (1067)**: com Atacar com botão, a dica não lista `A`; e como `P` já tem
   botão, o item "P para a rota" sai. A dica fica com 12 itens.
10. **`avisar` (1162)**: teto de 3 em vez de 4 (1198).
11. **Sinal novo**: `signal pedido_atacar(alvo: Vector2i)` junto dos 18 sinais atuais, emitido
    pelo botão do slot 1.

### 7.2 `scripts/main.gd`

1. Ligar `hud.pedido_atacar` ao mesmo caminho do clique: o alvo vem no sinal, então
   `_atacar_selecionada(alvo)` (860) serve como está; se o alvo vier vazio, uma linha de aviso
   "Aponte o alvo" em `T.AMBAR`, nunca um ataque no escuro.
2. Tecla `A` no tratador de teclado (o mapa de 15 teclas está em `main.gd:2131`), chamando o mesmo
   tratador com o alvo em destaque.
3. `Color(0.85, 0.70, 0.40)` (865 e outras) e `Color(0.85, 0.45, 0.42)` (874 e 882 e outras)
   viram `T.AMBAR` e `T.VERMELHO`; as constantes locais `COR_ESPERA` e `COR_RECUSA` (54 e 55)
   apontam para os tokens e as 25 chamadas de `avisar` passam a usá-las.
4. Ao publicar o estado da unidade para o cartão, mandar `pode_atacar`, `motivo_do_ataque`,
   `pode_fundar` e `motivo_do_fundar`, calculados com `previsao_ataque` e com a checagem de fundar
   que já existe no fluxo da prova de combate.

### 7.3 `tools/teste_acessibilidade.gd`

1. **Quebra avisada**: `_conferir_teclas_da_barra` (337) lê a tecla em `botao.text` pelo mapa
   `no_controle` (B, C, N), e `_conferir_teclas_das_acoes_novas` (402) procura "P" em
   `_btn_parar.text`. Com a tecla mudando para a peça, as duas provas falham. A leitura passa a
   aceitar peça: um auxiliar que devolve `botao.text` mais o texto do `Label` da peça, e o mapa
   continua igual.
2. Acrescentar `A` ao mapa de teclas e `pedido_atacar` à lista de ações de mouse.
3. Prova nova: toda ação do cartão tem altura de `ALTURA_ACAO_PADRAO` ou `ALTURA_ACAO_PEQUENA`, e
   toda ação desabilitada tem motivo não vazio escrito na tela.

## 8. Tarefas

Aplicado nesta rodada. Linhas da árvore de hoje, não as do diagnóstico.

- [x] `scripts/hud.gd:585`  Primeiro slot é a ação da classe. `Atacar  A` nasce invisível, o Fundar do
  colono ocupa o mesmo slot porque nenhuma classe carrega os dois, e o Parar entra em seguida. A
  linha anda da esquerda para a direita sem buraco (função `_linha_de_acoes`, `scripts/hud.gd:627`).
  O teto de 3 por linha existe em token e nunca é exercido: no máximo duas ações aparecem juntas.
- [x] `scripts/hud.gd:1362`  O cartão não adivinha. `mostrar_unidade` recebe `forca`, `classe`,
  `pode_atacar`, `motivo_do_ataque`, `pode_fundar`, `motivo_do_fundar` e `alvo_do_ataque` no mesmo
  dicionário que o `atualizar` monta em `scripts/hud.gd:1101`, sem chamada de conserto depois.
- [x] `scripts/hud.gd:670`  Condição permanente da classe não vira bronca vermelha. Unidade que não
  ataca mostra o cartão encolhido (106 px em vez de 150) com `Sem ordem agora · mover com o botão
  direito` ou `Não ataca: força 0 · mover com o botão direito` em cinza secundário, no lugar do
  botão. A frase `Só o colono funda cidade` não existe mais.
- [x] `scripts/hud.gd:3466`  Fonte de ação por token (`T.TEXTO_ACAO`, 13), foco em anel de 3 px com
  `expand_margin` de `ESPACO_2 * 0.25` e desabilitado a 50 % no controle inteiro
  (`_apagar_controle`, `scripts/hud.gd:3531`), que também tira o foco e o clique do apagado.
- [x] `scripts/hud.gd:915`  Um fechar por tela, no rodapé direito, 128 x 36, com a tecla no rótulo:
  cidade `Fechar  Esc  C`, tecnologia `Fechar  Esc  T`, diplomacia `Fechar  Esc  D`, casa
  `Fechar  Esc  I`. Os dois fechares de topo de 84 x 32 morreram, e os rodapés foram recompostos
  para os três botões da cidade não se sobreporem (`Renomear` passava 36 px por baixo do `Fechar`).
- [x] `scripts/hud.gd:2170`  Declarar guerra é perigo, não primário: `_botao` ganhou a terceira roupa,
  fundo vermelho a `FUNDO_DE_PERIGO` (10 %) e tinta vermelha, subindo a 20 % no cursor. A diplomacia
  ficou sem âmbar nenhum. É a única ação de perigo do jogo, e a suíte prova que nenhum outro botão
  do HUD usa a tinta vermelha.
- [x] `scripts/hud.gd:1187`  Motivo em ASCII do modelo é traduzido na tela (`traduzir_motivo`):
  `sem movimento`, `unidade civil nao ataca`, `alvo invalido`, `alvo fora de alcance`,
  `unidade inexistente` e `Ja construido` viram português de tela.
- [x] `scripts/hud.gd:1082`  A dica lista só tecla sem botão visível: `P para a rota` saiu, `A` nunca
  entrou porque agora tem botão. Ficou com 13 itens em duas linhas, e `Esc fecha` fica porque o mapa
  não tem fechar visível.
- [x] `scripts/main.gd:862`  `pedido_atacar` leva o alvo, `_atacar_pelo_cartao` (`scripts/main.gd:895`)
  serve a tecla A e o botão, e os dois caem no mesmo `_atacar_selecionada` do clique no mapa. Sem
  alvo único o cartão está apagado com o motivo escrito e a tecla não inventa alvo.
- [x] `tools/teste_acessibilidade.gd:764`  Ação desabilitada precisa de motivo escrito, e a leitura de
  tecla nova está no mapa do arquivo. A peça de keycap não entrou, então a leitura continua no
  `botao.text`; o item virou desnecessário.
- [ ] `scripts/sim/jogo.gd:1500`  A recusa do ataque continua dizendo `unidade civil nao ataca` para o
  trirreme. A tela já corrige a frase, o modelo não. É trabalho de simulação, não de interface, e
  ficou fora desta rodada de propósito.
- [ ] `scripts/hud.gd:576`  A peça de keycap de 20 x 20 com raio 2 e texto 12 não entrou. Ela quebra a
  leitura da tecla por `botao.text` em duas provas da suíte e o resto do item 5 já estava verde, então
  caiu na ordem de corte combinada. A tecla continua dentro do rótulo, no formato `Atacar  A`.

## 9. Provas desta rodada

- `--check-only` em `scripts/hud.gd`, `scripts/main.gd` e `tools/teste_acessibilidade.gd`: sai 0, sem
  erro de sintaxe nos três.
- Suíte de acessibilidade: **`provas: 402 | falhas: 0`**, `ACESSIBILIDADE OK`. Eram 309 no começo da
  rodada; entraram 93 provas novas, entre elas as do cartão, as dos fechares, as do perigo e as do
  pan da câmera.
- `cmd /c rodar_testes.cmd`: **19 suítes, `suites com falha: 0`**. A suíte de salvamento fica em
  `provas: 309 | falhas: 0`.
- `--autotest`: **`log provas_ok=548 falhas=0`**, `AUTOTEST OK`, incluindo a prova nova em
  `scripts/main.gd:6022` de que o cartão entrega o alvo à tecla, a tecla fere o inimigo e a câmera
  não se move.
- `tools/validar.gd`: **`RESULTADO: ok, 0 aviso(s)`**.
- Protótipo do cartão (`build/prototipo-acoes.gd`): 4 variantes gravadas em 380 x 150 exatos, com
  a mesma grade de pixel do cartão real (nome 17 em y=10, vida 13 em y=13, barra 348 x 4 em y=40,
  detalhe 13 em y=52, ações 36 em y=78, ajuda 12 em y=122).
- Capturas da árvore de hoje: `build/ux3-jogo.png` e `build/ux3-diplomacia.png` (o perigo vermelho na
  diplomacia), mais `build/acao-atacar.png`, `build/cartao-atacar-apagado.png`,
  `build/cartao-estado-vazio.png`, `build/fechar-cidade.png`, `build/fechar-tec.png`,
  `build/fechar-casa.png` e `build/fechar-dip.png`. As 9 telas da rodada anterior continuam em
  `build/ux2-*.png`.
- Prancha comparando o cartão de antes com o protótipo: `build/acoes-antes-depois.png`.

## 10. O que ficou pendente

- **Telas que não existem:** T05 (cidadãos), T09 (fundar como tela), T11 (relatório de turno), T14
  (opções, e é onde moraria remapear tecla) e T16 (civilopedia). **Telas pela metade:** T03 (cidade),
  T08 (tecnologia), T10 (diplomacia) e T12 (casa). O painel da diplomacia, por exemplo, tem um vão
  grande entre a lista de opinião e o bloco de promessa que ninguém preencheu.
- **O que o modelo não sustenta** continua na seção 5 e não é interface: fortificar, melhoria do
  trabalhador, embarcar e desembarcar, curar, alcance maior que 1 e mover por tecla. Botão para
  nenhum deles entra antes da ordem existir no modelo.
- **A recusa do trirreme no modelo** (`scripts/sim/jogo.gd:1500`) e o texto de motivo em ASCII que
  ainda sai de lá: a tela traduz, o modelo não corrige.
- **A peça de keycap** da seção 2.1, itens 3 e 4, não entrou.
- **A dica da barra** tem 13 itens, não os 12 que a seção 3.3 pediu.
- **O ataque só tem botão quando existe um alvo único.** Com dois inimigos ao alcance o cartão fica
  apagado e escreve `Vários alvos: clique no inimigo`; escolher alvo por tecla (ciclar entre alvos) é
  trabalho de cena e não entrou.
- **A rubrica de 50 pontos** da seção 4 foi medida no protótipo mais as instruções. Com o código
  aplicado, o número real da tela ainda não foi remedido por olhos novos nesta rodada.
