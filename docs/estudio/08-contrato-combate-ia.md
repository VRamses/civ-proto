# Contrato de combate e da IA rival

Documento de integração do Sprint 3. Quem escreve `jogo.gd` e quem escreve `combate.gd` ou `ia_rival.gd`
combinam por aqui. Nome de função, campo e tipo neste arquivo são lei: se o código divergir, o código
está errado.

Regra de ouro: **os dois módulos novos são puros.** Não conhecem `jogo.gd`, não guardam estado, não
leem arquivo e não chamam `executar()`. Recebem dados, devolvem dados. É o que permite provar cada um
sozinho, sem abrir janela.

## 1. Combate (`scripts/sim/combate.gd`)

`extends RefCounted`, sem `class_name`, carregado por `preload`.

Constantes:

```
VIDA_MAX := 100
DANO_BASE := 50.0
DANO_MIN := 5
DANO_MAX := 100
CUSTO_POR_NIVEL := 20.0
```

Funções estáticas:

```
static func dano_de_ataque(forca_atacante: int, vida_atacante: int, forca_defensor: int) -> int
```

Fórmula, exata:

```
bruto := DANO_BASE * pow(2.0, float(forca_atacante - forca_defensor) / CUSTO_POR_NIVEL) * (0.5 + 0.5 * float(vida_atacante) / float(VIDA_MAX))
dano := clampi(int(round(bruto)), DANO_MIN, DANO_MAX)
```

Consequências que as provas precisam cobrir: força igual e vida cheia dá 50; um degrau de 20 de força
dobra ou corta o dano pela metade; unidade com metade da vida bate com 75% do dano; nunca sai abaixo de
5 nem acima de 100.

```
static func dano_de_retaliacao(forca_defensor: int, vida_defensor: int, forca_atacante: int) -> int
```

Mesma fórmula, com os papéis trocados. Retaliação só existe quando o defensor sobrevive ao ataque e a
unidade é de corpo a corpo (`alcance == 1`).

```
static func defesa_de_cidade(populacao: int) -> int
```

`6 + populacao`. É a força que a cidade usa para retaliar e para calcular o dano de quem a ataca.

```
static func vida_de_cidade(populacao: int) -> int
```

`200 + 50 * populacao`, com teto de 400. Cidade de população 1 nasce com 250 de vida: um guerreiro
sozinho (cerca de 52 de dano por golpe) precisa de cinco ataques, e a cidade faz 12 de dano por turno
em quem fica adjacente. Tomar cidade exige comboio, não um aventureiro.

```
static func dano_de_cidade(populacao: int) -> int
```

`10 + 2 * populacao`, com teto de 40. É o dano que a cidade faz, por turno, em cada unidade inimiga
adjacente. Não sofre retaliação.

```
static func resolver(ataque: Dictionary) -> Dictionary
```

`ataque` traz `{forca_atacante, vida_atacante, forca_defensor, vida_defensor, alcance, alvo_e_cidade}`.
Devolve:

```
{
  "dano_no_defensor": int,
  "dano_no_atacante": int,
  "defensor_morreu": bool,
  "atacante_morreu": bool,
}
```

Regras de `resolver`: o dano no defensor sai sempre; o dano no atacante só sai se o defensor não morreu,
se `alcance == 1` e se `alvo_e_cidade` for falso (cidade não é unidade e não troca golpe corpo a corpo,
ela usa `dano_de_cidade` no turno).

## 2. IA rival (`scripts/sim/ia_rival.gd`)

`extends RefCounted`, sem `class_name`, carregado por `preload`.

```
static func planejar(visao: Dictionary) -> Array
```

Devolve uma lista de comandos no formato que `jogo.gd.executar()` já aceita. `jogo.gd` aplica um por um
e **descarta em silêncio o que for recusado**; a IA não precisa validar tudo, mas quanto menos comando
inútil mandar, melhor a partida.

Comandos permitidos, e só estes:

```
{"tipo": "fundar",    "unidade": int}
{"tipo": "mover",     "unidade": int, "destino": Vector2i}
{"tipo": "atacar",    "unidade": int, "alvo": Vector2i}
{"tipo": "produzir",  "cidade": int, "item": String}
{"tipo": "melhorar",  "unidade": int, "melhoria": String}
{"tipo": "pesquisar", "jogador": int, "tecnologia": String}
```

Formato da `visao`, montado por `jogo.gd`, somente leitura:

```
{
  "dono": int,                      # sempre 1, o rival
  "turno": int,
  "largura": int,
  "altura": int,
  "grade": Dictionary,              # Vector2i -> {passavel, custo, agua, custo_navio, dono, tipo, melhoria, centro}
  "vizinhos": Dictionary,           # Vector2i -> Array de Vector2i, só os vizinhos passáveis
  "unidades": Array,                # {id, dono, tipo, classe, tile, movimentos, movimentos_max, vida, forca, alcance, obra_id, obra_casa}
  "cidades": Array,                 # {id, dono, tile, nome, populacao, vida, defesa, fila, felicidade}
  "producao_disponivel": Dictionary,# cidade_id (int) -> Array de {id, tipo, custo, classe, felicidade, defesa}
  "tecnologias": Array,             # ids de tecnologia disponíveis para pesquisa
  "tecnologias_concluidas": Array,  # ids das tecnologias que este dono já concluiu
  "pesquisa_atual": String,         # id da tecnologia em andamento, "" quando está vazia
  "melhorias": Dictionary,          # tabela de melhorias: id -> {id, nome, requer, turnos, onde, rendimento}
  "teto_unidades": int,             # teto de unidades do dono, 0 quando não há teto
  "tratado": bool,                  # tratado em vigor com este dono, e a IA dele não planeja ataque
  "vitoria_obras": Array,           # ids das obras da vitória por construção que ainda faltam
}
```

Campos da casa na `grade`: `dono` é o dono do território (`-1` quando não tem), `tipo` é o terreno do
`mapa`, `melhoria` é o id da melhoria já erguida ali (`""` quando a casa está limpa) e `centro` diz se ali
é centro de cidade. Esses quatro campos existem para a obra de terreno: são o estado da casa que a IA não
pode ler por conta própria.

`classe` só existe para item de tipo `unidade` (vem de `unidades.json`): `militar`, `civil` ou `naval`.
A IA não tem tabela de custo própria: ela decide com o `custo` que vem na visão.

Prioridade de decisão, nesta ordem, uma passada por turno:

1. **Cidade sem fila recebe `produzir`.** Cidade com `fila` preenchida nunca é reenfileirada, para o
   progresso não zerar. Se alguma unidade inimiga está a até 4 tiles da cidade, produz
   o militar mais barato disponível; senão, se ainda pode fundar cidade e não tem colono vivo, produz o
   item de id `colono`; senão produz o item mais barato que não esteja construído.
2. **Militar adjacente a inimigo ataca** quando `vida >= 60` ou quando o alvo tem vida menor que 40.
   Sempre ataca cidade inimiga com vida baixa, se estiver adjacente. "Vida baixa" é o mesmo limiar
   das unidades: menor que 40, comparado com o campo `vida` que a cidade traz na visão.
3. **Colono funda** quando está num tile sem cidade e sem unidade própria por perto e tem pelo menos um
   tile livre de raio 2 longe das cidades que já existem. Limite de 4 cidades por rival.
4. **Colono sem alvo** caminha para o tile passável mais distante das cidades existentes, com BFS pela
   `grade` respeitando `custo` e `movimentos`.
5. **Trabalhador em casa que aceita obra recebe `melhorar`**, e não anda no mesmo turno. Trabalhador com
   `obra_id` preenchido fica parado: sair da casa cancela a obra. Trabalhador em casa que não aceita obra
   não recebe ordem nenhuma e segue o passo 6, que é o caminho de antes.
6. **Militar sem inimigo por perto** caminha para a cidade inimiga mais próxima; se alguma própria cidade
   tem inimigo a até 3 tiles, volta para guarnecer a **mais próxima dele** entre as ameaçadas, não a
   primeira da lista.
7. **Civil que não é colono** (trabalhador, classe `civil`, força 0) não recebe `atacar`: recolhe para a
   própria cidade mais próxima, para não ficar sem ordem nenhuma.
8. **Pesquisa** só é mandada quando a tecnologia atual é vazia; caso contrário `jogo.gd` já escolhe.

Regras de casa no plano, válidas para todos os passos acima:

- Nenhuma ordem de `mover` aponta para tile ocupado por unidade, por cidade, nem para a casa do inimigo
  (entrar na casa do inimigo é `atacar`, não `mover`; `jogo.gd` recusa como "casa ocupada", e
  desde 10/12/2026 a recusa vale para ocupante de outro dono mesmo quando a peça é da outra família,
  porque militar e civil só dividem a casa quando são do mesmo dono).
- Duas ordens de `mover` do mesmo turno nunca apontam para a mesma casa: o filtro `_uma_casa_por_movimento`
  mantém a primeira e descarta a repetida, porque a segunda seria recusada pelo jogo.
- Colono só escolhe destino que passe por `_espaco_para_cidade`: nunca funda nem estaciona a menos de
  2 tiles de uma cidade existente.

### 2.1 Obra de terreno (`_melhorias`)

O motor só aceita `melhorar` na casa em que o trabalhador está: quem escolhe a casa é o jogador, não a
IA. Por isso o passo não procura casa no mapa, ele lê o estado da casa onde a peça está, e é isso que a
`grade` passou a carregar (`dono`, `tipo`, `melhoria`, `centro`), junto com `obra_id` na unidade,
`tecnologias_concluidas` e a tabela `melhorias`.

Decisão: trabalhador sem obra, em casa do próprio dono, que não é centro, sem melhoria e cujo terreno
aparece no `onde` de alguma melhoria cuja `requer` está vazia ou já concluída recebe
`{"tipo": "melhorar", "unidade": id, "melhoria": id}`. Entre as que cabem, vence a de menor `turnos`, e o
id desempata. Trabalhador com `obra_id` preenchido não recebe ordem nenhuma e não anda (sair da casa
cancela a obra); trabalhador em casa que não aceita obra segue para o passo de marcha, que é quem o leva
até uma casa de obra, como a subseção abaixo descreve.

A regra de onde cabe continua numa versão só, `MELHORIAS.pode_construir`. A IA não a reescreve: ela usa a
tabela e o estado da casa que a visão traz, e `tools/teste_ia.gd` compara as duas respostas em toda
combinação de melhoria, terreno, tecnologia e casa ocupada, então divergência vira falha de prova em vez
de ordem recusada na partida. Água e montanha não ficam de fora por lista na IA: elas não estão no `onde`
de melhoria nenhuma, e essa invariante é provada em `tools/teste_melhoria.gd`.

#### Produção e posicionamento: o rival constrói como o jogador

Decisão do dono: o rival constrói melhoria como o jogador. O passo de obra sozinho não entregava isso,
porque só agia quando o jogador por acaso deixava um trabalhador parado na casa certa. Duas peças
entraram, e nenhuma delas deixa duas peças disputarem a mesma casa:

- Produção (`_producao`): a cidade pede `trabalhador` quando existe casa de obra (casa do próprio dono,
  fora do centro, ainda limpa, cujo terreno e tecnologias concluídas aceitam alguma melhoria da tabela)
  e o dono está abaixo do teto. O passo entra depois do `colono` e antes do `_mais_barato(itens, "")`;
  cidade sob ameaça continua comprando militar primeiro.
- Teto, decisão do dono: um trabalhador por cidade com casa boa disponível, no máximo dois
  trabalhadores vivos. A visão não atribui casa a cidade, então o teto é `mini(cidades.size(), 2)`, e
  trabalhador vivo e trabalhador na fila de produção contam os dois. Sem a fila na conta cada cidade
  de fila vazia pedia o seu no mesmo turno: a sonda de 60 turnos mediu 5 vivos com teto de 2, o rival
  sem nenhum militar no fim e o jogador segurando a capital. Com a conta certa são 2 vivos.
- Posicionamento (`_marchas`): trabalhador sem obra e sem casa boa debaixo dos pés anda até a casa de
  obra mais próxima em vez de recolher para a cidade; sem casa boa no mapa, o destino continua a cidade
  própria mais próxima, que é o caminho de antes. O destino escolhido entra no mesmo dicionário de
  ocupação que `_marchas` já usa, então duas peças não recebem a mesma casa, e `_caminho_ate_casa`
  ignora a reserva só no tile de destino, para a primeira peça conseguir entrar nele. Chegar na casa
  liga a obra no turno seguinte, porque quem recebe obra não anda nesse turno.

Medição da mesma partida de 60 turnos (semente 20261205, mapa 34x24, o jogador funda no turno 1; sonda
temporária, apagada depois de medir):

| medida | antes (HEAD f8e5bf7) | depois |
|---|---|---|
| trabalhadores produzidos | 0 | 2 |
| turnos com obra em curso | 0 | 36, a primeira no turno 25 |
| melhorias no território do rival | 0 | 13 (11 fazenda, 2 serraria) |
| unidades do rival no fim | 8 batedores | 5 batedores e 2 trabalhadores |
| maior cidade do rival | pop 16, comida 25, produção 22 | pop 17, comida 28, produção 25 |

As quatro cidades fundadas terminam com comida 28/27/12/16 contra 25/18/8/11 e produção 25/20/13/8
contra 22/18/11/8. O desfecho militar desta sonda não muda: nos dois casos o rival toma a capital do
jogador no turno 57 e o jogador é eliminado. O que muda é o preço: 12 batedores fabricados antes, 9
batedores e 2 trabalhadores depois (guerreiro e colonos iguais nos dois), e o rival termina com
rendimento maior em toda cidade medida.

Fica de fora, e é escolha: mais de dois trabalhadores vivos, atribuir casa a cidade no teto (a visão
não tem essa informação) e levar a peça até uma casa que só fica boa depois de outra obra. O
trabalhador não abre caminho: ele anda pela casa que a visão já marca como aceitando obra.

Proibido nesta função, e a prova tem de cobrir: `randi`, `randf`, relógio, `print` e qualquer acesso a
`jogo`. A mesma `visao` tem de devolver a mesma lista, sempre.

## 3. Integração em `jogo.gd` (dono: lead)

Campos novos na unidade: `vida` (começa em `Combate.VIDA_MAX`), `forca` (vem de `unidades.json`),
`alcance` (vem de `unidades.json`, padrão 1).

Campo novo na cidade: `vida` (começa em `Combate.vida_de_cidade(populacao)`).

A `visao` da seção 2 é montada em `jogo.gd`: `grade` sai de `mapa`, e `vizinhos` sai da vizinhança de
hexágono que `mapa.gd` já resolve, filtrada por `passavel`. A IA não conhece a regra de vizinhança do
hexágono, de propósito: ela recebe a lista pronta e só faz BFS.

Divisão de responsabilidade no alcance: a IA mede distância em passos sobre `vizinhos` e não valida
alcance de ataque; quem decide se o golpe vale é `jogo.gd`, que usa a distância hexagonal da própria
`mapa`. As duas contas batem porque saem do mesmo mapa, então a IA pode errar o alvo que o comando só
é recusado e descartado, sem corromper o estado.

Comando novo: `{"tipo": "atacar", "unidade": id, "alvo": Vector2i}`. A unidade tem de ter `movimentos > 0`
e o alvo tem de estar a até `alcance` tiles. Consome 1 movimento. Recusas: `"sem movimento"`,
`"alvo fora de alcance"`, `"alvo invalido"`, `"unidade civil nao ataca"`.

Regra de casa do movimento: `mover` recusa destino ocupado por unidade ou por cidade de outro dono com o
motivo `"casa ocupada"`, e o estado não muda (nem movimento gasto, nem posição). Entrar na casa do inimigo
é só por `atacar`; quando o ataque mata o defensor, o atacante ocupa o tile, e quando o ataque toma a
cidade no corpo a corpo, a cidade muda de dono. Unidade produzida nasce com o `movimento` do catálogo
(`data/sim/unidades.json`), não com um valor fixo.

Funções de leitura novas, que o HUD vai consumir:

```
func estado_partida() -> Dictionary   # {"fase": "jogando"|"vitoria"|"derrota", "motivo": String}
func previsao_ataque(unidade_id: int, alvo: Vector2i) -> Dictionary
```

`previsao_ataque` devolve `{"ok": bool, "motivo": String, "dano_no_alvo": int, "dano_no_atacante": int,
"mata": bool}` e usa **a mesma** função `Combate.resolver` que aplica o ataque, para o número mostrado
antes do clique não poder divergir do resultado. Cidade não entra em `mata` quando o ataque não pode
tomá-la: `mata` só é verdadeiro para unidade que morre ou para cidade que será capturada, isto é, ataque
de corpo a corpo (`alcance == 1`) a um tile de distância.

Eliminação: um jogador sem cidade e sem unidade é eliminado no fim do turno. Rival eliminado dá
`vitoria`; jogador 0 eliminado dá `derrota`.

Limite de turnos: a partida é decidida em no máximo 300 turnos (`TURNO_LIMITE`). Passado o limite sem
eliminação, a fase é `derrota`, com motivo dizendo que o limite acabou sem vitória. É regra de brinquedo
para a partida não ficar aberta para sempre, e não vitória por pontuação: pontuação não existe ainda.
