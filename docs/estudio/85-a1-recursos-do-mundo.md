# 85: os recursos do mundo entram na conta

A1 das quatorze fatias da nota 83. Até aqui `data/sim/recursos.json` era dado sem
consumidor: a tabela existia, o esquema declarava, e nenhuma conta do jogo sabia que
um trigo existia embaixo de uma planície. Esta nota fecha a fatia e declara o preço.

## O que passou a existir

Doze recursos, sorteados da semente do mapa, com três tipos (bônus, luxo, estratégico),
três raridades e seis medidas de rendimento, sendo a sexta, comida, exclusiva de
recurso. Cada recurso tem terreno próprio e entra numa casa daquele terreno sem
encostar em outra cópia de si mesmo.

| recurso | tipo | terreno | raridade | rende |
|---|---|---|---|---|
| trigo | bônus | planície | comum | comida 1 |
| pedra | bônus | colina | comum | produção 1 |
| peixe | bônus | água | comum | ouro 1, comida 1 |
| veio de ouro | luxo | colina | incomum | ouro 1, felicidade 1 |
| prata | luxo | colina | incomum | ouro 2, felicidade 1 |
| gemas | luxo | floresta | incomum | ouro 1, cultura 1, felicidade 1 |
| especiarias | luxo | floresta | incomum | ouro 1, felicidade 1, comida 1 |
| marfim | luxo | campo | incomum | ouro 1, felicidade 1 |
| ferro | estratégico | colina | raro | produção 1 |
| cavalos | estratégico | campo | raro | produção 1 |
| carvão | estratégico | colina | raro | produção 2 |
| petróleo | estratégico | planície | raro | ouro 1, produção 1 |

`prata` e `gemas` saíram da montanha, porque montanha é o único terreno que não se
trabalha e um recurso ali seria dado morto. A regra de colocação mora em
`scripts/sim/recursos.gd` e não custou campo novo no esquema.

## Onde o recurso entra na conta

Pela mesma porta que a melhoria de terreno já usava: `scripts/sim/jogo.gd` monta o
mapa de extras de casa (`_extras_das_casas`) e `territorio.gd` soma esse delta à
renda da casa trabalhada. Casa com melhoria e recurso soma os dois, e é isso que faz
uma fazenda sobre trigo valer mais que uma fazenda sobre planície limpa.

Felicidade de luxo entra pela outra ponta: `_luxos_da_cidade` conta luxo distinto no
raio da cidade e cada um vale o que a ficha diz. Repetir o mesmo luxo não soma, e o
painel da cidade passou a receber a parcela `felicidade_luxos` ao lado de base,
edifícios e população.

Nada disso vira campo de save. A camada de recursos é derivada de `mapa.semente` e
sorteada na primeira leitura, então partida salva antes desta fatia continua abrindo,
com os mesmos recursos, sem migração.

## A prova

`tools/teste_recursos.gd`, 215 provas: contrato do módulo (métodos públicos, sem
`class_name`, sem relógio), tabela conferida ficha por ficha contra o que está escrito
acima, vocabulários fechados, contagem por raridade (816 casas dão 10 comuns, 7
incomuns e 4 raros, 81 no total), colocação (todo recurso aparece, nenhum em montanha,
nenhum par de cópias vizinhas, nenhum acima do próprio alvo), determinismo (mesma
semente devolve a mesma camada, semente vizinha devolve outra), rendimento na casa e
pureza (`mapa.assinatura()` não muda por consultar a camada).

A suíte pagou o próprio custo duas vezes, e as duas eram defeito de verdade:

1. `mapa.gerar()` limpava `catalogo_recursos` com `clear()`. Como esse dicionário podia
   ser o cache compartilhado do módulo, gerar um segundo mapa apagava a tabela debaixo
   do primeiro. Um dos mapas do teste ficou com zero fichas e o rendimento saiu zero em
   silêncio; agora `gerar()` atribui dicionário novo e `_preparar_recursos()` trabalha
   sobre cópia profunda.
2. A colocação montava a lista de candidatas e só depois marcava as casas. Duas
   candidatas vizinhas entre si passavam juntas no mesmo laço, e o teste contou quatro
   pares encostados. Agora a escolha é casa por casa contra o mapa já marcado.

## A trava de estado foi regravada de propósito

As vinte assinaturas de `tools/assinaturas_estado.txt` mudaram todas, porque renda de
casa e felicidade entram na conta da cidade desde o primeiro turno. A regravação não
foi à mão: `ferramentas/travar_estado.py` roda o medidor, confere a configuração
travada e só reescreve a tabela com `--motivo`, carimbando data e commit. Foi criado
nesta fatia justamente porque faltam treze regravações iguais a esta.

Motivo declarado na tabela: `A1: recurso rende na casa e luxo soma felicidade na
cidade`. Rodada de conferência depois da regravação: 20 pontos, 20 iguais, 0
divergente, `RESULTADO: ok`.

Tempo do turno, medido na mesma rodada de 200 turnos: p50 72,34 ms e p95 89,89 ms. A
medição anterior à fatia era p50 73,36 ms e p95 105,33 ms. O teto de 100 ms do p95
continua respeitado, e a queda vem do mesmo corte que já estava em curso, não do
recurso: o sorteio da camada acontece uma vez por mapa.

## A segunda trava, a da tabela dourada, também foi regravada

Há duas travas independentes, e a fatia mexeu nas duas. A de cima é a de estado, com
vinte assinaturas de 200 turnos. A outra é a tabela de equivalência da IA rival em
`build/assinaturas_base.txt`: 540 assinaturas (três sementes, três tamanhos, 60 turnos,
oponente Roma), conferidas por `tools/teste_ia.gd`. O recurso muda o rendimento da casa
desde o primeiro turno, então as 540 assinaturas mudaram e a suíte acusou 419
divergentes.

A regravação foi feita pelo caminho documentado, `tools/medir_turno.gd --golden`, e a
tabela nova ficou com as duas linhas de cabeçalho (`# travado em` e `# motivo`) mais as
540 linhas. Motivo declarado: `A1: recurso no mapa muda o rendimento da casa e a
producao da cidade`. Conferência depois: `equivalencia: assinatura conferida em 540
turnos de 540 da tabela, 0 divergentes`.

A primeira tentativa deu 180 chaves em vez de 540 porque o medidor só aceita tamanho
explícito no formato `24x18`; nome de tamanho (`pequeno`, `normal`, `grande`) é ignorado
em silêncio, e as três rodadas saíram no mesmo mapa. As três suítes que dependiam da
tabela (`sim`, `maravilhas` e `ia`) voltaram verdes depois da regravação, e a `sim`
também precisou de uma correção de prova de verdade, não de número novo: o progresso da
fila soma `producao_efetiva`, com o multiplicador de felicidade, e a prova comparava com
`producao_turno`, a base. A prova passou a ler a função que o jogo lê.

## A casca da fatia: cartão da casa e painel da cidade

O cartão que aparece no hover ganhou a linha do recurso, e ela é a segunda da seção de
RENDIMENTO: `Recurso: Trigo (Comida +1)`, ou `Especiarias (Felicidade +1)` no caso do
luxo, e `Sem recurso` quando a casa não tem. O texto vem de `tile_info.gd`, que recebe o
nome pronto e a renda do mapa; o cartão não consulta o mapa, então a classificação da
casa continua sendo função pura do contexto, e é isso que a suíte de inspeção prova.

O teto do cartão subiu de doze para treze linhas por causa disso. Com contexto completo,
três seções de três itens mais título e classe dão exatamente treze, que é o teto: o
cartão não cresce mais sem alguém decidir o que sai.

No painel da cidade a conta da felicidade ganhou a quarta parcela, `felicidade_luxos`, e
o detalhe passou a somar quatro em vez de três. A linha de informação do painel tem 378
px e já gasta 57 caracteres com população, felicidade e faixa; quatro parcelas não cabem
nela. Decisão: o painel continua escrevendo `População 4 · Felicidade 5 (contente)` e a
conta inteira mora na dica da linha, que é o idiom que o projeto já usa em quinze
rótulos. Mexer na largura do painel por causa de uma conta que o jogador confere uma vez
por partida seria caro do jeito errado.

## A dica da barra passou a encolher a fonte em vez de estourar

Com os números do topo mais largos (ouro, produção, ciência e cultura mudam de tamanho
conforme a partida avança), a caixa da dica perdeu espaço e o texto de duas linhas
passou a quebrar em quatro: a caixa ia a 86 px numa barra de 56. A correção não foi
encurtar a dica nem afrouxar a prova. `_reflow_da_barra()` agora encolhe a fonte da dica
de 13 para 12 px, o último tamanho de legenda que o projeto usa, até as duas linhas
caberes com folga de 4 px. Se nem em 12 couber, a prova geométrica fica vermelha de
propósito: aí a decisão é cortar atalho da dica ou redesenhar a barra, e isso não se
resolve em silêncio.

## O que fica para a fatia seguinte

O equilíbrio dos números acima é primeira versão: nenhuma partida longa foi jogada com
eles. A observação concreta que fica para o beta é a felicidade: `_luxos_da_cidade`
conta luxo distinto dentro do raio sem exigir que a casa seja trabalhada, e com
`FELICIDADE_BASE := 2` uma cidade de tamanho 1 que nasce sobre dois luxos chega a
felicidade 4 e vira `contente` no turno 1, com 25 por cento a mais de produção. Foi
exatamente isso que reprovou a suíte da simulação e obrigou a correção da prova. As
saídas são limitar os luxos que contam (por exemplo, no máximo dois) ou aceitar no alfa e
equilibrar no beta; a decisão é de balanceamento, não de código desta fatia.

A fatia A2 é a maravilha construível: `data/sim/maravilhas.json` já existe com as
fichas, e o que falta é o item de produção com pré-requisito de tecnologia e custo, uma
por mundo, efeito, pontos de Legado e a concorrência do rival pela mesma maravilha.
