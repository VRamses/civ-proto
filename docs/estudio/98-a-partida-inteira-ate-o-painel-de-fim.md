# 98 - A partida inteira até o painel de fim

> `main`, Godot `4.7.2.stable.official.ed1daf0bf`, 14/12/2026, madrugada. Rodada seguinte à
> [97](97-a-lista-de-producao-sai-pronta-por-dono.md). A lista de lacunas conhecidas do jogo tinha
> uma linha que nenhuma prova cobria: a partida inteira, do turno 1 ao painel de fim, até a vitória
> e até a derrota. O painel de fim já era provado, mas com o estado do fim montado à mão. Agora uma
> suíte joga quatro partidas de verdade, com a IA comandando os dois lados: duas de 24x18 com dois
> donos e duas de 34x24 com os seis donos do mapa grande. As telas de fim saem de partidas jogadas
> dentro da cena do jogo, em `2560x1440`.

## 1. O que estava provado e o que não estava

- `tools/teste_vitoria.gd` (356 provas) prova `VITORIA.avaliar` e o painel de fim a partir de um
  estado de vitória montado à mão; o `--fim` da cena força a mesma vitória por cultura para a
  captura.
- `tools/teste_partida.gd` (206 provas) roda uma partida de tamanho normal, mas sempre nos primeiros
  turnos: nenhuma das duas chega ao fim jogando.

Sem prova de ponta a ponta, um erro de regra que só aparece no turno 90 (fim por ciência, Legado
esticado, cultura de maravilha) não tinha onde aparecer, e o painel nunca era visto com números que
a própria partida produziu. Era a lacuna registrada nas notas anteriores como "partida completa até
a vitória e até a derrota".

## 2. As quatro partidas, medidas

`tools/teste_partida_completa.gd`, 65 provas, 24 s sem tela, registrada em `rodar_testes.cmd`
(51 suítes). Quatro partidas, semente fixa, com a IA no lugar do jogador:

| Semente | Mapa | Donos | Turnos | Fim | Tipo | Vencedor | Motivo da simulação |
|---|---|---|---|---|---|---|---|
| 7 | 24x18 | 2 | 130 | vitória | ciência | dono 0 (`Brasil`) | completou a meta de 14 tecnologias da árvore de 48 |
| 20261215 | 24x18 | 2 | 175 | derrota | ciência | dono 1 (`Roma`) | completou a meta de 14 tecnologias da árvore de 48 |
| 14 | 34x24 | 6 | 89 | vitória | ciência | dono 0 (`Roma`) | completou a meta de 14 tecnologias da árvore de 48 |
| 7 | 34x24 | 6 | 88 | derrota | ciência | dono 1 (`Roma`) | completou a meta de 14 tecnologias da árvore de 48 |

O motor da prova é `_jogar_ate_o_fim`: em cada turno, `jogar_rival_de(0)` dá ao dono do jogador a
mesma lista de comandos que a IA dos rivais recebe, e o turno roda inteiro por `avancar_turno()`,
que é a chamada por trás do `{"tipo": "turno"}` do botão de próximo turno. A partida termina pela
regra de verdade: `fase` sai de `jogando` sozinha, no turno em que a meta é batida, sem ninguém
montar o estado final.

O mapa grande não é o pequeno com mais gente. São seis inícios sorteados pelo distanciamento, seis
IAs por turno e o mesmo limite de 300 turnos. As sementes foram medidas antes de virar prova: a 14
fecha em vitória no turno 89 e a 7 em derrota no turno 88, as duas por ciência. A semente 7 fecha
em vitória no mapa pequeno e em derrota no grande, o que é bom: prova que o tamanho do mapa muda a
partida e que a suíte não está repetindo o mesmo caminho duas vezes.

## 3. As 80 provas

- vitória no mapa pequeno (19): a partida inicia no mapa 24x18, termina em `vitoria` no turno 130,
  `estado_partida()` devolve a mesma fase que o turno fechou, quem venceu é o dono 0, o tipo é
  `ciencia`, o motivo fala de ciência e das tecnologias da meta, o motivo começa com o nome do povo
  do jogador, o fim chega antes dos 300 turnos, a partida durou mais de 20 turnos, o jogador deu
  ordem em pelo menos metade dos turnos, o painel abre, o título é "Vitória" na cor de vitória, o
  texto começa com "Você venceu", o texto não guarda o nome do povo do jogador, e as linhas de
  Legado, Ciência e Cultura aparecem.
- derrota no mapa pequeno (15): as mesmas conferências do outro lado, com vencedor diferente de 0,
  título "Derrota" na cor de derrota, texto sem "Você venceu" e com o nome de quem venceu.
- mapa grande com seis donos (24): as duas partidas de 34x24. Na de vitória, a partida inicia com os
  cinco oponentes pedidos, o motor devolve seis donos, os seis são seis povos diferentes, o fim é
  `vitoria` no turno 89 e antes do limite, durou mais de 20 turnos, a fase do estado é a mesma, quem
  venceu é o dono 0, o tipo é `ciencia`, o motivo fala de ciência e começa com o nome do povo do
  jogador, o jogador deu ordem em pelo menos metade dos turnos, o último turno tem um passo por dono,
  os seis donos aparecem nesses passos, e o passo do jogador é o último. Na de derrota, inicia com
  seis donos, o motor confirma os seis, o fim é `derrota` no turno 88 e antes do limite, quem venceu
  é um dos cinco rivais (dono entre 1 e 5), o tipo é `ciencia`, e o jogador tinha dado ordem antes de
  perder.
- determinismo (4): a mesma semente jogada duas vezes termina na mesma fase, no mesmo turno, com o
  mesmo motivo e a mesma `assinatura()` de estado.
- painel reaberto (2): esconder e reabrir o painel devolve o mesmo título e o mesmo texto.
- save no meio da partida (15): descrito na seção 7.
- HUD na árvore (1).

O passo por dono é a prova mais direta de que os seis jogaram: depois do `avancar_turno()` a lista
`passos_do_turno` fica com o turno recém-fechado, um passo por dono, na ordem em que o turno rodou,
e o passo do jogador entra por último. Nos quatro primeiros turnos da semente 14 a lista veio
`[1, 2, 3, 4, 5, 0]` em todos eles.

## 4. A ordem do turno importa, e a primeira versão da suíte provava a errada

A primeira versão chamava `abrir_turno()`, `jogar_rival()`, `jogar_rival_de(0)` e `fechar_turno()`,
com a ordem do jogador no meio do turno, depois dos rivais. Não é a ordem do jogo: o jogador decide
dentro do turno aberto e só então aperta N, e o rival joga no turno seguinte. Com a ordem errada a
semente 7 fechava por cultura (Utopia) no turno 105; na ordem do jogo ela fecha por ciência no turno
130.

As duas versões terminavam a partida, então a prova passava dos dois jeitos. O que muda é o
conteúdo: uma fixação em cima da ordem errada documentaria uma partida que o jogo não joga, e o
número do turno de fim seria o de outra partida. A suíte ficou com a ordem do jogo porque é ela que
a cena usa e é ela que as imagens da seção 5 mostram.

## 5. A prova de tela

As imagens saem de partidas jogadas na cena inteira, não da simulação solta.
`build/captura_fim_jogado.gd` (fora do git) instancia `scripts/main.gd`, fecha a tela de título,
monta a partida pelo `_montar_partida` do jogo, reinicia com a semente pedida por
`_reiniciar_partida`, e vira o turno pelo `_next_turn`, que é o caminho da tecla N. As ordens do
jogador entram pelo `jogar_rival_de(0)`, como na suíte. Quando `partida_encerrada` fica verdadeiro, o
script espera o painel assentar e tira a imagem do viewport, `2560x1440`.

![Painel de vitória](telas/fim-jogado-vitoria-painel.png)

![Painel de derrota](telas/fim-jogado-derrota-painel.png)

A terceira captura é a partida de seis donos no mapa grande, com os cinco oponentes pedidos pela
mesma porta da tela de partida nova (`{"oponentes": 5}` na configuração da partida):

![Painel de vitória com seis donos](telas/fim-jogado-vitoria-grande-painel.png)

As imagens inteiras ficam em `docs/estudio/telas/fim-jogado-vitoria.png`,
`docs/estudio/telas/fim-jogado-derrota.png` e `docs/estudio/telas/fim-jogado-vitoria-grande.png`.

O que a tela mostra bate com a suíte, número por número: mesma fase, mesmo tipo, mesmo motivo. O
turno da HUD sai sempre um à frente do turno que a simulação fechou (131 contra 130, 176 contra 175
e 90 contra 89), porque o contador da barra mostra o turno aberto, não o último fechado.

A vitória mostra `Ciência 14 de 14` e `Cultura 0 de 1`; a derrota mostra `Ciência 12 de 14`. O
Legado sai 2033 a 992 na vitória e 1230 a 1821 na derrota: os dois lados aparecem, com o nome do povo
do jogador trocado por "Você" só na frase da vitória, como o painel promete.

Na partida de seis donos a HUD da barra superior mostra `TURNO 90/300`, e o painel mostra `Você
venceu por ciência: completou a meta de 14 tecnologias da árvore de 48`, `Legado você 1822 · outro
povo 591`, `Ciência 14 de 14 · Cultura 5 de 5`. O placar dos rivais no canto direito mostra três
deles (`Roma`, `Egito`, `Estados Unidos`): é o que cabe na faixa, não o total de donos.

Um detalhe da captura que parece defeito e não é: o cartão de pesquisa diz "Nenhuma pesquisa
escolhida / Sem pesquisa, a ciência não se acumula", e a partida venceu por ciência. A explicação é
que na captura a IA joga pelo jogador pelo `jogar_rival_de(0)`, que escolhe pesquisa dentro da
simulação; o cartão da HUD mostra a pesquisa *do jogador de verdade*, que ninguém escolheu porque
não havia teclado. Numa partida com alguém no teclado o cartão mostra a escolha. Quem quiser a
captura perfeita escolhe a pesquisa pelo caminho da HUD antes de virar o turno.

## 6. Uma armadilha da captura, para quem repetir

Jogar a partida inteira dentro da cena grava o autosave todo turno em `user://autosave.json`, que é o
arquivo do jogador de verdade. Antes das duas capturas, os seis arquivos `*.json*` de
`%APPDATA%\Godot\app_userdata\Civ Proto` foram copiados para `build/save_backup` e devolvidos depois,
byte por byte. Quem repetir o roteiro precisa fazer a mesma coisa, ou perde o jogo em andamento.

## 7. O save no meio, provado

A lacuna que faltava era o F5 e o F9 no meio da partida: a suíte jogava do turno 1 ao fim numa sessão
só, sem passar pelo arquivo. O bloco novo salva a partida no turno 41 pelo mesmo `SalvarScript` que o
`main` usa, lê de volta, monta um `Jogo` novo pelo `carregar_retrato` e continua as duas partidas, a
que nunca parou e a que foi salva, até o fim.

O que ele confere, em ordem: a partida chega ao turno 41; o retrato grava (`gravar` devolve `ok`); o
arquivo lê de volta (`ler` devolve `ok`); passa na `conferir` do próprio save; o `carregar_retrato`
devolve verdadeiro num `Jogo` novo; o turno, a semente e o tamanho do mapa voltam iguais; e a
`assinatura()` no instante do save sai idêntica à da partida que nunca parou, 5.340 caracteres. A
assinatura cobre mapa, ouro, ciência e cultura de cada dono, políticas, doutrinas, era dourada, grandes
pessoas, tecnologias, melhorias, cidades, unidades e acampamentos: é o estado inteiro num texto só.

Depois as duas partidas seguem para o fim. As duas terminam em vitória no mesmo turno relativo (90
turnos depois do save, 130 no total), com o mesmo motivo e o mesmo vencedor. O arquivo da prova é
`user://teste_save_no_meio.json`, um nome que ninguém mais usa, e é apagado no fim: o `partida.json` do
dono não é tocado (os seis arquivos dele saíram byte por byte iguais à cópia de `build/save_backup`
depois da rodada).

**O que não volta igual, e é achado de verdade:** a lista de eventos ganha 3 ou 4 entradas repetidas
depois de carregar. Na partida de 106 turnos da sonda, a carregada terminou com 690 eventos contra 687
da que nunca parou; as quatro a mais foram três avisos de teto de unidades ("Teto de unidades em Rio de
Janeiro: 12 de 12") e uma linha de missão de cidade-estado ("Missão de Genebra cumprida: +8 de
influência"), todos no turno seguinte ao save, e uma entrada da partida sem parar não apareceu na
carregada. A causa é a memória do aviso já dado: a simulação avisa quando a condição vira, e essa
memória não vai no retrato, então carregar faz o jogo avisar de novo. O placar, o mapa, as peças e o
fim saem iguais (provado pela assinatura sem o contador `eventos=`), e o aviso repetido não é notícia
velha na tela, porque o `main` marca tudo que veio no arquivo como já visto ao carregar
(`eventos_vistos = jogo.eventos.size()`): o jogador vê o aviso repetido do turno novo, não os 197
antigos.

Fechar isso é guardar a marca de "já avisei" no retrato (teto de unidades por cidade e missão de
cidade-estado por casa), o que muda o formato do save. Fica anotado como ressalva para o dono decidir,
não foi mexido nesta rodada.

**Resolvido em 15/12/2026:** o save passou à versão 7 e guarda as duas marcas (motivo de cidade
travada e casas de missão já conectadas); a suíte nova `tools/teste_avisos_salvos.gd` prova a ida e
volta com 64 provas, e o save da versão 6 continua aceito. O detalhe está na [nota 104](104-o-que-faltava-depois-da-1-2-0.md).

## 8. O que a suíte não cobre

- o jogador é a IA: a prova não passa por clique, tecla ou menu;
- o save pelo menu: o bloco novo chama `SalvarScript` direto, não o F5 e o F9 da cena;
- tempo de parede: a suíte prova regra, não p95 (o custo do turno tem prova própria, nota 97).

## 9. Números da árvore

- 51 suítes e **15.377 provas com 0 falhas** (eram 50 e 15.297 na rodada 78);
- `--autotest` com 901 provas ok e 0 falhas;
- portão 5 (`validar.cmd`) com 0 avisos;
- suíte nova: 80 provas em 30 s.
