# Eureka e desconto por pré-requisito

> **Pesquisa e ensaio feitos em 07/12/2026.** Repositório `VRamses/civ-proto`, branch `main`,
> no commit `dcdb3c6`.
>
> **O que esta rodada entrega:** a regra do desconto por pré-requisito, pura e provada, mais o
> ensaio em cinco tecnologias do catálogo, uma por era. A regra lê as tecnologias concluídas e
> não grava estado novo, então o save continua na versão 5.
>
> **O que esta rodada não entrega:** a ligação na simulação (`jogo.gd`) e no desenho do nó
> (`main.gd`), que ficaram fora do escopo combinado e estão na seção 4 como gancho pronto; e o
> Eureka, que a seção 6 propõe sem implementar. A seção 5 corrige uma atribuição do pedido: o
> Civ V não tem Eureka nem desconto por pré-requisito, e o texto mostra o que foi conferido nos
> arquivos do jogo instalado.

## 1. Como o custo funcionava antes do desconto

O custo de pesquisa é uma coluna fixa do catálogo. `data/sim/tecnologias.json` traz `"custo"` por
tecnologia, `jogo.custo_pesquisa()` devolvia essa coluna (`scripts/sim/jogo.gd:1139`) e quatro
lugares leem o mesmo número:

- o cartão do painel, `scripts/hud.gd:1988`, que escreve "X / Y   ·   N prontas";
- o cabeçalho da tela de tecnologia, `scripts/main.gd:2342`, que escreve "X de Y acumulados";
- o rótulo de cada nó, `scripts/main.gd:2464`, que escreve "Custo Y · N turnos";
- a virada de turno, `scripts/sim/jogo.gd:2866`, que é quem cobra de verdade, subtraindo o custo
  do acumulado.

Existem dois carregadores do mesmo JSON: `Tecnologias.carregar()` em
`scripts/sim/tecnologias.gd:39`, que é o módulo puro usado pela tela, e
`jogo._carregar_tecnologias()` em `scripts/sim/jogo.gd:3198`, que monta o dicionário da
simulação com as próprias mãos. Quem mexer no catálogo precisa mexer nos dois, senão a tela e a
cobrança divergem em silêncio (seção 4).

O que já era derivado antes era só o tempo que falta: `ceil((custo - acumulado) / ciência)`. Agora o
custo também é derivado do que o jogador conhece, e os quatro leitores da lista acima passaram a
receber o preço com desconto sem mudar de contrato: o cartão e o cabeçalho continuam chamando
`custo_pesquisa()` com um argumento, e a virada de turno passa o dono.

## 2. A regra implementada

Cada tecnologia pode declarar no JSON o campo opcional `"desconto_por_requisito"`, inteiro de 0 a
100. Quando pelo menos um dos ids da lista `"requer"` já está em `concluidas`, o preço passa a ser

    preco = piso(custo * (100 - desconto) / 100), com piso de 1

e sem pré-requisito conhecido o preço é o custo cheio do catálogo. Quatro detalhes que a
implementação fixa:

1. **O desconto é um só.** Não é por pré-requisito conhecido: Colônia Orbital tem dois
   (`viagem_espacial` e `biotecnologia`) e paga os mesmos 10 por cento com um ou com os dois na mão.
   Dois pré-requisitos não descontam duas vezes.
2. **Arredonda para baixo**, pela divisão inteira, e nunca desce abaixo de 1. Escrita com 10 por
   cento dá 40,5 e vira 40; Cerâmica dá 31,5 e vira 31.
3. **É derivado, não estado.** A função recebe a lista de concluídas e devolve o número. Não
   altera o dicionário do catálogo, não altera a lista recebida, não cria campo no save e não
   muda o hash da partida.
4. **Sem o campo, nada muda.** Nó que não declara, ou que declara 0, devolve exatamente o custo do
   catálogo, com ou sem pré-requisito conhecido. É o caso das três raízes da era Antiga, que não têm
   pré-requisito nenhum e por isso não declaram desconto.

Código em `scripts/sim/tecnologias.gd`:

| linha | o que é |
|---|---|
| 41 | `carregar()` lê o campo de cada nó e prende entre 0 e 100, com padrão 0 (`:77`) |
| 154 | `desconto_de(no)` devolve o desconto do nó, preso e com padrão |
| 164 | `custo_com_desconto(tecno, tec_id, conhecidas)` devolve o preço do turno |

### 2.1 A decisão do dono: 10 por cento em todo nó com pré-requisito

O dono escolheu em 08/12/2026 a opção "10% por nó de pré-requisito", apresentada a ele com a economia
de 9,94 por cento da árvore. O código implementa essa leitura: **todo nó que declara `"requer"`
declara também `"desconto_por_requisito": 10`**, e os três nós sem pré-requisito (Agricultura,
Mineração e Pastoreio) não declaram nada. São 45 dos 48 nós, 36 deles com dois pré-requisitos.

| era | nós | custo cheio | pago com 10 por cento | economia | parte da era |
|---|---:|---:|---:|---:|---:|
| Antiga | 6 | 210 | 195 | 15 | 7,1 por cento |
| Clássica | 6 | 627 | 562 | 65 | 10,4 por cento |
| Medieval | 6 | 1.133 | 1.019 | 114 | 10,1 por cento |
| Renascentista | 6 | 2.030 | 1.826 | 204 | 10,0 por cento |
| Industrial | 6 | 3.210 | 2.888 | 322 | 10,0 por cento |
| Moderna | 6 | 4.620 | 4.156 | 464 | 10,0 por cento |
| Contemporânea | 6 | 6.495 | 5.845 | 650 | 10,0 por cento |
| Futuro | 6 | 8.555 | 7.699 | 856 | 10,0 por cento |
| **total** | **48** | **26.880** | **24.190** | **2.690** | **10,01 por cento** |

A Antiga é a única era fora dos dez por cento, porque metade dos nós dela não tem pré-requisito. Nas
outras sete a economia é quase exatamente um décimo, que é o que a regra promete.

A outra leitura de "10 por cento por nó de pré-requisito" seria multiplicar o desconto pelo número de
pré-requisitos: como 36 nós têm dois, a economia subiria para 5.274, ou 19,62 por cento. Não é o que
está no código, e a seção 9 mostra as duas contas lado a lado.

A taxa de 9,94 por cento que o dono viu na opção veio de um ensaio com cinco nós. Com o campo em
todos os nós que têm pré-requisito, a medida final é 10,01 por cento: a diferença é de sete
centésimos, não muda a decisão, e fica registrada aqui para a conta bater com o que foi prometido.

## 3. A prova

Suíte `tools/teste_pesquisa.gd`, com `--quit-after 900` e sem `--quit`, que mata o motor no primeiro
quadro:

    provas: 192 | falhas: 0
    TESTE DE PESQUISA OK

O que as provas do desconto medem:

| prova | onde | o que mede |
|---|---|---|
| a conta no catálogo | `_conferir_desconto_por_requisito()`, `:434` | Cerâmica 35 sem Agricultura e 31 com, Escrita 40, e a conta é `35 * 90 / 100` |
| nó sem o campo | o mesmo bloco | Agricultura, Mineração e Pastoreio custam a coluna do JSON com e sem pré-requisito conhecido |
| o desconto não acumula | o mesmo bloco | pré-requisito repetido, nó com dois pré-requisitos, duas consultas seguidas e a lista de conhecidas intacta depois da chamada |
| o painel cobra o que mostra | `_conferir_painel_do_desconto()`, `:553` | o cabeçalho escreve `jogo.custo_pesquisa()`, o nó escreve o custo com desconto e a virada de turno fecha nesse preço |
| a simulação cobra o mesmo | `_conferir_custo_restante()`, `:417` | Cerâmica custa 35 antes de Agricultura e 31 depois, com a concluída conferida na lista |

As demais provas do bloco fecham o cerco: piso de 1 com desconto de 100 por cento, campo acima de 100
preso em 100, campo negativo valendo zero, id inexistente custando 0 e a versão do save.

O contrato de cancelamento, que a mesma rodada entregou, tem provas próprias em
`_conferir_cancelar()`, `:933`: o botão do rodapé aparece só com pesquisa em andamento, o clique
emite o sinal, cancelar guarda a sobra no nó e zera o acumulado, trocar de nó não perde sobra de
nenhum dos dois lados e o mapa `progresso` vai e volta pelo save na versão 6.

O que a prova não mede: o ritmo das eras. Ela mostra o preço caindo no nó e o turno fechando nesse
preço; não joga a árvore inteira para ver quanto tempo a partida ganha, que continua sendo a
pendência 5.

## 4. O gancho para o jogador ver o desconto

Três arquivos, quatro hunks. **Aplicados na madrugada de 08/12 pela revisão do lead**, depois que o
agente fechou a regra: a suíte de pesquisa foi de 147 para 148 provas por causa de uma prova nova
que lê `jogo.custo_pesquisa()` antes e depois do pré-requisito, e o validador saiu de cinco avisos
para zero.

**`scripts/sim/jogo.gd`**, no carregador próprio (depois da linha 3214), senão o campo não chega no
dicionário da simulação e `custo_com_desconto()` devolve sempre o custo cheio:

```gdscript
			"desconto_por_requisito": clampi(int(item.get("desconto_por_requisito", 0)), 0, 100),
```

**`scripts/sim/jogo.gd:1139`**, delegando a conta para o módulo puro:

```gdscript
func custo_pesquisa(tec_id: String, dono: int = 0) -> int:
	return TecnologiasScript.custo_com_desconto(tecnologias, tec_id,
		tecnologias_concluidas(dono))
```

com o preload junto das constantes, por volta da linha 14:

```gdscript
const TecnologiasScript := preload("res://scripts/sim/tecnologias.gd")
```

O parâmetro `dono` tem padrão 0 de propósito: `hud.gd:1988`, `main.gd:2342` e `main.gd:6559`
continuam chamando como chamam hoje, e o painel desenha o jogador humano. Mas a virada de turno
tem de passar o dono, senão o desconto de um jogador vaza para o outro no mesmo computador:

**`scripts/sim/jogo.gd:2866`**:

```gdscript
				var custo := custo_pesquisa(atual, dono)
```

**`scripts/main.gd:2464`**, o custo do nó, que hoje lê a coluna crua:

```gdscript
		"custo": TecnologiasScript.custo_com_desconto(tecno, tec_id, concluidas),
```

`main.gd` já tem `TecnologiasScript` preloaded na linha 12, e `_no_da_arvore()` já recebe `tecno`
e `concluidas`, então essa linha não pede mais nada.

**`data/schema/v2.json`**, no bloco `tecnologia`, depois de `"requer"`, para o validador não
reclamar do campo novo:

```json
        "desconto_por_requisito": { "tipo": "inteiro", "min": 0, "max": 100 },
```

Sem essa linha `tools/validar.gd` imprime "campo desconhecido" para cada uma das cinco, mas é
aviso, não erro: a saída continua 0. Medido nesta rodada, com o validador rodando sobre o
catálogo atual:

    AVISO tecnologia navegacao: campo desconhecido "desconto_por_requisito"
    AVISO tecnologia mecanica: campo desconhecido "desconto_por_requisito"
    AVISO tecnologia ferrovia: campo desconhecido "desconto_por_requisito"
    AVISO tecnologia satelite: campo desconhecido "desconto_por_requisito"
    AVISO tecnologia colonia_orbital: campo desconhecido "desconto_por_requisito"
    RESULTADO: ok, 5 aviso(s)

Depois do gancho, a suíte continua passando sem edição: as provas leem `jogo.custo_pesquisa()`,
não escrevem o número.

## 5. Eureka: o que o Civ V tem de verdade

O pedido atribui o Eureka ao Civ V. Conferindo os arquivos do jogo instalado nesta máquina (Steam,
app 8930), pasta `Assets`:

- a palavra "Eureka" aparece **uma vez** nos arquivos `.xml` e `.lua` do `Assets` inteiro, e não é
  mecânica: é a fala do cientista na Civilopedia do laboratório de pesquisa
  (`Gameplay\XML\NewText\EN_US\CIV5GameTextInfos_Civilopedia.xml`, linha 2057). Em `Assets\UI` e
  em `Gameplay\XML\Technologies` (incluindo a cópia do Expansion2), zero ocorrências;
- a tabela de tecnologias do Civ V (`CIV5Technologies.xml`) tem colunas de `Cost`, `Era` e
  pré-requisitos, e **nenhuma coluna de condição cumprida ou de progresso instantâneo**;
- o mecanismo mais próximo no Civ V é o Acordo de Pesquisa, que tem prazo de 20 turnos
  (`GlobalDefines.xml:505`, `RESEARCH_AGREEMENT_TIMER`) e um modificador global zerado
  (`:667`, `RESEARCH_AGREEMENT_MOD`). O tamanho do empurrão fica no código do jogo, não no XML.

Conclusão: **Eureka é nome do Civ VI**, onde cada tecnologia declara uma condição e cumpri-la dá
um pedaço do progresso. No Civ V o custo é fixo e o atalho é o acordo de pesquisa. O desconto por
pré-requisito que esta rodada implementou também não é regra do Civ V: é regra nossa, e o texto
acima serve para não vendê-la como cópia. Continuamos sem os arquivos do Civ VI nesta máquina,
então percentual e condições do Eureka de lá não foram medidos, e a proposta abaixo é nossa.

## 6. Proposta de Eureka (não implementada)

A ideia: cada tecnologia pode declarar no JSON uma condição de feito e um percentual de progresso.
Cumprida a condição pela primeira vez, o jogador ganha aquele pedaço do custo na hora, uma vez por
tecnologia. Exemplo de dado:

```json
  {"id":"ferrovia","nome":"Ferrovia","era":"industrial","custo":470,"requer":["maquina_a_vapor","banca"],"desconto_por_requisito":15,"eureka":{"condicao":"melhoria:ferrovia","progresso":40},"desbloqueia":["estacao_ferroviaria"]},
```

A regra de aplicação seria `acumulado += piso(custo * progresso / 100)`, com o acumulado passando
do custo concluindo a tecnologia na hora, e o resto indo para a próxima escolha, como já acontece
na virada de turno (`jogo.gd:2869`).

A escala do que 40 por cento significa com a ciência de largada, 3 por turno:

| custo | 40 por cento | turnos economizados |
|---:|---:|---:|
| 45 (Escrita) | 18 | 6 |
| 470 (Ferrovia) | 188 | 63 |
| 1580 (Colônia Orbital) | 632 | 211 |

O percentual sozinho não balança: 40 por cento vale 6 turnos no começo e 211 no fim. Duas saídas
para decidir: percentual por era (maior nas eras antigas) ou valor fixo em turnos de ciência.

### 6.1 O que falta na simulação

- **Estado.** Hoje `pesquisa[dono]` tem `atual`, `acumulado` e `concluidas`. Falta a lista de
  eurekas já disparados (`eurekas`), uma vez por tecnologia e por jogador, senão o feito paga de
  novo a cada turno.
- **Gatilho.** Não há barramento de eventos de conquista. `avancar_turno()` fecha o turno com os
  avisos em texto (`_avisar("tecnologia", ...)`), e os sinais existentes são de produção, combate e
  fundação de cidade espalhados pelo mesmo método. Cada tipo de condição precisa de um ponto de
  checagem no fim do turno, por jogador: edifício construído, unidade morta, cidade fundada,
  população, melhoria erguida, tecnologia conhecida.
- **Aplicação.** O desconto do acumulado na conclusão já existe (`jogo.gd:2866` a `:2877`); falta
  um caminho para somar progresso fora da ciência do turno, com a sobra tratada do mesmo jeito.
- **Save.** O campo novo muda o formato persistido. A versão 6 do save já foi usada pela sobra por nó
  da pesquisa, então `eurekas` exigiria a versão 7 em `scripts/sim/salvar.gd:25`, com migração que
  crie `eurekas` vazio. A assinatura da partida já percorre `pesquisa` (`jogo.gd:4168`) e desde a v6
  escreve também o mapa `progresso` (`_progresso_em_texto()`, `jogo.gd:4228`); o campo `eurekas`
  precisa entrar nessa linha, senão dois estados diferentes assinam igual.
- **Prova.** Uma suíte nova no molde de `teste_pesquisa.gd`, com `TOTAL_ESPERADO`, provando
  disparo único, percentual arredondado para baixo, sobra e save ida e volta.

### 6.2 O que falta no HUD

- **No nó da árvore**, o detalhe hoje é "Falta X", "Libera: Y" e "Outra era". Falta a linha do
  Eureka com a condição em português, e ela precisa chegar em `fluxo_pesquisa.gd` pelo dicionário
  que `main.gd:_no_da_arvore()` monta.
- **No cartão do painel**, `hud.gd:1988` a `:1995` escreve acumulado, custo e prontas. Falta o
  aviso de que a tecnologia atual tem Eureka pendente e quanto ela pagaria.
- **No disparo**, o caminho existe: `_avisar("tecnologia", ...)` já alimenta os avisos do turno.
  Falta a frase e o destaque, no mesmo formato dos avisos de conclusão de pesquisa.
- **Acessibilidade**: o aviso tem de ser lido por leitor de tela e não pode depender só de cor,
  como o resto do painel.

## 7. Arquivos desta rodada

| arquivo | mudança |
|---|---|
| `scripts/sim/tecnologias.gd` | a regra em comentário no topo, leitura do campo em `carregar()` (`:77`), `desconto_de()` (`:154`) e `custo_com_desconto()` (`:164`) |
| `data/sim/tecnologias.json` | `"desconto_por_requisito": 10` nos 45 nós com pré-requisito; as três raízes ficam sem o campo |
| `tools/teste_pesquisa.gd` | provas do desconto reescritas para a regra chapada, provas novas do cancelamento, `TOTAL_ESPERADO` em 192 |
| `docs/estudio/58-eureka-e-desconto.md` | este documento |
| `scripts/sim/jogo.gd` | `custo_pesquisa()` delegando com dono, mapa `progresso` da sobra, comando `cancelar_pesquisa` |
| `scripts/main.gd` | o custo do nó vem de `custo_com_desconto()`, troca e cancelamento avisam a sobra guardada |
| `data/schema/v2.json` | `desconto_por_requisito` declarado no bloco tecnologia |
| `scripts/hud.gd` | botão Cancelar pesquisa no rodapé do painel, visível só com pesquisa em andamento |
| `scripts/sim/salvar.gd` | `VERSAO` 6, com o mapa `progresso` por dono |

## 8. Pendências e riscos

1. **O que sobra do desconto:** o preço cai, mas nada na tela explica por que caiu. O nó escreve
   "Custo 399" sem dizer que eram 470; mostrar "470 para 399" é uma linha no rótulo do nó, ainda
   aberta, e o dono não pediu.
2. **Dois carregadores.** Esquecer o hunk do `_carregar_tecnologias()` faz o desconto sumir sem
   erro nenhum: o campo fica ausente, `desconto_de()` devolve 0 e tudo parece certo. Aplicado.
3. **Hotseat.** `custo_pesquisa()` nasceu sem dono. O padrão 0 mantém os chamadores de hoje
   funcionando, e a virada de turno passou a mandar o dono. Aplicado.
4. **Esquema do validador.** Resolvido: a linha de `data/schema/v2.json` entrou e
   `tools/validar.gd` imprime "ok, 0 aviso(s)".
5. **Balanceamento.** A regra é a do dono, não um chute: 10 por cento em todo nó com pré-requisito.
   **Medido em 08/12/2026, seção 9:** a economia é 2.690 de 26.880, ou 10,01 por cento da árvore
   inteira, 3,8 vezes o que a regra de cinco nós economizava (716, ou 2,66 por cento). É ciência que
   deixa de ser gasta, não turno que deixa de existir: nenhuma partida jogada do começo ao fim mede
   se a árvore fecha mais rápido, e essa medida continua aberta.
6. **Eureka é Civ VI.** A seção 5 mostra a conferência; se o dono quiser mesmo a regra do Civ V, o
   caminho é acordo de pesquisa, não Eureka.

## 9. Quanto o desconto vale, medido

A pergunta em aberto era se 10 por cento em todo nó com pré-requisito mexe no ritmo do jogo. A conta
abaixo mede o tamanho da alavanca, que é a única coisa que o desconto pode mudar: ciência que deixa
de ser gasta. A árvore inteira custa **26.880** (48 nós, 8 eras de 6 nós cada). Com o campo nos 45 nós
que têm pré-requisito, ela passa a custar **24.190**. A diferença é **2.690**, ou **10,01 por cento**
da árvore.

| era | custo cheio | pago | economia | parte da era |
|---|---:|---:|---:|---:|
| Antiga | 210 | 195 | 15 | 7,1 por cento |
| Clássica | 627 | 562 | 65 | 10,4 por cento |
| Medieval | 1.133 | 1.019 | 114 | 10,1 por cento |
| Renascentista | 2.030 | 1.826 | 204 | 10,0 por cento |
| Industrial | 3.210 | 2.888 | 322 | 10,0 por cento |
| Moderna | 4.620 | 4.156 | 464 | 10,0 por cento |
| Contemporânea | 6.495 | 5.845 | 650 | 10,0 por cento |
| Futuro | 8.555 | 7.699 | 856 | 10,0 por cento |
| **total** | **26.880** | **24.190** | **2.690** | **10,01 por cento** |

Uma amostra do que muda no nó, com a conta do código (divisão inteira, nunca abaixo de 1):

| tecnologia | era | custo | paga | economia |
|---|---|---:|---:|---:|
| Cerâmica | Antiga | 35 | 31 | 4 |
| Escrita | Antiga | 45 | 40 | 5 |
| Ferrovia | Industrial | 470 | 423 | 47 |
| Satélite | Contemporânea | 1.060 | 954 | 106 |
| Colônia Orbital | Futuro | 1.580 | 1.422 | 158 |

Cerâmica e Escrita são os dois casos de arredondamento para baixo (31,5 e 40,5). Ferrovia, Satélite e
Colônia Orbital são os nós que o ensaio antigo descontava mais e que agora descontam dez por cento
como todos os outros: a regra do dono é uniforme, não tem nó privilegiado.

As duas leituras da opção, para ficar registrado. A que está no código desconta uma vez por nó e
economiza 2.690 (10,01 por cento). A outra, que multiplicaria o desconto pelo número de
pré-requisitos, economizaria 5.274 (19,62 por cento), porque 36 dos 45 nós têm dois pré-requisitos. O
dono viu a primeira na descrição da opção e é a primeira que a suíte prova.

O que isso quer dizer na prática: 2.690 de ciência é o que o império produz em 897 turnos de largada
(3 por turno), espalhados pela partida inteira e sempre atrás de um pré-requisito que precisa entrar
antes. Não é alavanca de ritmo: 10 por cento devolve 322 na era Industrial, e para tirar um turno de
uma era de 3.210 seria preciso um desconto de cerca de 90 por cento em todos os nós dela. Se um dia a
intenção for fazer a ciência andar mais rápido, o caminho continua sendo o custo do catálogo ou o
multiplicador de ciência por cidade.
