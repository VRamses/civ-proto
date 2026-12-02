# Tela de tecnologia

Sobreposição de tela cheia que mostra as 30 tecnologias do arquivo agrupadas pelas cinco eras, o que
cada uma custa, o que ela destrava, em que estado está e o que falta para destravar as bloqueadas. A
regra continua em `scripts/sim/jogo.gd`; a tela só desenha o que a simulação informa e traduz cada
clique num comando. Escrito lendo `scripts/hud.gd` (1318 linhas), `scripts/main.gd` (2295) e
`scripts/sim/jogo.gd` (1192) em 01/12/2026, sem rodar o jogo em janela.

## 1. Como a tela abre e fecha

| Caminho | Onde está no código | O que acontece |
|---|---|---|
| Tecla T, tela fechada | `scripts/main.gd:1067-1068` chama `_alternar_tecnologia` (`scripts/main.gd:701-710`) | zera a confirmação pendente (`scripts/main.gd:709`) e abre (`scripts/main.gd:710`) |
| Tecla T, tela aberta | mesma função, `scripts/main.gd:706-708` | fecha |
| Esc com a tela aberta | `scripts/main.gd:1075-1083` | fecha a tela primeiro; cidade e seleção ficam como estavam |
| Tecla C ou clique numa cidade com a tela aberta | `scripts/hud.gd:695-696` dentro de `mostrar_cidade` (`scripts/hud.gd:691-719`) | a tela fecha antes de o painel da cidade aparecer |
| Abrir a tela com o painel da cidade aberto | `scripts/hud.gd:805-806` dentro de `mostrar_tecnologia` (`scripts/hud.gd:801-809`) | o painel da cidade fecha |
| Fim da partida | `scripts/hud.gd:1024-1025` dentro de `mostrar_fim` (`scripts/hud.gd:1003-1030`) | a tela fecha antes do painel final |
| Reiniciar ou carregar partida | `scripts/main.gd:1306` e `scripts/main.gd:1362` | fecha |
| Tecla T com a partida encerrada | `scripts/main.gd:1035-1038` | continua abrindo e fechando, porque a tela é só leitura |

Três detalhes que a tabela não mostra:

- **Uma sobreposição por vez.** `mostrar_cidade` fecha a tecnologia (`scripts/hud.gd:695-696`) e
  `mostrar_tecnologia` fecha a cidade (`scripts/hud.gd:805-806`), então as duas nunca aparecem juntas,
  venha o pedido de onde vier.
- **Quem guarda o aberto é o HUD.** `_tec_aberto` (`scripts/hud.gd:124`) é lido por
  `tecnologia_em_exibicao` (`scripts/hud.gd:823-824`), e a cena pergunta antes de abrir ou fechar
  (`scripts/main.gd:706`, `scripts/main.gd:724`, `scripts/main.gd:1041`, `scripts/main.gd:1078`).
- **A tela come o clique.** A cortina é um `Panel` de tela cheia com `MOUSE_FILTER_STOP`
  (`scripts/hud.gd:741-744`), e o cartão repete a escolha (`scripts/hud.gd:746-748`): com a tela aberta
  o clique não chega ao mapa.

## 2. De onde vêm os dados

A tela não calcula regra. `_dados_da_tecnologia` (`scripts/main.gd:730-772`) lê a simulação e entrega
tudo pronto para `hud.mostrar_tecnologia` (`scripts/hud.gd:801-809`), que repinta em
`_desenhar_tecnologia` (`scripts/hud.gd:846-897`). A repintura acontece em `_update_hud`
(`scripts/main.gd:614`), então a virada de turno atualiza a tela sem clique.

| Campo entregue | De onde sai | file:line |
|---|---|---|
| `eras[].nome` | ordem de `Tecnologias.eras`, a mesma do arquivo | `scripts/main.gd:739`, `scripts/sim/tecnologias.gd:50-58` |
| `eras[].tecnologias[]` | `Tecnologias.arvore`, ids do mais barato ao mais caro | `scripts/main.gd:740`, `scripts/main.gd:752-761`, `scripts/sim/tecnologias.gd:62-92` |
| `estado` de cada nó | `_no_da_arvore` | `scripts/main.gd:811-849` |
| `detalhe` de cada nó (texto do motivo) | mesma função | `scripts/main.gd:817-837` |
| `libera` de cada nó (o que a tecnologia destrava) | `Tecnologias.destrava` mais `_lista_em_portugues` | `scripts/main.gd:838-841`, `scripts/main.gd:775-785`, `scripts/sim/tecnologias.gd:131-142` |
| `atual.nome` | catálogo da simulação via `_nome_da_tecnologia` | `scripts/main.gd:766`, `scripts/main.gd:852-857` |
| `atual.custo` | `jogo.custo_pesquisa` | `scripts/main.gd:746`, `scripts/sim/jogo.gd:285-288` |
| `atual.acumulado`, `concluidas` | `jogo.estado_pesquisa`, que devolve o dicionário vivo | `scripts/main.gd:733-737`, `scripts/sim/jogo.gd:311-312` |
| `atual.turnos` | `ceil((custo - acumulado) / max(ciencia, 1))` | `scripts/main.gd:743-750` |
| ciência por turno | `jogo.rendimento(...).ciencia` | `scripts/main.gd:747`, `scripts/sim/jogo.gd:158-175` |
| era de alcance | era da pesquisa em andamento, senão a primeira era com tecnologia disponível | `scripts/main.gd:788-808` |

A conta dos turnos é a mesma família da prévia de produção da simulação
(`scripts/sim/jogo.gd:274`): diferença entre custo e acumulado dividida pelo rendimento do turno,
arredondada para cima, com piso de um turno (`scripts/main.gd:750`).

## 3. Os cinco estados de um nó

`_no_da_arvore` decide um estado por tecnologia, nesta ordem de leitura
(`scripts/main.gd:817-837`). São cinco estados; `confirmar` não é um sexto: é o `disponivel` que já
levou um clique e espera o segundo.

| Estado | Quando | Texto do nó | Cor |
|---|---|---|---|
| `concluida` | id está em `concluidas` (`scripts/main.gd:819-821`) | `Concluída` | nome e detalhe em verde (`scripts/hud.gd:945-947`) |
| `em_pesquisa` | id é a pesquisa atual (`scripts/main.gd:822-824`) | `Em pesquisa` | âmbar (`scripts/hud.gd:948-950`) |
| `disponivel` | `Tecnologias.disponivel` e sem confirmação pendente (`scripts/main.gd:825-828`) | `Clique para pesquisar` | nome claro, detalhe secundário (`scripts/hud.gd:954-956`) |
| `confirmar` | disponível e é o nó que espera o segundo clique (`scripts/main.gd:826-828`) | `Clique de novo para confirmar` | âmbar (`scripts/hud.gd:951-953`) |
| `bloqueada` | falta pré-requisito e o nó está na era de alcance (`scripts/main.gd:829-834`) | `Falta <nomes>` | nome secundário, detalhe vermelho (`scripts/hud.gd:957-959`) |
| `fora_de_alcance` | era depois da era de alcance (`scripts/main.gd:835-837`) | `Fora do alcance desta era` | fraco, botão com alfa 0.55 (`scripts/hud.gd:960-963`) |

Cada nó escreve quatro linhas: nome em 15 px, `Custo %d` em âmbar 12 px, o detalhe do estado em 12 px e,
quando existe, o que a tecnologia destrava em 11 px (`scripts/hud.gd:965-994`). O nó nunca é
desabilitado (`scripts/hud.gd:936-940`): bloqueado e fora de alcance também respondem ao clique, para o
jogador ouvir o motivo em vez de nada.

O alcance é a era da pesquisa em andamento; sem pesquisa, é a primeira era que ainda tem tecnologia
disponível (`scripts/main.gd:792-808`). Tecnologia de era futura com pré-requisito cumprido continua
`disponivel`, porque ela é pesquisável de fato.

## 4. Geometria em pixels (viewport 1600x900)

Constantes em `scripts/hud.gd:47-61`, montagem em `_tela_da_tecnologia` (`scripts/hud.gd:737-794`).

| Elemento | Posição e tamanho | file:line |
|---|---|---|
| Cortina sobre o mapa | (0, 0) 1600x900, cor `FUNDO` com alfa 0.78 | `scripts/hud.gd:739-744` |
| Cartão | (80, 60) 1440x780, raio 10, borda `BORDA` | `scripts/hud.gd:746` |
| Título `Tecnologia` | (24, 14), fonte 22 | `scripts/hud.gd:750-752` |
| Linha de estado da pesquisa | (24, 46) 1392x20, fonte 13 | `scripts/hud.gd:754-758` |
| Espelho do aviso | (24, 66) 1392x18, fonte 12, texto cortado | `scripts/hud.gd:762-766` |
| Divisor do cabeçalho | (24, 86) 1392x1 | `scripts/hud.gd:768-769` |
| Corpo das eras | (0, 0) 1440x700, sem filtro de mouse | `scripts/hud.gd:771-775` |
| Colunas das eras | x = 24 + era * 282, largura 264 | `scripts/hud.gd:872` |
| Cabeçalho de era | y 88, altura 16, fonte 11 | `scripts/hud.gd:882-887` |
| Nós | y = 108 + linha * 98, 264x88 | `scripts/hud.gd:894-895`, `scripts/hud.gd:937-939` |
| Divisor do rodapé | (24, 700) 1392x1 | `scripts/hud.gd:777-778` |
| Botão `Voltar à pesquisa automática` | (24, 722) 272x34 | `scripts/hud.gd:780-784` |
| Dica de teclas | (312, 731), fonte 12 | `scripts/hud.gd:786-788` |
| Contagem de concluídas | (1096, 731) 320x18, alinhada à direita | `scripts/hud.gd:790-793` |

Cinco colunas de 264 px com 18 px de espaço ocupam 1392 px: a última coluna termina em 1416, que é a
margem de 24 px dentro dos 1440 px do cartão (`scripts/hud.gd:47-48`). Seis nós por era terminam em
686 px, antes do divisor do rodapé em 700 (`scripts/hud.gd:58-60`).

Dentro do nó, com 240 px de largura, os rótulos ficam empilhados assim (`scripts/hud.gd:965-994`):

| Linha | Posição | Altura | Fonte | Corte |
|---|---|---|---|---|
| Nome | (12, 8) | 20 | 15 | corta sem reticências |
| `Custo <valor>` | (12, 31) | 18 | 12 | corta sem reticências |
| Detalhe do estado | (12, 52) | 15 | 12 | reticências |
| `Libera: <lista>` | (12, 68) | 16 | 11 | reticências |

A linha do `Libera` também vai inteira para o `tooltip` do botão (`scripts/hud.gd:994`), então a lista
longa que a linha corta continua legível no cursor. O botão é a linha de lista do projeto: sem fundo
parado, realce `CONTROLE` no cursor e separador de 1 px na base (`scripts/hud.gd:1286-1318`).

## 5. Textos exatos

| Onde | Texto | file:line |
|---|---|---|
| Título | `Tecnologia` | `scripts/hud.gd:750` |
| Estado, com pesquisa | `Em pesquisa: <Nome>   ·   <acumulado> de <custo> acumulados   ·   <falta>` | `scripts/hud.gd:918-919` |
| Falta de turnos | `conclui neste turno`, `falta 1 turno`, `faltam <N> turnos` | `scripts/hud.gd:912-917` |
| Estado, sem pesquisa | `Pesquisa automática: a simulação escolhe a próxima tecnologia.` | `scripts/hud.gd:905-906` |
| Cabeçalho de era | `<ERA EM MAIÚSCULAS>   <feitas> de <total>`, era sem nome vira `SEM ERA` | `scripts/hud.gd:922-926` |
| Detalhe do nó | `Concluída`, `Em pesquisa`, `Clique para pesquisar`, `Clique de novo para confirmar`, `Falta <nomes>`, `Fora do alcance desta era` | `scripts/main.gd:817-837` |
| Custo do nó | `Custo <valor>` | `scripts/hud.gd:971` |
| O que a tecnologia destrava | `Libera: <lista em português>` | `scripts/main.gd:838-841`, `scripts/hud.gd:986-994` |
| Botão do rodapé | `Voltar à pesquisa automática` | `scripts/hud.gd:780` |
| Dica do rodapé | `T e Esc fecham a tela   ·   N continua virando o turno` | `scripts/hud.gd:786` |
| Contagem do rodapé | `<concluídas> de <total> concluídas` | `scripts/hud.gd:897` |

A lista do `Libera` sai dos ids do arquivo de dados traduzidos por `_lista_em_portugues`
(`scripts/main.gd:775-785`): underline vira espaço, a primeira letra sobe e os itens são separados por
vírgula, então `["celeiro","colono"]` desenha `Libera: Celeiro, Colono`. Das 30 tecnologias do arquivo,
19 têm `desbloqueia`; nas 11 sem ele a linha não aparece e o nó fica com três linhas.

Avisos da tela, todos por `hud.avisar` e espelhados na linha de aviso do cartão
(`scripts/hud.gd:585-588`):

| Situação | Texto | file:line |
|---|---|---|
| Clique com o turno animando | `O turno está em andamento: aguarde a animação terminar.` | `scripts/main.gd:874-877` |
| Clique com a partida encerrada | `A partida acabou: a pesquisa não muda mais.` | `scripts/main.gd:878-880` |
| Botão com o turno animando | `O turno está em andamento: aguarde a animação terminar.` | `scripts/main.gd:933-935` |
| Botão com a partida encerrada | `A partida acabou: a pesquisa não muda mais.` | `scripts/main.gd:936-938` |
| Id fora da árvore | `Essa tecnologia não existe na árvore do jogo.` | `scripts/main.gd:881-883` |
| Nó já concluído | `<Nome> já foi concluída.` | `scripts/main.gd:890-894` |
| Nó que já é a pesquisa | `<Nome> já está em pesquisa.` | `scripts/main.gd:895-899` |
| Nó bloqueado | `Falta concluir <nomes> para pesquisar <Nome>.` | `scripts/main.gd:900-906` |
| Troca com acumulado | `Trocar para <Nome> zera os <N> acumulados: clique de novo para confirmar.` | `scripts/main.gd:907-913` |
| Troca aceita | `Pesquisa agora é <Nome>.` | `scripts/main.gd:925` |
| Simulação recusou | `Pesquisa recusada: <motivo>` | `scripts/main.gd:917-923` |
| Volta ao automático | `Pesquisa automática: a simulação volta a escolher a próxima tecnologia.` | `scripts/main.gd:948` |
| Já estava automática | `A pesquisa já está automática: a simulação escolhe a próxima.` | `scripts/main.gd:941-943` |

## 6. O que o clique faz

1. O nó emite `pedido_pesquisar` com o id (`scripts/hud.gd:940`); a cena recebe em `_setup_hud`
   (`scripts/main.gd:592-595`) e trata em `_pedir_pesquisa` (`scripts/main.gd:869-925`).
2. Com o turno animando ou a partida encerrada, a função avisa e volta (`scripts/main.gd:874-880`).
   Nenhum nó é desabilitado, então o clique nesses dois casos não fica mudo.
3. Concluída, já em pesquisa ou bloqueada: avisa e não mexe em nada
   (`scripts/main.gd:890-906`). O aviso de bloqueio nomeia o que falta, na ordem do arquivo
   (`scripts/main.gd:860-866`).
4. Pesquisa em andamento com acumulado maior que zero: o primeiro clique só grava a confirmação
   (`scripts/main.gd:907-913`); o segundo clique no mesmo nó segue adiante. Trocar zera o acumulado
   porque `_escolher_pesquisa` sempre zera (`scripts/sim/jogo.gd:458-462`), e o aviso diz o número que
   será perdido antes de perder.
5. A escolha sai como comando para a simulação: `jogo.executar` com `tipo` `pesquisar`
   (`scripts/main.gd:915-923`), validado em `_comando_pesquisar` (`scripts/sim/jogo.gd:447-455`). A
   cena nunca escreve o estado da pesquisa por conta própria neste caminho.
6. O botão do rodapé emite `pedido_pesquisa_automatica` (`scripts/hud.gd:783`) e
   `_voltar_pesquisa_automatica` (`scripts/main.gd:928-948`) limpa `atual` e `acumulado` no dicionário
   vivo devolvido por `jogo.estado_pesquisa` (`scripts/main.gd:940-946`, `scripts/sim/jogo.gd:311-312`).
   No turno seguinte a simulação escolhe sozinha a tecnologia disponível mais barata
   (`scripts/sim/jogo.gd:817-822`, `scripts/sim/jogo.gd:465-473`).
7. Sem a tela aberta nada muda: `_atualizar_tela_tecnologia` volta na primeira linha quando a tela está
   fechada (`scripts/main.gd:720-727`), e o comportamento automático da simulação continua o mesmo.

## 7. Captura da tela

O modo de captura abre a tela pela mesma porta do jogador e salva o quadro em PNG. `--tecnologia`
(`scripts/main.gd:92-94`, variável em `scripts/main.gd:71`) faz `_frame_for_shot`
(`scripts/main.gd:1447-1460`) chamar `_tecla_do_teste(KEY_T)` antes do quadro
(`scripts/main.gd:1450-1452`), esperar 1,4 s e o desenho fechar (`scripts/main.gd:1455-1456`) e gravar
no caminho de `--shot=` (`scripts/main.gd:1458`).

A imagem de referência é `capturas/painel-tecnologia.png`, 1600x900, com a partida recém-iniciada: cartão
sobre o mapa, cinco colunas de era a partir de `ANTIGA`, linhas de `Libera` sob os nós da primeira era,
a segunda era em diante apagada por estar fora do alcance, e o rodapé com `0 de 30 concluídas`. Ela não
substitui as provas do autoteste: só mostra que o desenho cabe na tela.

## 8. Provas no autoteste

`_autotest_tecnologia` (`scripts/main.gd:1855-2085`) roda depois das provas de entrada
(`scripts/main.gd:1650`), antes do R que zera a partida, e deixa o estado limpo no fim
(`scripts/main.gd:2081-2085`).

| Prova | file:line |
|---|---|
| a pilha de avisos existe para as provas da tela de tecnologia | `scripts/main.gd:1860` |
| a tecla T abre a tela de tecnologia | `scripts/main.gd:1873` |
| a tela desenha as 30 tecnologias nas 5 eras do arquivo | `scripts/main.gd:1877-1878` |
| o nó da tecnologia escreve o que ela destrava | `scripts/main.gd:1895-1896` |
| a tecla T fecha a tela de tecnologia | `scripts/main.gd:1901` |
| Esc fecha a tela de tecnologia antes de limpar a seleção | `scripts/main.gd:1915-1916` |
| abrir a tela de tecnologia fecha o painel da cidade | `scripts/main.gd:1926-1927` |
| abrir o painel da cidade fecha a tela de tecnologia | `scripts/main.gd:1929-1930` |
| há tecnologia concluída para a prova do nó | `scripts/main.gd:1951` |
| o nó concluído escreve Concluída | `scripts/main.gd:1954-1956` |
| há tecnologia bloqueada para a prova do clique | `scripts/main.gd:1964` |
| o nó bloqueado escreve o pré-requisito que falta | `scripts/main.gd:1966-1967` |
| clique no nó bloqueado não muda a pesquisa e avisa o que falta | `scripts/main.gd:1970-1972` |
| há tecnologia disponível para a prova do clique | `scripts/main.gd:1984` |
| clicar num nó disponível emite o comando e a simulação pesquisa a tecnologia | `scripts/main.gd:1991-1992` |
| há tecnologia para a prova da confirmação de troca | `scripts/main.gd:2007` |
| trocar com acumulado pede confirmação em vez de zerar calado | `scripts/main.gd:2012-2014` |
| o segundo clique no mesmo nó troca a pesquisa e zera o acumulado | `scripts/main.gd:2017-2019` |
| o rodapé mostra as concluídas sobre o total de tecnologias | `scripts/main.gd:2027-2028` |
| o botão do rodapé tem o texto de voltar à pesquisa automática | `scripts/main.gd:2031-2033` |
| o botão volta à pesquisa automática e limpa a escolha | `scripts/main.gd:2035-2036` |
| o turno seguinte volta a escolher a pesquisa automática mais barata | `scripts/main.gd:2047-2048` |
| clique com o turno em andamento avisa e não muda a pesquisa | `scripts/main.gd:2058-2060` |
| clique com a partida encerrada avisa e não muda a pesquisa | `scripts/main.gd:2067-2069` |
| Esc fecha a tela de tecnologia na partida encerrada | `scripts/main.gd:2074-2075` |
| T abre a tela de tecnologia na partida encerrada | `scripts/main.gd:2078-2079` |

Saída do `--autotest`: `log provas_ok=87 falhas=0` seguido de `AUTOTEST OK`, código de saída 0.
