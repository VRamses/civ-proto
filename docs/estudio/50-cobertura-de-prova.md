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
| Configurações | `scripts/ui/config.gd` (277) e `scripts/ui/configuracoes.gd` (483) | 760 | 0 | 103 | 0,0 | 13,6 |
| Pesquisa | `scripts/ui/fluxo_pesquisa.gd` | 783 | 7 | 100 | 0,9 | 12,8 |
| Retrato do líder | `scripts/ui/retrato.gd` | 791 | 0 | 54 | 0,0 | 6,8 |
| **Alvo somado** | os quatro arquivos | **2.334** | **7** | **257** | **0,3** | **11,0** |
| **Projeto** | `scripts/` inteiro, 36 arquivos | **30.944** | **6.158** | **6.408** | **19,9** | **20,7** |

O total de provas do projeto subiu de **6.158 para 6.408** (+250: 103 da
config, 93 da pesquisa, 54 do retrato), acima do piso de 6.400 da tarefa.
O `rodar_testes.cmd` passou de 27 para **29 suítes**.

## 3. O que cada suíte prova

### `tools/teste_config.gd` — 103 provas, `TESTE DE CONFIG OK`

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
`falhas: 0`, em 62 s:

```
acessibilidade 696 | acoes 171 | cidade 559 | combate 63 | construcao 104
conteudo 45 | diplomacia 1183 | economia 78 | escolha 278 | eventos 95
exclusivas 146 | fronteira 60 | ia 114 | modelos 65 | painel_cidade 91
pesquisa 100 | partida 182 | salvar 332 | sim 862 | som 35
tecnologias 93 | territorio 76 | textura 104 | titulo 252 | tutorial 113
visao 150 | vitoria 204 | config 103 | retrato 54
TOTAL_PROVAS=6408
```

`TESTE DA ECONOMIA OK` continua saindo como saía (`provas: 78 | falhas: 0`).
O `balance.gd` de 20 partidas também foi rodado após as mudanças, em 436 s,
e continua saindo `BALANCE OK`: 10 vitórias do jogador e 10 do rival,
nenhuma partida sem fim.

## 5. O que continua sem prova

- **Retrato por semente.** Não existe semente em `scripts/ui/retrato.gd` e
  nenhum líder em `data/sim/lideres.json` tem campo de semente. A entrada
  determinística é o registro do líder, e é ela que a suíte prova. Precisa
  de gancho em `scripts/ui/retrato.gd`: uma função que mapeie semente para
  (cor, adorno, emblema, silhueta), ou um parâmetro de semente em
  `desenhar()`.
- **Pixels do retrato.** Em `--headless` o renderizador é o dummy e a
  textura do viewport volta nula, medido em sonda. O hash prova os dados
  gerados, não os pixels. Comparar pixel exigiria janela, e a suíte não
  abre janela.
- **Extensão dos adornos na placa.** Contorno, medalhão e placa são
  conferidos por geometria; os adornos são limitados por construção (as
  frações e os raios do código), sem prova de caixa delimitadora em tempo
  de execução. Precisa de gancho em `scripts/ui/retrato.gd`: uma função
  pública devolvendo a caixa delimitadora do desenho.
- **Aplicação das configurações no motor.** O estado e a persistência
  estão provados; a aplicação em `AudioServer`, janela e viewport mora em
  `scripts/main.gd`, em `_aplicar_configuracao`, e não foi provada aqui.
  Parte dela já é coberta pelo `--autotest` de cena (volume em decibéis e
  o mudo no barramento Master).
- **Cancelar a pesquisa.** Não existe ordem de cancelar em
  `scripts/sim/jogo.gd`: a escolha só sai por troca (que zera o acumulado)
  ou por conclusão. Precisa de gancho em `scripts/sim/jogo.gd` (um comando
  de cancelar, ou um caminho em `_comando_pesquisar`) e do aviso
  correspondente em `scripts/main.gd`, em `_pedir_pesquisa`.
- **Desconto por pré-requisito.** Não existe regra de desconto em
  `scripts/sim/jogo.gd`: `custo_pesquisa()` devolve o custo do catálogo,
  com ou sem pré-requisito cumprido. O que existe é o desconto do acumulado
  no que falta, e é isso que a suíte prova.
- **Evento de fim de era.** Não existe na simulação: a era é só o
  agrupamento do catálogo. Se o jogo quiser um evento, o gancho é em
  `scripts/sim/jogo.gd`, no avanço do turno, quando a última tecnologia da
  era conclui.
- **Confirmação da troca e avisos da pesquisa.** O primeiro clique que
  pergunta antes de zerar o acumulado, o segundo que troca, e os avisos
  com o turno em andamento e com a partida encerrada moram em
  `scripts/main.gd`, em `_pedir_pesquisa`, e já são cobertos pelo
  `--autotest` de cena (631 provas), então não foram repetidos em
  `teste_pesquisa.gd`.
- **`scripts/ui/escolha_de_partida.gd` (1.251 linhas).** A tela que sorteia
  líderes pela semente e desenha os retratos ficou fora do escopo desta
  tarefa e continua sem suíte própria.
