# 94. As ressalvas do dono depois de jogar a 1.1.0

O dono jogou a build publicada em 13/12/2026 e trouxe treze ressalvas no mesmo dia. A lista abaixo
guarda as palavras dele, o que o código fazia naquele momento e o tamanho de cada uma. Ele pediu
para registrar e esperar; depois liberou a execução das treze, e o que entrou está na seção
"O que foi atendido em 13/12/2026", no fim desta nota.

## As treze ressalvas

**1. A legenda de atalhos do HUD.**
Palavras do dono: "Essa parte onde fica 'Meio arrasta direito move' não está legal. Muito verboso e
muita informação condensada." Hoje são dois blocos de doze comandos, do `I casa` ao `R recomeça`.
Mora em `scripts/hud.gd`, e o mesmo texto se repete no F1. Tamanho: pequeno em código, decisão de
desenho sobre o que fica na tela e o que passa a viver só no F1.

**2. Começar em paz.**
Palavras do dono: "Todos os jogadores, com exceção dos bárbaros, começam em paz." A relação nasce
neutra e com `guerra: false` em `scripts/sim/diplomacia.gd:144` (`nova_relacao`), e a guerra liga em
três pontos do mesmo arquivo mais em `jogo.gd:4902`. O estado inicial já é paz, então o sintoma é
guerra declarada cedo pelo rival ou pelo bárbaro, ou o painel dizendo "Em guerra." sem ela existir.
Falta saber qual líder e em que turno. Tamanho: médio se for regra de IA, pequeno se for só texto.

**3. Cidade estrangeira abre o painel dela inteira.**
Palavras do dono: "Eu não deveria conseguir ver tanta informação assim de cidade inimiga. Ao clicar
na cidade, deveria ser levado para a tela de diplomacia com o dono daquela cidade." O painel mostra
população, felicidade, o que está em produção e a lista completa de produção disponível com custo e
turnos. O painel lateral serve o mesmo conteúdo para cidade sua e cidade alheia, sem olhar o dono,
em `scripts/hud.gd` com o clique tratado em `scripts/main.gd`. Tamanho: médio, porque separa
informação pública de informação privada em duas telas.

**4. De quem é o turno durante a espera.**
Palavras do dono: "Estude como Civ V passa o turno. Durante a espera eu consigo ver um ícone no
centro inferior da tela com a informação de quem é aquele turno." Não existe indicador nenhum hoje:
nem "pensando", nem "processando", nem banner. O turno roda dono por dono no laço de
`scripts/sim/jogo.gd` (`for dono in range(DONO_RIVAL, numero_de_donos())`, por volta das linhas 5232
e 6853) e o HUD só recebe o resultado no fim. Tamanho: médio, e é a primeira coisa que mexe no fluxo
de turno, então pede prova de turno nova.

**5. A trilha sonora.**
Palavras do dono: "A música é bem irritante e não parece nada com o que se espera de um jogo de
estratégia." A trilha é sintetizada em código, em `scripts/musica.gd`, e não existe um único arquivo
de áudio no projeto: a varredura de `assets` por `.ogg`, `.wav` e `.mp3` volta vazia. Tamanho:
grande, porque o conserto é trocar a fonte do som por música de verdade, com licença que permita
distribuir.

**6. Seletor de dificuldade.**
Palavras do dono: "A IA está muito agressiva. Quer um seletor de dificuldade." Dificuldade não
existe no código. A configuração da partida é um `Dictionary` que já carrega `lider`, `povo_jogador`,
`oponentes`, `vitoria_construcao` e `barbaros_furiosos` (`jogo.gd:365` a `391`), então a dificuldade
entra como mais uma chave. A agressividade mora em `scripts/sim/ia_rival.gd` e nos limiares de
`diplomacia.gd`. Tamanho: médio. Cruza com a ressalva 2.

**7. Notificação leva a câmera ao que a originou.**
Palavras do dono: "Gostaria que, ao clicar na notificação, a câmera centralizasse no item que
originou aquela notificação." Os avisos são uma pilha de até três cartões (`_pilha_avisos`,
`TETO_DE_AVISOS := 3` em `hud.gd`) e o cartão guarda texto, não a coordenada nem o alvo. Tamanho:
pequeno, se o aviso passar a carregar o alvo junto do texto.

**8. O "Construir" do trabalhador e o rework da HUD.**
Palavras do dono: "O trabalhador tem o botão 'construir', mas não é dito o que é. Pesquise por mais
referências no thevideogamedatabase usando o add-on do Opera. A HUD precisa de um MAJOR rework e
redesign." O botão já calcula o que cabe na casa (`hud.gd:2379` a `2424`, com
`MELHORIAS.pode_construir`), então o dado existe e não chega no rótulo. Tamanho: o rótulo é pequeno,
o rework da HUD é grande e é decisão de desenho. A pesquisa depende do painel do add-on aberto.

**9. Unidade atravessa unidade do mesmo dono.**
Palavras do dono: "A unidade deve conseguir passar pela outra se forem do mesmo jogador para chegar
ao destino, mas a regra de ocupação do hexágono continua (um soldado pode passar pelo tile que outro
ocupa, mas não pode haver duas unidades do mesmo tipo no mesmo tile no mesmo turno)." Mexe no
caminho e na ocupação, em `scripts/sim/jogo.gd`. Tamanho: médio, e mexe em regra de estado, o que
pede rebaseline das assinaturas.

**10. Pedir paz.**
Palavras do dono: "Não achei uma forma de pedir paz na diplomacia." Confirmado: as ações são só
`TRIBUTO`, `DENUNCIA`, `GUERRA` e `RECUSAR` (`diplomacia.gd:58` a `62`). Não há propor paz nem
aceitar paz. Tamanho: médio, porque paz é acordo das duas partes, com preço e com resposta da IA.

**11. Atacar não deveria custar opinião de quem declarou guerra.**
Palavras do dono: "Perder ponto de diplomacia por ter atacado uma unidade não faz sentido,
principalmente quando foi ele quem declarou guerra contra mim." É o que o código faz:
`PESO_ATAQUE := -12` (`diplomacia.gd:40`) entra na memória em qualquer ataque, sem olhar quem
declarou a guerra. Tamanho: pequeno na conta, mas a regra precisa de prova nova e de rebaseline.

**12. Cidade se defende sozinha.**
Palavras do dono: "Cidades devem conseguir se defender. Estude como Civ V lida com isso." No Civ V a
cidade tem ataque à distância dentro do território dela. Aqui a cidade tem força e vida
(`defesa_de_cidade`, `vida_de_cidade`, `dano_de_cidade` em `scripts/sim/combate.gd:22` a `30`), mas
o contra-ataque só acontece quando `not alvo_e_cidade` (`combate.gd:45`): cidade apanhada não revida.
Tamanho: médio, com rebaseline.

**13. Abrir a cidade pelo nome.**
Palavras do dono: "Eu quero poder abrir o painel da cidade ao clicar no nome da cidade, não no tile
que ela ocupa. Quando há uma unidade estacionada na cidade fica difícil selecionar um deles." O nome
no mapa e o tile disputam o mesmo clique hoje. Tamanho: pequeno a médio, e é o mesmo terreno de
clique das ressalvas 3 e 7.

## As frentes

| frente | ressalvas | o que muda | tamanho | rebaseline |
|---|---|---|---|---|
| A, diplomacia e IA | 2, 6, 10, 11 | `diplomacia.gd` e `ia_rival.gd`: paz pedida e aceita, ataque em guerra declarada não custa opinião, começo em paz, seletor de dificuldade | médio, duas ou três fatias | sim |
| B, regras de unidade e combate | 9, 12 | `jogo.gd` (caminho e ocupação) e `combate.gd` (cidade revida à distância) | médio, duas fatias | sim |
| C, clique e câmera | 3, 7, 13 | `hud.gd` e `main.gd`: alvo no aviso, clique no nome da cidade, cidade alheia leva à diplomacia | pequeno, uma ou duas fatias | não, se não tocar em estado |
| D, HUD redesenhada | 1, 8 | referência pesquisada primeiro, depois legenda enxuta, rótulo do Construir e o desenho novo | grande, é desenho antes de código | não |
| E, trilha sonora | 5 | trocar o som sintetizado por música com licença | grande, e depende de escolha do dono | não |
| F, turno em andamento | 4 | sinal do simulador para o HUD e o indicador no centro inferior | médio, uma fatia | sim, é fluxo de turno |

Ordem sugerida: C (barato e muda o que o dono sente ao jogar), depois A (é o que mais atrapalha a
partida), depois B, depois F, e D e E em paralelo por serem desenho e escolha, não código de regra.

## O que depende de decisão do dono

1. A trilha: licença de música é escolha dele, e eu levo as opções com licença checada antes.
2. O rework da HUD é desenho, não tarefa fechada: precisa de referência aprovada antes de mexer.
3. As ressalvas 2, 6, 9, 11, 12 e o indicador de turno mexem em comportamento, então cada frente
   pede rebaseline das duas travas de assinatura, com justificativa por fatia.

## O que foi atendido em 13/12/2026

O dono liberou a execução das treze com uma mudança na 5: em vez de trocar a fonte do som por música
de fora, manter a síntese em código e fazê-la mais calma. Todas as treze entraram na mesma rodada.

| # | o que entrou | onde | prova |
|---|---|---|---|
| 1 | a legenda de atalhos saiu do rodapé e virou só o painel do F1: 25 atalhos, 14 de mapa e 11 de tela, nenhum fora do cartão | `scripts/hud.gd`, `_painel_de_atalhos` | `tools/teste_acessibilidade.gd` (831 provas) |
| 2 | nenhum povo começa em guerra e nenhuma guerra aparece sem declarante; a paz inicial é provada em partida de verdade | `scripts/sim/diplomacia.gd`, `tools/teste_diplomacia.gd:1567` | `tools/teste_diplomacia.gd` (1.288 provas) |
| 3 | clicar em cidade de outro dono abre a diplomacia com ele; cidade-estado e bárbaro respondem com aviso, porque não têm relação no jogo | `scripts/main.gd:4581` e `:4601` | prova de tela: `docs/estudio/telas/T07-diplomacia.png` e `build\tela_diplomacia.png` |
| 4 | placa da vez no centro inferior, com o nome de quem joga e o botão de passar o turno | `scripts/hud.gd`, `_placa_da_vez` | `tools/teste_acessibilidade.gd` (831 provas) e `build/tela_vez.png` |
| 5 | a trilha continua nascendo do código, agora lenta e calma: 60 BPM, compasso de 4 s, notas longas | `scripts/musica.gd` | `tools/teste_musica.gd` (82 provas) |
| 6 | seletor de dificuldade do oponente em três degraus (branda, normal, dura), gravado na partida e na assinatura | `scripts/ui/escolha_de_partida.gd`, `scripts/sim/ia_rival.gd` | `tools/teste_escolha.gd` (320), `tools/teste_salvar.gd` (501), `tools/teste_ia.gd` (258) |
| 7 | clicar no aviso leva a câmera à casa que o originou | `scripts/main.gd:3911`, `scripts/hud.gd` (`pedido_centro`) | `tools/teste_acessibilidade.gd:1230` |
| 8 | o botão do trabalhador diz o resultado ("Construir Fazenda  M") e a HUD ganhou o desenho do rework em seis fatias | `scripts/sim/acoes.gd`, `docs/estudio/96-a-hud-depois-do-rework.md` | `tools/teste_acoes.gd` (219 provas) |
| 9 | a peça atravessa a casa do aliado gastando os dois passos, e a ocupação continua valendo no fim do turno | `scripts/sim/jogo.gd`, `_andar_pela_rota` | `tools/teste_partida.gd` (206 provas) |
| 10 | pedir paz existe na diplomacia, com preço em ouro e opinião mínima, e a linha da tela passou a citar a barra do nível jogado, não só o preço da mesa: antes ela dizia "precisa de 30" e o clique recusava por 55 | `scripts/sim/diplomacia.gd`, `pedido_de_paz`, `aceite_de_paz` e `resumo`; `scripts/sim/jogo.gd`, `visao_diplomacia` | `tools/teste_diplomacia.gd` (1.288 provas) e `build/tela_paz.png` |
| 11 | atacar em guerra que o outro declarou não custa mais opinião; a memória passou a olhar quem declarou | `scripts/sim/diplomacia.gd`, `quem_declarou` | `tools/teste_diplomacia.gd` (1.288 provas) |
| 12 | a cidade revida quem a ataca de perto, uma vez por turno, e continua sem revidar tiro à distância | `scripts/sim/combate.gd`, `revide_da_cidade` | `tools/teste_partida.gd` (206 provas) |
| 13 | o nome da cidade sobre o mapa virou alvo de clique próprio, que abre o painel dela | `scripts/placa_cidade.gd`, `scripts/main.gd:4620` | `build/tela_cidade.png` |

Duas coisas apareceram no caminho e mudaram o resultado:

- **Um bug de verdade, achado pela prova da ressalva 9.** `_ocupante_da_mesma_familia` ignorava o
  dono, então a peça atravessava também a peça do inimigo, que devia ser alvo de ataque e nunca
  caminho. A prova quebrou duas vezes e o conserto foi uma linha em `_andar_pela_rota`. Antes do
  conserto: `provas: 206 | falhas: 2`. Depois: `provas: 206 | falhas: 0`.
- **A conta da assinatura.** Ressalvas 2, 6, 9, 11 e 12 mexem no turno, então as duas travas foram
  regeradas na mesma rodada, com o motivo escrito no cabeçalho de cada tabela:
  `build/assinaturas_base.txt` (540 turnos) e `tools/assinaturas_estado.txt` (20 pontos em 200
  turnos). A equivalência fechou em 540 de 540 turnos, 0 divergentes.

## Provas de tela em 13/12/2026

As capturas saem da build de trabalho com `--shot=`, em janela de verdade, e cada uma imprime no log
o número que a imagem mostra. Todas são 2560x1440 do monitor do dono e ficam fora do git, em
`build/`.

| arquivo | o que a imagem mostra | número medido no log |
|---|---|---|
| `build/tela_vez.png` | a placa da vez no centro inferior, com a faixa na cor do dono: "Vez de Egito" | `vez na captura: texto=Vez de Egito caixa=320x48 em 640,812` |
| `build/tela_diplomacia.png` | guerra declarada pelo jogador: opinião 0, hostil, a linha "Pedir paz" com preço e motivo, e "Declarar guerra" já riscado pela guerra em curso | `guerra na captura: ok=true opiniao=0 faixa=hostil guerra=true` |
| `build/tela_paz.png` | guerra declarada pelo rival: opinião 18, sem a memória de "você declarou guerra" (ressalva 11), e a linha da paz dizendo a barra do nível | `guerra dela na captura: opiniao=18 faixa=hostil guerra=true paz=false` |
| `build/tela_cidade.png` | painel da cidade com o nome clicado no mapa: Washington, população 1, felicidade 4 (contente, +25%), Monumento 18/20 em 1 turno, +9 por turno (base 7), a lista de produção e "62 ocultos" no rodapé | `captura: build/tela_cidade.png erro=0` |
| `build/tela_turno.png` | a tela cheia no turno 1: barra do topo, cartão de pesquisa, tutorial, cartão da casa e o botão âmbar "2 sem ordem · Próximo turno" | `captura: build/tela_turno.png erro=0` |

Duas coisas de HUD apareceram só na imagem, e não em prova de unidade:

- **A placa da vez saía com o dobro do tamanho.** `set_anchors_preset(PRESET_FULL_RECT)` trocou as
  âncoras mas manteve os deslocamentos do cartão (direita 320, baixo 48), então o fundo de 320x48
  ocupava 640x96 e o texto ficava pequeno no canto. O conserto foi `set_anchors_and_offsets_preset`,
  e a medida passou a bater: `fundo=320x48`.
- **A placa encostava no cartão de ocupação.** Em 1600x900 o cartão termina perto de 807 e a placa
  começava em 796, com 11 px de cruzamento no canto. A placa desceu para os 40 px de baixo do centro
  (deslocamentos -88 e -40) e a imagem nova mostra as duas caixas separadas.

## O que continua em aberto

**A paz é caríssima no normal, e é bom o dono saber antes de testar.** A linha "Pedir paz" agora
existe e diz o preço, mas chegar lá custa ouro: a memória "Vocês estão em guerra" tira 30 de opinião
enquanto a guerra dura e perde metade do peso a cada 20 turnos; o tributo dá +10 de opinião por 15 de
ouro, um por turno; e a barra é 40 na branda, 55 no normal e 70 na dura. Medido na captura: guerra
declarada pelo rival deixa a opinião em 18. Um tributo leva a 28, dois a 38, que já fecha a paz na
branda e ainda não no normal, onde são precisos uns quatro tributos (60 de ouro) ou esperar a memória
da guerra decair. Se o dono quiser a paz mais fácil, o caminho é o desgaste de guerra (a barra cair
com o tempo de guerra, como no Civ V) ou baixar as três barras; nenhum dos dois entrou sem a palavra
dele.

**Atualização de 15/12/2026:** o desgaste de guerra entrou. Cada turno de guerra devolve 1 ponto da
memória negativa, até o teto de 20 pontos de volta (opinião mínima 10 abaixo do que a memória tirava),
e cada 2 pontos de desgaste dão 1 de desconto no preço da paz, até 10 de ouro. As barras 40/55/70
continuam as mesmas: num líder neutro a guerra deixa a opinião em 20, abaixo do piso de 30, e a paz
nem é oferecida; após 10 turnos a opinião chega a 30, primeira janela de paz, já com 15 de ouro de
preço; aos 20 turnos chega a 40 e o preço cai para 10. No normal, a barra de 55 ainda não fecha só
esperando o desgaste: com 40 de opinião, um tributo de 15 de ouro leva a 60 e fecha. A guerra que já
estava num save antigo começa o relógio no turno em que foi carregada, sem desgaste retroativo.
De passagem, a trava de tratado deixou de pesar para sempre: `politica` cobrava -6 enquanto
`trava_ate` fosse maior que zero, sem comparar com o turno, e `aceitaria` já comparava. Agora as duas
funções usam o mesmo turno, e a opinião volta depois que a promessa quebrada expira. Medido em
`tools/teste_diplomacia.gd` (1.407 provas), que cobre o desgaste, o desconto, a recusa e a trava de
tratado.

