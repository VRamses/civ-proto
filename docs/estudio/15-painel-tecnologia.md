# Tela de tecnologia

Sobreposição de tela cheia que mostra as 48 tecnologias do arquivo agrupadas pelas oito eras, o que
cada uma custa, o que ela destrava, em que estado está e o que falta para destravar as bloqueadas. A
regra continua em `scripts/sim/jogo.gd`; a tela só desenha o que a simulação informa e traduz cada
clique num comando. Escrito lendo `scripts/hud.gd` (1322 linhas), `scripts/main.gd` (2315) e
`scripts/sim/jogo.gd` (1192) em 01/12/2026, sem rodar o jogo em janela. A contagem e o número de eras
foram atualizados em 07/12/2026, quando a árvore passou de 30 para 48 tecnologias e de 5 para 8 eras:
o corpo do documento descreve a tela de então, e a coluna e a rolagem de hoje estão na seção 5 de
`53-eras-moderna-contemporanea-futuro.md`.

## 1. Como a tela abre e fecha

| Caminho | Onde está no código | O que acontece |
|---|---|---|
| Tecla T, tela fechada | `scripts/main.gd:1084-1085` chama `_alternar_tecnologia` (`scripts/main.gd:701-710`) | zera a confirmação pendente (`scripts/main.gd:709`) e abre (`scripts/main.gd:710`) |
| Tecla T, tela aberta | mesma função, `scripts/main.gd:706-708` | fecha |
| Esc com a tela aberta | `scripts/main.gd:1092-1100` | fecha a tela primeiro; cidade e seleção ficam como estavam |
| Tecla C ou clique numa cidade com a tela aberta | `scripts/hud.gd:696-697` dentro de `mostrar_cidade` (`scripts/hud.gd:692-720`) | a tela fecha antes de o painel da cidade aparecer |
| Abrir a tela com o painel da cidade aberto | `scripts/hud.gd:806-807` dentro de `mostrar_tecnologia` (`scripts/hud.gd:802-810`) | o painel da cidade fecha |
| Fim da partida | `scripts/hud.gd:1028-1029` dentro de `mostrar_fim` (`scripts/hud.gd:1007-1034`) | a tela fecha antes do painel final |
| Reiniciar ou carregar partida | `scripts/main.gd:1323` e `scripts/main.gd:1379` | fecha |
| Tecla T com a partida encerrada | `scripts/main.gd:1052-1055` | continua abrindo e fechando, porque a tela é só leitura |

Três detalhes que a tabela não mostra:

- **Uma sobreposição por vez.** `mostrar_cidade` fecha a tecnologia (`scripts/hud.gd:696-697`) e
  `mostrar_tecnologia` fecha a cidade (`scripts/hud.gd:806-807`), então as duas nunca aparecem juntas,
  venha o pedido de onde vier.
- **Quem guarda o aberto é o HUD.** `_tec_aberto` (`scripts/hud.gd:125`) é lido por
  `tecnologia_em_exibicao` (`scripts/hud.gd:824-825`), e a cena pergunta antes de abrir ou fechar
  (`scripts/main.gd:706`, `scripts/main.gd:724`, `scripts/main.gd:1058`, `scripts/main.gd:1095`).
- **A tela come o clique.** A cortina é um `Panel` de tela cheia com `MOUSE_FILTER_STOP`
  (`scripts/hud.gd:742-745`), e o cartão repete a escolha (`scripts/hud.gd:747-749`): com a tela aberta
  o clique não chega ao mapa.

## 2. De onde vêm os dados

A tela não calcula regra. `_dados_da_tecnologia` (`scripts/main.gd:730-772`) lê a simulação e entrega
tudo pronto para `hud.mostrar_tecnologia` (`scripts/hud.gd:802-810`), que repinta em
`_desenhar_tecnologia` (`scripts/hud.gd:847-898`). A repintura acontece em `_update_hud`
(`scripts/main.gd:614`), então a virada de turno atualiza a tela sem clique.

| Campo entregue | De onde sai | file:line |
|---|---|---|
| `eras[].nome` | ordem de `Tecnologias.eras`, a mesma do arquivo | `scripts/main.gd:739`, `scripts/sim/tecnologias.gd:50-58` |
| `eras[].tecnologias[]` | `Tecnologias.arvore`, ids do mais barato ao mais caro | `scripts/main.gd:740`, `scripts/main.gd:752-761`, `scripts/sim/tecnologias.gd:62-92` |
| `estado` de cada nó | `_no_da_arvore` | `scripts/main.gd:828-866` |
| `detalhe` de cada nó (texto do motivo) | mesma função | `scripts/main.gd:834-854` |
| `libera` de cada nó (o que a tecnologia destrava) | `Tecnologias.destrava` mais `_lista_em_portugues` | `scripts/main.gd:855-858`, `scripts/main.gd:793-802`, `scripts/sim/tecnologias.gd:131-142` |
| `atual.nome` | catálogo da simulação via `_nome_da_tecnologia` | `scripts/main.gd:766`, `scripts/main.gd:869-874` |
| `atual.custo` | `jogo.custo_pesquisa` | `scripts/main.gd:746`, `scripts/sim/jogo.gd:285-288` |
| `atual.acumulado`, `concluidas` | `jogo.estado_pesquisa`, que devolve o dicionário vivo | `scripts/main.gd:733-737`, `scripts/sim/jogo.gd:311-312` |
| `atual.turnos` | `ceil(max(custo - acumulado, 0) / max(ciencia, 1))` | `scripts/main.gd:2013-2016` |
| ciência por turno | `jogo.rendimento(...).ciencia`, usada no cabeçalho e em cada nó | `scripts/main.gd:2011`, `scripts/main.gd:2039`, `scripts/sim/jogo.gd:158-175` |
| era de alcance | era da pesquisa em andamento, senão a primeira era com tecnologia disponível | `scripts/main.gd:805-825` |

A conta dos turnos é a mesma família da prévia de produção da simulação
(`scripts/sim/jogo.gd:274`): diferença entre custo e acumulado dividida pelo rendimento do turno,
arredondada para cima, sem turno negativo, e zero turno vira `conclui neste turno`
(`scripts/main.gd:750`, `scripts/hud.gd:913-914`).

## 3. Os cinco estados de um nó

`_no_da_arvore` decide um estado por tecnologia, nesta ordem de leitura
(`scripts/main.gd:834-854`). São cinco estados; `confirmar` não é um sexto: é o `disponivel` que já
levou um clique e espera o segundo.

| Estado | Quando | Texto do nó | Cor |
|---|---|---|---|
| `concluida` | id está em `concluidas` (`scripts/main.gd:836-838`) | `Concluída` | nome e detalhe em verde (`scripts/hud.gd:946-948`) |
| `em_pesquisa` | id é a pesquisa atual (`scripts/main.gd:839-841`) | `Em pesquisa` | âmbar (`scripts/hud.gd:949-951`) |
| `disponivel` | `Tecnologias.disponivel` e sem confirmação pendente (`scripts/main.gd:842-845`) | `Clique para pesquisar` | nome claro, detalhe secundário (`scripts/hud.gd:955-957`) |
| `confirmar` | disponível e é o nó que espera o segundo clique (`scripts/main.gd:843-845`) | `Clique de novo para confirmar` | âmbar (`scripts/hud.gd:952-954`) |
| `bloqueada` | falta pré-requisito e o nó está na era de alcance (`scripts/main.gd:846-851`) | `Falta <nomes>` | nome secundário, detalhe vermelho (`scripts/hud.gd:958-960`) |
| `fora_de_alcance` | era depois da era de alcance (`scripts/main.gd:852-854`) | `Fora do alcance desta era` | fraco, botão com alfa 0.55 (`scripts/hud.gd:961-964`) |

Cada nó escreve quatro linhas: nome em 15 px, `Custo 22 · 5 turnos` em âmbar 12 px, o detalhe do
estado em 12 px e, quando existe, o que a tecnologia destrava em 11 px
(`scripts/ui/fluxo_pesquisa.gd:185`, `scripts/ui/fluxo_pesquisa.gd:270`). O nó nunca é
desabilitado (`scripts/ui/fluxo_pesquisa.gd:149-153`): bloqueado e fora de alcance também respondem ao
clique, para o jogador ouvir o motivo em vez de nada.

### 3.1 O nó escreve o tempo, não só o custo

O custo em ciência sozinho não responde a pergunta que o jogador faz ao escolher entre dois nós: quanto
tempo cada um leva no ritmo do império. Por isso a linha do custo escreve os dois números,
`Custo 22 · 5 turnos`, com a mesma conta da prévia de produção: falta dividida pela ciência do turno,
arredondada para cima, com piso de um turno (`scripts/ui/fluxo_pesquisa.gd:270-275`). A ciência por
turno sai de `jogo.rendimento(...).ciencia` e chega à tela no campo `ciencia` do dicionário
(`scripts/main.gd:2011`, `scripts/main.gd:2039`), lido por `definir_tecnologias`
(`scripts/ui/fluxo_pesquisa.gd:93`).

Três casos em que o rótulo volta a escrever só o custo, de propósito:

- **Sem rendimento conhecido** (ciência zero): zero é "não sei", não "infinito", e prometer um tempo que
  a conta não pode fazer é pior que omitir o tempo.
- **Tecnologia concluída**: ela já custou o tempo dela, e `5 turnos` numa tecnologia pronta seria mentira.
- **Custo zero**: não há o que dividir.

Um turno sai no singular (`Custo 3 · 1 turno`). O pior caso do catálogo é o custo mais alto
(Nacionalismo, 645) no ritmo do começo da partida: `Custo 645 · 215 turnos` mede 139 px e cabe nos
172 px que a linha do custo tem na coluna de 248 px da tela real, medido em `tools/teste_pesquisa.gd`.

O alcance é a era da pesquisa em andamento; sem pesquisa, é a primeira era que ainda tem tecnologia
disponível (`scripts/main.gd:809-825`). Tecnologia de era futura com pré-requisito cumprido continua
`disponivel`, porque ela é pesquisável de fato.

## 4. Geometria em pixels (viewport 1600x900)

Constantes em `scripts/hud.gd:47-61`, montagem em `_tela_da_tecnologia` (`scripts/hud.gd:738-795`).

| Elemento | Posição e tamanho | file:line |
|---|---|---|
| Cortina sobre o mapa | (0, 0) 1600x900, cor `FUNDO` com alfa 0.78 | `scripts/hud.gd:740-745` |
| Cartão | (80, 60) 1440x780, raio 10, borda `BORDA` | `scripts/hud.gd:747` |
| Título `Tecnologia` | (24, 14), fonte 22 | `scripts/hud.gd:751-753` |
| Linha de estado da pesquisa | (24, 46) 1392x20, fonte 13 | `scripts/hud.gd:755-759` |
| Espelho do aviso | (24, 66) 1392x18, fonte 12, texto cortado | `scripts/hud.gd:763-767` |
| Divisor do cabeçalho | (24, 86) 1392x1 | `scripts/hud.gd:769-770` |
| Corpo das eras | (0, 0) 1440x700, sem filtro de mouse | `scripts/hud.gd:772-776` |
| Colunas das eras | x = 24 + era * 282, largura 264 | `scripts/hud.gd:873` |
| Cabeçalho de era | y 88, altura 16, fonte 11 | `scripts/hud.gd:883-888` |
| Nós | y = 108 + linha * 98, 264x88 | `scripts/hud.gd:895-896`, `scripts/hud.gd:938-940` |
| Divisor do rodapé | (24, 700) 1392x1 | `scripts/hud.gd:778-779` |
| Botão `Voltar à pesquisa automática` | (24, 722) 272x34 | `scripts/hud.gd:781-785` |
| Dica de teclas | (312, 731), fonte 12 | `scripts/hud.gd:787-789` |
| Contagem de concluídas | (1096, 731) 320x18, alinhada à direita | `scripts/hud.gd:791-794` |

Cinco colunas de 264 px com 18 px de espaço ocupam 1392 px: a última coluna termina em 1416, que é a
margem de 24 px dentro dos 1440 px do cartão (`scripts/hud.gd:47-48`). Seis nós por era terminam em
686 px, antes do divisor do rodapé em 700 (`scripts/hud.gd:58-60`).

Dentro do nó, com 240 px de largura, os rótulos ficam empilhados assim (`scripts/hud.gd:966-998`):

| Linha | Posição | Altura | Fonte | Corte |
|---|---|---|---|---|
| Nome | (12, 8) | 20 | 15 | corta sem reticências |
| `Custo <valor> · <n> turnos` | (12, 31) | 18 | 12 | corta com reticências |
| Detalhe do estado | (12, 52) | 15 | 12 | reticências |
| `Libera: <lista>` | (12, 68) | 16 | 11 | reticências |

A linha do `Libera` também vai inteira para o `tooltip` do botão (`scripts/hud.gd:998`), então a lista
longa que a linha corta continua legível no cursor. O botão é a linha de lista do projeto: sem fundo
parado, realce `CONTROLE` no cursor e separador de 1 px na base (`scripts/hud.gd:1290-1322`).

## 5. Textos exatos

| Onde | Texto | file:line |
|---|---|---|
| Título | `Tecnologia` | `scripts/hud.gd:751` |
| Estado, com pesquisa | `Em pesquisa: <Nome>   ·   <acumulado> de <custo> acumulados   ·   <falta>` | `scripts/hud.gd:919-920` |
| Falta de turnos | `conclui neste turno`, `falta 1 turno`, `faltam <N> turnos` | `scripts/hud.gd:913-918` |
| Estado, sem pesquisa | `Pesquisa automática: a simulação escolhe a próxima tecnologia.` | `scripts/hud.gd:906-907` |
| Cabeçalho de era | `<ERA EM MAIÚSCULAS>   <feitas> de <total>`, era sem nome vira `SEM ERA` | `scripts/hud.gd:923-927` |
| Detalhe do nó | `Concluída`, `Em pesquisa`, `Clique para pesquisar`, `Clique de novo para confirmar`, `Falta <nomes>`, `Fora do alcance desta era` | `scripts/main.gd:834-854` |
| Custo do nó | `Custo <valor>` | `scripts/hud.gd:972` |
| O que a tecnologia destrava | `Libera: <lista em português>` | `scripts/main.gd:855-858`, `scripts/hud.gd:987-998` |
| Botão do rodapé | `Voltar à pesquisa automática` | `scripts/hud.gd:781` |
| Dica do rodapé | `T e Esc fecham a tela   ·   N continua virando o turno` | `scripts/hud.gd:787` |
| Contagem do rodapé | `<concluídas> de <total> concluídas` | `scripts/hud.gd:898` |

A lista do `Libera` sai dos ids do arquivo de dados traduzidos por `_lista_em_portugues`
(`scripts/main.gd:793-802`), que busca o nome de tela em `_nome_de_conteudo` (`scripts/main.gd:775-790`):
o `nome` vem de `data/sim/edificios.json` ou de `data/sim/unidades.json`, e só o id sem entrada no
arquivo cai no plano B de virar underline em espaço e subir a primeira letra. Os itens são separados
por vírgula, então `["celeiro","colono"]` desenha `Libera: Celeiro, Colono`. Das 48 tecnologias do
arquivo, 34 têm `desbloqueia` com itens e 14 têm a lista vazia; nas vazias a linha não aparece e o nó
fica com três linhas. As quatorze são cartografia, pólvora, humanismo, eletricidade, medicina,
economia política, nacionalismo, aviação, física, propaganda, genética, globalização, biotecnologia e
colônia orbital: são as folhas ou quase folhas da árvore, que fecham caminho em vez de abrir.

Avisos da tela, todos por `hud.avisar` e espelhados na linha de aviso do cartão
(`scripts/hud.gd:586-589`):

| Situação | Texto | file:line |
|---|---|---|
| Clique com o turno animando | `O turno está em andamento: aguarde a animação terminar.` | `scripts/main.gd:891-894` |
| Clique com a partida encerrada | `A partida acabou: a pesquisa não muda mais.` | `scripts/main.gd:895-897` |
| Botão com o turno animando | `O turno está em andamento: aguarde a animação terminar.` | `scripts/main.gd:950-952` |
| Botão com a partida encerrada | `A partida acabou: a pesquisa não muda mais.` | `scripts/main.gd:953-955` |
| Id fora da árvore | `Essa tecnologia não existe na árvore do jogo.` | `scripts/main.gd:898-900` |
| Nó já concluído | `<Nome> já foi concluída.` | `scripts/main.gd:907-911` |
| Nó que já é a pesquisa | `<Nome> já está em pesquisa.` | `scripts/main.gd:912-916` |
| Nó bloqueado | `Falta concluir <nomes> para pesquisar <Nome>.` | `scripts/main.gd:917-923` |
| Troca com acumulado | `Trocar para <Nome> zera os <N> acumulados: clique de novo para confirmar.` | `scripts/main.gd:924-930` |
| Troca aceita | `Pesquisa agora é <Nome>.` | `scripts/main.gd:942` |
| Simulação recusou | `Pesquisa recusada: <motivo>` | `scripts/main.gd:934-940` |
| Volta ao automático | `Pesquisa automática: a simulação volta a escolher a próxima tecnologia.` | `scripts/main.gd:965` |
| Já estava automática | `A pesquisa já está automática: a simulação escolhe a próxima.` | `scripts/main.gd:958-960` |

## 6. O que o clique faz

1. O nó emite `pedido_pesquisar` com o id (`scripts/hud.gd:941`); a cena recebe em `_setup_hud`
   (`scripts/main.gd:592-595`) e trata em `_pedir_pesquisa` (`scripts/main.gd:886-942`).
2. Com o turno animando ou a partida encerrada, a função avisa e volta (`scripts/main.gd:891-897`).
   Nenhum nó é desabilitado, então o clique nesses dois casos não fica mudo.
3. Concluída, já em pesquisa ou bloqueada: avisa e não mexe em nada
   (`scripts/main.gd:907-923`). O aviso de bloqueio nomeia o que falta, na ordem do arquivo
   (`scripts/main.gd:877-883`).
4. Pesquisa em andamento com acumulado maior que zero: o primeiro clique só grava a confirmação
   (`scripts/main.gd:924-930`); o segundo clique no mesmo nó segue adiante. Trocar zera o acumulado
   porque `_escolher_pesquisa` sempre zera (`scripts/sim/jogo.gd:458-462`), e o aviso diz o número que
   será perdido antes de perder.
5. A escolha sai como comando para a simulação: `jogo.executar` com `tipo` `pesquisar`
   (`scripts/main.gd:932-940`), validado em `_comando_pesquisar` (`scripts/sim/jogo.gd:447-455`). A
   cena nunca escreve o estado da pesquisa por conta própria neste caminho.
6. O botão do rodapé emite `pedido_pesquisa_automatica` (`scripts/hud.gd:784`) e
   `_voltar_pesquisa_automatica` (`scripts/main.gd:945-965`) limpa `atual` e `acumulado` no dicionário
   vivo devolvido por `jogo.estado_pesquisa` (`scripts/main.gd:957-963`, `scripts/sim/jogo.gd:311-312`).
   No turno seguinte a simulação escolhe sozinha a tecnologia disponível mais barata
   (`scripts/sim/jogo.gd:817-822`, `scripts/sim/jogo.gd:465-473`).
7. Sem a tela aberta nada muda: `_atualizar_tela_tecnologia` volta na primeira linha quando a tela está
   fechada (`scripts/main.gd:720-727`), e o comportamento automático da simulação continua o mesmo.

## 7. Captura da tela

O modo de captura abre a tela pela mesma porta do jogador e salva o quadro em PNG. `--tecnologia`
(`scripts/main.gd:92-94`, variável em `scripts/main.gd:71`) faz `_frame_for_shot`
(`scripts/main.gd:1464-1480`) chamar `_tecla_do_teste(KEY_T)` antes do quadro
(`scripts/main.gd:1470-1472`), esperar 1,4 s e o desenho fechar (`scripts/main.gd:1475-1476`) e gravar
no caminho de `--shot=` (`scripts/main.gd:1478`).

A imagem de referência é `capturas/painel-tecnologia.png`, 1600x900, com a partida recém-iniciada: cartão
sobre o mapa, cinco colunas de era a partir de `ANTIGA`, linhas de `Libera` sob os nós da primeira era,
a segunda era em diante apagada por estar fora do alcance, e o rodapé com `0 de 30 concluídas`. Ela não
substitui as provas do autoteste: só mostra que o desenho cabe na tela.

## 8. Provas no autoteste

`_autotest_tecnologia` (`scripts/main.gd:1875-2105`) roda depois das provas de entrada
(`scripts/main.gd:1670`), antes do R que zera a partida, e deixa o estado limpo no fim
(`scripts/main.gd:2101-2105`).

| Prova | file:line |
|---|---|
| a pilha de avisos existe para as provas da tela de tecnologia | `scripts/main.gd:1880` |
| a tecla T abre a tela de tecnologia | `scripts/main.gd:1893` |
| a tela desenha as 48 tecnologias nas 8 eras do arquivo | `scripts/main.gd:1897-1898` |
| o nó da tecnologia escreve o que ela destrava | `scripts/main.gd:1915-1916` |
| a tecla T fecha a tela de tecnologia | `scripts/main.gd:1921` |
| Esc fecha a tela de tecnologia antes de limpar a seleção | `scripts/main.gd:1935-1936` |
| abrir a tela de tecnologia fecha o painel da cidade | `scripts/main.gd:1946-1947` |
| abrir o painel da cidade fecha a tela de tecnologia | `scripts/main.gd:1949-1950` |
| há tecnologia concluída para a prova do nó | `scripts/main.gd:1971` |
| o nó concluído escreve Concluída | `scripts/main.gd:1974-1976` |
| há tecnologia bloqueada para a prova do clique | `scripts/main.gd:1984` |
| o nó bloqueado escreve o pré-requisito que falta | `scripts/main.gd:1986-1987` |
| clique no nó bloqueado não muda a pesquisa e avisa o que falta | `scripts/main.gd:1990-1992` |
| há tecnologia disponível para a prova do clique | `scripts/main.gd:2004` |
| clicar num nó disponível emite o comando e a simulação pesquisa a tecnologia | `scripts/main.gd:2011-2012` |
| há tecnologia para a prova da confirmação de troca | `scripts/main.gd:2027` |
| trocar com acumulado pede confirmação em vez de zerar calado | `scripts/main.gd:2032-2034` |
| o segundo clique no mesmo nó troca a pesquisa e zera o acumulado | `scripts/main.gd:2037-2039` |
| o rodapé mostra as concluídas sobre o total de tecnologias | `scripts/main.gd:2047-2048` |
| o botão do rodapé tem o texto de voltar à pesquisa automática | `scripts/main.gd:2051-2053` |
| o botão volta à pesquisa automática e limpa a escolha | `scripts/main.gd:2055-2056` |
| o turno seguinte volta a escolher a pesquisa automática mais barata | `scripts/main.gd:2067-2068` |
| clique com o turno em andamento avisa e não muda a pesquisa | `scripts/main.gd:2078-2080` |
| clique com a partida encerrada avisa e não muda a pesquisa | `scripts/main.gd:2087-2089` |
| Esc fecha a tela de tecnologia na partida encerrada | `scripts/main.gd:2094-2095` |
| T abre a tela de tecnologia na partida encerrada | `scripts/main.gd:2098-2099` |

Saída do `--autotest`: `log provas_ok=87 falhas=0` seguido de `AUTOTEST OK`, código de saída 0.
