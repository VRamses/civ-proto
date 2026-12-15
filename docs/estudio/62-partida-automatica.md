# 62 - A partida automática

> **Escrito em 11/12/2026**, no repositório `VRamses/civ-proto`, branch `main` (as mudanças ainda
> não foram commitadas). Motor Godot `4.7.2.stable.official.ed1daf0bf`, tudo `--headless`. Fecha o
> item "Autosave e continuar" que o documento 10 deixou aberto: gravar ao encerrar turno, carregar
> ao abrir o jogo e decidir o que acontece quando o arquivo está estragado.
>
> A decisão central é que o automático **nunca ocupa o lugar do F5**. Ele mora num arquivo
> separado, `user://autosave.json`, e a abertura escolhe o mais novo dos dois. O F5 continua sendo
> exatamente o que o jogador mandou guardar.
>
> Esta nota registra decisão e medida, não o caminho: o que o autosave é, por que ele não briga com
> o save do jogador, como a carga escolhe entre os dois, o que a conferência passou a exigir, os
> cinco arquivos estragados que a suíte recusa e o custo medido por gravação.

## 1. A decisão: dois arquivos, dois donos

O documento 10 registrou o problema antes de a solução existir: com um caminho só, gravar a cada
turno sobrescreveria em silêncio o save que o jogador pediu com F5. A saída foi não compartilhar o
arquivo. O automático ganhou o dele.

| Arquivo | Quem escreve | Quando | Dono |
|---|---|---|---|
| `user://partida.json` | F5, o Salvar e o Sair | quando o jogador pede ou sai | o jogador, sempre |
| `user://autosave.json` | o fim de cada turno | no último passo do turno | o jogo, calado |

Os dois guardam o mesmo envelope e o mesmo estado, na mesma versão de formato. A diferença é de
política, não de conteúdo: um é escolha do jogador, o outro é rede de segurança.

O caminho de cada um é campo de instância da cena (`caminho_salvo`, `caminho_automatico`), não
constante. A constante `CAMINHO_AUTOMATICO` continua existindo para o resto do jogo ler o valor
padrão, e a suíte do título troca os dois campos antes de montar a cena para não escrever no
`user://` de quem está jogando.

## 2. O que a gravação automática é

O autosave é uma chamada no último passo de `_next_turn`, em `scripts/main.gd`, depois de
`_verificar_fim` e de `_talvez_abrir_pesquisa`. A ordem importa: quando a gravação acontece, o turno
já está inteiro na simulação e é o mesmo que o HUD mostra, então o arquivo nunca guarda um turno que
o jogador não viu terminar.

Ele obedece à mesma guarda da gravação de saída, `_deve_gravar_ao_sair`:

- a partida existe e não está na tela de título;
- a partida não está encerrada;
- a execução não é de prova (`em_prova` falso), porque partida de autoteste, de medição e de captura
  é sintética e não pode escrever no `user://` do jogador.

A gravação em si é a mesma de sempre: `Salvar.gravar`, com o arquivo temporário e a troca em duas
renomeações. O texto nasce no `.tmp` e só entra no lugar depois de fechado, então um desligamento no
meio da escrita não trunca o autosave, e o autosave anterior continua no disco. A gravação de saída,
do Sair do menu e do X da janela, usa o mesmo portão e o mesmo caminho do F5.

Falha de gravação do automático fica calada. Um cartão por turno viraria ruído em cima do mapa e, no
meio do turno, o jogador não tem o que fazer com o aviso: o F5 continua no lugar dele.

## 3. Por que ele nunca passa por cima do F5

Porque o caminho é outro. O automático nunca abre `partida.json` para escrita, e o F5 nunca abre
`autosave.json`. A prova não é de leitura de código: a suíte do título grava com o F5, vira dois
turnos sem F5 e compara o arquivo do jogador byte por byte com o que o F5 deixou. O resultado é
igual, e a pasta da prova não tem `partida.json` nenhum antes desse F5, mesmo com três turnos já
virados.

O `.bak` e o `.tmp` do autosave também não aparecem como opção de carregamento: a lista só olha
arquivo terminado em `.json`, então o penúltimo autosave não vira linha de F9.

## 4. Como a abertura escolhe entre o automático e o manual

A escolha é uma função só, `Salvar.mais_novo_entre(a, b)`, em `scripts/sim/salvar.gd`. A cena não
tem regra própria: `_caminho_mais_novo` chama essa função, e a lista de F9 classifica cada arquivo
com a mesma leitura. Uma regra duplicada na cena poderia divergir da lista, e o jogador veria uma
coisa na abertura e outra no F9.

A data que decide é o `gravado_em` do envelope, em ISO 8601 UTC, que ordena como texto. As regras,
todas com prova:

| Situação | Escolha | Por quê |
|---|---|---|
| os dois existem, datas diferentes | o de data maior | é o mais recente de verdade |
| os dois existem, mesma data | o save do jogador | empate fica com a escolha explícita dele |
| só um existe | o que existe | o ausente não é candidato |
| nenhum existe | o caminho do save do jogador | é o caminho que a mensagem de recusa cita |
| caminho em branco | o outro | caminho vazio nunca vira escolha |

O `Continuar` do título aparece quando qualquer um dos dois existe (`_tem_jogo_salvo`), e abre o
mais novo. O rótulo da tela recebe o mesmo caminho que a carga vai usar, para não prometer um
arquivo e abrir outro. Na lista de F9 os dois aparecem como linhas separadas: o do jogador com o
nome do arquivo, o automático com `Automático, turno N`, e o automático estragado como
`Automático  ·  inválido`, sem prometer turno que não foi lido.

## 5. A carga segura: arquivo estragado não custa a partida

Antes, o retrato do arquivo era aplicado no `jogo` vivo. Um arquivo que passasse da leitura deixava
a simulação pela metade e a cena desenhando outra coisa: a partida em andamento se perdia por causa
de um arquivo que não era dela.

A ordem de `_carregar_partida`, em `scripts/main.gd`, agora é:

1. `Salvar.ler` o arquivo;
2. `Salvar.conferir` o estado, com a versão de origem do arquivo;
3. criar um `Jogo` separado e chamar `carregar_retrato` nele;
4. só depois de o candidato voltar inteiro, trocar o `jogo` da cena e reconstruir a grade.

Enquanto os passos 1 a 3 não terminam, nada da cena foi tocado. Se qualquer um recusar, a cena
devolve `false`, avisa o motivo quando há HUD e segue com a partida que estava na tela. O tutorial e
a pesquisa em aberto só são reiniciados depois da troca, então um arquivo recusado também não mexe
neles.

## 6. O que o `conferir` endureceu

`Salvar.conferir` já recusava turno, unidades, cidades e território. Nesta rodada ele passou a
recusar também o que faltava, cada coisa com motivo próprio, porque o motivo é o texto que a lista
de F9 e o aviso de recusa mostram ao jogador:

- **semente**: `falta semente` quando a chave não existe, `semente nao e inteiro` quando existe e
  não é inteiro. Sem a semente o mapa carregado não é o mapa gravado.
- **jogadores**: precisa ser lista, não pode ser vazia, cada item precisa ser objeto com `id`
  inteiro e não negativo, e dois jogadores não podem repetir o id. São sete motivos distintos:
  `falta jogadores`, `jogadores nao e lista`, `jogadores vazio`, `jogador N nao e objeto`,
  `jogador N sem id`, `id do jogador N nao e inteiro nao negativo` e
  `jogador N repete o id M`.
- **largura e altura**: exigidas desde a versão 6, com
  `falta largura` e `falta altura`, e recusadas quando não são inteiro de pelo menos 2. Arquivo v1 a
  v5 não tinha de onde tirar o tamanho do mapa e continua abrindo: a exigência é condicionada à
  versão de origem, e `conferir` recebe essa versão por parâmetro.
- **string numérica**: `_inteiro` só aceita inteiro ou float com parte fracionária zero. Um arquivo
  com `"semente": "20261201"` é recusado, mesmo que o texto pareça um número, porque o JSON gravado
  pelo jogo nunca escreve número como texto e ler assim esconderia um arquivo estragado.

A exceção declarada é o campo `vivo` do jogador. O `jogo.gd` não guarda esse campo (quem caiu é
derivado de `eliminados`), então exigi-lo recusaria todo save real. `vivo` é conferido como
booleano só quando existe.

## 7. Os cinco arquivos estragados, e onde cada um para

A prova monta cinco arquivos maus e confere que o jogo os recusa. Nos quatro primeiros a leitura
passa, porque o JSON existe e a versão é aceita; quem recusa é a conferência, cada um com o motivo
próprio. O quinto nem chega a ser JSON.

| Caso | Quem recusa | Motivo medido |
|---|---|---|
| autosave sem a chave `largura` | `conferir` | `falta largura` |
| `jogadores` como texto | `conferir` | `jogadores nao e lista` |
| tile da unidade 1 com só o `x` | `conferir` | `tile da unidade 1 nao tem dois numeros` |
| autosave sem `semente` | `conferir` | `falta semente` |
| arquivo cortado ao meio | `ler` | `texto nao e JSON` |

A suíte do título repete os mesmos casos no caminho da cena, e a prova que importa é a de depois:
`cena.jogo` continua sendo o mesmo objeto e a assinatura da partida continua igual. O arquivo torto
não muda a partida em andamento nem por um campo.

## 8. A medida

O instrumento é `tools/medir_salvar.gd`. Ele inicia uma partida no pior caso do retrato (mapa 44x30,
seis donos, semente 20261211), joga até o turno 20 e mede 40 gravações completas. Cada amostra faz
`retrato_para_arquivo`, `Salvar.montar` e `Salvar.gravar`, com o relógio abrindo antes do retrato e
fechando depois da escrita: o número é o custo que uma virada de turno paga.

```
godot --headless --path . --script tools/medir_salvar.gd --quit-after 900
```

O `godot` acima é o binário de console do pacote 4.7.2 stable, o mesmo que roda as suítes. O
instrumento imprime o cabeçalho da partida, a linha da medida e o veredito do orçamento. Da saída de
11/12/2026, o cabeçalho e o veredito, copiados como saíram:

```
semente 20261211 | mapa 44x30 | donos 6 | turnos jogados 20 | amostras 40
orcamento do autosave: p95 <= 30 ms | medido 10.38 ms | PASSOU
```

A linha da medida, campo por campo:

| Campo | Valor |
|---|---|
| `gravacoes medidas` | 40 |
| `p50` | 8,27 ms |
| `p95` | 10,38 ms |
| `max` | 11,96 ms |
| `media` | 8,53 ms |
| `arquivo` | 38.053 bytes |
| `falhas` | 0 |

O orçamento era p95 de até 30 ms por gravação. O medido é **10,38 ms de p95**, 34,6% do teto, com
máximo de 11,96 ms e arquivo de 38.053 bytes. Nenhuma das 40 gravações falhou, e o instrumento só
sai com código zero quando o p95 cabe e não há falha.

## 9. O que as suítes passaram a cobrar

`tools/teste_salvar.gd` está em **477 provas, 0 falhas** (eram 415 no documento 10, mais 62). As
novas cobrem a escolha do mais novo com empate e com arquivo ausente, os cinco arquivos estragados,
a conferência endurecida de semente, jogadores, largura e altura, e a volta exata de um autosave do
turno 20 numa simulação nova.

`tools/teste_titulo.gd` está em **304 provas, 0 falhas**, com o bloco novo do autosave, da escolha
do mais novo e da carga segura. Elas andam pela cena de verdade:
três turnos sem F5 não escrevem `partida.json` e escrevem o autosave no turno da partida; o F5
depois de dois turnos continua byte por byte igual; a escolha do Continuar sai da mesma função do
Salvar; a lista de F9 mostra duas linhas com o autosave nomeado pelo turno; os quatro arquivos
tortos e o truncado são recusados com a partida idêntica em objeto e assinatura; e o autosave do
turno 20 volta numa cena com a grade do tamanho gravado.

As duas suítes rodam sem tela:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/teste_salvar.gd
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/teste_titulo.gd
```

## 10. Limite honesto: o que esta nota não prova

- **Queda entre as duas renomeações da escrita atômica.** A prova da seção 10.1 mata o jogo com
  `taskkill /F` depois de um turno gravado, e o arquivo volta inteiro; o instante exato que separa o
  temporário da primeira renomeação, não. Continua sem exercício.
- **Disco cheio, permissão negada e antivírus segurando o arquivo** não foram testados no autosave.
  A suíte do salvar cobre o temporário bloqueado por uma pasta de mesmo nome, e só.
- **O botão Continuar e a cortina de 240 ms** não são clicados por suíte nenhuma. O que está provado
  é `_tem_jogo_salvo`, `_caminho_mais_novo` e `_carregar_partida`; o caminho do botão até a carga,
  com a transição no meio, não. A prova da seção 10.1 usa o mesmo `_caminho_mais_novo` e o mesmo
  `_carregar_da_lista` do botão, mas monta a partida por chamada direta em vez de clique.
- **A gravação de saída** (Sair do menu e X da janela) compartilha o portão com o autosave, mas não
  tem prova própria: nenhuma suíte chama `_salvar_ao_sair` nem fecha a janela, e o portão
  `_deve_gravar_ao_sair` não é perguntado por nenhuma prova.
- **Partida encerrada** não grava automático nem na saída, por causa do portão. É regra declarada no
  código, não medida: nenhuma prova verifica que o último turno de uma partida vencida não é
  autosaved.
- **A medida repete o mesmo estado.** As 40 amostras gravam o mesmo turno 20 quarenta vezes, então o
  número não cobre o custo ao longo de uma partida inteira nem o tamanho do arquivo em turnos
  anteriores. O pior caso do retrato é a premissa, não uma varredura de turnos.
- **Máquina e disco.** O p95 de 10,38 ms foi medido nesta máquina, com o `user://` no disco dela.
  Não medi em disco lento, em máquina mais fraca nem com o arquivo grande de outra partida.
- **Limites do mapa.** `conferir` olha a forma das casas, não se a coordenada existe no mapa. Um
  tile fora da grade passa na conferência; não conferi o que a simulação faz com ele.
- **Sem checksum.** Um arquivo que é JSON válido, na versão certa e com todos os campos na forma
  certa passa, mesmo que os valores não façam sentido no jogo. Integridade de conteúdo não é
  conferida.

## 10.1 A morte brusca, executada

O que faltava nas duas primeiras versões desta nota, agora medido. `tools/prova_autosave.gd` tem dois
modos, e os dois rodam sobre a cena de verdade, com janela e Vulkan, porque a partida precisa de
viewport para montar grade, HUD e peças:

1. `--modo=jogar`: monta `main.tscn`, abre uma partida de 30 por 22 com a semente 20261212, Roma
   contra Egito e Maias, e vira turno a turno. Depois de cada virada grava no log o turno, o tamanho
   do autosave em disco e a assinatura de estado da simulação viva.
2. De fora, `taskkill /F` no processo, no meio da pausa depois de um turno gravado, sem aviso nenhum
   ao jogo.
3. `--modo=reabrir`: processo novo, nada em memória. Monta a partida, escolhe o arquivo por
   `_caminho_mais_novo()`, confere o envelope, carrega o retrato num `Jogo` novo e depois carrega pela
   cena com `_carregar_da_lista`, o mesmo caminho do botão Continuar.

Medido em 11/12/2026, nesta máquina:

| Passo | Número |
| --- | --- |
| turnos gravados antes da morte | 21 |
| último autosave em disco | 11.596 bytes, assinatura `25d412a6e0d882ee` |
| `taskkill /F` | PID 20180 morto, processo já não estava vivo no teste seguinte |
| arquivo escolhido ao reabrir | `user://autosave.json`, formato 6 |
| turno ao reabrir | 21 |
| assinatura lida do arquivo | `25d412a6e0d882ee` |
| assinatura lida da cena carregada | `25d412a6e0d882ee` |
| data de modificação do arquivo | intocada pelo segundo processo |

Três coisas ficam provadas com isso: o autosave aparece no `user://` do jogador numa sessão real com
janela, o arquivo sobrevive a um processo morto à força e a partida volta no turno em que estava, com
o estado inteiro igual ao que a simulação tinha em memória. O que continua fora: a queda no meio da
escrita atômica, que a pausa de 400 ms entre turnos não alcança.

## 11. O que continua aberto

O documento 10 ainda descreve a API na versão 4 de formato, e hoje `Salvar.versao()` devolve 7 (a 5
trouxe melhorias de terreno, a 6 o progresso de pesquisa e a 7 o motivo da cidade travada e o
conjunto de recursos da missão de cidade-estado; ver [104](104-o-que-faltava-depois-da-1-2-0.md)).
Deste item, o que o documento 10 chamava de aberto está fechado: gravar ao encerrar turno e carregar
ao abrir o jogo. Continuam abertos, de lá:

- **gravar com nome novo e confirmar substituição**, para a lista ter mais de um save do jogador;
- **nome de slot**, que hoje é o nome do arquivo;
- **refazer o apagar** pela interface;
- **checksum** e as provas de disco cheio e permissão negada, que continuam com o mesmo limite da
  seção anterior.
