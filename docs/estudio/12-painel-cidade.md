# Painel da cidade (T04)

Sobreposição lateral direita que responde a três perguntas: quanto a cidade rende, o que ela está produzindo
e quanto falta. A regra mora em `scripts/sim/jogo.gd`, e o painel só desenha o que `cidade_detalhe` devolve.
Escrito lendo `scripts/hud.gd` (994 linhas), `scripts/main.gd` (1503) e `scripts/sim/jogo.gd` (1192) em 01/12/2026, sem rodar o jogo.

## 1. Como o painel abre e fecha

| Caminho | Onde está no código | Condição |
|---|---|---|
| Clique na cidade | `scripts/main.gd:810-823` chama `_alternar_cidade_do_tile` (`scripts/main.gd:838-848`) | abre se o painel não estiver nessa cidade (`scripts/main.gd:846-848`) |
| Segundo clique na mesma cidade | `scripts/main.gd:842-844` | fecha o painel daquela cidade |
| Tecla C | `scripts/main.gd:768-769` chama `_alternar_cidade` (`scripts/main.gd:632-654`) | com painel aberto e outra cidade em foco, troca o painel (`scripts/main.gd:640-644`); com a mesma cidade ou nenhuma em foco, fecha (`scripts/main.gd:645`); fechado, abre a cidade em foco (`scripts/main.gd:651-654`) |
| Cidade em foco do C | `scripts/main.gd:617-629` | cidade do tile da unidade selecionada, senão a cidade sob o cursor; sem nenhuma, o C avisa `Nenhuma cidade em foco: clique na cidade para abrir o painel.` (`scripts/main.gd:647-650`) |
| Esc | `scripts/main.gd:776-781` | fecha o painel; sem painel, desmarca a unidade (`scripts/main.gd:781`) |
| Clique fora do mapa | `scripts/main.gd:799-804` | fecha |
| Clique no chão sem cidade nem unidade | `scripts/main.gd:833-835` | desmarca e fecha |
| Botão Fechar do cabeçalho | `scripts/hud.gd:325-329` | fecha |
| Botão Fechar do rodapé, com o texto `Fechar  Esc  C` | `scripts/hud.gd:410-414` | fecha |
| Cidade sumiu da simulação | `scripts/main.gd:657-668` | a repintura acha o detalhe vazio e fecha (`scripts/main.gd:665-667`) |
| Fim da partida | `scripts/hud.gd:683-709`, com `esconder_cidade` em `scripts/hud.gd:704` | o painel fecha antes da sobreposição final |
| Reiniciar ou carregar partida | `scripts/main.gd:973-981` e `scripts/main.gd:1022-1036` | fecha |

Três detalhes que a tabela não mostra:

- **Cidade vem antes da unidade.** O clique consulta `cidade_no_tile` antes de `unidade_no_tile`
  (`scripts/main.gd:808-823`), então cidade com guarnição em cima abre o painel; da guarnição só entra na
  seleção a unidade do próprio jogador (`scripts/main.gd:816-819`). A exceção é o ataque: com unidade
  selecionada e prévia válida sobre inimigo, o clique esquerdo ataca e não abre painel
  (`scripts/main.gd:805-809`).
- **O painel come o clique.** `mouse_filter` é `MOUSE_FILTER_STOP` (`scripts/hud.gd:313-316`) e a lista de
  rolagem repete a escolha (`scripts/hud.gd:386-391`), então clique dentro do painel não chega ao mapa e não
  fecha nada.
- **Quem guarda o aberto é o HUD.** `_cidade_id` (`scripts/hud.gd:89`) é lido por `cidade_em_exibicao`
  (`scripts/hud.gd:677-678`); a cena pergunta antes de abrir ou fechar, e `mostrar_cidade`
  (`scripts/hud.gd:639-665`) sempre sobrescreve a cidade anterior, então nunca há duas abertas.

## 2. O que o painel recebe

O painel não calcula nada. `cidade_detalhe` (`scripts/sim/jogo.gd:260-282`) entrega tudo pronto, e
`_atualizar_painel_cidade` (`scripts/main.gd:657-668`) repinta a cada atualização do HUD
(`scripts/main.gd:578-590`, chamada por `_sincronizar_pecas` em `scripts/main.gd:232`); a virada de turno já entrega números novos, sem clique.

| Campo do detalhe | De onde sai | file:line |
|---|---|---|
| `fila`, `progresso`, `travada` | estado da cidade na simulação | `scripts/sim/jogo.gd:266-267`, `scripts/sim/jogo.gd:280` |
| `custo` | catálogo do item que está na fila | `scripts/sim/jogo.gd:271-273` |
| `turnos_restantes` | `ceili((custo - progresso) / max(producao, 1))` | `scripts/sim/jogo.gd:274` |
| `producao` | `producao_turno` da cidade | `scripts/sim/jogo.gd:265` |
| `motivo_travada` | texto fixo `Sem casa livre para a unidade` | `scripts/sim/jogo.gd:281` |
| `opcoes` | catálogo com bloqueio por edifício já construído | `scripts/sim/jogo.gd:224-257` |

## 3. Os cinco estados do painel

### 3.1 Fila vazia

`_desenhar_fila` (`scripts/hud.gd:719-734`) esconde os sete widgets da fila quando o id da fila é vazio
(`scripts/hud.gd:722-728`), mostra o aviso âmbar `Nada em produção. Escolha uma unidade ou um edifício.`
(`scripts/hud.gd:373`, `scripts/hud.gd:729`), esconde o botão Cancelar (`scripts/hud.gd:730-731`) e zera a
barra (`scripts/hud.gd:732-734`). A lista de produção continua na tela (`scripts/hud.gd:768-785`). Na
simulação, cidade sem fila devolve `custo` 0 e `turnos_restantes` 0 (`scripts/sim/jogo.gd:268-274`).

### 3.2 Produzindo: barra e turnos restantes

Com fila, o painel escreve o nome do item (`scripts/hud.gd:743`, resolvido em `_ler_fila`
`scripts/hud.gd:839-853`), o acumulado no formato `progresso / custo` (`scripts/hud.gd:744`) e os turnos
restantes no canto direito da mesma linha (`scripts/hud.gd:753`, posição em `scripts/hud.gd:349-353`).
`_texto_turnos` (`scripts/hud.gd:866-871`) devolve `Neste turno` para zero, `1 turno` para um e
`%d turnos` para o resto. A barra tem a largura de 348 px (`scripts/hud.gd:36`) vezes `progresso / custo`
(`scripts/hud.gd:757-758`) e fica âmbar durante a produção, verde apenas quando o progresso alcança o custo
(`scripts/hud.gd:759`).

### 3.3 Travada por falta de casa livre

A simulação marca a travada em `_produzir_cidade` (`scripts/sim/jogo.gd:880-923`): quando o item é unidade
e `_tile_livre_proximo` volta vazio, o progresso é segurado no custo (`scripts/sim/jogo.gd:903`), a cidade
ganha `travada = true` uma vez só (`scripts/sim/jogo.gd:904-905`) e nasce o evento
`Sem espaço para a unidade de %s.` (`scripts/sim/jogo.gd:906`). O detalhe expõe `travada` e o motivo fixo
`Sem casa livre para a unidade` (`scripts/sim/jogo.gd:280-281`).

A travada é rara por construção: `_tile_livre_proximo` (`scripts/sim/jogo.gd:925-938`) aceita o próprio
tile da cidade (`scripts/sim/jogo.gd:931`) e só descarta casa intransponível ou com unidade, então ela exige
que todo tile alcançável já tenha unidade.

O que o painel escreve nesse estado, em `_desenhar_fila` (`scripts/hud.gd:745-751`):

- `Travada` em vermelho no lugar dos turnos restantes (`scripts/hud.gd:748-749`), no rótulo descrito em
  `scripts/hud.gd:349-353`;
- o motivo `Sem casa livre para a unidade` em vermelho no lugar do aviso de perda
  (`scripts/hud.gd:750-751`), no rótulo descrito em `scripts/hud.gd:367-371`.

O que não muda: nome do item, o acumulado igual ao custo, barra cheia e verde (`scripts/hud.gd:757-759`),
botão Cancelar visível (`scripts/hud.gd:730-731`) e opções de produção habilitadas
(`scripts/hud.gd:793-796`).
O autoteste prova esse retrato em `scripts/main.gd:1192-1208`, e a prova que lê o rótulo do painel está em
`scripts/main.gd:1203-1204`.

### 3.4 Cidade do rival em modo somente leitura

O painel abre igual, inclusive por clique (`scripts/main.gd:810-823`), e a diferença está em
`mostrar_cidade` (`scripts/hud.gd:639-665`): a linha de informação ganha o sufixo `Rival, só leitura`
(`scripts/hud.gd:660-661`). Fila, progresso, turnos e barra são desenhados do mesmo jeito
(`scripts/hud.gd:719-759`).

O que some:

- o botão Cancelar, porque `_btn_cancelar_fila.visible = tem_fila and not rival` (`scripts/hud.gd:730-731`);
- a ação das linhas de produção: a linha fica desabilitada (`scripts/hud.gd:795`), com opacidade 0,55
  (`scripts/hud.gd:832-833`) e sem conexão de `pressed`, que só existe no ramo do jogador
  (`scripts/hud.gd:830-835`).

Os dois botões Fechar continuam ativos (`scripts/hud.gd:325-329`, `scripts/hud.gd:410-414`). A simulação
recusaria produção e cancelamento em cidade de outro dono (`scripts/sim/jogo.gd:480-481`,
`scripts/sim/jogo.gd:502-503`), mas o painel nem chega a pedir.

### 3.5 Partida encerrada

`_verificar_fim` (`scripts/main.gd:536-549`) marca `partida_encerrada` (`scripts/main.gd:544`) e chama
`mostrar_fim` (`scripts/main.gd:549`), que fecha o painel da cidade (`scripts/hud.gd:704`), a prévia
(`scripts/hud.gd:705`) e o cartão da unidade (`scripts/hud.gd:706`). Depois disso `_unhandled_input` só deixa
passar o R, que chama `_pedir_recomeco` (`scripts/main.gd:746-752`); clique e as outras teclas morrem ali,
então o painel não reabre nem pelo C (`scripts/main.gd:768-769`) nem pelo clique na cidade
(`scripts/main.gd:822`). A dica da barra superior passa a dizer
`Partida encerrada   ·   Nova partida no painel   ·   R recomeça` (`scripts/hud.gd:474`). O painel só
volta em partida nova ou carregada (`scripts/main.gd:973-981`, `scripts/main.gd:1022-1036`).

## 4. O que cada clique faz

### 4.1 Cada linha de opção de produção

As linhas são montadas por `_desenhar_opcoes` (`scripts/hud.gd:4841-4919`) a partir de `detalhe.opcoes`,
na ordem que a simulação manda: custo crescente e, no empate, o id em ordem alfabética
(`scripts/sim/jogo.gd:252-256`). A simulação entrega uma lista só, com unidade, edifício e maravilha
intercalados; o que separa um assunto do outro é o painel, que joga cada opção num de três blocos pelo
campo `tipo` e desenha `UNIDADES`, depois `EDIFÍCIOS`, depois `MARAVILHAS` (`GRUPOS_DA_LISTA`, em
`scripts/hud.gd`). Dentro do bloco a ordem da simulação é mantida. Cada linha, em `_linha_da_opcao`
(`scripts/hud.gd:5733`):

- altura fixa de 56 px (`scripts/hud.gd:218`, `scripts/hud.gd:5124`), para a lista não pular quando um item
  entra ou sai;
- nome do item em 14 px (`scripts/hud.gd:5130-5135`) e `Custo %d` alinhado à direita;
- segunda linha com o tipo, `Unidade` ou `Edifício` (`scripts/hud.gd:5138-5160`). A linha bloqueada não é
  mais desenhada: em 04/12/2026 o dono do projeto mandou esconder o que a cidade não pode construir, porque a
  lista real tinha 45 itens e metade saía apagada. O rodapé do painel passa a resumir o que ficou de fora,
  agrupado por motivo (`scripts/hud.gd:5079-5100`, `_resumo_dos_ocultos`), no formato
  `19 ocultos: 16 sem tecnologia, 3 sem costa`. `_opcao_bloqueada` (`scripts/hud.gd:5226`) e
  `_grupo_do_bloqueio` (`scripts/hud.gd:5054`) são quem decidem; a opção de produção que já foi construída
  entra no grupo `construido`, e o navio sem costa no grupo `costa`.

### 4.1.1 A linha da maravilha

Maravilha não é edifício caro: ela é única no mundo e vale Legado, então a linha diz isso. A legenda
não repete o tipo (`Unidade` ou `Edifício`); no lugar dela, a linha ganha dois rótulos à direita, e
ambos vêm prontos da simulação, não de conta feita no painel:

- `Legado +N`, em âmbar, na linha do nome, porque é o que a obra vale na vitória;
- o rendimento em tinta fraca na linha da conta (`Felicidade +2`), e nada quando a obra não rende
  felicidade, em vez de escrever `sem rendimento` numa obra de ciência.

O nome e a legenda encolhem para os rótulos não encostarem, e a linha bloqueada continua sem clique,
com o motivo escrito: `já construída por você`, `já construída por <povo>` ou `exige a tecnologia <nome>`.

Obra já erguida sai da lista, como qualquer item construído, mas não some do painel: o bloco de
maravilhas fecha com a linha discreta `Erguidas nesta cidade: <nomes>`, que lê `detalhe.maravilhas`.
Ela é a única memória de que a cidade pagou aquela conta, já que a obra rende ao império inteiro.

### 4.1.2 O cabeçalho do bloco esconde e mostra as linhas

O título de cada bloco é um botão. Clicar em `UNIDADES` esconde as linhas de unidade e clicar de novo as
traz de volta; o mesmo vale para `EDIFÍCIOS` e `MARAVILHAS` (`scripts/hud.gd:4984-5051`,
`_cabecalho_do_grupo`). Ele
nasceu cabeçalho e continua cabeçalho: o botão não tem texto próprio, então não entra na conta das opções
nem é lido como item de produção, e o desenho de dentro (seta, título, fio, contagem) é um
`MarginContainer` filho, com os mesmos 14/7/2 px de recuo da margem das linhas.

- **A faixa inteira é o alvo**, com 32 px de altura (`scripts/hud.gd:4838`), que é o mínimo que o teste de
  acessibilidade do projeto exige; não é o rótulo que se clica.
- **A seta diz o estado.** Ela é desenhada em `scripts/ui/seta.gd` e aponta para baixo com o bloco aberto e
  para a direita com o bloco fechado. Forma e não caractere: um `v` no rótulo seria lido pelo leitor de
  tela e mudaria de largura com a fonte.
- **A contagem fica sempre visível**, à direita, no mesmo eixo do `Custo` das linhas. Fechado, ela é a
  única coisa que diz quantos itens estão escondidos; aberto, ela diz quantos o bloco tem.
- **O estado sobrevive à remontagem.** Quem guarda é `_blocos_fechados` (`scripts/hud.gd:516`), não o nó:
  o painel refaz a lista a cada ordem e a cada troca de cidade, e sem isso o bloco reabriria sozinho.
- **O foco volta para o mesmo cabeçalho** depois de fechar ou abrir (`scripts/hud.gd:4948-4959`), então dá
  para fechar com `Enter` e abrir de novo com `Enter`, sem mouse.

O rodapé não mente quando o bloco está fechado: a nota `Nada disponível para produzir agora.` só aparece
com os três blocos sem item nenhum, e o resumo dos ocultos continua no fim da
lista, porque esses itens não estão escondidos pelo jogador e sim pela regra da simulação. As provas estão em
`tools/teste_painel_cidade.gd`, `_conferir_cabecalho_clicavel` e `_conferir_recolher_bloco`: alvo de
32 px, contagem, ordem dos três blocos (o de maravilhas em `_conferir_bloco_de_maravilhas`), remontagem
que não reabre, teclado pelo `Enter` que entra pelo viewport, e o caso dos blocos fechados.

Clique em linha habilitada emite `pedido_produzir(_cidade_id, item_id)` (`scripts/hud.gd:835`, sinal
declarado em `scripts/hud.gd:8`). A cena recebe em `scripts/main.gd:566` e chama `_produzir`
(`scripts/main.gd:671-679`), que executa o comando `produzir` (`scripts/main.gd:672`). Quem decide é
`_comando_produzir` (`scripts/sim/jogo.gd:476-495`): recusa cidade inválida ou de outro dono
(`scripts/sim/jogo.gd:480-481`), item fora do catálogo (`scripts/sim/jogo.gd:483-485`) e edifício já
construído (`scripts/sim/jogo.gd:486-488`); aceita e zera o progresso, gravando fila nova
(`scripts/sim/jogo.gd:492-494`).

Recusa vira aviso `Produção recusada: ` mais o motivo (`scripts/main.gd:677`), com
`a simulação não disse o motivo` no lugar quando a simulação devolve motivo vazio
(`scripts/main.gd:674-677`); o aviso aparece na hora, porque com o painel aberto a pilha de avisos se muda
para x 628, à esquerda dele, em vez de sumir (`scripts/hud.gd:652-654`), e o autoteste prova isso em
`scripts/main.gd:1276-1283`. Depois do comando a cena chama `_update_hud` (`scripts/main.gd:678-679`) e o
painel repinta pela mesma função de abertura (`scripts/main.gd:657-668`).

### 4.2 Botão Cancelar

Fica na faixa de 652 px do rodapé, à esquerda do Renomear e do Fechar, e nasce invisível
(`scripts/hud.gd:1598-1601`). Aparece só quando há fila e a cidade é do jogador
(`scripts/hud.gd:4254`). O clique chama `_pedir_cancelar` (`scripts/hud.gd:4321`), que ignora painel
sem cidade e trabalha em dois tempos, porque cancelar é a única ação do painel que joga produção
fora para sempre:

- **Primeiro clique arma, não cancela.** `_cancelar_armado` vira verdadeiro
  (`scripts/hud.gd:4327-4330`), o botão cresce de 84 para 204 px (`scripts/hud.gd:210-211`) e o
  rótulo passa a escrever o que se perde: `Cancela 12 de 20`, com o acumulado e o custo do item
  que estão na tela. Sem acumulado o rótulo diz `Cancela a fila` (`scripts/hud.gd:4349-4356`). A
  tinta vira o vermelho de perda, o Renomear sai do rodapé (`scripts/hud.gd:4359-4361`) e a dica
  da fila troca `Trocar a fila perde o acumulado` por `Clique de novo para cancelar`
  (`scripts/hud.gd:4298`, `scripts/hud.gd:4327-4328`). A simulação não é chamada.
- **Segundo clique cancela.** Emite `pedido_cancelar(_cidade_id)` (`scripts/hud.gd:4334`, sinal em
  `scripts/hud.gd:14`) e devolve o botão ao repouso.
- **Desenho novo desarma.** `mostrar_cidade` zera `_cancelar_armado` antes de desenhar
  (`scripts/hud.gd:2427`), porque confirmar com um número de acumulado que já mudou é pior do que
  pedir o primeiro clique outra vez.

A cena escuta em `scripts/main.gd:1352-1353` e chama `_cancelar` (`scripts/main.gd:2456`), que
executa o comando `cancelar`.

### 4.3 A dica da fila termina na margem interna

A dica divide a linha com o título `EM PRODUÇÃO`: o título ocupa os primeiros 116 px e a dica é
alinhada à direita no resto da coluna (`scripts/hud.gd:1554-1559`). A caixa declarada ali tem
`CIDADE_INTERNA - 116 = 232` px, mas quem manda no tamanho final é o texto: no quadro de
`--cancelar-armado` a caixa saía com 246 px e o fim dela caía 14 px depois da margem interna, em
cima da borda do cartão, desalinhada do trilho e da linha do acumulado.

A frase armada `Clique de novo para cancelar` mede 166 px com a fonte do tema. Por isso a dica não é
escrita com `text` direto: `_dica_da_fila` (`scripts/hud.gd:4302-4314`) mede a frase com a fonte
e o tamanho que o rótulo usa, encolhe a caixa até a medida mais 2 px de folga, com teto na coluna
interna, e reancora pela direita (`position.x = CIDADE_MARGEM + CIDADE_INTERNA - largura`). As três
frases que passam por ali são o aviso de troca (`scripts/hud.gd:4286`), o motivo da cidade travada
(`scripts/hud.gd:4282`) e a instrução do segundo clique (`scripts/hud.gd:4298`, `scripts/hud.gd:4327`).

Com isso o fim da dica coincide com o fim do trilho da produção e da linha do acumulado: 1568 px nos
três, num quadro de 1600 px. A prova medida está em `tools/teste_painel_cidade.gd`: a caixa armada
termina na margem interna e o texto cabe nela.

`_comando_cancelar` (`scripts/sim/jogo.gd:498-509`) recusa cidade inválida ou de outro dono
(`scripts/sim/jogo.gd:502-503`) e fila já vazia (`scripts/sim/jogo.gd:504-505`); quando aceita, zera `fila`,
`progresso` e `travada` (`scripts/sim/jogo.gd:506-508`). O que o jogador perde é o acumulado: nada é
devolvido, e a função não toca em ouro nem em outro estoque (`scripts/sim/jogo.gd:498-509`). A cena mostra
`Produção cancelada, o acumulado foi perdido.` (`scripts/main.gd:692`) ou
`Cancelamento recusado: ` mais o motivo (`scripts/main.gd:690`), com a mesma frase de reserva para motivo
vazio (`scripts/main.gd:686-690`). O aviso aparece na hora, à esquerda do painel, pela mesma mudança de
posição da pilha (`scripts/hud.gd:652-654`; volta a x 1040 quando o painel fecha, `scripts/hud.gd:672-674`).
Depois do comando o painel cai no estado de fila vazia (`scripts/hud.gd:719-734`) e o botão some
(`scripts/hud.gd:730-731`).

### 4.3 Botão Fechar

São dois, com o mesmo destino: o do cabeçalho (`scripts/hud.gd:325-329`) e o do rodapé
(`scripts/hud.gd:410-414`), ambos ligados a `esconder_cidade` (`scripts/hud.gd:668-674`). Fechar não manda
comando para a simulação: só devolve `_cidade_id` para -1 (`scripts/hud.gd:669`), esconde o painel
(`scripts/hud.gd:671`) e devolve a pilha de avisos à tela (`scripts/hud.gd:672-674`).

### 4.4 Cliques sem efeito

Clique no corpo do painel, na moldura ou no espaço da lista não fecha nem envia nada, porque o painel para o
evento (`scripts/hud.gd:315`) e a rolagem também (`scripts/hud.gd:390`); linha bloqueada ou de cidade rival
não emite (`scripts/hud.gd:830-835`).

## 5. A regra de perda do acumulado

A frase que a tela mostra, no rodapé da fila, é
`Trocar a fila ou cancelar perde o acumulado` (`scripts/hud.gd:755`). Ela é reescrita a cada desenho da
fila; o texto de construção, `Trocar a fila perde o acumulado` (`scripts/hud.gd:368`), vale só até a
primeira pintura. Quando a cidade está travada, o mesmo rótulo mostra o motivo da travada em vez da frase
(`scripts/hud.gd:750-751`).

O que o código faz:

- **Trocar a fila.** Item diferente na fila grava o novo id e zera o progresso (`scripts/sim/jogo.gd:493`).
  Repetir o pedido do item que já está na fila não zera nada (`scripts/sim/jogo.gd:489-491`), exceto quando
  a cidade está travada: aí a condição de saída antecipada falha (`scripts/sim/jogo.gd:490`) e o clique
  reenfileira o mesmo item, zerando o progresso e limpando a travada (`scripts/sim/jogo.gd:492-494`). É a
  saída da travada, e ela custa o acumulado.
- **Cancelar.** Zera fila, progresso e travada (`scripts/sim/jogo.gd:506-508`), com o mesmo custo e sem
  devolução de acumulado.
- **Depois do clique.** O aviso da cena repete o fato: `Produção cancelada, o acumulado foi perdido.`
  (`scripts/main.gd:692`). A confirmação existe e é na própria linha: o primeiro clique arma e
  escreve o acumulado que se perde, o segundo executa (`scripts/hud.gd:4305-4319`).

O que não se perde: a cidade não cobra ouro pela fila. O custo do catálogo é produção acumulada por turno
(`scripts/sim/jogo.gd:894-896`), e os comandos `produzir` e `cancelar` não movem ouro
(`scripts/sim/jogo.gd:476-509`). População, edifícios construídos e unidades já entregues ficam como estão;
só fila, progresso e travada são zerados (`scripts/sim/jogo.gd:506-508`).

## 6. Onde verificar no código

| O que conferir | file:line |
|---|---|
| Sinais do painel: `pedido_produzir` e `pedido_cancelar` | `scripts/hud.gd:8`, `scripts/hud.gd:10` |
| Geometria do painel, 380 por 700 px, x 1204, y 72 | `scripts/hud.gd:31-37` |
| Montagem do painel e filtro de clique | `scripts/hud.gd:312-414` |
| `mostrar_cidade` e `esconder_cidade` | `scripts/hud.gd:639-674` |
| `_desenhar_fila` e `_texto_turnos` | `scripts/hud.gd:719-759`, `scripts/hud.gd:866-871` |
| `_desenhar_opcoes` e `_linha_da_opcao` | `scripts/hud.gd:768-836` |
| Abertura e fechamento pela cena | `scripts/main.gd:617-668`, `scripts/main.gd:796-848` |
| Teclas C e Esc | `scripts/main.gd:760-781` |
| Apagar o painel no fim, ao reiniciar e ao carregar | `scripts/main.gd:536-549`, `scripts/main.gd:973-981`, `scripts/main.gd:1022-1036` |
| `_produzir` e `_cancelar` na cena | `scripts/main.gd:671-694` |
| `cidade_detalhe` | `scripts/sim/jogo.gd:260-282` |
| `_comando_produzir` e `_comando_cancelar` | `scripts/sim/jogo.gd:476-509` |
| Acúmulo por turno e travada | `scripts/sim/jogo.gd:880-923` |
| Busca de casa livre | `scripts/sim/jogo.gd:925-938` |
| Opções de produção e bloqueio | `scripts/sim/jogo.gd:224-257` |
| Provas de cena do painel no autoteste | `scripts/main.gd:1168-1208`, `scripts/main.gd:1276-1283` |

## 7. O que o painel não faz

O painel não pede confirmação para trocar a fila nem para cancelar: o aviso do rodapé é a única chance de
desistir (`scripts/hud.gd:755`, `scripts/sim/jogo.gd:492-494`). A fila guarda um item só, porque `fila` é um id
único no estado da cidade (`scripts/sim/jogo.gd:266`, `scripts/sim/jogo.gd:492`). A conclusão do item não
aparece no painel: vira evento na lista de avisos da cena (`scripts/sim/jogo.gd:913`, `scripts/sim/jogo.gd:918`),
que com o painel aberto se muda para a esquerda dele em vez de sumir (`scripts/hud.gd:652-654`). A tela não
compra nada com ouro: o custo é produção por turno, e o painel só mostra o valor do catálogo (`scripts/hud.gd:804-811`).
