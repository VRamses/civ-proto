# 94. As ressalvas do dono depois de jogar a 1.1.0

O dono jogou a build publicada em 13/12/2026 e trouxe treze ressalvas no mesmo dia. A lista abaixo
guarda as palavras dele, o que o código faz hoje e o tamanho de cada uma. Nada foi executado ainda:
o dono pediu para registrar e esperar.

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
