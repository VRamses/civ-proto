# 98 - A partida inteira até o painel de fim

> `main`, Godot `4.7.2.stable.official.ed1daf0bf`, 14/12/2026, madrugada. Rodada seguinte à
> [97](97-a-lista-de-producao-sai-pronta-por-dono.md). A lista de lacunas conhecidas do jogo tinha
> uma linha que nenhuma prova cobria: a partida inteira, do turno 1 ao painel de fim, até a vitória
> e até a derrota. O painel de fim já era provado, mas com o estado do fim montado à mão. Agora uma
> suíte joga duas partidas de verdade, com a IA comandando os dois lados, e as duas telas de fim
> saem de partidas jogadas dentro da cena do jogo, em `2560x1440`.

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

## 2. As duas partidas, medidas

`tools/teste_partida_completa.gd`, 41 provas, 13 s sem tela, registrada em `rodar_testes.cmd`
(51 suítes). Duas partidas de 24x18, semente fixa, com a IA no lugar do jogador:

| Semente | Turnos | Fim | Tipo | Vencedor | Motivo da simulação |
|---|---|---|---|---|---|
| 7 | 130 | vitória | ciência | dono 0 (`Brasil`) | completou a meta de 14 tecnologias da árvore de 48 |
| 20261215 | 175 | derrota | ciência | dono 1 (`Roma`) | completou a meta de 14 tecnologias da árvore de 48 |

O motor da prova é `_jogar_ate_o_fim`: em cada turno, `jogar_rival_de(0)` dá ao dono do jogador a
mesma lista de comandos que a IA dos rivais recebe, e o turno roda inteiro por `avancar_turno()`,
que é a chamada por trás do `{"tipo": "turno"}` do botão de próximo turno. A partida termina pela
regra de verdade: `fase` sai de `jogando` sozinha, no turno em que a meta é batida, sem ninguém
montar o estado final.

## 3. As 41 provas

- vitória (19): a partida inicia no mapa 24x18, termina em `vitoria` no turno 130, `estado_partida()`
  devolve a mesma fase que o turno fechou, quem venceu é o dono 0, o tipo é `ciencia`, o motivo fala
  de ciência e das tecnologias da meta, o motivo começa com o nome do povo do jogador, o fim chega
  antes dos 300 turnos, a partida durou mais de 20 turnos, o jogador deu ordem em pelo menos metade
  dos turnos, o painel abre, o título é "Vitória" na cor de vitória, o texto começa com "Você
  venceu", o texto não guarda o nome do povo do jogador, e as linhas de Legado, Ciência e Cultura
  aparecem.
- derrota (15): as mesmas conferências do outro lado, com vencedor diferente de 0, título "Derrota"
  na cor de derrota, texto sem "Você venceu" e com o nome de quem venceu.
- determinismo (4): a mesma semente jogada duas vezes termina na mesma fase, no mesmo turno, com o
  mesmo motivo e a mesma `assinatura()` de estado.
- painel reaberto (2): esconder e reabrir o painel devolve o mesmo título e o mesmo texto.
- HUD na árvore (1).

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

As duas imagens saem de partidas jogadas na cena inteira, não da simulação solta.
`build/captura_fim_jogado.gd` (fora do git) instancia `scripts/main.gd`, fecha a tela de título,
monta a partida pelo `_montar_partida` do jogo, reinicia com a semente pedida por
`_reiniciar_partida`, e vira o turno pelo `_next_turn`, que é o caminho da tecla N. As ordens do
jogador entram pelo `jogar_rival_de(0)`, como na suíte. Quando `partida_encerrada` fica verdadeiro, o
script espera o painel assentar e tira a imagem do viewport, `2560x1440`.

![Painel de vitória](telas/fim-jogado-vitoria-painel.png)

![Painel de derrota](telas/fim-jogado-derrota-painel.png)

As imagens inteiras ficam em `docs/estudio/telas/fim-jogado-vitoria.png` e
`docs/estudio/telas/fim-jogado-derrota.png`.

O que a tela mostra bate com a suíte, número por número: mesma fase, mesmo tipo, mesmo motivo. O
turno da HUD sai sempre um à frente do turno que a simulação fechou (131 contra 130, e 176 contra
175), porque o contador da barra mostra o turno aberto, não o último fechado.

A vitória mostra `Ciência 14 de 14` e `Cultura 0 de 1`; a derrota mostra `Ciência 12 de 14`. O
Legado sai 2033 a 992 na vitória e 1230 a 1821 na derrota: os dois lados aparecem, com o nome do povo
do jogador trocado por "Você" só na frase da vitória, como o painel promete.

## 6. Uma armadilha da captura, para quem repetir

Jogar a partida inteira dentro da cena grava o autosave todo turno em `user://autosave.json`, que é o
arquivo do jogador de verdade. Antes das duas capturas, os seis arquivos `*.json*` de
`%APPDATA%\Godot\app_userdata\Civ Proto` foram copiados para `build/save_backup` e devolvidos depois,
byte por byte. Quem repetir o roteiro precisa fazer a mesma coisa, ou perde o jogo em andamento.

## 7. O que a suíte não cobre

- dois donos e mapa 24x18, não os seis donos do mapa grande;
- o jogador é a IA: a prova não passa por clique, tecla ou menu;
- nenhum save no meio: a partida inteira roda numa sessão só, sem F5 e sem continuar;
- tempo de parede: a suíte prova regra, não p95 (o custo do turno tem prova própria, nota 97).

## 8. Números da árvore

- 51 suítes e **15.338 provas com 0 falhas** (eram 50 e 15.297 na rodada 78);
- `--autotest` com 901 provas ok e 0 falhas;
- portão 5 (`validar.cmd`) com 0 avisos;
- suíte nova: 41 provas em 13 s.
