# 101 - As doze frentes dos feedbacks do amigo

> Godot `4.7.2.stable.official.ed1daf0bf`, 15/12/2026, 01h30. O dono
> mandou atacar as doze frentes do [doc 100](100-feedbacks-do-amigo.md) e disse
> «Estou indo para a academia. Defina uma meta. Ataque tudo, crie subagentes e os orquestre».
> A meta ficou sendo fechar as doze com prova de suíte, tela, teclado e os oito portões, sem
> release e sem tocar nos itens reservados. O commit das frentes é `d5865f1`, no `origin/main`.
> As duas ressalvas novas que o dono trouxe às 23h21 estão só registradas no
> [doc 102](102-ataque-e-numeros-na-rota.md); nada delas foi executado.
>
> **Atualização em 15/12/2026:** o dono autorizou a execução das duas ressalvas («Prossiga com o
> qe falta. Defina uma meta»). A rodada 88 fez as duas; o código e a tabela de estado são o commit
> `6f6b29f`, no `origin/main`, e o relatório está no [doc 102](102-ataque-e-numeros-na-rota.md) e na
> rodada 88 do [07-testes](07-testes.md). As seções 6 e 7 continuam sendo o retrato da rodada 87.

## 1. O pedido e o combinado

As doze frentes saíram de três áudios do amigo e de um pedido de WASD na mesma conversa. O dono
respondeu «MEU DEUS SIM» ao WASD, e depois deu autorização para atacar tudo. Onde o doc 100 dizia
«depende do dono», o lead decidiu e registrou a decisão na seção 4.

O que não mudou, por combinação com o dono: o cartão único no canto inferior direito a 360 px, a
prévia de combate dentro do cartão, o formato do save, o desgaste de guerra e os preços da paz. A
1.1.0 publicada continua a mesma; esta rodada não gera release.

## 2. Como foi medido

- **Suíte:** 51 suítes, **15.654 provas, 0 falhas**; eram 15.535 na rodada anterior, 119 a mais.
  `build\portoes_logs\1-suites.log`.
- **Autoteste de janela:** `--autotest` com **980 provas ok, 0 falhas**; eram 919, 61 a mais.
  `build\autotest_fatia7.log` e `build\portoes_logs\3-autoteste.log`.
- **Estado:** 200 turnos, 20 pontos de controle, 20 iguais, 0 divergentes; p50 67,88 ms, p95 85,24
  ms, max 114,32 ms. `build\estado_portao.txt`.
- **Portões:** os oito com `RESULTADO: ok`; o de refs varreu 130 arquivos, o de travessões 402
  arquivos (0 travessão, 1 isento), o de silhuetas 14 peças (0 falha, 1 na faixa de alerta), e o
  validador terminou com `RESULTADO: ok, 0 aviso(s)`. `build\portoes_fatia7_final.log`.
- **Tela:** `build\captura_fatia7.gd` abre a cena em janela de 1600 x 900, semente 7, e grava 22
  imagens em `build\fatia7-depois\`. O log é `build\captura_fatia7_depois.log`.
- **Teclado:** `build\teclado_fatia7.gd` aperta teclas pelo caminho do jogador; **24 provas, 0
  falhas**, `build\teclado_fatia7.log`.
- **Saves do dono:** as sondas de janela rodam a cena de verdade e gravam o autosave; antes de cada
  uma os sete arquivos de `user://` foram copiados e depois restaurados de
  `build\save_backup_fatia7_agora`, com sha256 conferido. Iguais ao backup no fim.

## 3. As doze frentes

| # | O que o jogador vê | Prova |
|---|---|---|
| 1 | Ao virar o turno, a cidade sem fila entra na pilha: «1 cidade sua está sem produção»; o aviso some quando a cidade ganha fila | `PASSO 12` do teclado; `fatia7-cidade-sem-fila.png`; `fatia7-turno-roteada.png` |
| 2 | Cada um dos 35 edifícios tem descrição na lista de produção e na dica; o painel da cidade explica a felicidade na linha própria | `fatia7-cidade-edificio.png`, `fatia7-felicidade-dica.png`; `teste_conteudo` 61 provas; `teste_painel_cidade` 162 |
| 3 | O painel da cidade lista as casas que rendem e mostra a conta do rendimento, sem mudar a escolha automática | `fatia7-cidade-casas.png`; `teste_painel_cidade` 162; `teste_territorio` 59 |
| 4 | O botão de turno escreve «N podem agir · Próximo turno N» e não conta unidade com rota longa | `PASSO 10` e `PASSO 11`; `fatia7-turno-armado.png`, `fatia7-turno-roteada.png` |
| 5 | Toda unidade tem um disco de dono no chão, jogador e IA; o anel de gasto continua só nas do jogador | `fatia7-dono-unidades.png`; `PASSO 13` (marca nos dois donos, anel só no jogador); `captura_fatia7_depois.log`: `marca_jogador=true marca_rival=true anel_gasto_jogador=presente anel_gasto_rival=ausente` |
| 6 | Unidade que pode atacar selecionada acende anéis vermelhos nas casas ao alcance | `fatia7-alcance.png`; `PASSO 14`; `captura_fatia7_depois.log`: `aneis_visiveis=18` para o arqueiro de alcance 2 |
| 7 | A Nave Espacial não entra na fila antes da era Industrial, mesmo com as tecnologias antigas concluídas | `fatia7-nave-classica.png`, `fatia7-nave-industrial.png`; `PASSO 15`; `teste_vitoria` 368 |
| 8 | O rival a um passo de vencer gera aviso com nome, o que falta e «Abra a aba Vitória.»; a aba Vitória mostra a corrida | `fatia7-vitoria-aviso.png`, `fatia7-vitoria-aba.png`; `PASSO 18`, `PASSO 20` a `PASSO 22`; `teste_vitoria` 368 |
| 9 | O batedor da IA não ataca e a IA mantém no máximo um batedor por plano; cidade ameaçada produz tropa de verdade | `fatia7-batedor.png`; `PASSO 16`; `teste_ia` 289 |
| 10 | A árvore de tecnologias destaca a cadeia inteira do nó e separa as arestas em canais próprios | `fatia7-tec-cadeia.png`, `fatia7-tec-duas-arestas.png`; `teste_pesquisa` 224 |
| 11 | A diplomacia mostra o líder na linha principal e o povo na placa; o dado não mudou | `fatia7-diplomacia.png`; `PASSO 17`; `teste_diplomacia` 1.298 |
| 12 | Setas e WASD movem a câmera; A e D segurados fazem pan, o toque curto mantém Atacar e Diplomacia; painel aberto bloqueia o pan | `PASSO 1` a `PASSO 9`; `fatia7-pan-antes.png`, `fatia7-pan-depois.png`; `fatia7-atalhos.png`; `teste_acessibilidade` 984 |

## 4. Decisões do lead

1. **Cidade sem produção (item 1):** aviso na pilha do fim do turno, depois da checagem de fim de
   partida, com o texto «1 cidade sua está sem produção»; o aviso não leva a câmera nem abre a
   cidade. A marca âmbar no mapa continua a mesma. Menos intrusivo que uma aba fixa.
2. **Felicidade e edifícios (item 2):** descrição de uma linha por edifício no próprio dado
   (`descricao` em `data/sim/edificios.json`, declarada no esquema v2) e dica na linha da cidade;
   a linha de felicidade continua abrindo a conta no tooltip. O monumento agora diz que dá cultura e
   nenhuma felicidade.
3. **A conta da produção (item 3):** só explicação. A escolha continua automática; o painel mostra
   as casas que entram na conta e o rendimento delas. Abrir escolha de casa por população mudaria a
   simulação e pediria rebaseline de balanceamento, o que não cabe nesta rodada.
4. **«Sem ordem» (item 4):** a palavra virou «podem agir», e unidade com rota não entra na conta,
   mesmo que ainda tenha movimento. O caso da rota que para no meio do turno está coberto: quem tem
   ordem dada não é pendência.
5. **Dono no mapa (item 5):** um disco `MarcaDeDono` em toda unidade, jogador e IA, inclusive na
   cápsula de reserva; o anel de gasto continua exclusivo do jogador. O disco é filho da peça, então
   acompanha a unidade e some com ela. O teste procura `MarcaDeDono` dentro de `unidades_view`, não
   por nome `Unidade<id>`: peça rival não tem esse nó.
6. **Alcance de ataque (item 6):** anéis vermelhos nas casas ao alcance quando a unidade que pode
   atacar está selecionada, mais a prévia do alvo que já existia. O alcance de movimento não ganhou
   realce novo. A sonda lê os anéis visíveis de `aneis_de_alcance`: 18 casas para alcance 2.
7. **Nave espacial (item 7):** portão de era Industrial no `jogo.gd`, sem mudar custo nem o modelo.
   A corrida espacial e as corridas de cultura continuam resolvendo normalmente quando a era chega.
8. **Aviso de vitória iminente (item 8):** o critério estrito foi apertado depois de a sonda achar
   ruído. Dominação só acende com até duas peças faltando e o rival tendo mais peças no mapa do que
   todos os adversários somados; ciência por construção só na última obra; ciência legada até duas
   tecnologias; cultura legada a partir de 80% da meta; cultura de influência só no último rival
   dominado ou com a Utopia erguida; com todos os rivais dominados, só quando a Utopia está em
   produção. Um aviso por turno, deduplicado por rival e tipo, sem gravar no save. O retrato de três
   jogadores ganhou `rivais_para_dominar`; a partida de dois continua com 1.
9. **Guerra e batedor (item 9):** o aviso de declaração de guerra já existia e já tinha prova em
   `teste_eventos`; não foi criado código novo de aviso. O trabalho foi só de conduta da IA: batedor
   da IA não recebe ordem de ataque e a IA limita a um batedor por plano, contando fila, unidade viva
   e sucessor. Cidade ameaçada passa a produzir tropa de verdade. O batedor do jogador continua
   podendo atacar; a restrição é da IA, não do motor.
10. **Árvore de tecnologias (item 10):** destaque da cadeia inteira do nó, nós e arestas, com as
    arestas distribuídas em canais próprios para não se sobreporem. Não ficou só na aresta.
11. **Nome do líder (item 11):** correção só de tela. A linha principal do cartão e a placa do
    retrato mostram o líder; o povo aparece na linha de baixo. `lideres.json` não mudou.
12. **Câmera e teclado (item 12):** setas e WASD movem a câmera; W e S andam direto; A e D andam
    quando segurados além de 0,18 s e disparam Atacar e Diplomacia no toque curto. O comando de A/D
    só é suprimido quando um campo de texto tem foco; o pan por WASD e setas continua suprimido
    sempre que um painel usa as setas. O F1 anuncia os dois grupos.
13. **Tab e a aba Vitória:** com o mapa livre e sem foco de teclado, o Tab entra pelo primeiro
    controle do HUD, a aba Vitória. O Godot não escolhe o primeiro controle quando não há foco
    anterior; foi preciso um `focar_controle_inicial()` em `telas.gd` e um ramo de Tab em
    `_unhandled_input`. Painéis e campos de texto seguem com o Tab próprio. O caminho foi provado
    no teclado: `tentativas=1 foco=Vitoria`, Enter abre «RUMO À VITÓRIA» e Enter fecha.

## 5. Números e rebaseline

- 51 suítes, **15.654 provas, 0 falhas** (antes 15.535; +119).
- `--autotest`: **980 provas, 0 falhas** (antes 919; +61).
- Estado: 20 de 20 pontos iguais, 0 divergente; p50 67,88 ms, p95 85,24 ms, max 114,32 ms. O p95
  ficou dentro da variação das rodadas anteriores; não houve mudança de simulação que mexa no
  custo do turno.
- Oito portões `RESULTADO: ok`; validador com 0 aviso.
- Nenhum save do dono alterado ao fim; backup e hashes em `build\save_backup_fatia7_agora`.

## 6. O que ficou de fora

- Os itens reservados ao dono: cartão único a 360 px, prévia de combate dentro do cartão, formato do
  save, desgaste de guerra e preços da paz.
- Os itens 13 e 14, registrados no doc 102: ataque encerrar o turno da unidade e números de turno
  na rota longa. Não foram executados.
- O alcance de movimento não ganhou realce; o item 6 entregue é o alcance de ataque.
- O caso de três ou mais jogadores no aviso de vitória está coberto por retrato e por prova de
  unidade, não por uma partida longa gravada.
- A release continua a 1.1.0; nenhum exe, zip ou servidor foi mexido.

## 7. Próximo passo do dono

1. Jogar a build e conferir os itens 1 a 6 no fluxo normal: cidade sem fila, descrição dos
   edifícios, conta das casas, botão de turno, disco de dono e anéis de alcance.
2. Conferir o aviso de vitória iminente e a aba Vitória, e o nome do líder na diplomacia.
3. Dizer se o critério do aviso de vitória está bom ou se quer mais cedo ou mais tarde.
4. Quando quiser, autorizar os itens 13 e 14 do doc 102.
