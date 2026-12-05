# Auditoria de entrada

## Método e escopo

Li integralmente, com a ferramenta de leitura e com números de linha, `scripts/main.gd` e `scripts/hud.gd` (988 linhas). Para não afirmar nada sobre arquivo que eu não abri, consultei também `scripts/camera_rig.gd` (60 linhas, inteiro), trechos de `scripts/sim/jogo.gd` (1192 linhas, faixas 317-460 e 530-660), um grep em `scripts/sim/ia_rival.gd`, o `project.godot` e o `main.tscn`. Não editei nenhum arquivo, não rodei o jogo e não rodei git.

Os dois scripts principais foram editados por outras pessoas no meio desta auditoria: `hud.gd` às 18:23:14 e `main.gd` às 18:25:41. Todos os números desta página valem para `main.gd` com **1435 linhas** e sha256 `A7B3EE2B45ED62E04A7FC2370799AC4FCA2170319DEDACC8354EBDC38649761D`, e `hud.gd` com **988 linhas** e sha256 `8114ADFC9EB4F05B812C8155DBCFC2486C55195777F247C68144D21353D46E73`. A edição do `main.gd` acrescentou 8 linhas dentro de `_alternar_cidade` (a tecla C passou a trocar o painel quando outra cidade está em foco), então os números a partir de `scripts/main.gd:645` são os posteriores a essa edição. Se algum dos dois mudar de novo, os números andam.

O que esta auditoria **não** verifica, por limite declarado: sensação do mouse (peso, aceleração, clique que parece não registrar), tempo de resposta entre o clique e o desenho, legibilidade de cor e de contraste, texto que corta ou transborda, som, e qualquer comportamento em execução. O método é ler o código de entrada, seguir cada ramo até o fim e comparar com o texto que o mesmo código manda desenhar. Prova de código não é prova de tela: onde digo "a tela mostra", estou citando a string que o código entrega ao HUD.

Legenda dos vereditos: **responde** é o caminho que produz mudança visível (aviso, painel, cartão, marcador, barra, animação) ou que completa a ação; **silêncio** é o caminho que retorna sem aviso e sem mudança visível; **responde parcial** é o caminho que responde num caso e cala no outro, ou que responde com texto que esconde o motivo real; **não existe** é o caminho pedido que não tem código algum.

Números desta versão: **59 caminhos auditados**, sendo 29 que respondem, 12 que respondem parcial, 14 em silêncio e 4 que não existem. Silêncio, aqui, é achado, não estilo.

## Tabela de caminhos

| caminho de entrada | file:line | veredito | prova | correção sugerida |
|---|---|---|---|---|
| Clique esquerdo no chão, nada selecionado, sem painel aberto | `scripts/main.gd:824` | silêncio | `_select(-1)` e `_update_hud()` repintam exatamente o estado anterior; não há `avisar` em `_select` (`scripts/main.gd:842-845`) | dizer uma vez que não há nada ali, ou não prometer resposta nenhuma |
| Clique esquerdo no chão com unidade selecionada ou painel aberto | `scripts/main.gd:824-826` | responde | o cartão da unidade some (`scripts/hud.gd:581`) e `hud.esconder_cidade()` fecha o painel | manter |
| Clique esquerdo fora do mapa, com painel da cidade aberto | `scripts/main.gd:795-800` | responde | `if hud != null and hud.cidade_em_exibicao() >= 0: hud.esconder_cidade()` | manter |
| Clique esquerdo fora do mapa, sem painel aberto | `scripts/main.gd:800` | silêncio | `return` sem `avisar`; o próprio comentário em `scripts/main.gd:796-797` registra que antes ele "voltava calado" | avisar que o clique caiu fora do mapa |
| Clique esquerdo na unidade do jogador | `scripts/main.gd:815-823` | responde | `_select(int(u.id))` e o cartão aparece com nome, vida, força e movimentos (`scripts/hud.gd:549-574`) | manter |
| Clique esquerdo na unidade do rival | `scripts/main.gd:816-821` | responde | `hud.avisar("Unidade de %s. Selecione a sua para atacar." % nome_rival, ...)` | manter |
| Clique esquerdo na cidade do jogador | `scripts/main.gd:810-814` | responde | abre por `_alternar_cidade_do_tile` (`scripts/main.gd:829-839`); o segundo clique na mesma cidade fecha (`scripts/main.gd:833-835`) | manter |
| Clique esquerdo na cidade do rival | `scripts/main.gd:811-813` | responde | painel abre em modo leitura e a linha de informação acrescenta `info += "   ·   Rival, só leitura"` (`scripts/hud.gd:655-656`) | manter |
| Clique esquerdo na guarnição sobre a cidade | `scripts/main.gd:812` | responde parcial | `_select(-1 if u.is_empty() else int(u.id))` seleciona a guarnição sem olhar o dono; se ela for do rival, o ramo da cidade fura a guarda de `scripts/main.gd:816-821` e o cartão do rival é desenhado como se fosse do jogador (`scripts/main.gd:593-603`) | só passar `int(u.id)` quando `int(u.dono) == DONO_HUMANO` |
| Clique esquerdo em inimigo com prévia válida | `scripts/main.gd:803-805` | responde | `_atacar_selecionada` executa o ataque, anima o golpe e publica os eventos (`scripts/main.gd:504-518`) | manter |
| Clique esquerdo em inimigo sem prévia válida | `scripts/main.gd:806-821` | responde parcial | cai no ramo da unidade e mostra "Unidade de Rival. Selecione a sua para atacar.", sem o motivo real que o botão direito dá em `scripts/main.gd:877` | repetir aqui o `motivo` da prévia |
| Clique esquerdo em inimigo com prévia válida durante `busy` | `scripts/main.gd:494-495` | silêncio | `if busy or partida_encerrada or selecionada < 0: return` | avisar "Aguarde a animação" |
| Clique esquerdo sobre a barra de cima, o cartão de pesquisa, o cartão da unidade ou a pilha de avisos | `scripts/hud.gd:96`, `scripts/hud.gd:896`, `scripts/hud.gd:912` | responde parcial | esses controles nascem com `MOUSE_FILTER_IGNORE`, então o clique atravessa o HUD e age no mapa por baixo | bloquear o clique no HUD para o mapa não reagir atrás dele |
| Clique direito sem unidade selecionada | `scripts/main.gd:861-864` | responde | `hud.avisar("Selecione uma unidade antes de dar ordem de movimento.", ...)` | manter |
| Clique direito fora do mapa ou sobre o HUD | `scripts/main.gd:865-866` | silêncio | `if not grid.has_tile(hovered): return`, sem aviso, ao contrário do clique esquerdo que fecha o painel (`scripts/main.gd:798-800`) | tratar igual ao clique esquerdo: fechar painel e avisar uma vez |
| Clique direito em destino ocupado por unidade ou cidade do próprio jogador | `scripts/main.gd:890-891` | responde | "Movimento recusado: casa ocupada", motivo de `scripts/sim/jogo.gd:363-369` | manter |
| Clique direito com unidade sem movimentos | `scripts/main.gd:890-891` | responde | "Movimento recusado: unidade sem movimentos", motivo de `scripts/sim/jogo.gd:370-371` | manter |
| Clique direito em destino fora do alcance | `scripts/main.gd:890-891` | responde | "Movimento recusado: sem caminho no alcance", motivo de `scripts/sim/jogo.gd:373-374` | manter |
| Clique direito na casa onde a unidade já está | `scripts/main.gd:890-891` | responde | "Movimento recusado: destino igual à origem", motivo de `scripts/sim/jogo.gd:361-362` | manter |
| Clique direito sobre inimigo sem prévia válida | `scripts/main.gd:874-877` | responde | `hud.avisar("Ataque indisponível: " + motivo, ...)` | manter |
| Clique direito sobre inimigo com prévia válida | `scripts/main.gd:870-873` | responde | `_atacar_selecionada(hovered)` executa o ataque com animação e avisos | manter |
| Clique direito durante `busy` | `scripts/main.gd:859-860` | silêncio | `if busy or partida_encerrada: return` | avisar "Aguarde a animação" |
| Clique direito com `partida_encerrada` ligado | `scripts/main.gd:745-748` | silêncio | o `return` do topo de `_unhandled_input` acontece antes de qualquer botão ser lido | deixar claro na dica que só o painel responde |
| Roda do mouse | `scripts/main.gd:750-753` | responde | `rig.set_distance(rig.distance * (0.9 if direction < 0.0 else 1.1))` (`scripts/main.gd:789`) | manter |
| Roda do mouse no limite de zoom | `scripts/camera_rig.gd:46` | silêncio | `distance = clampf(value, min_distance, max_distance)` com 7,0 e 46,0 em `scripts/camera_rig.gd:13-14`; nada avisa que chegou ao fim | aceitável, ou piscar o indicador de zoom |
| Teclas W, A, S, D e setas (pan da câmera) | `scripts/main.gd:709-716` | responde | `rig.target += move.normalized() * speed * 60.0 * delta` e `rig.clamp_target()` | manter |
| Pan no limite do mapa | `scripts/camera_rig.gd:49-51` | silêncio | `clamp_target()` trava a câmera sem aviso algum | aceitável |
| Teclas de rotação da câmera | `scripts/camera_rig.gd:12` | não existe | `var allow_rotation := false` e `rotate_step` (`scripts/camera_rig.gd:54-56`) nunca é chamado em nenhum script | remover a capacidade morta ou ligar com tecla declarada na tela |
| Teclas de zoom (+ e -) | `scripts/main.gd:750-753` | não existe | só a roda do mouse chama `_zoom` | manter só a roda, sem prometer tecla |
| Tecla N (próximo turno) | `scripts/main.gd:760-761` | responde | `_next_turn` avança o turno, sincroniza peças e publica avisos (`scripts/main.gd:927-935`) | manter |
| Tecla N durante `busy` | `scripts/main.gd:928-929` | silêncio | `if busy or partida_encerrada: return` | avisar que o turno espera a animação |
| N, B, C, R, F5, F9 e Esc com `partida_encerrada` ligado | `scripts/main.gd:745-748` | silêncio | o `return` acontece antes do `match event.keycode`, então nenhuma tecla chega a um comando; a dica da barra promete "R recomeça" (`scripts/hud.gd:471`) | tirar "R recomeça" da dica de fim e dizer que só o painel responde |
| Tecla B sem seleção | `scripts/main.gd:912-913` | responde | `hud.avisar("Selecione um colono para fundar cidade.", ...)` | manter |
| Tecla B com unidade que não é colono | `scripts/main.gd:919-920` | responde | "Não foi possível fundar: só o colono funda cidade", motivo de `scripts/sim/jogo.gd:416-417` | manter |
| Tecla B com a unidade selecionada já morta | `scripts/main.gd:915-917` | silêncio | `var u := jogo.unidade_por_id(selecionada)`; `if u.is_empty(): return` | avisar "A unidade selecionada não existe mais" |
| Tecla B durante `busy` | `scripts/main.gd:909-921` | responde parcial | `_found_city` não consulta `busy`, ao contrário de N (`scripts/main.gd:928`) e do clique direito (`scripts/main.gd:859`) | barrar B, C, R, F5, F9 e os botões do painel enquanto `busy` |
| Tecla C com painel aberto ou cidade em foco | `scripts/main.gd:632-652` | responde | com painel aberto, troca de cidade (`scripts/main.gd:640-644`) ou fecha a mesma (`scripts/main.gd:645`); sem painel, abre a cidade em foco (`scripts/main.gd:652`); a dica anuncia "clique ou C abre a cidade" (`scripts/hud.gd:474`) | manter |
| Tecla C sem cidade em foco | `scripts/main.gd:647-648` | silêncio | `var id := _cidade_em_foco()`; `if id < 0: return`, sem aviso | avisar "Nenhuma cidade aqui" |
| Tecla C quando o detalhe da cidade volta vazio | `scripts/main.gd:649-651` | silêncio | `if detalhe.is_empty(): return` | avisar que a cidade não abriu |
| Tecla R, primeiro toque | `scripts/main.gd:958-961` | responde | `hud.avisar("R de novo em até 4 segundos recomeça a partida e perde o progresso.", ...)` | alinhar a dica, que promete recomeço direto (`scripts/hud.gd:474`) |
| Tecla R, segundo toque em até 4 segundos | `scripts/main.gd:954-957` | responde | `_regenerate()` sorteia semente e a tela avisa "Partida nova, semente %d." (`scripts/main.gd:943-947`) | manter |
| Tecla F5 | `scripts/main.gd:1004-1010` | responde | "Partida salva no turno %d. F9 carrega." ou "Não deu para salvar: " + motivo | manter |
| Tecla F9 sem arquivo salvo | `scripts/main.gd:1013-1017` | responde | "Não deu para carregar: " + motivo | manter |
| Tecla F9 com arquivo que abre e não volta | `scripts/main.gd:1019-1021` | responde | "O arquivo abriu, mas a partida não voltou." | manter |
| Esc com o painel da cidade aberto | `scripts/main.gd:774-775` | responde | `hud.esconder_cidade()` | manter |
| Esc com unidade selecionada e sem painel | `scripts/main.gd:776-777` | responde | `_select(-1)` desfaz a seleção e o cartão some | documentar que Esc também desmarca |
| Esc sem painel e sem seleção | `scripts/main.gd:777` | silêncio | `_select(-1)` num estado que já era `-1`: nada muda na tela | aceitável, sem efeito esperado |
| Botão na barra de cima | `scripts/hud.gd:111-150` | não existe | a barra é feita só de `_rotulo(...)`; não há `Button` nenhum ali | se a barra for virar entrada, criar botão com texto |
| Botão ou clique no cartão de pesquisa | `scripts/hud.gd:153-175` | não existe | o cartão desenha rótulos e barra; com pesquisa vazia mostra "Escolha uma tecnologia" (`scripts/hud.gd:435`) e não existe botão, clique ou tecla ligada a pesquisa | ligar o cartão ao comando `pesquisar` que a simulação já aceita (`scripts/sim/jogo.gd:317-335`, `scripts/sim/jogo.gd:447-455`) |
| Botão "Fundar cidade  B" do cartão da unidade | `scripts/hud.gd:218-222` | responde | `pressed.connect(func(): pedido_fundar.emit())` e a resposta vem de `scripts/main.gd:913` ou `scripts/main.gd:920` | manter |
| Botão "Fundar cidade  B" desabilitado | `scripts/hud.gd:461` | responde parcial | `_btn_fundar.disabled = String(selecionada.tipo) != "colono"` apaga o botão, mas o cartão não escreve que só o colono funda | usar a linha de detalhe do cartão para dizer o motivo |
| Botão "Próximo turno  N" durante `busy` | `scripts/hud.gd:265-273` | responde parcial | o botão emite `pedido_turno` e `_next_turn` devolve calado em `scripts/main.gd:928-929` | desabilitar o botão enquanto `busy` |
| Linha de produção do painel da cidade | `scripts/hud.gd:782-830` | responde parcial | a recusa chama `hud.avisar` (`scripts/main.gd:675`) e em seguida `_update_hud` reabre o painel, que esconde a pilha de avisos (`scripts/hud.gd:648-649`) | escrever o motivo dentro do painel, não na pilha |
| Botão "Cancelar" do painel da cidade | `scripts/hud.gd:4305-4320` | responde | dois cliques desde 05/12/2026: o primeiro arma o botão, que cresce de 84 para 204 px, fica vermelho e escreve `Cancela a fila` ou `Cancela 12 de 20`, com a linha acima trocando para "Clique de novo para cancelar" (`scripts/hud.gd:4297-4301`); o segundo emite `pedido_cancelar` (`scripts/hud.gd:4319`) e a recusa ou a confirmação chega pela linha do próprio painel | manter, agora com confirmação |
| Botão "Fechar" do topo e do rodapé do painel | `scripts/hud.gd:325-329`, `scripts/hud.gd:410-414` | responde | `pressed.connect(esconder_cidade)` fecha na hora | manter |
| Botão "Nova partida" do painel de fim | `scripts/hud.gd:305-309` | responde parcial | `_pedir_nova_partida` fecha o painel e emite o pedido (`scripts/hud.gd:706-710`); a tela zera sem aviso e `jogo.iniciar(seed_value, ...)` (`scripts/main.gd:977`) repete a mesma semente, então o mapa é idêntico | avisar "Nova partida, mesma semente" ou sortear semente como o R faz (`scripts/main.gd:944`) |
| Pilha de avisos (duração e capacidade) | `scripts/hud.gd:529-533` | responde parcial | cabem 4 cartões e nenhum expira; o quinto remove o mais antigo, então o motivo de uma recusa some sem ter sido lido | dar tempo de vida ao aviso ou histórico no painel |
| Estado `partida_encerrada` ligado | `scripts/main.gd:745-748` | responde parcial | todo o mapa e o teclado param (`scripts/main.gd:536-549` abre o painel), só o botão "Nova partida" responde; a câmera continua andando porque `_process` não tem guarda (`scripts/main.gd:697-701`) | alinhar a dica de fim e decidir se a câmera deve continuar |
| Estado `busy` ligado | `scripts/main.gd:494` | responde parcial | bloqueia ataque, clique direito (`scripts/main.gd:859`) e N (`scripts/main.gd:928`), mas não bloqueia clique esquerdo de seleção, B, C, R, F5, F9 nem os botões do painel | uma guarda só para todos os comandos |

## Teclas e botões que existem no código e não aparecem em nenhum texto da tela

- **W, A, S, D e as setas** movem a câmera (`scripts/main.gd:709-719`), e nenhum texto da tela cita pan por teclado: a dica da barra (`scripts/hud.gd:474`) só fala de mouse, B, C, N, F5, F9, R e Esc.
- **Roda do mouse** é o único zoom (`scripts/main.gd:750-753`), e nenhum texto diz que existe zoom nem como voltar.
- **Clique esquerdo para atacar** (`scripts/main.gd:803-805`): o cartão da unidade só ensina "Botão direito move" (`scripts/hud.gd:224`), então o ataque por clique esquerdo é descoberto por acidente.
- **Botão direito sobre inimigo como ataque** (`scripts/main.gd:867-873`): mesmo cartão, mesma omissão.
- **Esc para desmarcar unidade** (`scripts/main.gd:776-777`): os textos só citam Esc para fechar o painel (`scripts/hud.gd:410`, `scripts/hud.gd:474`).
- **Enter e Espaço para acionar o botão com foco, e Tab para andar entre botões**: `_botao` liga `FOCUS_ALL` (`scripts/hud.gd:924`) e `mostrar_fim` chama `_btn_nova_partida.grab_focus()` (`scripts/hud.gd:702-703`), então o fim de partida deixa um botão armado para o teclado, e nenhum texto ensina isso.
- **Duplo R de confirmação**: a dica promete "R recomeça" (`scripts/hud.gd:474`), mas o primeiro toque só arma e avisa (`scripts/main.gd:958-961`); a regra dos 4 segundos aparece apenas no aviso depois do primeiro toque.
- **R com a partida encerrada**: a dica de fim escreve "R recomeça" (`scripts/hud.gd:471`) e a tecla está morta pela guarda de `scripts/main.gd:745-748`. É texto que promete uma tecla que o código recusa em silêncio.
- **F5 e F9 com a partida encerrada**: as duas teclas de `scripts/main.gd:768-771` estão atrás da guarda de `scripts/main.gd:745-748`, então salvar e carregar morrem no fim da partida sem aviso, e a dica de fim nem as cita.
- **Rotação de câmera**: existe em `scripts/camera_rig.gd:12` e `scripts/camera_rig.gd:54-56`, com `allow_rotation` falso e `rotate_step` sem nenhum chamador. Não é tecla escondida, é capacidade morta que parece pronta.

## O que eu não consegui determinar lendo o código

1. **Se Enter, Espaço e Tab realmente acionam botões neste build.** Depende das ações padrão de interface do Godot (`ui_accept`, `ui_focus_next`) e o `project.godot` não tem seção `[input]`; também não sei se clicar num botão lhe dá foco neste Godot. Só um teste em execução responde, e eu não rodei o jogo.
2. **Se o clique sobre a barra de cima e sobre os cartões chega mesmo ao mapa.** O código diz que sim (`MOUSE_FILTER_IGNORE` em `scripts/hud.gd:96`, `scripts/hud.gd:896` e `scripts/hud.gd:912`), mas só a execução prova que nenhum outro `Control` intercepta antes.
3. **Se a guarnição do rival sobre a própria cidade acontece na prática.** A regra de movimento permite unidade em cidade do mesmo dono (`scripts/sim/jogo.gd:366-369`), o combate trata "quem guarnece" (`scripts/sim/jogo.gd:538`) e a IA marcha para a cidade ameaçada (`scripts/sim/ia_rival.gd:338-339`, `scripts/sim/ia_rival.gd:382-384`), mas eu não vi uma partida para confirmar que o clique encontra esse estado.
4. **Se todo motivo de recusa vem sempre preenchido.** `_comando_mover` (`scripts/sim/jogo.gd:352-380`) sempre devolve `_falha(...)` (`scripts/sim/jogo.gd:945-947`), mas o único ponto da cena sem frase de reserva é `scripts/main.gd:891`: se a simulação algum dia devolver motivo vazio, a tela mostra "Movimento recusado: " e nada mais.
5. **Se `_esconder_painel_fim` (`scripts/main.gd:552-555`) faz algo.** O HUD não tem `esconder_fim`, então `has_method("esconder_fim")` é sempre falso e a chamada é vazia; não consegui saber se o método existiu e foi removido do HUD ou se está previsto para outra versão.
6. **Se o F9 deveria ressuscitar a partida encerrada.** As linhas `scripts/main.gd:1022-1023` põem `busy = false` e `partida_encerrada = false`, mas a guarda de `scripts/main.gd:745-748` impede que qualquer F9 chegue lá depois do fim: na prática essas duas linhas nunca rodam nesse estado.
7. **Se o botão "Nova partida" repetir a mesma semente é intencional** (`scripts/main.gd:977` usa `seed_value` sem sorteio, ao contrário do R em `scripts/main.gd:944`). O código não diz a intenção e o HUD não avisa o jogador.
8. **Quanto tempo o jogador tem para ler cada aviso.** A pilha não tem relógio (`scripts/hud.gd:509-533`), então a duração efetiva depende de quantos avisos chegam depois, e isso só se mede jogando.
