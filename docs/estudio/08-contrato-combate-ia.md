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
{"tipo": "pesquisar", "jogador": int, "tecnologia": String}
```

Formato da `visao`, montado por `jogo.gd`, somente leitura:

```
{
  "dono": int,                      # sempre 1, o rival
  "turno": int,
  "largura": int,
  "altura": int,
  "grade": Dictionary,              # Vector2i -> {"passavel": bool, "custo": int}
  "vizinhos": Dictionary,           # Vector2i -> Array de Vector2i, só os vizinhos passáveis
  "unidades": Array,                # {id, dono, tipo, classe, tile, movimentos, movimentos_max, vida, forca, alcance}
  "cidades": Array,                 # {id, dono, tile, nome, populacao, vida, defesa, fila}
  "producao_disponivel": Dictionary,# cidade_id (int) -> Array de {id, tipo, custo, classe}
  "tecnologias": Array,             # ids de tecnologia disponíveis para pesquisa
  "pesquisa_atual": String,         # id da tecnologia em andamento, "" quando está vazia
}
```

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
5. **Militar sem inimigo por perto** caminha para a cidade inimiga mais próxima; se alguma própria cidade
   tem inimigo a até 3 tiles, volta para guarnecer a **mais próxima dele** entre as ameaçadas, não a
   primeira da lista.
6. **Civil que não é colono** (trabalhador, classe `civil`, força 0) não recebe `atacar`: recolhe para a
   própria cidade mais próxima, para não ficar sem ordem nenhuma.
7. **Pesquisa** só é mandada quando a tecnologia atual é vazia; caso contrário `jogo.gd` já escolhe.

Regras de casa no plano, válidas para todos os passos acima:

- Nenhuma ordem de `mover` aponta para tile ocupado por unidade, por cidade, nem para a casa do inimigo
  (entrar na casa do inimigo é `atacar`, não `mover`; `jogo.gd` recusa como "casa ocupada").
- Duas ordens de `mover` do mesmo turno nunca apontam para a mesma casa: o filtro `_uma_casa_por_movimento`
  mantém a primeira e descarta a repetida, porque a segunda seria recusada pelo jogo.
- Colono só escolhe destino que passe por `_espaco_para_cidade`: nunca funda nem estaciona a menos de
  2 tiles de uma cidade existente.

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
