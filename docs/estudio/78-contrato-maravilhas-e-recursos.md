# 78 - Maravilhas e recursos: o dado e o contrato existem antes do consumidor

> `main`, Godot `4.7.2`, 12/12/2026. Primeira fatia de maravilhas e recursos: as duas entidades
> entram em `data/schema/v2.json`, os dois catálogos nascem em `data/sim`, e `tools/validar.gd`
> passa a conferir os dois. Nada disso é lido pela simulação ainda: esta fatia é dado e contrato,
> e a próxima é o código que consome. **A suíte desta fatia não foi executada nesta rodada**: eu
> não rodei Godot, e a prova de execução é do lead. Nenhum commit foi feito.

## 1. O que a fatia entrega

| Arquivo | Linhas | Papel |
|---|---:|---|
| `data/schema/v2.json` | 252 | duas entidades novas: `maravilha` (linha 187) e `recurso` (linha 217) |
| `data/sim/maravilhas.json` | 8 | as 6 maravilhas, uma por linha, ids e nomes da proposta |
| `data/sim/recursos.json` | 14 | os 12 recursos, um por linha, ids e nomes da proposta |
| `tools/validar.gd` | 680 | motor genérico já existente mais as checagens cruzadas das duas entidades novas |
| `tools/teste_maravilhas.gd` | 460 | suíte nova, 37 provas, negativas contra as mesmas funções que o validador chama |
| `tools/teste_conteudo.gd` | 945 | **não foi tocado** (motivo na seção 9) |
| `tools/portoes.ps1` | - | **não foi tocado**: registrar a suíte nova é trabalho do lead |

`data/sim/maravilhas.json` e `data/sim/recursos.json` seguem o formato do catálogo vizinho
(`data/sim/edificios.json`): raiz em lista, um item por linha, dois espaços de recuo, LF, UTF-8
sem BOM. Não é o esquema indentado de um item por campo; é o formato que o projeto já usa em
`data/sim`, e a suíte nova prova isso linha a linha.

## 2. O contrato campo por campo

Maravilha (`data/schema/v2.json`, linhas 187 a 216):

| Campo | Tipo | Regra no contrato |
|---|---|---|
| `id` | texto | obrigatório, único, `^[a-z][a-z0-9_]*$` |
| `nome` | texto | obrigatório, 2 a 60 caracteres |
| `custo` | inteiro | obrigatório, faixa única 100 a 600 |
| `requer_tecnologia` | texto | obrigatório, `ref` para `tecnologia`, mesmo padrão de id |
| `rendimento` | mapa inteiro | obrigatório, exatamente as 5 chaves, valores de 0 a 5 |

Recurso (`data/schema/v2.json`, linhas 217 a 250):

| Campo | Tipo | Regra no contrato |
|---|---|---|
| `id` | texto | obrigatório, único, `^[a-z][a-z0-9_]*$` |
| `nome` | texto | obrigatório, 2 a 60 caracteres |
| `tipo` | texto | obrigatório, `bonus`, `luxo` ou `estrategico` |
| `terreno` | texto | obrigatório, exatamente os 6 tipos de `scripts/sim/mapa.gd` (`TIPOS`, linha 18), com acento |
| `raridade` | texto | obrigatório, `comum`, `incomum` ou `raro` |
| `rendimento` | mapa inteiro | obrigatório, exatamente as 5 chaves, valores de 0 a 5 |

Cinco decisões do contrato que valem escrita:

1. **Maravilha não tem `era`.** A era dela é a da tecnologia que ela exige, e a tecnologia já
   guarda era e custo em `data/sim/tecnologias.json`. Copiar a era para o item criaria duas
   fontes de verdade para o mesmo fato.
2. **Nenhuma das duas entidades tem campo de efeito em prosa.** O efeito que a proposta descreve
   e que as cinco chaves não expressam fica na seção 6 deste documento, não vira campo novo.
3. **`rendimento` é a forma do rendimento de edifício** (`data/sim/edificios.json`, linha 2):
   `ouro`, `ciencia`, `cultura`, `producao`, `felicidade`. Não é a tabela do rendimento de
   terreno (`scripts/sim/territorio.gd`, `RENDIMENTO_POR_TIPO`, linha 29), que tem `comida` no
   lugar de `felicidade`. Maravilha é obra e recurso é melhoria de casa; os dois são medidos na
   moeda da obra, e não na da casa crua.
4. **`raridade` é vocabulário novo desta revisão.** A proposta não tem esse campo: ela diz o tipo
   (`bonus`, `luxo`, `estrategico`) e o efeito em prosa. A raridade entra como coluna do contrato
   para a futura regra de sorteio no mapa perguntar o dado em vez de ter tabela no código, e
   nenhum valor dela muda comportamento hoje.
5. **`terreno` do recurso repete o vocabulário do modelo, com acento.** `data/schema/v2.json`
   lista `água`, `planície`, `campo`, `floresta`, `colina`, `montanha`, os mesmos seis de
   `scripts/sim/mapa.gd` (`TIPOS`, linha 18). O validador compara os dois conjuntos e falha se
   divergirem, então o dia em que o mapa ganhar um tipo novo o contrato acusa antes de o dado
   mentir.

## 3. As seis maravilhas

Todas as seis vieram de `data/sim/propostas/conteudo-v1.json` (linhas 294 a 337) com o mesmo id,
o mesmo nome, o mesmo custo e a mesma tecnologia. A coluna "era" não está no dado: é a era da
tecnologia em `data/sim/tecnologias.json`.

| id | nome | requer_tecnologia (era) | custo | rendimento diferente de zero |
|---|---|---|---:|---|
| `grandes_piramides` | Grandes Pirâmides | `alvenaria` (antiga) | 200 | nenhum |
| `jardins_suspensos` | Jardins Suspensos | `matematica` (clássica) | 250 | felicidade 2 |
| `farol_alexandria` | Farol de Alexandria | `navegacao` (clássica) | 220 | nenhum |
| `universidade_oxford` | Universidade de Oxford | `filosofia` (clássica) | 400 | ciência 2 |
| `catedral_notre_dame` | Catedral de Notre Dame | `teologia` (medieval) | 450 | cultura 2, felicidade 2 |
| `maquina_antikythera` | Máquina de Antikythera | `astronomia` (renascentista) | 350 | ciência 2 |

Os números de rendimento são escolha desta fatia: a proposta só tem prosa, e cada valor não zero é
a leitura mais próxima do efeito descrito dentro das cinco chaves (tabela completa na seção 6).
Nenhuma das seis tem efeito em campo próprio, e nenhuma é construível hoje.

## 4. Os doze recursos

Todos os doze vieram de `data/sim/propostas/conteudo-v1.json` (linhas 338 a 411) com o mesmo id,
o mesmo nome e o mesmo tipo. `terreno` e `raridade` são escolha desta fatia.

| id | nome | tipo | terreno | raridade | rendimento diferente de zero |
|---|---|---|---|---|---|
| `trigo` | Trigo | bonus | planície | comum | nenhum |
| `pedra` | Pedra | bonus | colina | comum | produção 1 |
| `peixe` | Peixe | bonus | água | comum | nenhum |
| `veio_de_ouro` | Ouro | luxo | colina | incomum | felicidade 1 |
| `prata` | Prata | luxo | montanha | incomum | ouro 1, felicidade 1 |
| `gemas` | Gemas | luxo | montanha | incomum | cultura 1, felicidade 1 |
| `ferro` | Ferro | estrategico | colina | raro | nenhum |
| `cavalos` | Cavalos | estrategico | campo | raro | nenhum |
| `carvao` | Carvão | estrategico | colina | raro | nenhum |
| `especiarias` | Especiarias | luxo | floresta | incomum | ouro 1, felicidade 1 |
| `marfim` | Marfim | luxo | campo | incomum | cultura 1, felicidade 1 |
| `petroleo` | Petróleo | estrategico | planície | raro | nenhum |

## 5. O que a validação garante

`tools/validar.gd` roda por `validar.cmd` e agora enxerga as duas entidades novas. O que ele
garante, por construção:

1. **Motor genérico, sem regra nova para o básico.** `_initialize` (linha 45) carrega toda
   entidade declarada no esquema. Para `maravilha` e `recurso` isso já cobre: campo obrigatório
   presente (`_conferir_campos`, linha 130), tipo certo, enum fechado, padrão de id, faixa de
   `custo`, `ref` de `requer_tecnologia` para id existente (`_conferir_referencias`, linha 238),
   chaves do `rendimento` e faixa 0 a 5.
2. **Checagem cruzada própria.** `_conferir_conteudo_novo` (definição na linha 453, chamada na
   linha 60 de `_initialize`, depois do grafo) confere o que o esquema sozinho não fecha: entidade
   declarada no esquema, arquivo existente, id repetido dentro do arquivo, nome repetido dentro do
   arquivo, vocabulário de `terreno` igual ao do modelo (`_conferir_vocabulario_do_modelo`, linha
   499). As regras reutilizáveis são `static func` para a suíte nova chamar exatamente as mesmas
   funções: `conferir_maravilha` (linha 513), `conferir_recurso` (529), `conferir_rendimento`
   (613), `conferir_ids_repetidos` (641), `conferir_nomes_repetidos` (658).
3. **Erro para, aviso não.** Defeito de dado vira linha `ERRO`, o processo sai com código 1.
   Chave extra em `rendimento` vira `AVISO` no motor genérico; a checagem cruzada trata a mesma
   chave como erro, porque chave a mais significa efeito inventado.
4. **O relatório pode ter duas linhas para o mesmo defeito.** Um `rendimento` ausente, por
   exemplo, é acusado pelo motor genérico (`maravilha grandes_piramides: falta o campo rendimento`)
   e de novo pela checagem cruzada
   (`data/sim/maravilhas.json: maravilha "grandes_piramides": campo rendimento e obrigatorio e nao
   veio`). A linha do motor nomeia a entidade, o id e o campo; a da checagem cruzada nomeia também
   o arquivo. Duas linhas para um defeito é o preço de ter o motor genérico e a regra específica
   na mesma passada, e é melhor do que uma regra só em memória.

O que ele **não** garante: que a maravilha seja construível, que o recurso nasça no mapa, que o
rendimento chegue à cidade. O validador confere o dado contra o contrato, nada além.

## 6. Não representável hoje

Efeito descrito na proposta, o que o dado desta fatia diz, e o que falta no modelo. Nenhuma linha
aqui virou campo novo, por decisão da fatia.

| Item | Efeito na proposta | Dado hoje | O que falta |
|---|---|---|---|
| Grandes Pirâmides | velocidade de construção de trabalhadores | rendimento zero | modificador de velocidade de produção, que o modelo não tem |
| Jardins Suspensos | felicidade extra em todas as cidades | felicidade 2 | escopo de império: o rendimento é do item, não da cidade |
| Farol de Alexandria | movimento de todas as unidades navais | rendimento zero | modificador de movimento, que o modelo não tem |
| Universidade de Oxford | produção de ciência em todo o império | ciência 2 | escopo de império, mais o "aumenta" percentual |
| Catedral de Notre Dame | cultura e felicidade significativa | cultura 2, felicidade 2 | nada além da escala: "significativa" não é grandeza |
| Máquina de Antikythera | velocidade de pesquisa científica | ciência 2 | velocidade de pesquisa, que não é renda por turno |
| Trigo | produção de comida na cidade | rendimento zero | comida não é chave do rendimento de edifício |
| Pedra | produção de construção | produção 1 | "de construção" é velocidade de obra, não produção por turno |
| Peixe | alimento extra em cidades costeiras | rendimento zero | comida, mais a condição de costa |
| Ouro (veio) | felicidade da população | felicidade 1 | nada: casa com a chave |
| Prata | felicidade e comércio | ouro 1, felicidade 1 | comércio não é chave; ouro é a aproximação usada |
| Gemas | cultura e felicidade | cultura 1, felicidade 1 | nada: casa com as chaves |
| Ferro | necessário para unidade militar avançada | rendimento zero | portão de recurso na produção de unidade |
| Cavalos | necessário para cavalaria | rendimento zero | portão de recurso na produção de unidade |
| Carvão | necessário para fábricas e unidades industriais | rendimento zero | portão de recurso em edifício e unidade |
| Especiarias | felicidade e rendimento de ouro | ouro 1, felicidade 1 | nada: casa com as chaves |
| Marfim | felicidade e cultura | cultura 1, felicidade 1 | nada: casa com as chaves |
| Petróleo | combustível essencial para a era industrial | rendimento zero | portão de era por recurso, que não existe |

## 7. O que não existe ainda

> Revisão de 12/12/2026: os itens 1, 3, 4 e 6 já não valem para recurso. O arquivo
> `recursos.json` passou a ser lido, a camada de recurso existe no mapa e rende na
> casa, e a sexta chave de rendimento, comida, agora é representável. A seção 10 conta
> o que mudou, fatia por fatia. O que segue valendo é tudo o que fala de maravilha, e
> os itens de recurso que dependem de tela.

1. **A simulação não lê os dois arquivos.** Os catálogos em uso são carregados por
   `scripts/sim/jogo.gd`: constantes em `ARQUIVO_*` (linhas 15 a 24) e `_carregar_catalogos`
   (linha 3749). Nenhuma das duas lista `maravilhas.json` ou `recursos.json`, e nenhum arquivo
   de `scripts/` cita os dois nomes. O dado é inerte de propósito nesta fatia.
2. **Nenhuma maravilha é construível.** Não existe lista de maravilha na produção da cidade
   (`scripts/sim/jogo.gd`, `_opcoes_producao_com`, linha 1278), nem portão de tecnologia para elas
   (`_disponibilidade_com`, linha 1187; `_bloqueio_do_catalogo`, linha 1195), nem regra de uma por
   império.
3. **Nenhuma camada de recurso no mapa.** `scripts/sim/mapa.gd` decide tipo de terreno em
   `gerar` (linha 48) e o painel da casa não mostra recurso. `scripts/sim/territorio.gd` soma
   rendimento por casa via `extras` (chave `Vector2i`), que hoje só a melhoria de terreno usa.
4. **`raridade` e o `terreno` do recurso não têm consumidor.** São vocabulário fechado no
   contrato e dado nos dois arquivos, e nada no jogo pergunta por eles.
5. **A suíte nova não está no portão.** `tools/portoes.ps1` não foi tocado: registrar
   `tools/teste_maravilhas.gd` é trabalho do lead.
6. **Os números de rendimento são proposta desta fatia**, não medição. Ficam documentados nas
   tabelas 3 e 4 e na seção 6, e mudam sem quebrar a simulação enquanto ninguém lê o arquivo.

## 8. Próxima fatia de código

Na ordem em que o trabalho destrava, cada passo com o arquivo e a função que já existem:

1. `scripts/sim/jogo.gd`: constantes ao lado de `ARQUIVO_EDIFICIOS` (linha 18) e duas funções
   `_carregar_maravilhas` e `_carregar_recursos` no molde de `_carregar_edificios`, chamadas em
   `_carregar_catalogos` (linha 3749). Enquanto isso não existe, o dado fica inerte.
2. `scripts/sim/jogo.gd`: `_opcoes_producao_com` (linha 1278) para a maravilha entrar na lista de
   produção da cidade, `_disponibilidade_com` (1187) e `_bloqueio_do_catalogo` (1195) para o
   portão de `requer_tecnologia` e a mensagem de bloqueio.
3. A regra de uma maravilha por império: o mesmo `jogo.gd`, contando o que já foi erguido, porque
   `peca_unica` é hoje vocabulário de edifício e não de maravilha.
4. `scripts/sim/territorio.gd`: `rendimento_da_cidade` (linha 115) e `_pacote_da_casa` (169)
   recebem o rendimento do recurso pelo mesmo caminho `extras` que a melhoria usa; o recurso entra
   por casa, com chave `Vector2i`.
5. `scripts/sim/mapa.gd`: `gerar` (linha 48) sorteia recurso depois que o terreno está decidido,
   perguntando `terreno` e `raridade` ao dado em vez de ter tabela no código; `tipo` (linha 110)
   continua sendo o vocabulário.
6. `scripts/tile_info.gd`: uma linha de recurso no painel da casa, quando o mapa passar a ter
   recurso, e o save da partida guardando o que foi sorteado pelo caminho que a melhoria erguida
   já usa (`scripts/sim/jogo.gd`, comentário da linha 194, chave `Vector2i` da casa).
7. `tools/portoes.ps1`: registrar `tools/teste_maravilhas.gd` no portão, com o mesmo comando das
   outras suítes.

## 9. A suíte nova e as provas

`tools/teste_maravilhas.gd` roda com
`Godot --headless --path . --script res://tools/teste_maravilhas.gd`, imprime só ASCII e sai com
código 1 se qualquer prova falhar ou se o número de provas sair do fluxo (`TOTAL_ESPERADO := 59`,
linha 40; `_relatorio`, linha 112). Eram 37 provas até a fatia A2, que acrescentou 22 de integração
com a partida (registro em `docs/estudio/86-a2-maravilhas-na-partida.md`). As 37 de contrato de
dado, distribuídas pelas funções de prova:

- `_carregar` e `_conferir_arquivos` (7): os cinco arquivos abrem, os dois catálogos têm 6 e 12
  itens, os 18 ids são ASCII minúsculo, nenhum id nem nome repetido, nenhum travessão em nome.
- `_conferir_formato` (2): os dois JSON são UTF-8 sem BOM, sem CR e sem TAB, raiz em lista com um
  item por linha em dois espaços.
- `_conferir_esquema` (6): as duas entidades declaradas com os arquivos certos, os 5 campos da
  maravilha e os 6 do recurso obrigatórios, `terreno` do esquema idêntico ao `TIPOS` de
  `mapa.gd`, as cinco chaves de rendimento nas duas entidades, `tipo` e `raridade` fechados.
- `_conferir_dado_real` (4): as 6 maravilhas e os 12 recursos passam nas funções do validador sem
  um erro, as 6 tecnologias exigidas existem e são distintas, todo rendimento tem as cinco chaves
  com inteiro de 0 a 5.
- `_conferir_proposta` (2): id, nome, custo e tecnologia das 6 maravilhas iguais aos da proposta;
  id, nome e tipo dos 12 recursos iguais aos da proposta.
- `_provar_maravilha_ruim` (10): id repetido, id com maiúscula, custo 0, custo 200.5, sem
  `requer_tecnologia`, tecnologia inexistente (`voo_interestelar`), chave `comida`, felicidade 9,
  travessão no nome, nome repetido.
- `_provar_recurso_ruim` (6): terreno `deserto`, tipo `lendario`, raridade `mitica`, id `Trigo`,
  sem `terreno`, rendimento sem `felicidade`.

As 16 negativas injetam dado ruim e chamam `tools/validar.gd` por `preload`, nas mesmas funções
`static` que o validador usa. A prova é negativa do validador, não de uma cópia da regra.

## 9.1 As 22 provas de integração da fatia A2

As de contrato provam que o dado é bom; estas provam que o jogo usa o dado. Entraram em seis
funções novas, chamadas junto das antigas, e cobrem:

- catálogo na partida (5): a partida nova carrega as 6 fichas, a lista do mundo nasce vazia, a fila
  aceita maravilha com tipo, nome e custo da ficha, a lista de produção da cidade traz as 6 com
  custo, Legado e o mesmo bloqueio da consulta, e a lista do dono sem cidade também;
- tecnologia (2): bloqueio com o motivo citando a tecnologia exigida, e liberação depois dela;
- obra única no mundo (5): conclusão entra na lista com id, dono, cidade e turno; a mesma cidade
  recebe `já construída por você`; a cidade do outro povo recebe o nome de quem ergueu; fechar de
  novo não duplica e derruba a fila e o acumulado; a assinatura só ganha a linha `maravilhas=`
  depois da obra;
- rendimento e felicidade (5): Jardins Suspensos somam 2 de felicidade na parcela própria, a ficha
  da cidade lista a obra, Notre Dame soma mais 2, o rendimento do dono sobe em ciência e cultura
  com o ouro parado, e o ouro de obra só se prova com ficha injetada, porque nenhuma das seis rende
  ouro;
- Legado e vitória (2): `VITORIA.legado_do_dono` soma os pontos das obras, e o retrato da vitória
  leva as obras com dono e pontos;
- retrato (3): a obra erguida durante o turno é gravada, volta com o mesmo dono, cidade e turno, e
  retrato sem a chave `maravilhas` carrega sem erro com a lista vazia.

Uma destas provas nasceu vermelha e o defeito era dela, não do jogo: a ciência do turno passa pela
alavanca de diagnóstico `multiplicador_de_ciencia` (1,5 por padrão em `jogo.gd`), então a obra de
+2 de ciência aparecia como +3 na barra. A prova zera a alavanca antes de medir, com o motivo
escrito no código, em vez de aceitar uma faixa de tolerância.

**O que eu conferi sem Godot** (medido hoje, nos cinco arquivos: os quatro JSON e os dois
scripts): os quatro JSON fazem parse (6 maravilhas, 12 recursos, 48 tecnologias, sete entidades
no esquema), nenhum BOM, nenhum CR, nenhum TAB
em JSON, nenhum U+2014 em nenhum dos cinco arquivos, os 18 ids batem com o padrão, não há id
repetido, todo rendimento tem exatamente as cinco chaves, toda `requer_tecnologia` existe em
`tecnologias.json`, as 6 maravilhas e os 12 recursos batem com a proposta em id, nome, custo e
tecnologia (maravilhas) e id, nome e tipo (recursos), e o enum de `terreno` do esquema é igual ao
`TIPOS` do modelo. **A suíte não foi executada nesta rodada, e a prova de execução é do lead.**

`tools/teste_conteudo.gd` não foi tocado. A prova `_conferir_fora_de_escopo` (linhas 465 a 474)
continua verdadeira: ela exige que maravilha e recurso da proposta não apareçam em
`data/sim/edificios.json`, nem em `data/sim/unidades.json`, nem em `desbloqueia` de tecnologia, e
os dois catálogos novos são arquivos separados que a simulação ainda não carrega. Se a próxima
fatia ligar os arquivos na simulação, essa prova passa a ser falsa de propósito, e aí ela precisa
mudar junto com o código que consome o dado.

## 10. O estado depois da fatia A1 (12/12/2026)

A fatia A1 da nota 83 ligou o recurso no mundo. O que passou a valer:

- **`recursos.json` é lido de verdade.** O caminho é novo e não passa por
  `_carregar_catalogos`: `scripts/sim/recursos.gd` é módulo puro com cache próprio e o
  mapa pergunta a ele na primeira leitura. Ficou assim para o catálogo não virar campo de
  save nem estado de `jogo.gd`.
- **A camada de recurso existe e é derivada da semente.** `scripts/sim/mapa.gd` sorteia
  as casas na primeira consulta; 816 casas dão 81 recursos, na proporção 10 comuns, 7
  incomuns e 4 raros por recurso.
- **O recurso rende na casa** pelo mesmo caminho `extras` que a melhoria já usava, e
  **luxo distinto soma felicidade** na cidade. A sexta chave, comida, deixou de ser
  "não representável": ela vale para recurso e não para maravilha, e o esquema diz isso.
- **A regra de terreno mudou onde precisava.** `prata` e `gemas` saíram da montanha,
  que é o único terreno sem rendimento nenhum.
- **Nada disso é campo novo no save**, então partida antiga abre com os mesmos recursos.

O que continua em aberto, e é o que a nota 83 chama de A2 e de casca:

1. **Maravilha continua inerte.** Nem lista de produção, nem portão de tecnologia, nem
   regra de uma por mundo.
2. **O cartão da casa não escreve o nome do recurso** e o painel da cidade não tem linha
   própria para a parcela de luxo, embora o dado já chegue nos dois lugares.
3. **`raridade` e `terreno` do recurso passaram a ter consumidor** (a colocação usa os
   dois), mas nenhum sistema de jogo pergunta por eles: bônus, luxo e estratégico rendem
   igual, só o luxo tem efeito extra hoje.

A prova de execução está em `tools/teste_recursos.gd` (215 provas, suíte registrada no
`rodar_testes.cmd`), e o histórico do que a suíte pegou está na nota 85.