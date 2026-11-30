# Biblioteca de componentes

Doze componentes fecham todas as telas previstas em `03-ux.md`. Cada um tem anatomia, estados, medida e teclado definidos aqui; tela nova escolhe entre estes doze em vez de inventar peça. O código de referência é `scripts/hud.gd`, que já usa os tokens abaixo.

**Estado em 29/11/2026:** especificação. Existem no build os componentes 1 (botão), 2 (cartão), 4 (barra de recurso), 11 (barra de progresso) e 12 (aviso). Os outros sete entram junto com a tela que os usa, e até lá valem como desenho acordado, não como peça pronta.

## Cinco regras gerais

1. **Um sistema só.** Todo painel, botão e etiqueta sai dos tokens desta página. Valor novo só entra se outro componente já precisar dele, e aí os dois mudam juntos.
2. **Espaço em múltiplos de 4.** Margem interna 12 ou 16, espaço entre componentes 6, 8 ou 12, altura de linha 20. Nada de 7 ou 13.
3. **Cor só com significado.** Âmbar é ação principal e progresso; verde é ganho; vermelho é perda e bloqueio; cinza é informação. Nada colorido por enfeite.
4. **Todo componente interativo tem quatro estados.** Normal, sobre o cursor, pressionado e desabilitado. Se falta um, o componente não entra na tela.
5. **Tudo alcançável por teclado.** Foco visível, ordem de tabulação igual à ordem de leitura, `Enter` e `Espaço` acionam, `Esc` fecha o que abriu. Componente que só responde ao mouse é defeito de severidade 3.

## Tokens

### Cor

| Token | Valor | Uso |
|---|---|---|
| `fundo` | `#1B1F24` | barra superior, fundo de tela cheia |
| `superficie` | `#242A31` | cartão, aviso, painel |
| `controle` | `#2E3640` | botão secundário, trilho de barra |
| `borda` | `#FFFFFF` a 9% | contorno de cartão e de botão |
| `texto` | `#E8E6E1` | texto principal |
| `texto-fraco` | `#9AA3AE` | rótulo, unidade, texto de apoio |
| `texto-mudo` | `#5D646D` | rótulo de seção, texto desabilitado |
| `destaque` | `#D9A441` | ação principal, progresso, seleção |
| `ganho` | `#7FC06A` | número que sobe, sucesso |
| `perda` | `#C0392B` | número que cai, erro, guerra |

Contraste mínimo: 4,5 para 1 em texto normal e 3 para 1 em texto grande, medido sobre `superficie` e sobre `fundo`. `texto-mudo` só vale para rótulo de 11 px em caixa alta, nunca para conteúdo.

### Medida

| Token | Valor |
|---|---|
| raio de cartão | 10 |
| raio de botão e etiqueta | 6 |
| raio de barra | 2 |
| margem interna de cartão | 16 |
| margem interna de botão | 12 na horizontal |
| altura de botão | 34 (padrão), 44 (ação de rodapé) |
| altura de barra de recurso | 56 |
| tamanho de fonte | 11 rótulo, 13 apoio, 15 corpo, 17 título, 22 número grande |

## Os doze componentes

### 1. Botão

**Para quê:** disparar uma ação. Toda ação que muda estado passa por um botão, nunca por clique no mapa sem alternativa.

**Anatomia:** rótulo no imperativo, até 8 palavras, mais tecla de atalho opcional à direita.

**Estados:** normal, sobre o cursor (fundo 12% mais claro), pressionado (14% mais escuro), desabilitado (fundo `#292D33`, texto `texto-mudo`), foco (contorno de 1 px em `destaque`).

**Medida:** altura 34, raio 6, margem 12 na horizontal, distância 8 entre botões.

**Teclado:** `Tab` alcança, `Enter` e `Espaço` acionam, atalho de uma tecla funciona sem foco quando a tela não tem campo de texto.

**Tokens:** `destaque` para a ação principal (texto escuro `#14171A` sobre âmbar), `controle` para as demais com texto `texto`.

**Não faça:** dois botões principais na mesma tela; botão só com ícone; rótulo "Sim" ou "OK" sem o verbo da ação.

### 2. Cartão

**Para quê:** agrupar informação de um mesmo assunto: cartão da unidade, cartão de pesquisa, cartão de cidade.

**Anatomia:** título de 17 px, linha de apoio de 13 px, área de conteúdo, opcionalmente uma fileira de ações no rodapé.

**Estados:** fixo, com destaque quando a unidade a que se refere está selecionada, recolhido quando não há assunto (por exemplo, nenhuma unidade selecionada: o cartão some, não fica vazio).

**Medida:** largura 360 a 420, margem interna 16, raio 10, fundo `superficie` a 96%, borda 1 px.

**Teclado:** não recebe foco por si; os botões dentro dele recebem.

**Não faça:** cartão que cobre o centro do mapa; dois cartões abertos no mesmo canto; texto de mais de três linhas dentro do cartão.

### 3. Aba

**Para quê:** separar visões de um mesmo objeto, como as três abas do painel de cidade (visão geral, produção, compra).

**Anatomia:** fileira de rótulos de 15 px, um ativo, sublinhado de 2 px em `destaque` no ativo, contador opcional à direita do rótulo.

**Estados:** normal, ativa, sobre o cursor, desabilitada quando a visão não se aplica ainda.

**Medida:** altura 36, padding horizontal 14, sublinhado colado na base.

**Teclado:** setas esquerda e direita andam entre abas, `Home` e `End` vão para a primeira e a última, `Tab` sai da fileira para o conteúdo.

**Não faça:** mais de quatro abas; aba que esconde ação obrigatória; aba com rótulo de uma palavra ambígua ("Mais").

### 4. Barra de recurso

**Para quê:** mostrar o estado do império o tempo todo, sem exigir clique.

**Anatomia:** valor com ícone ou nome curto, delta por turno entre parênteses, cor por tipo. Ouro em `destaque`, ciência em azul claro, cultura em lilás, cidades em `texto-fraco`.

**Estados:** normal, alerta quando o valor fica negativo (número em `perda`, pulso de 1 s), e modo compacto em resolução menor que 1400 px de largura, onde o delta some e fica só o valor.

**Medida:** altura da barra 56, distância 18 entre recursos, fonte 15.

**Teclado:** a barra não recebe foco; passar o cursor mostra tooltip com a explicação da primeira menção.

**Não faça:** mais de seis recursos na barra; recurso que só aparece em tooltip; número sem delta quando o recurso é taxa.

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

**Anatomia:** trilho de 4 px e preenchimento na cor de significado, com número `atual / total` alinhado à direita e a unidade dada por extenso.

**Estados:** normal, concluído (preenchimento total em `ganho`), parado quando não há pesquisa escolhida (trilho vazio com o texto "escolha uma tecnologia").

**Medida:** altura 4, raio 2, largura do cartão menos 32.

**Teclado:** não interativo.

**Não faça:** barra sem número; barra que anima a cada quadro (anima só quando o valor muda); barra que começa a encher sem o jogador ter escolhido o alvo.

### 12. Aviso

**Para quê:** contar o que aconteceu no turno sem interromper o jogo. É a fila de notificação das telas T08 e do canto do mapa.

**Anatomia:** uma frase no passado, com número e unidade, fundo `superficie`, borda 1 px, canto arredondado 8, empilhado do topo para baixo no canto superior direito, no máximo quatro visíveis.

**Estados:** novo (entra no topo da pilha), em leitura, e descartado quando um quinto aviso chega (a pilha guarda quatro, o mais antigo sai). Agrupamento por repetição fica para quando a fila tiver contador de evento.

**Medida:** largura 544, margem 12, fonte 13, altura automática.

**Teclado:** a fila não recebe foco nesta versão. O aviso é informativo, não bloqueia o turno e não exige clique. Quando o aviso virar interativo, ele passa a seguir a regra 5.

**Não faça:** aviso que exige clique para o turno continuar; aviso com mais de 60 caracteres; aviso de evento que não aconteceu; mais de quatro na tela.

## O que fica de fora

Decisão, para não reabrir a cada tela:

1. **Janela modal empilhada.** No máximo uma sobreposição por vez. Fluxo que precisaria de duas é fluxo mal desenhado.
2. **Ícone sem rótulo em ação principal.** Ícone só existe como reforço de texto.
3. **Barra de rolagem com skin própria.** Usa a do motor, com cor de token.
4. **Gradiente e brilho animado.** O visual é plano com borda e sombra curta; brilho compete com o mapa.
5. **Fonte display.** Uma família só, com cinco tamanhos, como nos tokens.
6. **Tour automático obrigatório.** Tutorial é convite, não pedágio.
7. **Notificação que para o jogo.** Nada de modal de "turno concluído".
8. **Componente novo sem tela que o use.** Peça entra na biblioteca quando a segunda tela precisar dela, não antes.

## Como usar com agente

- A tela nova começa listando quais destes doze componentes ela usa e em que ordem. Componente que não está na lista não aparece na tela.
- O desenho da tela cita os tokens por nome, nunca por valor hex direto. Trocar a paleta passa a ser um lugar só.
- A revisão de tela confere, nesta ordem: os cinco estados do interativo, os múltiplos de 4 no espaço, o contraste, o teclado e o texto conforme `06-tom-de-voz.md`.
