# 36 - Interface: o que existe hoje

Aberto em 03/12/2026, na fase 18, na frente `interface`, a pedido do lead: medir a HUD que o
jogo tem hoje, dizer o que a rodada de declutter entregou, o que ficou e o que falta, sem
inventar tela que não existe.

**Como foi medido.** Só leitura: código, documentos de `docs/estudio/` e as capturas de
`capturas/`. O Godot **não foi rodado** nesta frente, porque outra instância está em uso e
`scripts/main.gd` está em edição pelo lead. Nenhum número aqui é saída de prova desta sessão:
onde um número vem de prova, é o número que o documento da rodada registrou, e está dito assim.
O que não deu para conferir está escrito **não conferido**, nunca chutado.

**Tamanho dos arquivos nesta leitura.** `scripts/hud.gd` 3307 linhas, `scripts/ui/tokens.gd`
119, `scripts/construcao.gd` 264, `scripts/sim/jogo.gd` 2886, `scripts/sim/salvar.gd` 272,
`scripts/sim/tutorial.gd` 121, `tools/teste_acessibilidade.gd` 540 e `scripts/main.gd` 6530. O
`main.gd` cresce enquanto esta frente roda (começou a sessão com 6405 linhas), então **toda
linha citada dele é a de um instante**; nos outros arquivos a linha citada continua valendo.

## 1. O que a HUD é hoje

### 1.1 Onde mora

| Arquivo | Papel | Medida |
|---|---|---|
| `scripts/hud.gd` | a HUD inteira, construída à mão em `Control` posicionado por pixel | 3307 linhas |
| `scripts/ui/tokens.gd` | fonte única de espaço, tipo, raio, cor, elevação e interação | 119 linhas |
| `scripts/main.gd` | quem alimenta a HUD: os dados, os sinais e o teclado | 6530 linhas, cerca de 590 chamadas `hud.` em 564 linhas |
| `scripts/construcao.gd` | os prédios 3D da cidade, que a HUD desenha em painel mas não controla | 424 linhas |
| `tools/teste_acessibilidade.gd` | a suíte que mede texto, alvo e contraste | 540 linhas, 82 chamadas `_ok(` |

Não há cena `.tscn` de HUD: `montar()` (`scripts/hud.gd:321`) constrói tudo em código, na ordem
de desenho. Nenhum `Container` faz layout de tela: os painéis nascem em `_painel()`
(`scripts/hud.gd:3170`) com x, y, largura e altura literais, e os rótulos em `_rotulo()`
(`scripts/hud.gd:3185`).

### 1.2 Os 14 blocos de `montar()`

`montar()` (`scripts/hud.gd:321-347`) levanta 14 blocos, nesta ordem:

| # | Bloco | Linha | O que o jogador vê |
|---|---|---|---|
| 1 | `_barra_superior` | 351 | os cinco números do turno, o resumo do rival e a dica de teclas |
| 2 | `_cartao_pesquisa` | 434 | pesquisa atual, progresso, botão de escolher |
| 3 | `_area_avisos` | 486 | pilha de avisos do turno, com contagem de repetição |
| 4 | `_cartao_da_unidade` | 496 | unidade selecionada: vida, força, movimento, fundar, parar |
| 5 | `_cartao_da_previa` | 551 | prévia do ataque: mata, volta, motivo da recusa |
| 6 | `_botao_turno` | 586 | `Próximo turno  N` |
| 7 | `_painel_do_fim` | 597 | vitória ou derrota, motivo e o que fazer depois |
| 8 | `_painel_do_progresso` | 633 | cartão do tutorial e, depois dele, o caminho da vitória |
| 9 | `_painel_da_cidade` | 658 | produção em fila com rolagem, cancelar, renomear, fechar |
| 10 | `_painel_da_casa` | 1312 | terreno, cinco rendimentos, dono, comprar casa |
| 11 | `_tela_da_tecnologia` | 1484 | 30 tecnologias em cinco colunas de era |
| 12 | `_tela_da_diplomacia` | 1816 | líder rival, opinião, memória, promessa, ações |
| 13 | `_painel_do_menu` | 2192 | `Nova partida`, `Continuar`, `Carregar jogo salvo`, `Tela cheia`, `Sair` |
| 14 | `_tela_da_partida_nova` | 2324 | tamanho do mapa, semente, rival, `Começar` |

O bloco 14 mora num `CanvasLayer` próprio (`scripts/hud.gd:2327-2337`), acima de todos os
outros, com cortina opaca: é a única tela que não divide camada com o jogo.

### 1.3 Quantas telas existem

O contrato de UX inventariou 16 telas, T01 a T16 (`docs/estudio/03-ux.md:50-67`), e a fase 16
acrescentou a T17, partida nova (`docs/estudio/29-contrato-fase-16.md:47`). Dezessete previstas.
Estado de hoje, com o "pronto quando" do inventário como régua:

**Existem e cumprem o "pronto quando" do contrato:** T01 mapa e HUD (cinco números e botão de
turno), T02 unidade (movimento, força, ação), T04 cidade produção (custo em cada linha,
`scripts/hud.gd:3062`, fila com rolagem e os turnos do item atual, 709-713), T06 tecnologia (30
nós em cinco eras, com prévia de desbloqueio), T07 diplomacia (humor, memória, promessa, ação),
T15 menu, T17 partida nova.

**Existem pela metade:**

- **T03, painel do hexágono.** Mostra rendimento e dono; não mostra recurso porque o mapa não tem
  recurso (`scripts/sim/mapa.gd` tem zero ocorrências de `recurso`).
- **T08, notificações.** Sem prioridade em três níveis e sem histórico, e o teto é de 4 cartões
  (`scripts/hud.gd:1120`) quando o contrato diz "nunca mais de três cartões na tela ao mesmo
  tempo" (`docs/estudio/03-ux.md:77`).
- **T10, combate.** Mostra se mata, qual é o alvo e se a unidade volta (`scripts/hud.gd:562-576`),
  mas não mostra o dano em número, e o contrato pede "prévia de dano e de baixa"
  (`docs/estudio/03-ux.md:61`).
- **T12, vitória.** Mostra título e motivo (`scripts/hud.gd:613-624`); não mostra linha do tempo.

**Não existem:** T05 cidadãos da cidade, T09 fundar cidade como tela, T11 relatório de turno, T13
lista de salvamentos, T14 opções e T16 civilopedia.

Dos 14 blocos de `montar()`, três são mobília sempre ligada (a barra, a pilha de avisos e o botão
de turno) e os outros onze são tela: oito painéis que o jogador abre (cidade, casa, fim, progresso,
menu, tecnologia, diplomacia, partida nova) e três cartões de conteúdo (pesquisa, unidade, prévia).
O `docs/estudio/33-declutter-hud.md:12` também conta "onze telas", com outra enumeração, feita
pelas capturas; o número coincide, o critério não, e a diferença não muda o trabalho daqui.

### 1.4 Os atalhos que sobraram na barra

**No teclado, quinze teclas em jogo** (`scripts/main.gd:2131-2166`): N turno, B funda, C cidade,
T tecnologia, D diplomacia, I casa, G grade, P para a rota, F2 renomeia, R recomeça, F5 salva,
F9 carrega, F10 menu, F1 dica, Esc fecha. Mais três ramos de entrada com regra própria: partida
nova só aceita Esc (`scripts/main.gd:2048-2053`), menu aceita Enter, Esc e F10
(`scripts/main.gd:2054-2063`), partida encerrada aceita R, T, D, Esc, I e G e responde nas
outras cinco com um aviso (`scripts/main.gd:2065-2107`).

**Na barra, doze itens em duas linhas** (`scripts/hud.gd:1004`):

```
Direito move · I casa · P para a rota · G grade · Esc fecha · F1 dica
T pesquisa · F2 renomeia · F5 salva · F9 carrega · F10 menu · R recomeça
```

São onze teclas mais um gesto de mouse. A parede anterior tinha 15 atalhos em duas linhas de 12
px (`docs/estudio/33-declutter-hud.md:76-82`). Três teclas saíram da dica porque já estão
escritas no botão que as usa: `Fundar cidade  B` (`scripts/hud.gd:530`), `Fechar  Esc  C`
(`scripts/hud.gd:783`) e `Próximo turno  N` (`scripts/hud.gd:587`). A suíte enumera exatamente
essas onze teclas como prometidas (`tools/teste_acessibilidade.gd:344-356`) e confere as três
que moram em botão (`tools/teste_acessibilidade.gd:363-367`).

**O que não é anunciado em lugar nenhum:**

- **A tecla D.** Abre a diplomacia (`scripts/main.gd:2139`), e o botão de fechar da tela diz só
  `Fechar` (`scripts/hud.gd:1920`). A tabela de teclado do contrato também não tem D
  (`docs/estudio/03-ux.md:120-131`). Cobertura de anúncio: 14 das 15 teclas.
- **A roda e o meio do mouse.** A roda dá zoom e o meio arrasta o mapa
  (`scripts/main.gd:2109-2128`), e a dica só diz `Direito move`. O próprio documento do gesto
  assume isso (`docs/estudio/37-camera-arrasto-do-meio.md:54-57`): quem anuncia é o README, na
  tela o gesto é descoberto por tentativa. O tutorial de cinco passos não ensina mouse nenhum
  (`scripts/sim/tutorial.gd:21-50`).

### 1.5 Como a barra é medida

Três peças, nesta ordem:

1. **Fluxo, não x fixo.** `_reflow_da_barra()` (`scripts/hud.gd:404-420`) começa em
   `T.ESPACO_5`, soma a largura real de cada rótulo mais `T.ESPACO_5` e passa o x adiante. A
   dica nasce em `maxf(DICA_X, x + T.ESPACO_2)`, com `DICA_X := 780.0` (`scripts/hud.gd:61`), e
   termina em `_lbl_rival.position.x - T.ESPACO_2`, que é o resumo do rival em x 1290
   (`scripts/hud.gd:377-383`). É chamado no fim do `montar()` (`scripts/hud.gd:399`) e a cada
   `atualizar()` (`scripts/hud.gd:936`), porque o texto do ouro muda de tamanho quando o saldo
   fica negativo.
2. **Largura de texto medida na fonte do tema.** `_largura_do_texto()`
   (`scripts/hud.gd:425-431`) pega `get_theme_font("font")` e `get_string_size()` com o tamanho
   real do rótulo. É a única régua de texto do arquivo.
3. **Prova de geometria, não de olho.** `_autotest_dica_da_barra()`
   (`scripts/main.gd:4615-4656`) compara retângulo da dica contra retângulo da barra, contra o
   resumo do rival e contra a altura que a fonte exige, e ainda confere que as linhas pedidas
   são duas, não três. Os getters que a prova usa estão em `scripts/hud.gd:1010-1050`:
   `retangulo_da_barra`, `retangulo_da_dica`, `retangulo_do_rival`, `linhas_da_dica`,
   `altura_minima_da_dica` e `largura_das_linhas_da_dica`. As duas linhas foram medidas em 372
   px e 412 px na rodada do declutter (`docs/estudio/33-declutter-hud.md:80`).

A barra tem 56 px de altura (`scripts/hud.gd:352`) e a dica ocupa 520x38 px em y 9
(`scripts/hud.gd:385-398`): duas linhas de 19 px cabem com 9 px de folga, e é justamente essa
folga que a prova mede.

### 1.6 Tokens: uma fonte só, quase

`scripts/ui/tokens.gd` tem 119 linhas e cobre espaço (`ESPACO_1..6`, 4 a 32), tipo
(`TEXTO_1..6`, 12 a 26, com papéis), raio (2, 6, 10, 12), as doze cores da escala cinza mais
cinco cores de estado, elevação, cortina (0.92 de tela, 1.0 de menu), sombra, interação
(`APAGADO 0.45`, `RECUADO 0.55`) e os apelidos semânticos (`FUNDO`, `CARTAO`, `BORDA`,
`TEXTO_SECUNDARIO`, `SEM_BORDA` e outros).

Números de hoje, medidos por busca:

- **104 leituras de `T.*` em 95 linhas** de `scripts/hud.gd`. O `docs/estudio/33-declutter-hud.md:36`
  registra 106. A diferença de 2 não foi conferida; `hud.gd` é compartilhado e pode ter mudado
  depois daquela contagem, e ocorrência não é a mesma coisa que linha.
- **3 usos de `Color(`** sobrando em `scripts/hud.gd` (linhas 1733, 3090 e 3095), todos do
  mesmo formato `Color(1.0, 1.0, 1.0, T.RECUADO)`: modulação de alfa, não cor nova. Eram 45
  antes da rodada (`docs/estudio/33-declutter-hud.md:34-36`).
- **63 de 85 chamadas de `_rotulo()`** ainda passam tamanho de fonte literal em vez de passo da
  escala (era 69 antes da rodada, `docs/estudio/33-declutter-hud.md:35`).
- **Só `scripts/hud.gd` lê token.** `scripts/main.gd` não lê token nenhum e tem 47 `Color(`
  próprios; `scripts/construcao.gd` tem 5. O HUD é a única superfície tokenizada do projeto.

### 1.7 `construcao.gd` não é HUD

`scripts/construcao.gd` (431 linhas) desenha os prédios da cidade: a geometria vem de
`assets/modelos/construcao/*.glb`, e a malha em código só responde quando o arquivo falta. Ele tem
`TETO_TRIANGULOS` 2190 e `TETO_POR_PREDIO` 600 (`scripts/construcao.gd:17-18`), a escala e a praça
(`ESCALA_DA_VILA` 0,68, `PRACA_RAIO` 0,66, `scripts/construcao.gd:37-39`), o mapa `ARQUETIPO`
(`scripts/construcao.gd:42-52`), os `LUGARES` (`scripts/construcao.gd:54-65`), `CASAS_POR_POPULACAO 3`
(`scripts/construcao.gd:67`), `MAXIMO_EDIFICIOS 3` (`scripts/construcao.gd:68`) e a paleta
`PAREDE/PEDRA/MADEIRA` (`scripts/construcao.gd:70-72`). Tem 6 `Color(` literais e não lê
token. Ele aparece nesta lista porque o painel da cidade da HUD desenha o que ele produz, mas
não há fronteira de layout entre os dois: quem quiser mexer em cor de prédio mexe ali, não em
`tokens.gd`, e isso é uma dívida declarada, não um bug.

### 1.8 A HUD que mora no `main.gd`

`scripts/main.gd` tem cerca de 590 chamadas `hud.` em 564 linhas. O que ele faz pela HUD, em
ordem:

| Papel | Função | Linha |
|---|---|---|
| montar e ligar os sinais | `_setup_hud()` | 911 |
| alimentar tudo a cada quadro de jogo | `_update_hud()` | 1061 |
| cartão da unidade, a partir do estado da simulação | `_cartao_da_unidade()` | 1141 |
| publicar os avisos que a simulação emitiu | `_publicar_avisos()` | 1155-1161 |
| painel da cidade e painel da casa | `_atualizar_painel_cidade()` / `_atualizar_painel_casa()` | 1209 / 1265 |
| abrir, fechar e alimentar a tela de tecnologia | `_alternar_tecnologia()` / `_dados_da_tecnologia()` | 1277 / 1336 |
| estado de cada nó da árvore | `_no_da_arvore()` | 1437-1477 |
| abrir, fechar e alimentar a diplomacia | `_alternar_diplomacia()` / `_dados_da_diplomacia()` | 1662 / 1687 |
| os cinco itens do menu e seus handlers | `_abrir_menu()` e os handlers | 964, 975 a 1056 |
| partida nova, começar e voltar | `_abrir_partida_nova()` / `_comecar_partida_nova()` / `_voltar_da_partida_nova()` | 999 / 1015 / 1029 |
| salvar e carregar | `_salvar_partida()` / `_carregar_partida()` | 2491 / 2500 |
| tutorial e vitória no cartão de progresso | `_atualizar_tutorial()` | 1122 |

Esse desenho é o que permite a HUD não saber regra de jogo: ela recebe dicionário pronto
(`mostrar_cidade`, `mostrar_tecnologia`, `mostrar_diplomacia`) e devolve sinal de pedido. O
preço é que qualquer número novo de tela exige mexer nos dois arquivos, e é por isso que a
lista de telas faltantes da seção 3 custa o dobro do que parece.

### 1.9 O que prova isso

- **Provas de cena:** 540 chamadas de `_ok_print(` em `scripts/main.gd` hoje. O
  `docs/estudio/33-declutter-hud.md:40` fala em 503 provas de cena e a tabela do mesmo doc em
  `provas_ok=502`. O `docs/estudio/37-camera-arrasto-do-meio.md:49` registra `provas_ok=523
  falhas=0` depois da rodada 19. Os três números são de instantes diferentes do arquivo do lead;
  contagem de chamada não é contagem de prova executada, porque prova dentro de laço conta
  várias. **Nada disso foi reexecutado nesta sessão.**
- **Suíte de acessibilidade:** 82 chamadas de `_ok(` em 540 linhas, que o doc 33 registra como
  265 provas executadas. Pisos em `tools/teste_acessibilidade.gd:19-23`: texto mínimo 12 px,
  alvo de clique 32 px, contraste 4.5 para texto, 3.0 para texto grande e para gráfico.
- **Suítes headless:** 19, na lista de `rodar_testes.cmd:10`. Não rodadas aqui.

## 2. O que a rodada de declutter entregou e o que sobrou

A rodada é o `docs/estudio/33-declutter-hud.md`, de 03/12/2026, mesma fase. Ela atacou seis
problemas (`docs/estudio/33-declutter-hud.md:44-119`) e deixou sete tarefas com regra escrita
(`docs/estudio/33-declutter-hud.md:239-256`). Na tabela abaixo, seis linhas de "feito" são da
rodada e a sétima (`Outra era`) foi fechada depois, pelo lead. Conferência de hoje, item a item,
contra o código:

| Item medido | Feito | Feito parcial | Não feito |
|---|---|---|---|
| barra do topo em fluxo, sem sobreposição | sim: `_reflow_da_barra()` em `scripts/hud.gd:404`, chamado em 399 e 936 | | |
| dica da barra com 12 itens em duas linhas | sim: `scripts/hud.gd:1004`, com prova em `scripts/main.gd:4640-4656` | | |
| cabeçalho de era em 12 px | sim: `T.TEXTO_LEGENDA` em `scripts/hud.gd:1648-1652` | | |
| cortina 0.92 nas telas de fim, tecnologia e diplomacia | sim: `scripts/hud.gd:601-603`, 1487-1489, 1817-1819 | | |
| um desenho por estado de nó da tecnologia | sim: `_estilo_do_no()` em `scripts/hud.gd:3240` | | |
| aviso repetido vira contagem, não cartão novo | sim: `scripts/hud.gd:1084-1127`, com teto de 4 em 1120 | | |
| `Fora do alcance desta era` virou `Outra era` | sim: `scripts/main.gd:1463-1465`, e era tarefa do lead | | |
| trocar os 63 tamanhos literais de `_rotulo` por passo da escala | | 22 das 85 chamadas já usam `T.TEXTO_*`, as outras 63 continuam com número literal | |
| a tecla T anunciada três vezes na mesma tela | | | `Aperte T para escolher` (`scripts/hud.gd:454`), `Escolher pesquisa  T` (466) e `T pesquisa` (1004) |
| `Botão direito move` duplicado no cartão da unidade | | | `scripts/hud.gd:545` e de novo em 982, contra `Direito move` da barra |
| menu com cortina atrás do cartão | | | `scripts/hud.gd:2195` monta o `_painel_menu` em `CARTAO` direto sobre a cena, sem `T.CORTINA_DA_TELA` |
| cartões de aviso com largura comum | | não conferido na tela: a pilha é um `VBoxContainer` de 544 px (`scripts/hud.gd:487-489`) e, no Godot, filho de VBox preenche a largura por padrão, então a borda direita provavelmente já está alinhada e o doc 33 pode ter medido a versão anterior | |
| nó concluído dizer em que era foi concluído | | aceitável hoje: o detalhe diz só `Concluída` (`scripts/main.gd:1445-1447`), mas a coluna da era ordena a tela, então a informação está no lugar (`docs/estudio/33-declutter-hud.md:254-256`) | |

Além dos sete itens da lista, o doc 33 deixou três observações de "olhos novos"
(`docs/estudio/33-declutter-hud.md:258-273`) que continuam abertas: a dica da barra ainda ocupa
o centro (poderia encostar à direita), a cortina poderia ir de 0.92 para 0.96, e o aviso não
decai sozinho (fica na tela até outro chegar). Nenhuma delas é bug; todas são a próxima camada
de polimento e nenhuma tem prova hoje.

**O que o declutter não tocou.** As quatro telas ausentes da seção 3, o histórico de avisos, o
relatório de turno e a escolha de povo do jogador. A rodada foi de acabamento da HUD que existia,
e o que ficou de fora é exatamente o que ainda não existe.

## 3. As telas que faltam

Nenhuma delas tem atalho reservado: as 15 teclas em jogo na seção 1.4 ocupam
`scripts/main.gd:2131-2166`, e F3, F4, F6, F7, F8 e F11 estão livres. Também não há esboço,
comentário de `TODO` nem teste esperando por elas em `scripts/`; o que está escrito sobre elas são
os contratos (`docs/estudio/03-ux.md:50-67` e `docs/estudio/03-ux-wireframes.md:167-168`) e a
lista de pendências do salvamento (`docs/estudio/10-salvar-carregar.md:183-199`).

### 3.1 T11, relatório de turno

**O que já existe, e é quase tudo:** a simulação já grava o que aconteceu. `jogo.eventos`
(`scripts/sim/jogo.gd:92`) recebe `{"turno", "tipo", "texto"}` em `_avisar()`
(`scripts/sim/jogo.gd:2270-2271`), são 13 tipos em 25 chamadas de `_avisar` (cidade, combate,
conquista, crescimento, diplomacia, edificio, fim, fronteira, inicio, ouro, rival, rota,
tecnologia), a lista é limpa no começo da partida (`scripts/sim/jogo.gd:145`), entra no retrato
(`scripts/sim/jogo.gd:2623`) e volta no carregar (`scripts/sim/jogo.gd:2863-2865`). A cena já
consome essa fila: `_publicar_avisos()` (`scripts/main.gd:1155-1161`) percorre o que ainda não
foi visto e chama `hud.avisar()`. Os avisos são o relatório de turno em miniatura, mas somem:
teto de 4 cartões (`scripts/hud.gd:1120`) e nenhum histórico.

**O que é folha em branco:** a tela em si. Estrutura sugerida pelo que já existe na casa: cortina
`T.CORTINA_DA_TELA`, um `ScrollContainer` como o da fila de produção
(`scripts/hud.gd:751-758`), uma linha por evento do turno com o tipo em cor e o texto em
`T.TEXTO_CORPO`, contagem por tipo no cabeçalho (a mesma do `docs/estudio/33-declutter-hud.md:92-105`)
e o `Fechar` com tecla. O dado não precisa de campo novo na simulação; precisa de um filtro por
turno e de uma tecla.

**Custo honesto:** 5 a 6 horas, sendo metade em layout e prova de geometria, porque toda tela
nova da HUD hoje exige prova de cena em `scripts/main.gd`.

### 3.2 T13, lista de salvamentos

**O que já existe:** o salvamento funciona e é versionado. `scripts/sim/salvar.gd` tem
`VERSAO := 4` (linha 15), `VERSAO_MINIMA := 1` (17), envelope `{"versao", "gravado_em",
"estado"}` em `montar()` (26-31), `gravar()` (35-61) e `ler()` (66 e seguintes). O caminho é um
só, fixo: `CAMINHO_SALVO := "user://partida.json"` (`scripts/main.gd:49`), usado por F5 e F9
(`scripts/main.gd:2491` e 2500) e pelo item `Carregar jogo salvo` do menu, que fica desabilitado
quando não há arquivo (`scripts/hud.gd:2270`).

**O que é folha em branco:** a lista. Não há escolha de arquivo, não há confirmação de
sobrescrita (F5 grava por cima sem perguntar), não há metadado na tela (o `gravado_em` existe no
JSON e nunca é lido), não há vários slots, não há autosave nem "continuar" separado de
"carregar". A lista de pendências está escrita em `docs/estudio/10-salvar-carregar.md:183-199`,
com a mesma leitura.

**Custo honesto:** 4 a 5 horas. É a tela mais barata das quatro, porque o dado já está no
arquivo e o que falta é ler três campos e desenhar quatro linhas.

### 3.3 T14, opções

**O que já existe:** uma opção, e ela não mora numa tela de opções: `Tela cheia` no menu, que lê
`DisplayServer.window_get_mode()` e alterna em `_menu_tela_cheia()`
(`scripts/main.gd:1047-1051`). Fora dela, o projeto não tem infraestrutura de configuração
nenhuma: busca em `scripts/` não acha `ConfigFile`, `AudioServer` nem `InputMap` em arquivo
algum. Áudio, vídeo, acessibilidade e teclas do contrato (`docs/estudio/03-ux.md:65`, a linha da
T14) não têm nem o esqueleto.

**O que é folha em branco:** tudo, inclusive a decisão do que é opção de verdade. O
`docs/estudio/03-ux-wireframes.md:167-168` já tinha a regra certa: T16 e T14 só existem quando
houver opção de verdade, para não fabricar tela de enfeite. Hoje existiria: tela cheia (a única
implementada), tamanho do texto, ligar e desligar a dica da barra e o tempo de vida do aviso, que
a seção 2 registra como aberto.

**Custo honesto:** 2 horas para uma tela de três opções ligadas a variável, 8 a 10 horas se
entrar persistência em `ConfigFile` e remapeamento de tecla, que é o que o contrato pede.

### 3.4 T16, civilopedia

**O que já existe:** o conteúdo. `data/sim/` tem 30 tecnologias, 20 unidades, 24 edifícios e 8
líderes em JSON, e a tela de tecnologia já sabe montar um verbete: `texto_do_no()`
(`scripts/hud.gd:1587`) junta nome, custo, estado, o que falta e o que a tecnologia libera, a
partir de `_dados_da_tecnologia()` (`scripts/main.gd:1336`). O jogo tem dois campos de texto, os dois da HUD: o do renomeio da cidade (`scripts/hud.gd:792`) e o
da semente (`_campo_da_semente()`, `scripts/hud.gd:2447`), com `_campo_de_texto()` já pronto em
`scripts/hud.gd:2452`: dá para reaproveitar para busca.

**O que é folha em branco:** a tela. Não há busca, não há índice por categoria, não há ligação de
um verbete para outro (unidade para tecnologia que a libera, edifício para era). E não há texto
para mostrar: nenhum dos quatro catálogos de `data/sim/` tem campo de descrição (busca por
`descricao` neles: zero ocorrências). Uma civilopedia de verdade pede uma coluna de texto por
entrada, que hoje não existe em catálogo nenhum.

**Custo honesto:** 6 a 8 horas, e a maior parte não é a tela: é escrever o texto que a
civilopedia mostra, ou aceitar uma civilopedia de números.

## 4. Escolha de povo na partida nova

### 4.1 O que existe hoje

O jogador **não escolhe povo**. Na simulação, os dois jogadores nascem fixos
(`scripts/sim/jogo.gd:153-156`): o jogador é `{"id": 0, "nome": "Jogador", "cor": "verde", ...}`
e o rival `{"id": 1, "nome": "Rival", "cor": "vermelho", ...}`. Nenhum dos dois tem campo de
povo nem de líder. O que a tela de partida nova escolhe é o **líder do rival**:

- o sinal leva `lider` e só ele (`scripts/hud.gd:26`);
- o rótulo da seção diz `RIVAL` (`scripts/hud.gd:2400`);
- são nove botões em duas colunas (`scripts/hud.gd:2404-2417`), o primeiro é
  `Sorteado pela semente` e os outros oito são os líderes de `data/sim/lideres.json`
  (`_preencher_lideres()`, `scripts/hud.gd:2531`);
- a cena guarda em `lider_escolhido` (`scripts/main.gd:123`, escrito em 1020 e 2529) e passa
  `{"lider": lider_escolhido}` para `jogo.iniciar()` (`scripts/main.gd:2457`);
- a simulação lê `config.get("lider", "")` (`scripts/sim/jogo.gd:138`) e sorteia ou aceita o
  líder (`_escolher_lider()`, `scripts/sim/jogo.gd:2375`), guardando em `lider_atual`
  (`scripts/sim/jogo.gd:79`).

O `docs/estudio/34-povos-reais.md` entregou oito povos reais (Egito, Roma, Maias, Estados Unidos,
Portugal, Índia, Inglaterra, Brasil) como identidade de rival, com líder e título. Do lado do
jogador, nada: ele é "Jogador" na simulação e "Você" na tela
(`scripts/hud.gd:2904-2907` troca o nome por "Você" na hora de escrever).

### 4.2 O corte mais barato

O caminho mais curto, em cinco pontos, sem tela nova:

1. **Sinal:** `pedido_partida_nova` (`scripts/hud.gd:26`) ganha um `povo: String` depois de
   `lider`. Quem emite é `_comecar_partida()` no próprio `hud.gd` (2686).
2. **Estado da cena:** `var povo_escolhido := ""` ao lado de `lider_escolhido`
   (`scripts/main.gd:123`), escrito em `_comecar_partida_nova()` (`scripts/main.gd:1015`) e lido
   em `_reiniciar_partida()`.
3. **Simulação:** `config.get("povo", "")` em `iniciar()` (`scripts/sim/jogo.gd:133-138`), e o
   campo entra em `jogadores[0]` (`scripts/sim/jogo.gd:154`) como `povo`, **sem trocar `nome`**:
   `nome` continua "Jogador" para não quebrar as frases de vitória, que dizem "Você venceu"
   (prova em `scripts/main.gd:3714`) e o texto de diplomacia, que chama o jogador de você.
4. **Retrato:** a chave `jogadores` já viaja dentro do retrato atual
   (`scripts/sim/jogo.gd:2619` guarda `jogadores` inteiro), então salvar e carregar
   funcionam sem mudança em `salvar.gd`, desde que o carregar não recrie `jogadores` do zero. É
   o ponto que precisa de conferência na hora de implementar, não de suposição.
5. **Tela:** a mesma grade de duas colunas da seção do rival serve, com abas `RIVAL` e `SEU
   POVO` por cima dos mesmos nove botões, ou com duas seções iguais uma embaixo da outra, o que
   pede `PN_ALTURA` maior que os 620 px de hoje (`scripts/hud.gd:106`). O resumo de uma linha
   (`resumo_da_partida_nova()`, `scripts/hud.gd:2705`) ganha o povo, e a prova
   `resumo_cabe_na_linha()` (2774) já mede se o texto cabe.

**Estado em 07/12/2026:** implementado, com uma diferença de forma em relação ao plano
acima: o sinal ficou `pedido_partida_nova(semente, largura, altura, povo, lider, oponentes,
opcoes: Dictionary)`, sete argumentos em vez de seis, porque a partida nova passou a carregar
as opções da partida (a regra da vitória por obras, `docs/estudio/52-vitoria-por-obras.md`).
O sétimo argumento é um `Dictionary` de propósito: a próxima opção de partida não mexe mais
na assinatura. Só `scripts/main.gd` escuta o sinal, e `tools/teste_escolha.gd` prova o pedido
inteiro, contando os sete.

**Custo honesto:** 3 a 4 horas com abas no mesmo grid, 5 a 6 se a tela crescer em altura. A
escolha vira identidade do jogador de imediato: a barra pode mostrar o povo no lugar do rótulo
genérico, e o "Você" passa a ter nação. É o maior retorno emocional por hora da lista inteira.

### 4.3 O que fica de fora

Traço de líder, bônus de civilização e unidade única não existem no dado: `lideres.json` tem id,
nome, título e povo, e nada mais. Escolher povo hoje escolhe nome e cor, não regra. Prometer
isso na tela seria a mesma coisa que a T14 sem opção de verdade que o contrato proíbe.

## 5. Devlibs: por que não entra

O kit de componentes que esta sessão anuncia, e que o briefing desta frente dá como 106
bibliotecas, é em esmagadora maioria React, Svelte, Astro, SwiftUI ou CSS puro. **Nada disso
roda dentro do Godot.** O HUD é
GDScript com `Control` posicionado por pixel; não há DOM, não há npm, não há folha de estilo, e
não existe caminho de integração entre um `.svelte` e um `PanelContainer`. Traduzir um
componente do kit para GDScript significaria reescrever a peça inteira no vocabulário do Godot,
o que não é integração, é reimplementação.

O que é aproveitável é o que o kit carrega de **conhecimento**, não de código:

- **Contraste:** o par mínimo de 4.5 para texto e 3.0 para texto grande, já em
  `tools/teste_acessibilidade.gd:19-23`, e a regra de que a cor de estado nunca é o único sinal.
- **Alvo de clique:** 32 px de piso, o mesmo número da suíte, contra os 36 px dos botões do
  cartão da unidade (`scripts/hud.gd:532`) e os 44 px dos botões de decisão
  (`scripts/hud.gd:2429`).
- **Escala de espaço e de tipo:** 4/8/12/16/24/32 e 12/13/16/18/22/26, que é o que
  `scripts/ui/tokens.gd` já implementa.
- **Hierarquia e estado:** o desenho de repouso, ponteiro, foco e desabilitado, que a HUD já
  segue nos cinco estados de nó da tecnologia (`_estilo_do_no()`, `scripts/hud.gd:3240`).

Isso já foi dito na rodada do declutter e continua valendo: "os componentes web do devlibs não
rodam dentro do Godot, então nada de componente foi copiado, só a arquitetura de token"
(`docs/estudio/33-declutter-hud.md:130-131`), e o que se copiou foi a arquitetura de token do
Radix Themes, com a paleta do jogo.

**O que não foi conferido nesta sessão:** o número de 106 bibliotecas. Veio no briefing desta
frente, não de uma consulta ao kit (as ferramentas do kit não estão expostas nesta sessão), e o
único registro do assunto no repositório é a linha do doc 33 citada acima. O que **está**
conferido é o outro lado: nenhum arquivo de `scripts/` ou de `data/` é web, e não há `package.json`
na raiz do projeto.

## 6. Cinco próximos passos, por impacto no jogo jogável

1. **Relatório de turno (T11).** Arquivo: `scripts/hud.gd` mais o gancho em `scripts/main.gd`.
   **6 horas.** Fica bom quando, depois de virar 10 turnos, a tela lista todos os eventos
   daquele turno agrupados por tipo, com contagem, e a prova de cena confere que o número de
   linhas desenhadas é igual ao número de eventos filtrados, sem perder nenhum para o teto de 4
   cartões da pilha.
2. **Escolha de povo do jogador.** Arquivos: `scripts/hud.gd`, `scripts/main.gd`,
   `scripts/sim/jogo.gd`. **4 horas.** Fica bom quando começar com Brasil grava
   `jogadores[0].povo == "Brasil"`, o resumo da tela mostra o povo, o save leva a escolha, o
   carregar devolve a mesma, e a prova lê os quatro pontos no estado da simulação.
3. **Lista de salvamentos (T13).** Arquivos: `scripts/hud.gd`, `scripts/main.gd`,
   `scripts/sim/salvar.gd`. **5 horas.** Fica bom quando o jogo passa a gravar em
   `user://saves/` (pasta que ainda não existe), o menu lista os slots com data, turno e líder
   lidos do envelope, F5 pede confirmação antes de sobrescrever, e carregar o mais antigo
   restaura o turno que está escrito na lista.
4. **Fechar a lista do declutter.** Arquivo: `scripts/hud.gd` apenas. **3 horas.** Fica bom
   quando a tecla T aparece uma vez só, `Botão direito move` aparece uma vez só, o menu tem
   cortina, e a contagem de `_rotulo(` com tamanho literal cai de 63 para zero (ou para as
   exceções que a rodada documentar), com as provas de geometria da barra ainda passando.
5. **Civilopedia a partir do nó (T16).** Arquivos: `scripts/hud.gd` e `scripts/main.gd`.
   **7 horas.** Fica bom quando uma busca de texto filtra as 30 tecnologias, as 20 unidades, os
   24 edifícios e os 8 líderes, o clique num nó da árvore abre o verbete correspondente, e a
   prova confere que buscar `ferrovia` devolve exatamente as duas entradas que contêm a palavra
   hoje (a tecnologia `ferrovia` e o edifício `estacao_ferroviaria`, medido por busca nos quatro
   catálogos) e nenhuma unidade.

A T14 de opções fica de fora de propósito, e não por esquecimento: hoje ela teria uma opção de
verdade (tela cheia) e três de enfeite, e o contrato do projeto já decidiu esperar
(`docs/estudio/03-ux-wireframes.md:167-168`).

## O que não foi conferido

- **Nada foi rodado.** Sem `--autotest`, sem `--headless`, sem `rodar_testes.cmd`, sem captura.
  Todos os números de prova citados são os que os documentos registram.
- **As capturas de `capturas/` são anteriores ao declutter, e a `hud.png` é mais antiga que a
  parede de 15 atalhos.** Ela é de 02/12/2026 09:17 e mostra onze itens na dica: `Botão direito
  move · B funda · clique ou C abre a cidade · I casa · N turno` na primeira linha e `F5 salva ·
  F9 carrega · R recomeça · F1 dica · F10 menu · Esc fecha o painel` na segunda. O `T pesquisa` e
  o `P para a rota` que o `docs/estudio/33-declutter-hud.md:76-82` descreve entraram depois dessa
  foto, então a parede de 15 atalhos não tem captura. Só as duas de névoa são de 03/12 e não
  servem de retrato da HUD. A barra de hoje também não tem foto: a descrição dela vem do código e
  das provas, não da imagem.
- **`scripts/main.gd` estava em edição** durante toda a leitura: linha citada dele pode ter
  andado. As funções citadas existiam no instante da leitura.
- **A diferença de 106 para 104 leituras de `T.*`** no doc 33 não foi explicada.
- **A largura comum dos cartões de aviso** não foi observada em tela; a leitura do código sugere
  que o `VBoxContainer` já iguala as larguras, mas sem rodar não afirmo.
- **O número de 106 bibliotecas do devlibs** veio do briefing, não de consulta ao kit.
## Adendo da rodada 20 (03/12/2026)

Este documento foi escrito antes de a rodada 20 mexer no código, e a seção "O que não foi
conferido" diz que nada foi rodado. Isto é o que mudou depois, e tudo aqui foi rodado.

**Estado das 17 telas.** Saíram de 6 completas para 8: T13 (salvar e carregar) foi entregue nesta
rodada em `scripts/ui/salvamentos.gd` e abriu a lista de verdade, com nome, data, turno,
civilização, carregar e apagar em dois toques. T01 continua completa. Seguem pela metade: T03
(painel de hexágono, ainda dentro do painel da cidade), T08 (notificações, sem histórico), T10
(diplomacia, com um vão grande no meio do cartão) e T12 (casa do governador). Continuam faltando
T05 (cidadãos), T09 (fundar como tela), T11 (relatório de turno), T14 (opções) e T16 (civilopedia).

**O que entrou além do previsto.** O painel da unidade ganhou ação de verdade: `Atacar  A` no
primeiro slot, `Fundar cidade  B` para o colono, `Parar  P` para quem tem rota, e estado vazio
neutro no lugar de botão morto para quem não tem ordem. Os quatro fechares de topo de 84 x 32
viraram um fechar de rodapé de 128 x 36 por tela, com a tecla escrita dentro do rótulo. A
diplomacia perdeu o âmbar: `Declarar guerra` é a única ação de perigo do jogo. A dica da barra caiu
de 15 para 13 itens. O pan da câmera perdeu WASD e ficou com as setas e o arrasto do meio.

**O que este documento pediu e não entrou.** A pasta `user://saves/` (o jogo continua gravando em
`user://partida.json`, e migrar quebraria `_tem_jogo_salvo`, o menu e a suíte de acessibilidade),
o pedido de confirmação do F5 antes de sobrescrever, a contagem de `_rotulo(` caindo de 63 para
zero, a civilopedia e as opções.

**Provas da árvore de hoje:** `cmd /c rodar_testes.cmd` com 19 suítes e `suites com falha: 0`;
suíte de acessibilidade em `provas: 402 | falhas: 0`; `--autotest` em `log provas_ok=548
falhas=0`; `tools/validar.gd` em `RESULTADO: ok, 0 aviso(s)`; suíte de salvamento em
`provas: 309 | falhas: 0`. As capturas desta rodada estão em `build/ux3-jogo.png`,
`build/ux3-diplomacia.png`, `build/acao-atacar.png`, `build/cartao-atacar-apagado.png`,
`build/cartao-estado-vazio.png` e `build/fechar-*.png`.

O detalhe das ações, dos estados do botão e das regras que sobraram está em
`docs/estudio/38-acoes-e-consistencia.md`.
## Nota de 07/12/2026 (turno 54): o Voltar da tela de partida nova

O dono mandou dois prints e uma frase: "O botão voltar traz para esse menu inicial estranho". No
primeiro print, a tela T17 de partida nova, aberta pelo botão Nova partida do título. No segundo,
uma tela preta com o emblema e os seis botões do menu da partida: Continuar, Salvar, Carregar
jogo salvo, Configurações, Menu principal e Sair. Era o menu de pausa de um jogo que ele não
tinha escolhido começar.

**Causa.** A tela T17 tem duas origens: o título (`_pedido_nova_partida()`,
`scripts/main.gd:573`) e o painel de fim de uma partida já montada (`_nova_partida()`,
`scripts/main.gd:3584`). O `_voltar_da_partida_nova()` tratava as duas igual e caía no
`_abrir_menu()`, que serve a segunda. Na primeira, o jogador via a pausa de um jogo que nunca viu.

**Correção.** A flag `_partida_nova_do_titulo` (`scripts/main.gd:220`) guarda a origem: o
`_pedido_nova_partida()` marca, o `_nova_partida()` limpa e o `_desmontar_partida()` zera junto
com as outras. Com a flag ligada, o `_voltar_da_partida_nova()` (`scripts/main.gd:1876`) chama o
`_menu_principal()` (`scripts/main.gd:1968`), o mesmo caminho do item Menu principal da pausa:
esconde a T17, desmonta a partida e monta a tela de título. Com a flag desligada, o caminho do
painel de fim continua exatamente o de antes, com a partida no mesmo turno e na mesma semente.

**Provas.** `tools/teste_titulo.gd` ganhou dois blocos no fim: o caminho do painel de fim (a T17
aberta pelo `_nova_partida()` devolve o menu e não mexe em turno nem semente) e o caminho do
título andado inteiro (Menu principal, Nova partida no título, 15 quadros de transição, T17
aberta, `pedido_partida_nova_voltar`, e a conferência de que a tela de título voltou e de que a
HUD e o jogo foram desmontados). A suíte fechou em `provas: 263 | falhas: 0`.

**Imagem.** `build/captura_voltar.gd` (não faz parte do jogo, fica em `build/`) monta a cena,
chama o `_pedido_nova_partida()`, espera a transição e chama o `_voltar_da_partida_nova()`. A
captura saiu em 3440x1440 e mostra a tela de abertura com Nova partida, Continuar, Opções,
Créditos e Sair sobre o mundo de abertura, e nenhum botão da pausa.

**Dívida que apareceu junto.** Reconferir a bateria de cena com `--autotest` mostrou que ela já
estava vermelha antes desta rodada: `log provas_ok=485 falhas=128` com o código do HEAD guardado
num `git stash` e sem ele, o mesmo número. As falhas se espalham por árvore de pesquisa (35),
cidade e produção (17), mapa e visão (11), menu e HUD (10), diplomacia (6), partida nova (6) e
som (1), e a lista completa está em `%USERPROFILE%\Documents\DSH\autotest-voltar.txt`. Não é
regressão desta correção, e sim trabalho pendente de turnos anteriores.

## Nota de 10/12/2026: a placa de nome da cidade

A cidade passou a ter o nome sempre visível, como no Civilization V. A placa é uma camada de tela
própria, `scripts/placa_cidade.gd`, e não um `Label3D` na cena: o texto continua nítido em qualquer
zoom e não é cortado pela geometria do telhado.

- **Forma.** 28 pixels de altura, raio de 14, borda de 2 na cor do dono (`CORES_DONO`) e pílula
  escura com alfa 0,86 (`FUNDO`), porque os tokens de fundo são opacos e a placa deixa o terreno
  aparecer atrás.
- **Conteúdo.** População à esquerda em `TEXTO_2`, nome em caixa alta no centro em `TEXTO_3` e
  `DEF <número>` à direita em `TEXTO_2`. O `DEF` sai em âmbar quando a cidade não se defende e em
  tinta fraca quando se defende, então a cor da placa já responde a pergunta da defesa antes do
  painel.
- **Posição.** Ancora no topo da cidade, sobe 34 pixels (`FOLGA`), nunca entra por baixo da barra do
  topo (`TOPO_RESERVADO` de 44 pixels) e é empurrada para dentro quando encosta na borda da tela. A
  largura mínima é 92 pixels, para nome curto não virar comprimido.
- **Quando some.** Câmera atrás da cidade (`is_position_behind`) ou cidade fora da visão: a placa não
  é desenhada. Cidade do rival também tem placa, com a cor do dono dele.
- **Prova.** `_autotest_placas()` em `scripts/main.gd` faz onze provas: a placa existe, está visível,
  o nome está em caixa alta, a população bate com a simulação, a defesa bate com
  `defesa_da_cidade`, a marca de quem se defende bate com `cidade_se_defende`, a altura e a largura
  respeitam o contrato, e a placa fica dentro da tela, abaixo da barra do topo e acima do topo da
  cidade. A captura de `--vila` fica em `build/placa_cidade.png`, 3440x1440, com a placa lendo
  `3 | WASHINGTON | DEF 9` acima do castelo.

## Nota de 10/12/2026: seis slots de jogador, tela de carregamento e minimapa

O pedido do Ramses, com a tela do Advanced Setup do Civilization V ao lado: *"Não deve ser possível
começar um jogo sem nenhum oponente. O seletor de oponente deve ser por slot de jogador ... Insira
uma tela de carregamento após clicar em novo jogo ... Por fim, quero um minimapa no lado direito
inferior, com o botão de novo turno acima dele"*.

### 1. A coluna de jogadores

Seis linhas, uma por slot, na geometria que antes era só da coluna de adversárias. A linha 1 é o
jogador humano; as linhas 2 a 6 são as vagas de IA. Cada linha tem três pedaços: `Numero` (o
número do slot), `Rotulo` com 136 pixels de largura e `clip_text` ligado (o nome da nação, ou
`Sortear pela semente` no slot 1, ou `Vaga livre`, ou `Fechado pelo mapa`) e `Estado`, com 62
pixels alinhado à direita, que escreve `VOCÊ`, `IA`, `LIVRE` ou `FECHADO`.

- **O seletor é por slot, como no Civ V.** Clicar a linha 3 faz dela o slot ativo e a coluna da
  esquerda passa a sentar a nação clicada ali. No slot 1 a nação escolhida é a do jogador.
- **O teto vem do mapa.** `SIM.maximo_de_donos(...)` devolve 4 para área menor que 700 e 6 acima
  disso, então o mapa pequeno (24x18) tem três vagas de IA e os slots 5 e 6 escrevem
  `Fechado pelo mapa` com o estado `FECHADO`, desabilitados. Trocar de mapa limpa as vagas acima do
  teto novo e nunca repõe sozinho: o que fecha continua fechado.
- **Sem adversária não começa.** Esvaziar as cinco vagas desabilita o `Começar` e escreve o motivo
  na coluna, `Escolha ao menos uma adversária antes de começar.` O caminho de recusa fica no
  `_comecar()` e não só no `disabled` do botão, porque o `pressed.emit()` de uma prova passa por
  cima do desabilitado. Foi esse o buraco que o dono mandou fechar: antes, lista vazia virava "um
  rival sorteado" dentro do `main.gd`.
- **Fechar e reabrir uma vaga.** A linha `Sortear pela semente` com uma vaga de IA ativa fecha a
  vaga, e a nação clicada depois senta nela. Não há botão de apagar.
- **A sua nação não se repete.** Escolher no slot 1 a nação que estava numa vaga de IA tira ela de
  lá e repõe a vaga com a primeira nação que ficou de fora (`_preencher_a_vaga`), para o jogador
  não perder uma adversária ao escolher o próprio povo. Só essa vaga é recomposta; as outras
  abertas são escolha do jogador e ficam abertas.
- **Leitura de estado para fora.** `slot_ativo()`, `oponentes()`, `slots()`, `pode_comecar()`,
  `resumo()`, `nota_das_adversarias()` e, na HUD, `slot_ativo_da_partida_nova()` e
  `nota_das_adversarias_da_partida_nova()`.

A conta do resumo também mudou: ele escreve `contra 5` ou `contra 3` conforme as vagas sentadas, e
`sem adversária escolhida` quando a coluna está vazia.

### 2. A tela de carregamento

`scripts/ui/carregamento.gd`, uma `CanvasLayer` na camada 7, com um bloco centrado a 352 pixels do
topo: nome da nação em `TEXTO_5`, uma dica rotativa e a barra de 520x6.

- **Por que ela existe.** Clicar em `Começar` montava o mundo inteiro dentro do mesmo quadro e o
  jogador caía no mapa sem transição. A cortina cobre a montagem.
- **Tempos.** Fica no ar no mínimo 0,6 s, para não piscar, e no máximo 2,4 s. A entrada é opaca e
  imediata, sem fade; só a saída tem 0,18 s de fade. O mundo é montado uma vez, um quadro depois de
  `mostrar()`, porque `_reiniciar_partida()` é síncrono e pesado: sem esse `await` a barra nunca
  apareceria. `_comecar_partida_nova()` só fecha a tela e chama `_carregar_o_mundo()`.
- **Entrada opaca (15/12/2026).** Na 1.3.0 a cortina entrava em fade a partir de alfa zero, e
  `_comecar_partida_nova()` repetia `_reiniciar_partida()` depois de `_carregar_o_mundo()`. O
  trabalho pesado congelava o quadro com a cortina em alfa 0,17 e o mapa antigo ficava visível por
  cerca de 2,1 s antes de a tela de carregamento aparecer; depois a tela ainda voltava para o
  carregamento. A sonda `build/sonda_cortina.gd` mediu 4.323 ms no total, com dois quadros pesados
  de 2.124 ms e 1.706 ms. A correção tirou o fade de entrada, fez o reset acontecer uma vez só e
  deixou a cortina em alfa 1,00 no mesmo quadro do clique; a mesma sonda fechou em 2.329 ms, com um
  quadro pesado de 1.713 ms já coberto. Detalhes na [nota 106](106-dois-defeitos-da-1-3-0.md).
- **Progresso honesto.** A barra marca 0,35 antes de montar, 0,6 depois, e 1,0 quando o mundo está
  pronto; o teto de 0,95 é o que a barra alcança enquanto espera. `pronto_para_sair()` só devolve
  verdadeiro depois do mínimo.
- **Nação vazia.** Quando a semente sorteia a nação, `povo_escolhido` chega vazio ao começo; por
  isso o nome é escrito de novo depois de `_reiniciar_partida()`, com `_nacao_do_jogador()`. Sem
  isso a tela mostrava `Sem nação escolhida`.
- **Prova.** `build/carregando.png`, 3440x1440, com `nacao=Estados Unidos` e a barra em 62 por
  cento. O autoteste confere o alfa da cortina no primeiro quadro em que ela aparece depois de
  `Começar`; `tools/prova_musica_jogo.gd` confere o mesmo no caminho da cena principal.

### 3. O minimapa

`scripts/ui/minimapa.gd`, um `Control` de 280x190 na margem esquerda inferior, 20 pixels das duas
bordas, logo abaixo do botão de turno. Em 15/12/2026 o minimapa, o botão de turno e o painel do
progresso passaram do canto direito para o esquerdo, na mesma coluna, para liberar o canto inferior
direito ao cartão único de 360 px; minimapa e botão ficam a 20 px da borda esquerda e o painel do
progresso, de 360 px de largura, a 16 px, acima do botão. As medidas do minimapa e do botão (280x190
e 280x52) e as folgas de 8 e 20 px não mudaram.

- **Largura igual à do botão.** O dono pediu que a caixa tivesse a mesma largura do botão de
  próximo turno, que mede 280x52 e mora logo acima dela. A caixa passou para 280x190, e o botão
  subiu 34 pixels no mesmo dia, para manter 8 pixels de folga acima do minimapa. A altura de 190
  tem dois motivos, e os dois estavam na mesa quando o número saiu: é a proporção do mapa grande
  (280 vezes 30 dividido por 44 dá 190,9, arredondado para 190) e é a altura que cabe entre o pé do
  botão e a margem de 20 pixels da borda de baixo, porque o pé do botão fica a 218 pixels dessa
  borda e 218 menos 8 menos 20 dá 190. Um motivo não exclui o outro: a proporção do mapa e a folga
  do canto caem no mesmo número.
- **A casa não é exatamente quadrada, e é decisão.** A caixa reparte 280 pixels entre as colunas do
  mapa e 190 entre as linhas, uma casa por retângulo. Com isso a casa deixa de ser exatamente
  quadrada: fica até 9,5 por cento mais larga que alta no mapa pequeno (24x18), 3,9 por cento no
  mapa normal (34x24) e 0,5 por cento no mapa grande (44x30), medida na largura da casa. Isso é
  decisão, não defeito: a largura manda, porque o pedido é que o minimapa tenha a largura do botão.
- **Desenho.** Uma casa por retângulo, com alguns pixels de lado: cerca de 11,7 por 10,6 no mapa
  pequeno (24x18) e 6,4 por 6,3 no grande (44x30). A casa sai na cor do dono (`CORES_DONO`), com a
  névoa por cima lida de `jogo.explorado_por(0, casa)`. A moldura é de 1 pixel.
- **Tom próprio de névoa.** A primeira versão copiava os tons da view 3D e a caixa saía preta: no
  turno 1 a média de luminância do recorte era 8 e o `build/minimapa.png` mostrava um retângulo
  ilegível. A casa nunca vista passou a usar ardósia de 0,145/0,16/0,185 e a casa explorada fora de
  visão a 0,78 do próprio tom, em vez dos 0,62 da view 3D. A mesma captura medida depois disso dá
  média 48, com o recorte do mapa e o quadrado da vista legíveis.
- **Clique.** Emitir `pedido_de_centro(posicao)` leva a câmera para a casa; o `main.gd` liga esse
  sinal em `_ao_pedir_centro`, que chama `grid.tile_to_world`. A prova do autoteste compara o
  centro da câmera com `tile_to_world(3, 2)` e os dois batem.
- **Atualização.** `atualizar()` só redesenha quando `assinatura()` muda, e a assinatura é o turno
  mais o tamanho do mapa mais o número de donos. `_desmontar_partida()` zera o jogo do minimapa,
  então ele se reconfigura quando o objeto do jogo muda.
- **Limites declarados.** Não tem camada de recurso, porque o jogo não tem dado de recurso, nem
  água doce, porque o mapa não tem rio nem lago. Custo de movimento e marca de cidade ociosa
  deixaram de ser limite em 11/12/2026, junto com a névoa desligável, e a nota do fim deste
  arquivo conta as três camadas que entraram. O terreno de casa nunca vista continua escondido por
  desenho: o que mudou foi o fundo, que agora mostra o recorte do mapa em ardósia em vez de preto.
- **Prova.** `build/minimapa.png`, com o minimapa no canto e o botão de turno acima dele, e a
  captura de `build/escolha_slots.png` da coluna de seis slots.

### 4. O que isso custou em prova

`tools/teste_escolha.gd` vai a 320 provas em zero falha, com o `TOTAL_ESPERADO` descido de 330 para
320 porque as provas do rival único saíram com a regra nova. A bateria de cena `--autotest` vai a 743
provas em zero falha, e as três telas têm captura nova nesta rodada.

O contrato de contagem da acessibilidade pegou um defeito de verdade nesta rodada: `montar()` ficou
com duas chamadas de `_botao_turno(raiz)`, então o HUD nascia com dois botões de próximo turno
empilhados no mesmo canto, os dois ligados em `pedido_turno`. A suíte contou 716 provas contra as 713
esperadas e falhou por um botão a mais, que é exatamente três provas por `_conferir_alvos`. Tirada a
chamada repetida, voltou a 713 em zero falha. Nenhum toque na tela teria mostrado o problema: as duas
caixas caem no mesmo pixel.

## Nota de 11/12/2026: três camadas de decisão no minimapa

O minimapa já estava no canto inferior direito, com a caixa de 280x190 logo abaixo do botão de
turno, desenhando dono, névoa e vista. O que faltava era ele decidir junto com o jogador: por onde
a unidade passa, qual cidade está parada e como fica o território quando a névoa desliga. As três
camadas entraram sem mexer no tamanho da caixa, e a cena passou a empurrar o interruptor de névoa
para o desenho com `definir_sem_nevoa`.

### 1. Tinta por custo de movimento

A tinta de cada casa sai de `mapa.custo_movimento(casa)`, e cada faixa tem um porquê:

- **Custo 1, o tom puro do bioma.** Planície e campo são o caminho normal: escurecer o que todo
  mundo atravessa não informa nada, então a casa fica exatamente na cor do bioma.
- **Custo 2, 18 por cento mais escuro.** Floresta e colina custam o dobro da planície e são o
  primeiro degrau de decisão. 18 por cento escurece o suficiente para a mancha aparecer e ainda
  deixa a casa longe da ardósia de casa nunca vista, que é a referência do que não se sabe.
- **Custo 3 ou mais, 34 por cento mais escuro.** O modelo de hoje não gera custo 3; a regra está
  pronta para quando gerar, e 34 fica entre o degrau 2 e a barreira, para a escala continuar
  legível se o mapa ganhar um terreno mais caro.
- **Custo 0, 55 por cento mais escuro, e um traço de 1 pixel na diagonal.** Barreira é o único
  caso em que a tinta sozinha não resolve: 34 e 55 por cento da mesma tinta não diriam onde o
  caminho acaba, então a casa intransponível de terra ganha o traço na mesma ardósia da casa nunca
  vista. A camada vale para casa em visão e para casa explorada, e nunca pinta por cima da ardósia
  de casa nunca vista.
- **A água fica fora da tinta e do traço.** A cor do mar já é a própria barreira, e escurecê-la
  não acrescenta informação. A primeira versão não a excluía, e o mar saiu escurecido, com o
  traço listrando mais de um terço da caixa, medido em `build/canto_vila_limpa.png` contra
  `build/vila_final2.png`.

### 2. Quadrado da cidade ociosa

Quando a fila de produção está vazia (em `cidade["fila"]`, texto vazio), o quadrado de 6 pixels da
cidade sai em âmbar (token `AMBAR`) no lugar do cinza de sempre. Cidade parada é turno
perdido, e o aviso aparece sem abrir painel: o jogador vê no canto da tela qual cidade não está
produzindo e resolve ali. Cidade produzindo continua no cinza, porque a cor marca a exceção e não
a regra.

### 3. Névoa desligável

`definir_sem_nevoa(ligado)` e `sem_nevoa_ligado()` dão o interruptor, e o flag entrou na
assinatura do cache, que é o que faz a imagem ser refeita na troca. Com o interruptor ligado,
nenhuma casa recebe ardósia de não vista nem meio tom de explorada, e o mapa inteiro desenha
território como se estivesse em visão. A cena empurra o flag sempre que ele muda, e ganhou a opção
de linha de comando `--sem-nevoa`, que serve também às capturas.

### 4. O que foi medido, o erro da água e o que continua de pé

As medidas abaixo são do recorte interno do minimapa, 476x336 pixels, tirado da captura de
3440x1440, com o mesmo cenário e a mesma névoa nas duas pontas (`--vila --fichas`; o antes vem do
exe exportado do commit anterior, o depois das fontes):

- **Quadrado da cidade.** Antes, 42 px na cor 249,247,241, cinza quase branco, em x 242..247 e
  y 179..185. Depois, 42 px na cor 132,85,15, âmbar, exatamente nas mesmas posições, e zero pixel
  claro.
- **Sem névoa.** 147.744 px de ardósia viram 27 px, e o mar aparece com 63.125 px na cor
  34,58,79.
- **Bandas de custo, sem névoa.** Planície custo 1: 298 para 24.382 px em 91,112,51. Campo custo
  1: 1.114 para 18.220 px em 137,127,71. Floresta custo 2: 144 px puros em 56,91,43 para zero
  puro e 12.523 px em 46,75,35. Colina custo 2: 144 px puros em 153,137,102 para zero puro e
  7.236 px em 125,112,83. Montanha barreira: 612 px puros em 127,116,95 para zero puro e 7.621 px
  em 57,52,43, mais 98 px do traço na diagonal.
- **O erro da água sem acento.** O tipo da água em `scripts/sim/mapa.gd` é a palavra acentuada
  `"água"` de `TIPOS`, e a primeira versão comparava com `"agua"`, sem acento. A comparação nunca
  casava, então o mar entrava na tinta por custo, escurecia e ainda ganhava o traço da barreira.
  Quem pegou o defeito foi a medição do recorte contra a captura anterior: mais de um terço da
  caixa mudava de cor, e isso não cabia em nenhuma das faixas de custo. Corrigida a comparação
  para a constante acentuada, o mar voltou a ficar fora das duas camadas.
- **A caixa.** Continua 280x190, a 20 pixels das duas bordas, logo abaixo do botão de turno.
  Nenhuma das três camadas mexeu em tamanho nem em posição.
- **O que continua fora.** Camada de recurso não existe porque o jogo não tem dado de recurso
  (`scripts/sim/mapa.gd` segue sem nenhuma ocorrência de recurso). Água doce também não, porque o
  mapa não tem rio nem lago. Mapa de calor ficou de fora por decisão: ele responde pergunta de
  depuração, não pergunta de jogador.
- **Prova.** `tools/teste_minimapa.gd` é a suíte headless nova, com 35 provas em zero falha, e
  imprime `RESULTADO: TESTE DO MINIMAPA OK`; o `rodar_testes.cmd` passou de 33 para 34 suítes,
  todas verdes, em 626 linhas de log. A bateria de cena `--autotest` fechou em 748 provas em zero
  falha, eram 744, e o passo novo do minimapa prova que `sem_nevoa_ligado()` começa falso, que
  `definir_sem_nevoa(true)` responde verdadeiro e refaz a imagem, com a versão de 20 para 21, e
  que desligar devolve falso. O canto da tela com o botão de turno acima do minimapa está em
  `build/canto_minimapa_ampliado.png`, recorte de 2x da captura de 3440x1440, e as marcas aparecem
  ampliadas 15 vezes em `build/tres_marcas.png`: cidade ociosa em âmbar, floresta e colina a 18 por
  cento e montanha a 55 por cento com o risco na diagonal. A imagem dos três painéis está em
  `build/minimapa_antes_depois.png`:
  o antes com o quadrado claro, o depois com o quadrado âmbar e o depois sem névoa com as bandas
  de custo.
