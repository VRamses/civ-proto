# Contrato da fase 5: tile, território, fronteira e save 2

Este documento é a combinação de trabalho da fase 5, escrita em 02/12/2026, antes de o código
existir. Nome de função, campo e tipo aqui são lei: se o código divergir, o código está errado e
quem escreveu conserta. É o mesmo papel que `08-contrato-combate-ia.md` cumpriu na fase do combate.

Estado do projeto na escrita: 746 provas verdes (659 de script, 87 de cena), 24 edifícios, 20
unidades e 30 tecnologias em uso, conteúdo da v1 integrado conforme `16-conteudo-integrado.md`.

## 1. O que o jogador vê quando a fase fecha

1. A cidade deixa de render um número fixo: cada casa ao redor dela vale comida, produção, ouro,
   ciência ou cultura conforme o terreno, e a cidade trabalha tantas casas quantos habitantes tem.
2. O mapa mostra de quem é cada casa, com a fronteira desenhada na cor do dono.
3. Cultura acumulada expande a fronteira sozinha; ouro compra uma casa vizinha na hora.
4. Clicar numa casa (tecla `I`) abre um painel que diz o terreno, o rendimento, de quem é e quanto
   custa comprar, quando comprar é possível.

## 2. Camada pura: `scripts/sim/territorio.gd`

Funções puras, sem nó de cena, sem arquivo, sem sorteio e sem relógio, no mesmo espírito de
`scripts/sim/mapa.gd` e `scripts/sim/combate.gd`. Carregada por
`const TERRITORIO := preload("res://scripts/sim/territorio.gd")`.

| Função | Devolve |
|---|---|
| `rendimento_do_tile(tipo: String) -> Dictionary` | sempre as cinco chaves `comida`, `producao`, `ouro`, `ciencia`, `cultura`, todas `int`; tipo vazio ou desconhecido devolve tudo zero |
| `tiles_do_raio(centro: Vector2i, raio: int) -> Array` | casas hexagonais dentro do raio, incluindo o centro, ordenadas por `y` e depois por `x`; raio 1 dá 7, raio 2 dá 19, raio 3 dá 37 |
| `tiles_validos(mapa, centro: Vector2i, raio: int) -> Array` | o mesmo conjunto filtrado por `mapa.existe(p)`, mesma ordem |
| `melhor_conjunto(mapa, centro: Vector2i, raio: int, quantos: int) -> Array` | as `quantos` casas de maior valor, sem repetir, com desempate por comida, produção, ouro, ciência, cultura e, por último, a ordem de `tiles_do_raio` |
| `rendimento_da_cidade(mapa, centro: Vector2i, raio: int, populacao: int) -> Dictionary` | soma das casas de `melhor_conjunto(..., populacao + 1)`, porque o centro conta como casa trabalhada de graça |
| `custo_de_compra_de_tile(tiles_ja_possuidos: int) -> int` | ouro necessário para comprar a próxima casa, estritamente crescente, nunca zero nem negativo |
| `custo_de_expansao_de_cultura(tiles_ja_possuidos: int) -> int` | cultura necessária para a próxima expansão, crescente, com a primeira expansão mais barata que a terceira |

A tabela de rendimento por terreno fica em comentário no topo do arquivo, uma linha por tipo, com
a justificativa em uma frase. Os números entram no jogo e passam a ser a fonte da verdade: quem
quiser mudar balanceamento mexe no módulo, não em `jogo.gd`.

## 3. Estado novo na simulação (`scripts/sim/jogo.gd`)

Cada cidade ganha três campos, e nada mais:

| Campo | Tipo | Papel |
|---|---|---|
| `tiles` | `Array` de `Vector2i` | todas as casas daquela cidade, começando pelas 7 do raio 1 |
| `raio` | `int` | maior raio já alcançado, para o desenho e para o limite de compra |
| `cultura_gasta` | `int` | cultura já convertida em expansão, para o custo seguinte ser calculado sem depender de quando a cidade foi fundada |

O jogador continua com um só `cultura` e um só `ouro` na barra: `cultura_gasta` da cidade é
contabilidade interna. `rendimento(dono)` deixa de somar cidade por cidade com número fixo e passa
a somar `TERRITORIO.rendimento_da_cidade(...)` das cidades daquele dono, mantendo os bônus de
edifício que já existem em `_rendimento_do_edificio`. A produção da cidade segue a mesma troca, em
`producao_turno`.

Funções novas em `jogo.gd`, com estes nomes:

- `dono_do_tile(p: Vector2i) -> int`: id do dono da casa, ou -1 se nenhuma cidade a possui.
- `cidade_do_tile(p: Vector2i) -> int`: id da cidade dona, ou -1.
- `comprar_tile(cidade_id: int, p: Vector2i) -> Dictionary`: comando novo de verdade, com o mesmo
  formato de retorno dos outros (`{"ok": bool, "motivo": String}`), aceito por `executar` como
  `{"tipo": "comprar_tile", "cidade": id, "alvo": [x, y], "jogador": dono}`.
- `expandir_fronteiras(dono: int) -> Array`: roda dentro de `avancar_turno`, devolve os avisos de
  expansão, sem cobrar cultura que o jogador não tem.

## 4. Regras numeradas

1. Cidade fundada nasce com `raio` 1, `tiles` igual a `TERRITORIO.tiles_validos(mapa, centro, 1)` e
   `cultura_gasta` zero.
2. Casa que já pertence a uma cidade nunca entra em outra, nem por expansão nem por compra.
3. Expansão por cultura: quando `cultura >= custo_de_expansao_de_cultura(tiles.size())`, a cidade
   pega a melhor casa ainda livre encostada no território atual, cobra a cultura do jogador e
   recomeça a contagem. Uma expansão por turno por cidade.
4. Compra por ouro: só casa encostada no território da cidade e livre, nunca a casa de outra
   cidade; custa `custo_de_compra_de_tile(tiles.size())` do ouro do jogador.
5. Água e montanha podem ser território, mas rendem o que a tabela diz, que é zero em comida e
   produção: a fronteira não transforma montanha em terra boa.
6. Rendimento da cidade com população 1 é o do centro mais a melhor casa disponível. Crescer
   população aumenta o número de casas trabalhadas, e a prova disso é comparação de rendimento, não
   leitura de código.
7. Fundar cidade cujo raio 1 encosta em território de outra cidade continua permitido nesta fase:
   a casa disputada fica com quem chegou primeiro, e a nova cidade fica com as livres. Não existe
   regra de distância mínima, e essa decisão já está registrada em `07-testes.md`.
8. Nenhuma dessas regras usa sorteio, e duas partidas com a mesma semente e os mesmos comandos
   terminam com a mesma assinatura, como hoje.

## 5. Save versão 2

O retrato passa a carregar, por cidade, `tiles`, `raio` e `cultura_gasta`; o resto do retrato fica
igual. `tools/teste_salvar.gd` cobre quatro coisas novas: ida e volta com fronteira preservada,
assinatura igual antes e depois de recarregar, arquivo da versão 1 ainda abre (migração) e arquivo
da versão 2 com campo faltando é recusado com motivo em vez de estourar. Um arquivo de versão 1
carregado reconstrói `tiles` como `tiles_validos(mapa, centro, 1)`, isto é, aceita o que sabia e não
inventa território.

## 6. Interface

**Painel da casa.** Tecla `I` abre e fecha o painel da casa onde o ponteiro do mouse está, no mesmo
padrão dos painéis que já existem: qualquer tecla que abre também fecha, Esc fecha antes de tudo, e
o painel não bloqueia o clique no mapa. Ele mostra terreno, as cinco linhas de rendimento, o dono
(nome da cidade e do jogador, ou "sem dono") e, quando a casa é comprável, o preço e um botão que
manda `comprar_tile` pela simulação. Sem cidade própria adjacente, o painel diz o motivo na linha do
botão em vez de esconder o botão.

**Fronteira.** Um arquivo novo, `scripts/fronteira3d.gd`, desenha as arestas entre casas de donos
diferentes como faixas finas em `SurfaceTool`, na cor do dono, apoiadas no topo do hexágono e
levemente acima dele, para não brigar com o terreno. A câmera é fixa e isométrica, então não há
desenho dependente de ângulo: a faixa é a mesma aresta do hexágono, deslocada para fora. Interface:
`construir(pai: Node3D, jogo, grade) -> void` e `atualizar(jogo) -> void`. Nada de shader novo nesta
fase; cor sólida com material próprio e sem emissão.

**Regra de quadro.** Com 816 casas no mapa e a fronteira desenhada, a cena parada tem de continuar
nos 60 fps com vsync medidos hoje por `--bench`. Se a primeira versão derrubar o quadro, o desenho
vira malha única reconstruída só quando a fronteira muda, e não todo quadro.

## 7. Provas obrigatórias da fase

| Onde | O que prova |
|---|---|
| `tools/teste_territorio.gd` | o módulo puro: contagem de casas, ordem determinística, escolha das melhores casas, soma de rendimento, curvas de custo, pureza |
| `tools/teste_sim.gd` | fundar cria as 7 casas, expansão por cultura cobra e entrega uma casa, compra tira ouro e recusa em casa ocupada, casa de outra cidade nunca entra, assinatura estável |
| `tools/teste_cidade.gd` | rendimento da cidade cresce com população e com terreno melhor; edifício continua somando em cima do tile |
| `tools/teste_salvar.gd` | versão 2 ida e volta, migração da versão 1, recusa de campo faltando |
| `--autotest` | tecla `I` abre e fecha o painel da casa, o painel mostra o rendimento certo da casa sob o ponteiro, o botão de compra manda o comando pela simulação, a fronteira desenha nos tiles esperados |

## 8. O que não entra nesta fase

Névoa de guerra, estradas, recursos por casa, maravilhas, distrito, trabalhador construindo melhoria
de tile, animação de cultura estourando fronteira, e qualquer mudança na câmera. Cada um desses
tem linha própria em `05-backlog.md`.

## 9. Riscos e o que derruba a fase

1. **Fronteira retrabalhada do zero.** Se a malha por aresta não ficar legível com o terreno
   inclinado, a fase não fecha com gambiarra: o protótipo é uma casa só, aprovado antes de
   generalizar para o mapa.
2. **Rendimento quebrando o balanceamento.** Cidade trabalhando tile rende mais que hoje; a partida
   de 60 turnos de `teste_partida.gd` é o termômetro. Se o rival passar a vencer sempre antes do
   turno 30, o ajuste é na tabela do módulo, não em regra nova.
3. **Save quebrando partida salva.** A migração da versão 1 é obrigatória e provada; sem ela, a
   fase não entra.
4. **HUD com quatro painéis concorrentes.** A regra continua a mesma: cada tecla abre e fecha o seu,
   Esc fecha o de cima, e nenhum deles engole clique do mapa.

## 10. Registro de fechamento

A fase fechou com 1204 provas verdes: 1092 de script e 112 de cena. O que saiu diferente do combinado
acima está aqui, com o motivo, para o próximo contrato não herdar a diferença sem saber.

**Rendimento com piso por cidade (muda a seção 3).** `jogo.gd` soma o rendimento das casas trabalhadas e
depois garante piso 1 em cada moeda, mais piso 1 de comida. A tabela pura de terreno não dá ciência em
lugar nenhum e só dá ouro em água, então sem piso uma cidade cercada de terra congelaria pesquisa,
crescimento e cultura, e o jogo travaria no turno 20 em vez de ficar mais lento. O piso é da cidade, não
da casa: casa continua rendendo o que a tabela diz, e é isso que `tools/teste_cidade.gd` prova nos dois
sentidos, com e sem piso.

**Assinatura da fronteira 3D (muda a seção 6).** `scripts/fronteira3d.gd` é `RefCounted`, não nó: quem
guarda é `main.gd`, num `var fronteira`, e o nó que desenha é criado por `construir(pai, grade)`. A forma
do contrato, `construir(pai, jogo, grade)`, também é aceita, e `atualizar(jogo, grade := null)` funciona
com um ou dois argumentos. A malha usa faixa de `0.07 * R` de largura, deslocada `0.02` acima do topo do
hexágono, uma aresta por par de casas vizinhas de donos diferentes, incluindo a borda externa do
território, que é o que dá a sensação de fronteira desenhada no mapa e não de contorno solto.

**Reconstrução por digital, não por quadro (cumpre a regra de quadro).** A malha só é refeita quando a
posse muda. `main.gd` guarda `_fronteira_digital`, uma string com id, dono, número de casas e soma das
coordenadas de cada cidade; carregar partida que troca as casas mantendo a contagem também muda a digital,
então a malha não fica velha. `--bench` com a fronteira ligada deu 60 fps estáveis depois do primeiro
segundo (o primeiro mede 50 por causa do aquecimento de shader).

**Recorte das casas visíveis.** Com uma cidade, a malha tem só as 7 casas do raio 1 e a borda delas com o
resto do mapa: 15 arestas, 90 vértices. Cresce linear com o número de arestas, não com o mapa, então o
custo de mapa cheio é da ordem de milhares de vértices, não de milhões.

**Painel da casa ocupa o canto da pesquisa (muda a seção 6).** A tela tem 1600 de largura e o cartão de
pesquisa mora em `16, 72` com 360 de largura. O painel da casa usa o mesmo canto e a mesma largura, senão
o cartão de pesquisa apareceria cortado na borda do painel. Ele fecha cidade e tecnologia ao abrir, e Esc
fecha na ordem tecnologia, cidade, casa.

**Provas da fase.** `tools/teste_territorio.gd` 76, `tools/teste_fronteira.gd` 58, `tools/teste_salvar.gd`
183, `tools/teste_sim.gd` 220, `tools/teste_cidade.gd` 178, `--autotest` 112 (16 do painel da casa, 8 da
fronteira 3D, o resto das fases anteriores). Nenhuma suíte perdeu prova.
