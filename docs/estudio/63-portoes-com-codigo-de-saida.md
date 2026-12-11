# 63 - Portões com código de saída

A frente T3 da análise pedia uma coisa só: o portão que fala. Até aqui o único
lugar onde um portão vermelho aparecia era o `build/portoes.txt`, escrito por um script que o
git ignorava; quem clonava o repositório não tinha portão nenhum, e quem rodava o script não
recebia código de saída. Dava para terminar uma rodada com o autoteste vermelho e o processo
sair como sucesso. Esta nota registra a decisão (o portão virou arquivo versionado) e a
medição (o que cada portão prova, o que ele custa e a prova de injeção que faz cada um ficar
vermelho sozinho).

> **Escrita em 11/12/2026**, sobre a árvore de trabalho depois da T3 (as mudanças desta frente
> não foram commitadas). Nada de Godot foi rodado para esta nota, e git também não: os números
> que dependem do motor ou do repositório versionado estão ditos como piso do critério de
> aceite, não como medição. O que foi medido foi o script: a suíte de injeção de 28 casos, os
> quatro portões de Python e o estado de cada arquivo. A correção do marcador do 4e e a fixture
> por arquivo (seções 3 e 6) foram medidas na mesma data, depois da T3.

## 1. O que estava errado

O `build/portoes.ps1` de antes da T3 tinha 23 linhas e quatro defeitos, todos visíveis na
leitura do arquivo (que foi substituído nesta frente):

- **não olhava `$LASTEXITCODE`**: rodava `cmd /c ".\rodar_testes.cmd"` e seguia, então um
  vermelho de suíte não mudava o resultado da rodada;
- **cortava a saída com `Select-Object -Last`**: 6 linhas da importação, 8 das suítes, 12 do
  autoteste; a cabeça do log, que é onde a falha costuma aparecer, era jogada fora antes de
  chegar ao `build/portoes.txt`;
- **cravava o caminho do usuário**: raiz, Godot e Python em `C:\Users\victo\...`, então o
  script só funcionava nesta máquina e neste usuário;
- **não estava no git**: o `.gitignore` ignora `/build/`, então a definição dos portões não
  existia para quem clonasse o repositório.

O critério de aceite da T3, que esta nota fecha, era: com falha provocada em cada portão, um de
cada vez, o script sai com código 1 e imprime `FALHOU` naquele portão; com rodada limpa, sai
com código 0.

## 2. A decisão: o portão mora no repositório

O portão virou `tools/portoes.ps1`, 492 linhas, versionado junto com `tools/` e `ferramentas/`.
O motivo é de propriedade: a definição de "o que é um repositório verde" é regra do
repositório, não do computador de quem roda. Enquanto ela morava em `build/`, cada máquina podia
ter uma cópia diferente e o git não guardava nenhuma.

O que continua local, e por quê:

- `build/portoes.ps1`, 18 linhas (eram 23): casca que só repassa `@args` e o código de saída.
  Não decide nada, para não voltar a divergir;
- `build/portoes_trava.ps1`, 30 linhas (eram 12): a casca com a trava de um Godot por vez, em
  `%TEMP%\civproto-godot.lock`. A trava é do ambiente (`%TEMP%` é de cada máquina), então
  fica local; ela chama `tools\portoes.ps1` e propaga o código de saída.

Nenhum caminho de usuário sobrou. A descoberta é toda por ambiente:

- **raiz**: `Split-Path -Parent $PSScriptRoot`, conferida contra `project.godot`;
- **Godot**: `-Godot`, `CIVPROTO_GODOT`, o `4.7.2\Godot_v4.7.2-stable_win64_console.exe` em
  `%LOCALAPPDATA%\Programs\Godot`, senão o `*_console.exe` mais novo da pasta;
- **Python**: `-Python`, `CIVPROTO_PYTHON`, o `python.exe` do PATH (fora do `WindowsApps`),
  senão o `python.exe` mais novo em `%LOCALAPPDATA%\Programs\Python`.

Medido: chamado de `C:\` com `-File` absoluto, o script imprimiu
`portoes: raiz C:\Users\victo\Documents\Projetos\CivProto` e saiu 0, sem depender do diretório
de onde foi chamado. Ferramenta ausente não derruba o script: o portão daquela ferramenta fica
vermelho com motivo que diz qual falta e como apontá-la (`-Godot`, `CIVPROTO_GODOT`), e o
espelho mostra `NAO ENCONTRADO` no lugar do caminho.

## 3. O contrato: código de saída mais marcador

A regra de decisão de cada portão é dupla, de propósito:

1. **código de saída** do processo (`$LASTEXITCODE`). Pega ferramenta que quebra, suíte que
   sai com erro, script que morre;
2. **marcador obrigatório no log inteiro**, por regex. Pega o caso que o código não pega:
   processo que sai 0 sem ter feito o trabalho. O `checar_refs.py` sem `--falhar` sai 0 mesmo
   com problema; rodada cortada no meio sai 0 sem o `RESULTADO: ok`; suíte que não compila
   sai sem imprimir `provas:`, que é justamente o que o `rodar_testes.cmd` detecta e agora o
   portão confere de novo por marcador.

Além dos dois, cada portão tem duas travas a mais: **marcadores proibidos** (texto que diz
falha, como `RESULTADO: falha`, `Dados invalidos`, `FALTA `) e, onde existe, **piso de provas**.
O contrato de saída é curto: rodada limpa sai 0; qualquer portão vermelho sai 1; todos os
portões rodam sempre (sem parada no primeiro) para o espelho mostrar tudo o que está vermelho
de uma vez; e cada portão vermelho imprime uma linha `FALHOU: <id> <nome>: <motivo>`.

| id | o que prova | aprova com | reprova com |
|---|---|---|---|
| 1 | a bateria das 34 suítes rodou limpa | `suites com falha: 0` | `falhas: 1` a `falhas: 9` |
| 3 | o autoteste fechou com 748 provas | `AUTOTEST OK` e 748 | `AUTOTEST FALHOU`, `SCRIPT ERROR` |
| 4b | nenhuma referência com número de linha | `RESULTADO: ok` | `RESULTADO: falha` |
| 4c | todo `.glb` com fonte versionada | `RESULTADO: ok` | `RESULTADO: falha` |
| 4d | nenhum travessão em arquivo versionado | `RESULTADO: ok` | `RESULTADO: falha` |
| 4e | silhueta das peças 3D legível | as duas linhas, ver abaixo | `FALTA `, `nenhuma peca` |
| 5 | os dados do catálogo válidos | `Dados validos.` | `Dados invalidos` |

O portão 4e aprova com duas regex, e as duas são obrigatórias, porque a medida tem duas partes:
a peça tem de existir e o detector tem de fechar sem falha. As duas são o texto que o
`silhuetas.py --portao` imprime na rodada real, conferido em
`build\portoes_logs\4e-silhuetas.log`:

```
silhuetas: \d+ pecas, nucleo de \d+ px no frontal e de \d+ px a 52 graus
silhuetas: pares de mesma peca: 0, na faixa de alerta registrada: 2, na faixa sem registro:
0, falhas: 0
```

A segunda aparece quebrada aqui só para caber em 100 colunas; no script é uma linha só. O
`falhas: 0` é literal, nunca `\d`: falha de silhueta tem de reprovar. O `2` da faixa de alerta
está preso de propósito, porque é valor medido: se a faixa mudar, o portão fica vermelho e
alguém confere, em vez de a mudança passar verde. A primeira versão do marcador era
`silhuetas:.*0 falhas`, que nunca casaria o texto real (o script imprime `falhas: 0`); ela
passava no teste de injeção porque a fixture repetia o comentário do script em vez da saída
dele, e o defeito só apareceu na rodada de verdade: portão vermelho com o processo em código 0.

Detalhes que o desenho fixou:

- **numeração**: o autoteste é o portão `3`, número do critério de aceite e do script antigo
  (`=== 3. autotest ===`). A lista da tarefa o chamava de 2. O antigo "4. mortos"
  (`checar_mortos.py`) ficou fora porque não está na lista da T3, e o antigo "1. import dos
  GLB" foi absorvido pelo portão 1, porque o `rodar_testes.cmd` já roda `--import` duas vezes
  nas linhas 22 e 23 (duas passadas de propósito, medido em 08/12/2026: uma passada deixou 2
  arquivos em `.godot/imported` e a suíte de retrato deu 68 falhas falsas);
- **portão 1 não tem piso próprio**: cada suíte já carrega `TOTAL_ESPERADO` e falha sozinha
  quando perde prova; o portão soma as `provas: N` do log inteiro só para o espelho mostrar o
  total da rodada (13.492 é o total esperado no critério de aceite, piso e não medição desta
  frente);
- **proibido `falhas: [1-9]`** não casa com `falhas: 0`, então a rodada limpa passa e a suíte
  com uma falha reprova mesmo que o texto venha antes do `suites com falha: 0` da última linha;
- **o código é o do processo filho**: a linha leva programa e redirecionamento juntos
  (`... > log 2>&1`), e o `cmd` devolve o código do programa. Medido: `& script.ps1` com
  `exit 3` deixa `$LASTEXITCODE` em 3 e o chamador continua, que é o que a casca lê.

## 4. O log inteiro e o espelho

Cada portão grava o log **inteiro** em `build\portoes_logs\<id>-<nome>.log`, e o veredito lê o
arquivo de volta com `Get-Content -Raw`, nunca a memória do pipeline. A ordem e o `stderr` são
preservados porque o redirecionamento é feito no nível do `cmd`, não no pipeline do PowerShell:
medido em sonda, `2>&1 | ForEach-Object` funciona mas joga as linhas de `stderr` para o fim e
perde a ordem; a linha de `cmd` com `> log 2>&1` manteve a ordem e o código.

O espelho de cada rodada é o `build\portoes.txt`, e é o que o dono lê. Ele tem cabeçalho com
data, raiz, Godot, Python, se a rodada foi simulada, e uma linha por portão mais o resultado:

```
# simulacao: nao
[OK] 3 autoteste | codigo 0 | provas: 748 | log: build\portoes_logs\3-autoteste.log
[FALHOU] 4b refs | codigo 0 | motivos: achou proibido [RESULTADO: falha] | log: ...
FALHOU: 4b refs: achou proibido [RESULTADO: falha]
RESULTADO: falha (1 portao(oes))
```

O espelho aponta o log, não o substitui: veredito e motivo ficam nele, a saída inteira fica no
log do portão. Os dois vivem em `build/`, que o git ignora, e são refeitos a cada rodada. A
linha de simulação existe para uma rodada de teste nunca passar por rodada real no espelho.

## 5. O portão 3 e o piso de 748

O portão 3 roda `godot --path <raiz> --autotest --quit-after 2400` e só aprova com duas coisas
juntas: o marcador `AUTOTEST OK` e pelo menos 748 provas, contadas por regex da **última**
ocorrência de `provas_ok= N` no log. O `main.gd` imprime `log provas_ok= N falhas= M` (linha
5687), depois `AUTOTEST FALHOU: N prova(s)` e `quit(1)` quando há falha, ou `AUTOTEST OK` e
`quit()` quando não há (linhas 5689 a 5693).

O piso é independente do marcador e não é redundante: um autoteste que perca provas pode
terminar com `AUTOTEST OK` e mesmo assim estar mais pobre que ontem. 748 é o piso do critério
de aceite da T3, e é piso, não número medido nesta frente. A mesma linha `provas_ok=` também é
impressa pelos modos `_so_construcao` (linha 10264) e `_so_textura` (linha 10280), que não
imprimem `AUTOTEST OK`: apontar o portão para um desses modos reprova por marcador, que é o
comportamento certo (eles não são a bateria completa).

Risco registrado na análise e que vale repetir: o `--quit-after 2400` é teto de quadros, não
de segundos. Se o autoteste ficar mais lento e não terminar dentro do teto, o portão fica
vermelho por falta de `AUTOTEST OK`. Isso é o desejado (um portão antes verde e silencioso
agora aparece), e o teto sobe se a rodada real mostrar o corte.

## 6. A suíte de injeção

`tools/portoes_teste.ps1`, 209 linhas, é a prova de que o portão sabe ficar vermelho sem
depender de Godot, Python ou git. Cada caso roda o `tools/portoes.ps1` de verdade, em outro
processo de PowerShell 5.1, com **todos** os portões trocados por uma fixture local: um `.cmd`
que imprime um texto e sai com um código fixo. O caminho exercitado é o que interessa
(processo, código, log em disco, regex, veredito, código de saída), só o comando por trás da
fixture é falso. Logs e espelho de cada caso vão para `%TEMP%`, então o `build/portoes.txt` de
verdade não é tocado.

Resultado medido: **28 casos, 28 ok, saída 0**.

| grupo | casos | o que o caso faz | código medido |
|---|---|---|---|
| `codigo-<id>` | 7 | a fixture sai 1 imprimindo texto saudável | 1 em cada |
| `vazio-<id>` | 7 | a fixture sai 0 sem imprimir nada | 1 em cada |
| `cabeca-<id>` | 7 | falha na primeira linha, 40 de enchimento, cauda saudável | 1 em cada |
| `provas-747` | 1 | `AUTOTEST OK` com 747 provas | 1, motivo `provas 747 < 748` |
| `limpa` | 1 | todos os portões saudáveis | **0**, 7 `[OK]`, `provas: 748` |
| `casca-verde` | 1 | `build\portoes.ps1` com tudo saudável | 0 |
| `casca-vermelha` | 1 | `build\portoes.ps1` com o portão 4c quebrado | 1, `FALHOU: 4c` |
| `ambiente-4d` | 1 | injeção só por variável de ambiente, sem parâmetro | 1, `FALHOU: 4d` |
| `silhueta-falhas-1` | 1 | texto real do 4e com `falhas: 1` | 1, motivo `sem marcador` |
| `silhueta-sem-nucleo` | 1 | texto real do 4e sem a linha do núcleo | 1, motivo `sem marcador` |

O caso `cabeca` é o que ataca o defeito antigo: a falha fica na primeira linha, seguida de 40
linhas de enchimento e de uma cauda saudável. O log do portão foi gravado com **43 linhas** e a
falha na linha 1 foi encontrada; o `Select-Object -Last 8` do script antigo nunca veria. Em
todo caso vermelho o teste também cobra que exista **um único** portão vermelho, para garantir
que a falha injetada não vazou para os outros.

Os casos `silhueta-*` não usam texto escrito à mão: o parâmetro
`-Simular <id> -SimularFixture <arquivo.txt>` troca a fixture pelo arquivo, lido linha a linha
e devolvido com código 0. É assim que eles injetam o texto real do 4e, copiado de
`build\portoes_logs\4e-silhuetas.log`, com uma diferença só: `falhas: 1` no primeiro caso e a
linha do núcleo ausente no segundo.

A fixture por arquivo tem três recusas medidas, todas saída 1 antes de qualquer portão rodar:

```
FALHOU: simulacao: -SimularFixture exige -Simular <portao>
FALHOU: simulacao: -SimularFixture nao combina com -SimularTudoVerde
FALHOU: simulacao: fixture nao existe <caminho>
```

Os dois casos novos fecham a distinção que faltava na suíte: os casos vermelhos já provavam a
linha `FALHOU: <id>`, o log e o espelho, mas não de onde vinha o vermelho; agora
`silhueta-falhas-1` e `silhueta-sem-nucleo` cobram `| codigo 0 | motivos:` na linha do
vermelho, então o vermelho veio do marcador, não do código do processo filho. Um marcador que
não casa o texto real e uma fixture que repete o comentário do script passam verdes num teste
que só olha o código, e foi exatamente o que aconteceu com o 4e.

O que a suíte prova: o contrato de código, a linha `FALHOU: <id>`, o espelho, o log inteiro, o
piso do portão 3, o vermelho por marcador com o filho em código 0 e a propagação pelas cascas.
Para o 4e, prova também que cada linha da fixture existe literalmente no log real da rodada
(conferência feita lendo os `$defs` do script pelo AST e aplicando cada regex ao log, sem rodar
portão; portões 1, 3, 4b, 4c, 4d, 4e e 5 com 4/4, 2/2, 2/2, 2/2, 2/2, 3/3 e 4/4 linhas
encontradas) e que o portão aceita o texto real e reprova variação no lugar certo: o portão 1
somou 13.700 provas e o portão 3 fechou em 748, como no espelho da rodada. O que ela não prova:
que a fixture reproduza a saída completa do processo, nem o comportamento das ferramentas
reais, que é o que a rodada de verdade mede; e a fixture é cópia de um log, então mudança de
formato no texto do script pede cópia nova, não herda a antiga.

## 7. O que os portões custam

| portão | processos por rodada | teto do processo |
|---|---|---|
| 1 | 2 importações mais 34 suítes | 900 quadros por suíte |
| 3 | 1 Godot | 2.400 quadros |
| 4b, 4c, 4d, 4e | 1 Python cada | sem teto |
| 5 | 1 Godot | sem teto |

**Tempo de parede por portão: não medido.** Ninguém cronometrou a rodada nesta frente, e o
espelho guarda só a data e a hora do início, não a duração de cada portão. O que se sabe é o
desenho do custo: o portão 1 é o caro (36 processos Godot, duas importações incluídas), o 3 é
um Godot só, e os quatro de Python são processos curtos. Cronometrar é melhoria de próxima
rodada, não desta.

Medido nesta árvore em 11/12/2026, sem Godot e sem git, com os scripts em chamada direta (os
portões ainda não rodaram em conjunto): `checar_refs.py --falhar` fechou `RESULTADO: ok` com
86 arquivos e 0 problema, saída 0; `checar_fontes.py --falhar` fechou `RESULTADO: ok`, saída 0;
`checar_mortos.py --falhar` (fora do conjunto de portões) achou 0 constante sem uso, saída 0;
`silhuetas.py --portao` mediu 14 peças, núcleo de 96 px no frontal e de 209 px a 52 graus,
0 pares da mesma peça, 2 na faixa de alerta (o número que o marcador prende) e 0 falhas,
saída 0. Não medidos aqui: o portão 4d, que chama `git ls-files`, e os portões 1, 3 e 5, que
chamam Godot.

## 8. O que os portões não cobrem

1. **Nada visual.** Pixel, cor, layout, sombra e som não passam por portão nenhum. A única
   medida de imagem do conjunto é a silhueta da peça 3D (`silhuetas.py --portao`, 14 peças,
   núcleo de 96 px, 0 pares), e ela olha a peça em disco, não a tela. Captura de tela continua
   sendo olho humano.
2. **Regra de jogo.** Quem prova regra é a bateria de suítes e o autoteste; os portões provam
   que eles rodaram limpos e com o piso de provas. Portão não substitui prova.
3. **Arquivo ainda não versionado.** O portão 4d varre `git ls-files`, então travessão em
   arquivo novo que ainda não foi rastreado passa até o arquivo entrar no git. Esta nota, por
   exemplo, só entra na varredura depois de rastreada.
4. **Portão dos mortos de fora.** O `checar_mortos.py` estava no script antigo e não está na
   lista da T3: é cobertura que esta rodada perdeu, e fica como pendência explícita, não como
   esquecimento.
5. **Duas rodadas ao mesmo tempo.** Só a casca com trava (`build\portoes_trava.ps1`) impede
   dois Godot simultâneos; chamar `tools\portoes.ps1` direto não pega a trava.
6. **Autoteste cortado.** Se o `--quit-after 2400` cortar a rodada, o portão fica vermelho por
   marcador ausente. É vermelho barulhento, não verde falso, mas o teto pode precisar subir.
7. **O espelho não é a evidência.** Quem lê só o espelho vê veredito e motivo; a saída inteira
   está no log do portão, e é lá que se investiga.
8. **A trava não foi exercitada no teste.** A suíte de injeção não chama
   `build\portoes_trava.ps1`, porque a trava usa caminho fixo em `%TEMP%` e poderia colidir com
   uma rodada real. A propagação dela é o mesmo padrão da casca testada, mas a execução dela é
   "não conferi".

## 9. Como rodar

Rodada de verdade, a que o dono usa:

```
cd C:\Users\victo\Documents\Projetos\CivProto
powershell -NoProfile -ExecutionPolicy Bypass -File build\portoes_trava.ps1
```

O código de saída fica em `$LASTEXITCODE` e o resumo em `build\portoes.txt`:

```
Get-Content build\portoes.txt
Get-Content build\portoes_logs\3-autoteste.log
```

Para provar o vermelho sem tocar em nada real, injetando um portão de cada vez:

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\portoes_teste.ps1
powershell -ExecutionPolicy Bypass -File tools\portoes.ps1 -Simular 4c -SimularModo codigo
powershell -NoProfile -ExecutionPolicy Bypass -File tools\portoes.ps1 `
  -Simular 4e -SimularFixture build\portoes_logs\4e-silhuetas.log
```

A injeção aceita `codigo`, `vazio`, `cabeca` e `provas`, e também por ambiente
(`CIVPROTO_PORTOES_SIMULAR`, `CIVPROTO_PORTOES_MODO`, `CIVPROTO_PORTOES_TUDO_VERDE=1`). O
`-SimularFixture <arquivo.txt>` exige `-Simular <id>` e põe no lugar da fixture o texto do
arquivo, com código 0: é o que permite injetar a saída real de um log, como no exemplo acima,
que roda limpo porque é o texto que o script imprime. O `-LogDir` e o `-Mirror` desviam o log e
o espelho, e é assim que a suíte de injeção não encosta no espelho real: rodada simulada sem
eles sobrescreve o `build\portoes.txt` de verdade, então aponte os dois para `%TEMP%`.

## Oitavo portao

Em 11/12/2026 entrou o portao 2, o estado do jogo em 200 turnos, no numero que estava vago. Ele nao
decide por marcador de texto do jogo: compara 20 assinaturas de estado com uma tabela travada. Ver
[71-portao-2-estado-do-jogo](71-portao-2-estado-do-jogo.md). A suite de injecao passou de 7 para 8
portoes e de 28 para 31 casos.
