# Biblioteca de componentes

Doze componentes fecham todas as telas previstas em `03-ux.md`. Cada um tem anatomia, estados, medida e teclado definidos aqui; tela nova escolhe entre estes doze em vez de inventar peça. O código de referência é `scripts/hud.gd`, que já usa os tokens abaixo.

**Estado em 05/12/2026:** a biblioteca deixou de ser especificação e virou código na direção "PAPEL". Existem no build os componentes 1 (botão), 2 (cartão com lombada), 4 (barra de recurso), 11 (barra de progresso) e 12 (aviso), todos redesenhados nesta rodada; os outros sete entram junto com a tela que os usa. Os valores de cor e de medida não são mais decididos aqui: eles moram em `scripts/ui/tokens.gd`, gerado por `ferramentas/paleta/paletas.py` com 21 provas de contraste. Esta página diz o que usar e quando, não o hexadecimal.

## Cinco regras gerais

1. **Um sistema só.** Todo painel, botão e etiqueta sai dos tokens de `scripts/ui/tokens.gd`. Valor novo só entra se outro componente já precisar dele, e aí os dois mudam juntos.
2. **Espaço em múltiplos de 4.** Os passos são 4, 8, 12, 16, 24 e 32 (`ESPACO_1` a `ESPACO_6`); margem interna de cartão e de tela valem 16. Nada de 7 ou 13.
3. **Cor só com significado.** Âmbar é ação principal e progresso; verde é ganho e unidade; vermelho é perda, bloqueio e combate; marrom de tinta é informação. Nada colorido por enfeite.
4. **Todo componente interativo tem quatro estados.** Normal, sobre o cursor, pressionado e desabilitado, mais o anel de foco de 3 px. Se falta um, o componente não entra na tela.
5. **Tudo alcançável por teclado.** Foco visível, ordem de tabulação igual à ordem de leitura, `Enter` e `Espaço` acionam, `Esc` fecha o que abriu. Componente que só responde ao mouse é defeito de severidade 3.

## Tokens

### Cor

A paleta é de papel sobre tabuleiro, não de painel escuro: o mapa é claro e iluminado, então a interface é a coisa clara da tela e só a barra do topo inverte para escuro. Nomes iguais aos de `tokens.gd`.

| Token | Valor | Uso |
|---|---|---|
| `FUNDO` | `#1C1711` | barra superior, fundo de tela cheia |
| `CARTAO` | `#F5EEE0` | cartão, aviso, painel |
| `CARTAO_ALTO` | `#F9F7F1` | trilho de barra, linha realçada |
| `CONTROLE` | `#A38358` | botão secundário |
| `CONTROLE_ALTO` | `#B39772` | botão secundário sob o cursor |
| `BORDA` | `#3A2E1C` a 74% | contorno de cartão e de botão |
| `BORDA_FORTE` | `#3A2E1C` a 82% | contorno de campo e de trilho |
| `BORDA_DE_FOCO` | `#3A2E1C` a 90% | anel de foco |
| `TEXTO` | `#1F160D` | texto principal |
| `TEXTO_SECUNDARIO` | `#2A1E12` | linha de apoio |
| `FRACO` | `#7B6342` | rótulo em caixa alta, nota |
| `AMBAR` | `#84550F` | ação principal, progresso, pesquisa |
| `VERDE` | `#316528` | número que sobe, unidade |
| `VERMELHO` | `#A42112` | número que cai, erro, guerra |

A barra do topo é a única superfície escura e tem tinta própria, porque texto de papel sobre `#1C1711` não alcança contraste: `TINTA_DO_TOPO` `#F3EEE6`, `TINTA_SECUNDARIA_DO_TOPO` `#E2D9C8`, `TINTA_FRACA_DO_TOPO` `#CABEA6`, e as tintas de recurso `OURO_DO_TOPO` `#F0C97B`, `CIENCIA_DO_TOPO` `#AFD0E8`, `CULTURA_DO_TOPO` `#D6C1E4`. Fora da barra elas não valem.

Contraste mínimo: 4,5 para 1 em texto normal e 3 para 1 em texto grande, medido sobre `CARTAO` e sobre `FUNDO`. As 21 provas ficam em `ferramentas/paleta/paletas.py` e rodam ao gerar os tokens; componente que pinta cor fora da tabela não tem prova e a revisão reprova.

### Medida

| Token | Valor |
|---|---|
| raio de barra | 1 |
| raio de controle, etiqueta e nota | 4 |
| raio de cartão | 6 |
| raio de tela cheia | 8 |
| margem interna de cartão | 16 |
| margem interna de botão | 10 na horizontal |
| altura de botão | 32 (pequeno), 36 (padrão), 40 (grande) |
| altura da barra de recurso | 56, com placa de turno de 100 de largura |
| lombada de cartão | 3 de largura, recuada 10 do topo e 10 da base |
| sombra de cartão | deslocamento 2 a 3 para baixo, sem desfoque |
| tamanho de fonte | 13 legenda, 14 ação e nota, 17 corpo, 19 destaque, 23 título, 28 marca |

Os tamanhos de fonte não são uma lista de conveniências: `tema.gd` escolhe a família pelo tamanho (13 e 14 em Inter 400, 17 e 19 em Inter 500, 23 e 28 em Source Serif 4 semibold). Um texto de 16 px, que existia em quase toda a interface até 05/12/2026, não cai em degrau nenhum e por isso não tem peso definido.

**Rótulo alinhado à direita numa largura fixa precisa de duas coisas, sempre**: a largura medida pelo texto mais longo que ele pode receber, e `clip_text` ligado. O `Label` do Godot não corta por conta própria: com `horizontal_alignment = RIGHT` e texto maior que `size.x`, ele desenha a partir da borda esquerda do retângulo e vaza para a direita, por cima da borda do cartão. Foi o que aconteceu com o estado das tecnologias em 05/12/2026: a coluna da marca tinha 72 px fixos e "em pesquisa" mede 80 px na Inter 13, então o texto saía 8 px para fora em toda coluna, e na última coluna passava da borda do painel. A correção está em `scripts/ui/fluxo_pesquisa.gd:259-274` (`_largura_da_marca`) e a medida que a justifica é essa: 80 px de texto contra 72 px de coluna.

## Os doze componentes

### 1. Botão

**Para quê:** disparar uma ação. Toda ação que muda estado passa por um botão, nunca por clique no mapa sem alternativa.

**Anatomia:** rótulo no imperativo, até 8 palavras, mais tecla de atalho opcional à direita.

**Estados:** normal, sobre o cursor (fundo 5% mais claro: `AMBAR` para âmbar, `CONTROLE_ALTO` para secundário), pressionado (14% mais escuro no âmbar, `CONTROLE` no secundário), desabilitado (fundo `CARTAO_ALTO` sem borda, texto `FRACO`), foco (anel de 3 px em `BORDA_DE_FOCO`, expandido 2 px para fora). O recheio horizontal é 10 em todos os estados: se falta numa das caixas de estilo, o rótulo pula no cursor.

**Medida:** altura 32 (pequeno), 36 (padrão), 40 (grande, como "Próximo turno"); raio 4; margem 10 na horizontal; distância 8 entre botões.

**Teclado:** `Tab` alcança, `Enter` e `Espaço` acionam, atalho de uma tecla funciona sem foco quando a tela não tem campo de texto.

**Tokens:** `AMBAR` com tinta `TINTA_SOBRE_COR` `#F5EEE0` na ação principal; `CONTROLE` com tinta `TEXTO` nas demais; perigo é fundo `VERMELHO` a 10% com texto `VERMELHO`, nunca vermelho cheio.

**Variante fantasma:** fundo transparente, contorno de 1 px na cor do significado, texto na mesma cor, e o cursor sobe para 10% dessa cor (`_botao_fantasma`). É a ação secundária de cartão, como "Escolher pesquisa  T". A largura acompanha o rótulo medido na fonte, não é caixa fixa: retângulo de largura fixa com texto curto dentro lê como campo de formulário.

**Não faça:** dois botões principais na mesma tela; botão só com ícone; rótulo "Sim" ou "OK" sem o verbo da ação.

### 2. Cartão

**Para quê:** agrupar informação de um mesmo assunto: cartão da unidade, cartão de pesquisa, cartão de cidade.

**Anatomia:** lombada de 3 px na borda esquerda na cor da família, glifo de 15 px, rótulo em caixa alta de 13 px, título de 19 px, linha de apoio de 13 px, área de conteúdo e, opcionalmente, uma ação no rodapé. A pesquisa usa âmbar, a unidade verde e a prévia de ataque vermelho; o aviso usa a cor do próprio aviso.

**Estados:** fixo, com destaque quando a unidade a que se refere está selecionada, recolhido quando não há assunto (por exemplo, nenhuma unidade selecionada: o cartão some, não fica vazio).

**Medida:** largura 360 (pesquisa, unidade e avisos) a 420 (cidade), margem interna 16, raio 6, fundo `CARTAO`, borda 1 px `BORDA`, sombra dura de 3 px para baixo. Alturas: pesquisa 140; unidade de 106 a 194 conforme as fileiras de ação, mais 100 quando a prévia de combate está dentro dela (até 294); os avisos variam com o texto.

**Teclado:** não recebe foco por si; os botões dentro dele recebem.

**Não faça:** cartão que cobre o centro do mapa; dois cartões abertos no mesmo canto; texto de mais de três linhas dentro do cartão; lombada de família em cartão que não pede decisão. As duas famílias de lombada são pesquisa e unidade; a prévia de combate mora dentro do cartão da unidade, sem lombada própria, e fora delas só os recados levam faixa, na cor do próprio aviso. O cartão do tutorial e da vitória e o painel da cidade não levam lombada: o cartão se identifica por sombra dura mais texto e o painel por título de 17 px mais fio de 1 px por seção.

### 3. Aba

**Para quê:** separar visões de um mesmo objeto, como as três abas do painel de cidade (visão geral, produção, compra).

**Anatomia:** fileira de rótulos de 15 px, um ativo, sublinhado de 2 px em `destaque` no ativo, contador opcional à direita do rótulo.

**Estados:** normal, ativa, sobre o cursor, desabilitada quando a visão não se aplica ainda.

**Medida:** altura 36, padding horizontal 14, sublinhado colado na base.

**Teclado:** setas esquerda e direita andam entre abas, `Home` e `End` vão para a primeira e a última, `Tab` sai da fileira para o conteúdo.

**Não faça:** mais de quatro abas; aba que esconde ação obrigatória; aba com rótulo de uma palavra ambígua ("Mais").

### 4. Barra de recurso

**Para quê:** mostrar o estado do império o tempo todo, sem exigir clique.

**Anatomia:** a barra é escura e tem quatro partes: placa do turno à esquerda, grupos de recurso, linha de dica no meio e o rival à direita. Cada grupo tem glifo de 15 px, legenda em caixa alta de 13 px e valor de 19 px, com a nota do turno (delta) de 13 px logo depois do valor, na mesma linha de base. Um risco vertical de 1 px a 22% separa os grupos. O turno tem legenda "TURNO" e número de 23 px na placa.

**Ordem:** ouro, ciência, cultura, cidades, pesquisa. Pesquisa entra porque é o número que o jogador confere todo turno em qualquer 4X; sem ele a barra virava uma frase curta seguida de mil pixels de nada.

**Estados:** normal, alerta quando o valor fica negativo (valor e nota em `VERMELHO`; em dívida a nota troca o delta por "menos N man. M"), e modo compacto em resolução menor que 1400 px de largura, onde a nota some e fica só o valor.

**Medida:** altura da barra 56, placa de 100, largura de ícone 15, passo 24 entre grupos, valores em 19 px. A barra se reposiciona depois de todos os textos do turno estarem escritos, nunca na montagem.

**Teclado:** a barra não recebe foco; passar o cursor mostra tooltip com a explicação da primeira menção.

**Não faça:** mais de seis recursos na barra; recurso que só aparece em tooltip; número sem delta quando o recurso é taxa; pintar o valor com a cor da marca em vez da cor de leitura (âmbar `#84550F` sobre a barra escura mede 2:1 e some).

### 5. Tooltip

**Para quê:** explicar termo, custo e consequência sem sair da tela.

**Anatomia:** nome, uma linha do que faz, uma linha do que custa. Três linhas no máximo.

**Estados:** fechado, aberto por cursor com atraso de 400 ms, aberto por foco de teclado sem atraso.

**Medida:** largura máxima 280, fonte 13, fundo `fundo` a 97%, raio 6, padding 8, deslocamento de 12 do elemento e nunca para fora da tela.

**Teclado:** abre com foco, fecha com `Esc`.

**Não faça:** tooltip com parágrafo; tooltip que repete o rótulo do botão; tooltip como única fonte de informação obrigatória.

### 6. Lista

**Para quê:** mostar itens em ordem, como fila de produção, unidades do império e tecnologias disponíveis.

**Anatomia:** linha de 36 px com nome à esquerda, valor à direita, estado opcional no meio. Separação por 1 px de `borda` a 6%, sem zebra.

**Estados:** normal, sobre o cursor, selecionada, desabilitada com motivo no tooltip.

**Medida:** largura acompanha o painel, altura de linha 36, padding horizontal 12.

**Teclado:** setas sobem e descem, `Home` e `End` vão ao extremo, `Enter` aciona a ação principal do item.

**Não faça:** lista com rolagem horizontal; mais de 40 linhas sem agrupamento por era ou por tipo.

### 7. Tabela

**Para quê:** comparar números entre linhas, como o relatório de fim de turno e a comparação de civilizações.

**Anatomia:** cabeçalho em `texto-mudo` de 11 px em caixa alta, colunas alinhadas à direita quando são número, à esquerda quando são nome.

**Estados:** normal, linha destacada, ordenada por coluna com seta no cabeçalho.

**Medida:** altura de linha 28, separador de 1 px, primeira coluna com no mínimo 140 px.

**Teclado:** cabeçalho alcançável, `Enter` ordena, leitor de tela anuncia o cabeçalho da coluna.

**Não faça:** tabela com mais de cinco colunas em 1600 por 900; número sem unidade no cabeçalho; célula vazia sem traço explícito.

### 8. Medalhão

**Para quê:** identificar dono, era ou tipo com uma forma pequena e colorida: o anel da cidade, o disco de unidade selecionada.

**Anatomia:** forma de 20 a 28 px, cor do dono, inicial ou símbolo dentro, anel de 2 px quando selecionado.

**Estados:** normal, selecionado, com contador de empilhamento quando há mais de uma unidade na casa.

**Medida:** 20 px na lista, 24 px no mapa, 28 px no painel grande.

**Teclado:** não recebe foco; é reforço visual de algo que o texto já diz.

**Não faça:** usar só a cor para distinguir dono (daltonismo): sempre com inicial ou forma diferente.

### 9. Selo de estado

**Para quê:** marcar condição curta em um item: "bloqueada", "em guerra", "1 turno", "nova".

**Anatomia:** etiqueta de 11 px em caixa alta, fundo a 14% da cor de significado, texto na cor cheia.

**Estados:** informativo (cinza), ganho (verde), alerta (âmbar), perda (vermelho).

**Medida:** altura 18, padding horizontal 6, raio 6.

**Teclado:** não interativo.

**Não faça:** selo com frase; mais de dois selos por linha; selo que substitui a explicação em vez de resumir.

### 10. Campo de busca

**Para quê:** achar tecnologia, edifício ou unidade pelo nome quando a lista passa de 20 itens.

**Anatomia:** ícone de lupa, texto de exemplo, botão de limpar à direita, contador de resultado abaixo.

**Estados:** vazio com exemplo, com texto, sem resultado com a frase do que tentar, desabilitado quando a lista é curta.

**Medida:** altura 32, largura 240, fonte 13.

**Teclado:** `/` foca o campo, `Esc` limpa e sai, `Enter` abre o primeiro resultado.

**Não faça:** busca que exige acento exato; busca que não diz quantos resultados achou; busca em tela com menos de 20 itens.

### 11. Barra de progresso

**Para quê:** mostrar quanto falta em relação a um total: pesquisa, produção, crescimento.

**Anatomia:** trilho de 6 px na cor `CARTAO_ALTO` com contorno de 1 px, preenchimento na cor de significado, com número `atual / total` alinhado à direita e a unidade dada por extenso.

**Estados:** normal, concluído (preenchimento total em `VERDE`), parado quando não há pesquisa escolhida (trilho vazio com o texto "aperte T para escolher").

**Medida:** altura 6, raio 2, largura do cartão menos 32. Quatro pixels de altura deixavam só 2 px de recheio e o trilho lia como régua horizontal, não como medidor vazio.

**Teclado:** não interativo.

**Não faça:** barra sem número; barra que anima a cada quadro (anima só quando o valor muda); barra que começa a encher sem o jogador ter escolhido o alvo; trilho da cor do cartão sem contorno (some no papel e o preenchimento fica sem referência).

### 12. Aviso

**Para quê:** contar o que aconteceu no turno sem interromper o jogo. É a fila de notificação das telas T08 e do canto do mapa.

**Anatomia:** uma frase no passado, com número e unidade, fundo `CARTAO`, borda de 1 px na cor do aviso à esquerda em 3 px (as outras laterais sem borda), canto 4, sombra dura de 2 px, empilhado do topo para baixo no canto superior direito, no máximo quatro visíveis. O texto é tinta de leitura: a cor do aviso fica na lombada, não na frase.

**Estados:** novo (entra no topo da pilha), em leitura, e descartado quando um quinto aviso chega (a pilha guarda quatro, o mais antigo sai). Agrupamento por repetição fica para quando a fila tiver contador de evento.

**Medida:** largura 360, topo em 72, margem 8 entre avisos, fonte 14, altura automática.

**Teclado:** a fila não recebe foco nesta versão. O aviso é informativo, não bloqueia o turno e não exige clique. Quando o aviso virar interativo, ele passa a seguir a regra 5.

**Não faça:** aviso que exige clique para o turno continuar; aviso com mais de 60 caracteres; aviso de evento que não aconteceu; mais de quatro na tela; frase inteira na cor de perigo (antes de 05/12/2026 três avisos vermelhos de 544 px gritavam com o mesmo peso e nada era prioridade).

## O que fica de fora

Decisão, para não reabrir a cada tela:

1. **Janela modal empilhada.** No máximo uma sobreposição por vez. Fluxo que precisaria de duas é fluxo mal desenhado.
2. **Ícone sem rótulo em ação principal.** Ícone só existe como reforço de texto.
3. **Barra de rolagem com skin própria.** Usa a do motor, com cor de token.
4. **Gradiente e brilho animado.** O visual é plano com borda e sombra curta; brilho compete com o mapa.
5. **Fonte display.** Duas famílias, e o papel de cada uma é fixo: Inter para interface em quatro tamanhos, Source Serif 4 só para título e marca. Uma terceira família é o começo da colcha de retalhos.
6. **Tour automático obrigatório.** Tutorial é convite, não pedágio.
7. **Notificação que para o jogo.** Nada de modal de "turno concluído".
8. **Componente novo sem tela que o use.** Peça entra na biblioteca quando a segunda tela precisar dela, não antes.

## Como usar com agente

- A tela nova começa listando quais destes doze componentes ela usa e em que ordem. Componente que não está na lista não aparece na tela.
- O desenho da tela cita os tokens por nome, nunca por valor hex direto. Trocar a paleta passa a ser um lugar só.
- A revisão de tela confere, nesta ordem: os cinco estados do interativo, os múltiplos de 4 no espaço, o contraste, o teclado e o texto conforme `06-tom-de-voz.md`.
