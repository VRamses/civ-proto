# Cobertura de prova: Configurações, pesquisa e retrato

> **Medição feita em 06/12/2026.** Repositório `VRamses/civ-proto`, branch `main` em
> `5f18a94` ("Bateria: importar o projeto antes das suites"), medido no branch
> `provas/config-pesquisa-retrato`. Motor Godot `4.7.2.stable.official.ed1daf0bf`,
> Linux, tudo `--headless`. O `rodar_testes.cmd` é um lote do Windows; nesta
> máquina ele foi emulado suíte por suíte com o mesmo comando que o lote usa
> (`godot --headless --path . --script res://tools/teste_X.gd --quit-after 900`),
> depois de um `--import`, que é o que o próprio lote faz antes do laço.
>
> Nada em `scripts/` foi alterado nesta tarefa: só leitura. As três suítes
> tocam `tools/` e o documento, e o `rodar_testes.cmd` ganha duas palavras no
> fim da lista da linha 16.

**Nota de 09/12/2026.** A medição abaixo continua sendo a de 06/12/2026, no `5f18a94`, e é
história, não o retrato de hoje. No HEAD `1b15b9c`, medido em 08/12/2026, a bateria tinha 33
suítes, 13.396 provas e 0 falhas; no HEAD desta rodada, medido em 09/12/2026 com a legião do
Blender na árvore, ela tem as mesmas 33 suítes, 13.410 provas e 0 falhas, número que sai da soma das
constantes `TOTAL_ESPERADO` de cada suíte e da soma das provas impressas na mesma rodada; o
autoteste de cena deu 682 provas ok e 0 falhas nas duas medições; o `checar_mortos.py` não achou
constante sem uso, o portão de constantes mediu 1207 constantes de arquivo e o `validar.cmd` fechou
com 0 aviso.

**Segunda nota de 09/12/2026.** No HEAD `828f767`, ainda no mesmo dia, a bateria foi para 33 suítes,
13.412 provas e 0 falhas (a cadeia de mip da textura das unidades ganhou duas provas), e o autoteste
de cena para 690 provas ok. O resto das medidas ficou igual.

## 1. Como foi medido

Linhas: `find scripts -name "*.gd" -exec wc -l {} +`, no `5f18a94`. Provas:
a soma das linhas `provas: N | falhas: 0` de cada suíte, rodada antes e
depois das mudanças, na mesma máquina e com o mesmo motor. O antes foi rodado
com o branch limpo em `5f18a94`, antes de escrever qualquer suíte nova.

Uma divergência registrada, sem maquiagem: a tarefa dizia 27.254 linhas em
`scripts/` e 228, 397, 667 e 707 linhas para `config.gd`,
`configuracoes.gd`, `fluxo_pesquisa.gd` e `retrato.gd`. Medido aqui, com o
comando acima, são 30.944 linhas no total e 277, 483, 783 e 791 nos quatro
arquivos. Os outros três números da tarefa conferem exatamente: 36 arquivos
em `scripts/`, 27 suítes e 6.158 provas no antes. A tabela abaixo usa os
números medidos aqui, não os da tarefa.

## 2. Antes e depois

| Sistema | Arquivo | Linhas | Provas antes | Provas depois | Provas por 100 linhas antes | Provas por 100 linhas depois |
|---|---|---|---|---|---|---|
| Configurações | `scripts/ui/config.gd` (277) e `scripts/ui/configuracoes.gd` (483) | 760 | 0 | 112 | 0,0 | 14,7 |
| Pesquisa | `scripts/ui/fluxo_pesquisa.gd` | 783 | 7 | 100 | 0,9 | 12,8 |
| Retrato do líder | `scripts/ui/retrato.gd` | 791 | 0 | 54 | 0,0 | 6,8 |
| **Alvo somado** | os quatro arquivos | **2.334** | **7** | **266** | **0,3** | **11,4** |
| **Projeto** | `scripts/` inteiro, 36 arquivos | **30.944** | **6.158** | **6.417** | **19,9** | **20,7** |

O total de provas do projeto subiu de **6.158 para 6.417** (+259: 112 da
config, 93 da pesquisa, 54 do retrato), acima do piso de 6.400 da tarefa.
O `rodar_testes.cmd` passou de 27 para **29 suítes**.

## 3. O que cada suíte prova

Contagens desta medição de 06/12/2026: `teste_config` 112, `teste_retrato` 54 e `teste_pesquisa`
100. No HEAD `ee29c93`, em 08/12/2026, são 112, 165 e 192 provas, na tabela do `07-testes.md`.

### `tools/teste_config.gd` — 112 provas, `TESTE DE CONFIG OK`

A tabela de ajustes (`CAMINHO` é `user://config.cfg`, 10 ajustes em 3
grupos), o padrão de cada campo antes de existir arquivo, o `salvar()`
seguido de `carregar()` devolvendo exatamente o que foi salvo (6 campos
mexidos, 4 no padrão), o valor inválido recusado com contraprova (101, -1
e texto no volume; modo, resolução, antisserrilhado e escala fora da
lista; e o booleano, que é aceito nas linhas de liga e desliga, e os
extremos 0 e 100, que são aceitos), o arquivo editado à mão com sintaxe
válida (o válido passa, o inválido cai no padrão), o campo ausente no
arquivo caindo no padrão sem quebrar, o arquivo corrompido caindo no
padrão, dois `salvar()` seguidos sem corromper, o passo com volta nas
pontas, o texto de cada valor e a tela com dez linhas, passo e restauração
de padrões. A suíte guarda o `user://config.cfg` que existia antes e o
reescreve no fim; nesta máquina não havia arquivo antes e não há depois.
O total de 112 provas não depende mais disso: ver a seção 5, sobre o verde
falso que a primeira versão da suíte imprimiu.

Dois ruídos do motor são esperados e não são falha: quando um campo falta
no arquivo, o `carregar()` lê com `get_value` sem padrão e o motor
registra um ERROR por chave ausente; quando o arquivo está corrompido, o
`ConfigFile` registra o erro de parse. Nos dois casos o comportamento
provado é o mesmo: o campo cai no padrão e a carga continua.

### `tools/teste_retrato.gd` — 54 provas, `TESTE DE RETRATO OK`

Os 16 líderes do conteúdo, cada um com cor, adorno, emblema e silhueta
válidos e PNG em `assets/retratos/`, usando as 8 silhuetas e os 8 adornos.
O mesmo líder gera o mesmo retrato duas vezes (hash MD5 dos dados
gerados: contorno da cabeça, bytes do PNG e parâmetros), com hash combinado
dos 16 em `b930c7b324be7109fc1b45ba2ebe10a1`, o mesmo nas duas execuções da
suíte. Líderes diferentes geram retratos diferentes, inclusive o par de
silhuetas mais parecido (esguio contra sereno). Adorno, silhueta e emblema
inválidos são recusados; perfil desconhecido cai na silhueta ereto;
retrato sem PNG vira o busto vetorial; `desenhar()` com tudo inválido roda
sem erro. O contorno de cada silhueta cabe no quadrado nos três tamanhos
que o jogo usa (96, 128 e 192 px), o medalhão fica dentro da placa e a
placa é o quadrado inteiro. Nada depende de relógio nem de sorteio: o
arquivo não tem `RandomNumberGenerator`, `randi(`, `randf(` nem `Time`.

### `tools/teste_pesquisa.gd` — de 7 para 100 provas, `TESTE DE PESQUISA OK`

As 7 provas originais continuam iguais. As 93 novas cobrem o fluxo de
verdade, nos dois lados: na simulação, escolher tecnologia, custo do
catálogo, recusa por pré-requisito e por tecnologia inexistente, repetição
da escolha sem perder o acumulado, troca no meio do caminho zerando o
acumulado, conclusão por turnos (24 de 28 a 3 por turno não fecha em um
turno e fecha em dois), nó já pesquisado fora da lista e sem escolha o
turno não acumula ciência; no cabeçalho, o desconto do acumulado no que
falta ("30 de 45 acumulados · faltam 3 turnos", "falta 1 turno",
"conclui neste turno"); no fluxo, os cinco estados do nó, a marca escrita
de cada um, o pré-requisito que falta, o que a tecnologia libera, a
seleção, a navegação pelas arestas e o `marcar_estado`; no fim da era,
concluir a última tecnologia da era antiga e ver a clássica entrar na
lista, com o cabeçalho marcando "6 de 6" e o rodapé "6 de 30 concluídas";
e o clique que não vira ordem: o nó bloqueado não emite pedido de
pesquisa e explica o motivo na tela.

A linha final mudou de `PESQUISA OK` para `TESTE DE PESQUISA OK`, no
formato das outras suítes e da tarefa. O `rodar_testes.cmd` só confere a
linha `provas:` e `falhas: 0`, então nada depende da linha antiga.

## 4. Verificação final

As 29 suítes rodadas após as mudanças, todas com código de saída 0 e
`falhas: 0`, em 63 s:

```
acessibilidade 696 | acoes 171 | cidade 559 | combate 63 | construcao 104
conteudo 45 | diplomacia 1183 | economia 78 | escolha 278 | eventos 95
exclusivas 146 | fronteira 60 | ia 114 | modelos 65 | painel_cidade 91
pesquisa 100 | partida 182 | salvar 332 | sim 862 | som 35
tecnologias 93 | territorio 76 | textura 104 | titulo 252 | tutorial 113
visao 150 | vitoria 204 | config 112 | retrato 54
TOTAL_PROVAS=6417
```

`TESTE DA ECONOMIA OK` continua saindo como saía (`provas: 78 | falhas: 0`).
O `balance.gd` de 20 partidas também foi rodado após as mudanças, em 436 s,
e continua saindo `BALANCE OK`: 10 vitórias do jogador e 10 do rival,
nenhuma partida sem fim.

## 5. O verde falso: a prova que abortava sem contar

Antes do merge, a primeira versão da suíte de config imprimia
`provas: 103 | falhas: 0` e `TESTE DE CONFIG OK`, com um `SCRIPT ERROR` no
log. Era verde falso, por dois defeitos somados.

**O aborto.** Em `tools/teste_config.gd:394`, a prova do passo pela tela
chamava `String(c.obter("som_volume"))`. O volume é inteiro, e não existe
construtor `String()` sobre inteiro em GDScript — o certo é `str(...)`.
O erro acontecia na avaliação do argumento do `_ok`, antes de o `_ok`
entrar, então aquela prova não somava em `provas` nem em `falhas`, e a
`_conferir_tela()` parava ali. Aquela prova e as 7 seguintes nunca
contaram: botão de valor do volume, botão de valor para os dez ajustes,
alvo de clique 28x32, restaurar padrões pela tela, `texto_de()` de chave
desconhecida, `abrir()` e `fechar()`. O `_rodar` ainda chegava ao fim e
imprimia `OK`, porque nada tinha falhado — só faltado. A correção é a
troca por `str(...)` na linha 394.

**O 103: a restauração, provada.** A primeira versão imprimia 103 aqui e
104 na máquina do Victor, com o mesmo código e o mesmo defeito. A causa é
a `_conferir_restauracao()`, que contava 1 prova sem `user://config.cfg`
antes da suíte e 2 com arquivo — a explicação que este documento trazia
desde o começo.

A medição do Victor que parecia contrariar a causa estava errada: ele
apagava `%APPDATA%\Godot\app_userdata\civ-proto\config.cfg`, mas o projeto
se chama "Civ Proto" e o arquivo real ficava em
`...\app_userdata\Civ Proto\config.cfg`, intocado — então toda rodada dele
era "com arquivo" e dava 104 nas duas. Refeita direito, com o código
antigo (`7128939`), apagando e conferindo o caminho certo: sem
`user://config.cfg`, `provas: 103 | falhas: 0`, com `SCRIPT ERROR`; com
`config.cfg` semeado (`[som] som_volume=30`), `provas: 104 | falhas: 0`.
E com uma sonda no começo da `_conferir_restauracao`, a entrada sai com
`provas = 102` nos dois casos, uma com `tinha_arquivo` falso e outra com
verdadeiro. Ou seja, a restauração roda depois do aborto e é ela que soma
1 ou 2: o ramo da restauração explica a diferença de 1.

A medição daqui, com o código antigo e uma sonda com prints, diz o mesmo:
sem arquivo, 103; com arquivo, 104; e a sonda mostrou que a
`_conferir_restauracao()` roda, sim, depois do aborto — `antes_tela`
com 99 provas, `depois_tela` com 102, restauração entrando em seguida.
Ou seja, o erro aborta a `_conferir_tela()`, mas o `await` no `_rodar`
não aborta junto: o `_rodar` continua e a restauração roda.

A cautela que fica é outra: o N da primeira versão dependia do estado da
máquina — existir ou não um `user://config.cfg` antes da suíte — e não do
código. Com a correção, isso acabou: a restauração conta sempre 2 provas
e o total é 112 com e sem arquivo.

O que está provado: com a correção — o
`str(...)`, a restauração contando sempre 2 provas e a guarda de total —
o total é 112 nas duas máquinas, com e sem arquivo pré-existente,
medido aqui e pelo Victor rodando o `47f1c6e`. A
`_conferir_restauracao()` agora conta sempre 2 provas — a existência do
arquivo depois tem de bater com a de antes, e o conteúdo só é conferido
quando havia arquivo, passando por vacuidade quando não havia. A
contagem estática das chamadas `_ok`/`_mesmo` da suíte também dá 112.

**A guarda.** Para o aborto não voltar a passar como verde, a suíte
agora tem `TOTAL_ESPERADO := 112` e o `_rodar` soma a diferença em
`falhas` antes de imprimir a linha `provas:`, e só então o
`if falhas > 0` imprime `TESTE DE CONFIG FALHOU` e sai com 1. A
primeira versão da guarda, no `47f1c6e`, fazia `quit(1)` direto: não
funcionava, porque `quit()` não aborta a função e o último `quit`
vence — o `quit(0)` do `OK` abaixo engolia o `quit(1)`, e a bateria
fechava com `suites com falha: 0`. A guarda foi provada sabotando o
total para 111: saiu `TESTE DE CONFIG FALHOU: contou 112 provas,
esperava 111`, depois `provas: 112 | falhas: 1` e `TESTE DE CONFIG
FALHOU`, sem nenhum `TESTE DE CONFIG OK`, com saída 1 — o que o
`rodar_testes.cmd` conta como `suites com falha: 1`. A lição registrada:
`falhas: 0` com código de saída 0 não prova que todas as provas
rodaram; só o total contado contra um total esperado prova. Verificação:
a suíte foi rodada duas vezes, sem arquivo antes e com um arquivo
pré-existente (`[som] som_volume=30`, restaurado byte a byte no fim),
e deu `112 | falhas: 0`, sem `SCRIPT ERROR`, nas duas. As 29 suítes
foram rodadas de novo depois da correção: total `6.417`, todas com
`falhas: 0`, sem `SCRIPT ERROR` em nenhum log. Naquela medição, as outras
28 suítes continuavam sem guarda de total; no HEAD `ee29c93`, em
08/12/2026, as 30 declaravam `TOTAL_ESPERADO`, e no HEAD `1b15b9c` as 33 declaram.

## 6. O que continua sem prova

- **Pixels do retrato.** Em `--headless` o renderizador é o dummy e a
  textura do viewport volta nula, medido em sonda. O hash prova os dados
  gerados, não os pixels. Comparar pixel exigiria janela, e a suíte não
  abre janela.
- **Aplicação das configurações no motor.** O estado e a persistência
  estão provados; a aplicação em `AudioServer`, janela e viewport mora em
  `scripts/main.gd`, em `_aplicar_configuracao`, e não foi provada aqui.
  Parte dela já é coberta pelo `--autotest` de cena (volume em decibéis e
  o mudo no barramento Master).
- **Confirmação da troca e avisos da pesquisa.** O primeiro clique que
  pergunta antes de zerar o acumulado, o segundo que troca, e os avisos
  com o turno em andamento e com a partida encerrada moram em
  `scripts/main.gd`, em `_pedir_pesquisa`, e já são cobertos pelo
  `--autotest` de cena (682 provas no HEAD `1b15b9c`, medido em 08/12/2026),
  então não foram repetidos em `teste_pesquisa.gd`.
- **Pixels da tela de partida nova.** `tools/teste_escolha.gd` (330 provas)
  lê geometria, texto e estado dos controles de `escolha_de_partida.gd`, mas
  não pixel: a suíte roda em `--headless` e o retrato de 62 px só é julgado na
  captura manual, com o jogo aberto.

## 7. O que saiu da lista em 08/12/2026

Cinco dos itens acima ganharam gancho e prova. A prova mora nas suítes que
já existiam, sem suíte nova: quem conta é o `TOTAL_ESPERADO` de cada uma,
que subiu junto.

- **Retrato por semente.** `RETRATO.por_semente(semente)` devolve sempre o
  mesmo `{cor, adorno, emblema, silhueta}`, tudo tirado do vocabulário
  fechado: a paleta é a dos oito povos de `data/sim/povos.json`, na ordem do
  arquivo, e adorno, emblema e silhueta saem de `ADORNOS`, `EMBLEMA.FORMAS`
  e `SILHUETAS`. A mistura é aritmética inteira própria (lowbias32), não o
  `hash()` do motor, que muda com a versão. Provas em `teste_retrato`
  (150 para 165): mesma semente dá o mesmo dicionário em 32 sementes, os
  quatro campos de 256 sementes existem no vocabulário, 256 sementes dão pelo
  menos 200 retratos diferentes (deram 246), a nona não repete a primeira, e
  o sorteio alcança os oito adornos, as oito silhuetas e as oito cores.
  Em 08/12/2026 o gancho ganhou consumidor: a tela de partida nova mostra,
  antes da escolha da nação, o líder que a semente sorteia. A regra do sorteio
  mora numa função só, `Jogo.povo_do_sorteio(ids, semente)`, que a tela e o
  motor chamam, e a prova é cruzada: `teste_escolha` (294 para 330) compara o
  cartão com uma partida de verdade da mesma semente, confere que o cartão não
  escolhe nação nem líder e não entra em `_botoes_lider`, e prova a reserva com
  um catálogo sintético sem líder, onde a face sai de `por_semente` e bate
  campo a campo com a função.
- **Extensão dos adornos na placa.** `RETRATO.caixa_do_adorno(canto, lado,
  adorno, silhueta)` mede o desenho de verdade: um `Pincel` recebe as mesmas
  chamadas que um `CanvasItem` receberia, anota a caixa de cada primitiva com
  a espessura do traço e devolve o total. Em `--headless` não sai pixel, mas
  a coordenada que o código pede é número conferível. As 64 combinações (oito
  adornos por oito silhuetas) são medidas em 62, 96, 128 e 192 px: caixa não
  vazia, sem NaN, dentro do quadrado da placa e começando na parte de cima.
  A medida pegou uma regressão de verdade: o penacho passava do topo em quatro
  das oito silhuetas altas, e o conserto encurta a pluma com um fator
  limitado a 0,35 no pior caso.
- **Desconto por pré-requisito.** `custo_pesquisa()` passou a descontar quando
  qualquer pré-requisito listado é conhecido: Navegação 110 para 88, Mecânica
  210 para 168, Ferrovia 470 para 399, Satélite 1060 para 795, Colônia
  Orbital 1580 para 1264. A prova está em `teste_pesquisa` e em
  `teste_tecnologias`, com a Cerâmica como contraprova, que não tem campo de
  pré-requisito e por isso não desconta.
- **Cancelar pesquisa.** A ordem `cancelar_pesquisa` entrou em
  `scripts/sim/jogo.gd:1324`, despachada para `_comando_cancelar_pesquisa`
  (`:2143`): guarda o `acumulado` no mapa `progresso` do dono, zera o acumulado
  corrente e deixa `atual` vazio. Na tela, `scripts/hud.gd:18` declara o sinal
  `pedido_cancelar_pesquisa`, `:3067` liga o botão do rodapé do cartão ao sinal
  e `:3223` expõe `cancelar_pesquisa_em_exibicao()`; `scripts/main.gd:1733`
  liga o sinal, `:2646` é o `_cancelar_pesquisa` e `:2662` monta o comando. A
  prova mora em `tools/teste_pesquisa.gd:960` a `:1091`: o botão aparece só
  com pesquisa em andamento, fica dentro do cartão, termina antes da dica e
  não encosta no fechar; o clique emite o sinal uma vez e o botão some quando
  não há pesquisa; o comando é aceito, zera o acumulado corrente e guarda o
  acumulado no nó; cancelar sem pesquisa é recusado com o motivo `nenhuma
  pesquisa em andamento` e não perde a sobra; voltar ao nó retoma o guardado;
  trocar de pesquisa guarda os dois lados; o turno sem pesquisa não come a
  sobra; a tecnologia concluída apaga a sobra; o mapa sobrevive ao save na
  versão 6 e um arquivo da versão 5 carrega com o mapa vazio. O que a prova não
  cobre: o aviso `Nenhuma pesquisa em andamento para cancelar.` que
  `_cancelar_pesquisa` dispara quando ninguém pesquisou, porque nesse estado o
  botão não existe na tela e a suíte não chama a função da cena direto.
- **Evento de fim de era.** `jogo.era_fechada_por(dono, tec_id)` deriva a era
  da lista de concluídas, então não existe campo novo para salvar nem carimbo
  para manter (a versão do arquivo é 6, subiu pelo cancelar e não pelo evento).
  Quando a última tecnologia da era conclui, o turno publica `"<povo> entrou na
  era <nome>."`, uma vez só, e o tipo `"era"` entrou na lista do império em
  `scripts/sim/eventos.gd`: a era fechada pelo jogador vira notícia na tela
  dele, a do outro povo não. Provas em `teste_pesquisa` (148 para 154 naquele
  gancho; a suíte fechou o HEAD `ee29c93` com 192 provas) e em `teste_eventos`
  (95 para 97).

## 8. Cobertura dos três ganchos de 08/12/2026

A medição de 08/12/2026, no HEAD `1b15b9c`, somou 33 suítes e 13.396 provas; a de 09/12/2026,
com a legião e o espadachim do Blender, somou as mesmas 33 suítes e 13.410 provas. As três suítes
novas responderam por 6.042 delas, e as quatro provas que a textura ganhou fecharam a conta a
partir das 7.331 do HEAD anterior. A tabela usa a mesma régua da seção 2: linhas de `scripts/`
e provas da suíte que cobre o sistema.

| Sistema | Arquivo | Linhas | Provas | Provas por 100 linhas |
|---|---|---|---|---|
| Inspeção da casa | `scripts/tile_info.gd` (162) e `scripts/ui/inspecao.gd` (309) | 471 | 5.773 | 1.225,7 |
| Floresta de árvore | `scripts/arvores.gd` | 436 | 92 | 21,1 |
| Consulta de atualização | `scripts/atualizacoes.gd` | 434 | 177 | 40,8 |
| **Alvo somado** | os três sistemas | **1.341** | **6.042** | **450,6** |

A taxa da inspeção é alta porque a suíte mede cada uma das 816 casas de uma grade 34 por 24, e
não uma amostra: são sete provas por casa mais 61 fixas, 5.773 no total. `teste_inspecao` cobre
`classificar()` em `scripts/tile_info.gd:105` (bioma, relevo, rendimento, passagem, dono, unidade
e melhoria) e o cartão de `scripts/ui/inspecao.gd`, que desenha três cabeçalhos, TERRENO,
RENDIMENTO e OCUPAÇÃO (`:45-49`), e mostra a melhoria dentro de OCUPAÇÃO quando ela existe. O
cartão não intercepta clique nem ponteiro, e o gancho `_inspecionar` de `scripts/main.gd:3115` é
chamado por `_realce_do_ponteiro`. Continua em aberto o gosto: o dono ainda não aprovou enxugar o
cartão.

`teste_arvores` cobre as três peças de `ferramentas/forma/arvore_*.forma` e a montagem de
`scripts/arvores.gd`: uma `MultiMeshInstance3D` por peça, nove a dezesseis árvores por casa de
floresta, silhueta sorteada pelo endereço da casa e altura final entre 0,15 e 0,70. A suíte cobra
o teto por peça de 220 triângulos (`scripts/arvores.gd:28`), separado do teto de 60 do cenário,
e a tinta de tronco e copa. O dono escolheu o verde de hoje (opção A da captura comparativa) e
pediu mais árvores por casa, o que a densidade de nove a dezesseis atende.

`teste_atualizacoes` cobre `scripts/atualizacoes.gd`: os cinco estados (ocioso, consultando,
atualizado, disponível e falha), o manifesto JSON, o endereço padrão, o tempo limite de 5 s e a
linha da abertura, que fica fora dos cinco itens do título e dos seis do menu da partida. O jogo
nunca se substitui: o botão só abre o download com `OS.shell_open`, em `scripts/main.gd:638`.
Continua em aberto a publicação: falta a build nova no servidor do dono com a versão do manifesto
igual à do jogo.

Os três ganchos também entram na contagem do autoteste de cena, que fechou em 682 provas ok e 0
falhas: a suíte própria é a prova de detalhe, e o autoteste é a prova de que o gancho está ligado
na cena.
