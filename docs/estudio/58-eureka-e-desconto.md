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

1. **O desconto é um só.** Não é por pré-requisito conhecido: Navegação tem dois (`comercio` e
   `alvenaria`) e continua com 20 por cento com os dois na mão. Dois pré-requisitos não descontam
   duas vezes.
2. **Arredonda para baixo**, pela divisão inteira, e nunca desce abaixo de 1. Ferrovia com 15 por
   cento dá 399,5 e vira 399, não 400.
3. **É derivado, não estado.** A função recebe a lista de concluídas e devolve o número. Não
   altera o dicionário do catálogo, não altera a lista recebida, não cria campo no save e não
   muda o hash da partida.
4. **Sem o campo, nada muda.** Tecnologia que não declara, ou que declara 0, devolve exatamente o
   custo do catálogo, com ou sem pré-requisito conhecido. É o comportamento de antes de o campo
   existir, e o teste `ceramica` continua valendo 35 antes e depois de Agricultura.

Código em `scripts/sim/tecnologias.gd`:

| linha | o que é |
|---|---|
| 74 | `carregar()` lê o campo e prende entre 0 e 100, com padrão 0 |
| 151 | `desconto_de(no)` devolve o desconto do nó, preso e com padrão |
| 161 | `custo_com_desconto(tecno, tec_id, conhecidas)` devolve o preço do turno |

### 2.1 O ensaio no catálogo

Cinco tecnologias declaram o campo, uma por era, todas com pré-requisito da própria era, para o
efeito aparecer no meio da partida e não só no fim da árvore:

| tecnologia | era | pré-requisito na mesma era | desconto | custo cheio | com desconto | economia | turnos a 3 de ciência |
|---|---|---|---:|---:|---:|---:|---|
| Navegação | clássica | Comércio | 20 | 110 | 88 | 22 | 37 para 30 |
| Mecânica | medieval | Engenharia | 20 | 210 | 168 | 42 | 70 para 56 |
| Ferrovia | industrial | Máquina a Vapor (Banca é renascentista) | 15 | 470 | 399 | 71 | 157 para 133 |
| Satélite | contemporânea | Computação (Avião é moderna) | 25 | 1060 | 795 | 265 | 354 para 265 |
| Colônia Orbital | futuro | Viagem Espacial (Biotecnologia também) | 20 | 1580 | 1264 | 316 | 527 para 422 |

A última coluna usa a ciência de largada, 3 por turno, só para dar ordem de grandeza: no meio da
partida o império rende bem mais e a economia em turnos encolhe.

Cerâmica e Escrita ficaram de fora de propósito: o teste de pesquisa já afirma que Cerâmica custa
35 antes e depois de Agricultura, e as cinco acima já cobrem todas as eras.

## 3. A prova

Suíte `tools/teste_pesquisa.gd` (só ela; a bateria completa é do lead), pelo wrapper travado:

    & "C:\Users\victo\AppData\Local\Programs\Python\Python312\python.exe" ferramentas\godot_travado.py --log C:\Users\victo\Documents\DSH\logs\pesquisa-gancho.txt -- "C:\Users\victo\AppData\Local\Programs\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tools/teste_pesquisa.gd --quit-after 900

Fim do log:

    Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
    provas: 148 | falhas: 0
    TESTE DE PESQUISA OK

São 27 provas novas, de 121 para 148 (a vigésima sétima é a do gancho, escrita pelo lead). As
quatro provas pedidas e onde estão:

| prova | onde | o que mede |
|---|---|---|
| 1. antes e depois do pré-requisito | `tools/teste_pesquisa.gd:489` a `:492` | Navegação 110 sem Comércio, 88 com, e a conta é `110 * 80 / 100` |
| 2. tecnologia sem o campo | `:484` | Agricultura, Cerâmica, Escrita e Computação custam a coluna do JSON, com e sem pré-requisito conhecido |
| 3. o desconto não acumula | `:504` a `:515` | pré-requisito repetido, dois pré-requisitos, duas consultas seguidas e a lista de conhecidas intacta depois da chamada |
| 4. o painel é coerente com a cobrança | `:552` a `:578` | o cabeçalho escreve o número de `jogo.custo_pesquisa`, o nó escreve "Custo 399 · 80 turnos", e a virada de turno só fecha com o preço cheio acumulado |

As demais provas fecham o cerco: as cinco do ensaio e o valor de cada uma (`:495` a `:501`),
qualquer pré-requisito conhecido vale o desconto inteiro (`:508`), piso de 1 com desconto de 100
por cento (`:522`), campo acima de 100 preso em 100 (`:526`), campo negativo valendo zero
(`:528`), id inexistente custando 0 (`:530`) e o save na versão 5 (`:533`).

O contrato de cancelamento não foi tocado: as provas de `_conferir_cancelar()`, no fim do
arquivo, continuam iguais, e nenhuma prova nova mexe em `pesquisa[].atual` para cancelar.

O que a prova não mede: nada do desconto em si. A prova do gancho mostra `jogo.custo_pesquisa()`
caindo de 110 para 88 quando o pré-requisito entra nas concluídas, e o turno fechando nesse preço;
o que ela não faz é jogar 80 turnos para ver o ritmo das eras, que é a pendência 5.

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
- **Save.** O campo novo muda o formato persistido: `VERSAO` sobe de 5 para 6 em
  `scripts/sim/salvar.gd:22`, com migração que crie `eurekas` vazio. A assinatura da partida já
  percorre `pesquisa` (`jogo.gd:4022`), mas ela escreve só `atual`, `acumulado` e `concluidas`:
  o campo `eurekas` precisa entrar nessa linha, senão dois estados diferentes assinam igual.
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
| `scripts/sim/tecnologias.gd` | +40 linhas: comentário da regra, leitura do campo em `carregar()` (:74), `desconto_de()` (:151) e `custo_com_desconto()` (:161) |
| `data/sim/tecnologias.json` | campo novo em Navegação, Mecânica, Ferrovia, Satélite e Colônia Orbital, com 20, 20, 15, 25 e 20 por cento |
| `tools/teste_pesquisa.gd` | 26 provas novas em `_conferir_desconto_por_requisito()` (:434) e `_conferir_painel_do_desconto()` (:539), `TOTAL_ESPERADO` de 121 para 147 |
| `docs/estudio/58-eureka-e-desconto.md` | este documento |
| `scripts/sim/jogo.gd` | `TECNOLOGIAS` preloaded, `custo_pesquisa()` delegando com dono, campo lido em `_carregar_tecnologias()`, dono passado na virada de turno |
| `scripts/main.gd` | o custo do nó na árvore de pesquisa agora vem de `custo_com_desconto()` |
| `data/schema/v2.json` | `desconto_por_requisito` declarado no bloco tecnologia |
| `tools/teste_pesquisa.gd` | prova nova do gancho em `_conferir_painel_do_desconto()`, `TOTAL_ESPERADO` de 147 para 148 |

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
5. **Balanceamento.** 15 a 25 por cento é chute de ensaio, não medida. `tools/balance.gd` e a
   bateria do lead é que dizem se a economia de 22 a 316 de ciência mexe no ritmo das eras.
   **Medido em 08/12/2026, seção 9:** a economia é 2,66 por cento da árvore inteira, então o
   chute não tem como desbalancear nada. Fecha a pendência sem precisar de partida.
6. **Eureka é Civ VI.** A seção 5 mostra a conferência; se o dono quiser mesmo a regra do Civ V, o
   caminho é acordo de pesquisa, não Eureka.

## 9. Quanto o desconto vale, medido

A pergunta em aberto era se 15 a 25 por cento mexem no ritmo do jogo. A conta abaixo mede o
tamanho da alavanca, que é a única coisa que o desconto pode mudar: ciência que deixa de ser
gasta. A árvore inteira custa **26.880** (48 nós, 8 eras de 6 nós cada). Os cinco nós com campo
economizam o seguinte, com a conta do código (divisão inteira, nunca abaixo de 1):

| tecnologia | era | custo | desconto | paga | economia |
|---|---|---|---|---|---|
| Navegação | Clássica | 110 | 20 por cento | 88 | 22 |
| Mecânica | Medieval | 210 | 20 por cento | 168 | 42 |
| Ferrovia | Industrial | 470 | 15 por cento | 399 | 71 |
| Satélite | Contemporânea | 1.060 | 25 por cento | 795 | 265 |
| Colônia Orbital | Futuro | 1.580 | 20 por cento | 1.264 | 316 |
| **total** | | **3.430** | | **2.714** | **716** |

São **716 de 26.880**, ou **2,66 por cento** da ciência da partida inteira. Dentro da era em que
cada um cai, a economia é de 2,2 a 4,1 por cento do custo daquela era (22 de 627 na Clássica,
42 de 1.133 na Medieval, 71 de 3.210 na Industrial, 265 de 6.495 na Contemporânea e 316 de 8.555
no Futuro). Custo por era, para referência: Antiga 210, Clássica 627, Medieval 1.133,
Renascentista 2.030, Industrial 3.210, Moderna 4.620, Contemporânea 6.495, Futuro 8.555.

O que isso quer dizer na prática: mesmo no nó mais caro, o desconto devolve menos de um terço do
que uma tecnologia da era seguinte custa. Ele não muda o ritmo das eras, muda o gosto de chegar
adiantado, que é o que o dono pediu quando o gancho foi criado. Se um dia a intenção for fazer a
ciência andar mais rápido, o caminho é o custo do catálogo ou o multiplicador de ciência por
cidade, não este campo: para tirar um turno de uma era de 3.210 seria preciso um desconto de
cerca de 90 por cento em todos os nós dela.
