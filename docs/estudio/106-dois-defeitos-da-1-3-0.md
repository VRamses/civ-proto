# 106. Os dois defeitos da 1.3.0: o cartão da partida nova e a entrada da cortina

**Data:** 15/12/2026, à noite.
**Pedido do dono:** "A interface está quebrada." e, no mesmo turno, "quando eu clico em 'Começar',
o mapa é mostrado por 1s antes de voltar para a tela de carregamento. Corrija, por favor."
**O que este documento cobre:** os dois defeitos da release 1.3.0, a causa de cada um, a correção,
as medidas antes e depois e as provas. Quando esta nota foi escrita, a 1.3.0 era a versão publicada;
a 1.3.1 saiu depois, com as duas correções, na
[nota 107](107-a-release-da-versao-1-3-1.md). A instalação do dono não seguia na 1.1.0: o atalho
aponta para `build\CivProto.exe`; a correção dessa suposição também está na nota 107.

## 1. O cartão da partida nova: o bloco de dificuldade em cima das nações

O print do dono mostra o cartão de "Partida nova" com as nove linhas de nação chegando até o fim e
o bloco "DIFICULDADE DO OPONENTE" desenhado por cima delas. O rótulo cobria "Maias", os botões
Branda, Normal e Dura cobriam "Portugal" e "Roma", e a nota de duas linhas terminava em cima da
última linha.

A causa era geométrica. O cartão tinha 880 x 620 e o bloco de dificuldade foi posicionado no vão
que existia quando a lista tinha menos linhas, entre a sétima linha e o divisor:

| elemento | 1.3.0 | agora |
|---|---|---|
| cartão | 880 x 620 | 880 x 760 |
| nona linha de nação | y 460 a 500 | y 460 a 500, sem mudança |
| rótulo da dificuldade | y 394, altura 18 | y 514, altura 24 |
| botões da dificuldade | y 416, altura 32 | y 542, altura 32 |
| nota da dificuldade | y 454, altura 50 | y 580, altura 50 |
| divisor do rodapé | y 510 | y 646 |
| botões do rodapé | y 532, altura 44 | y 668, altura 44 |
| dica de teclado | y 586, altura 18 | y 722, altura 18 |

As nove linhas de nação já eram nove na 1.3.0; o bloco de dificuldade é que continuava na conta de
sete. Na conta nova, a nona linha termina em 500, o rótulo começa 14 px abaixo, o bloco termina em
630 e ainda sobram 16 px até o divisor em 646. A altura de 24 do rótulo não é folga: a fonte do tema
pede 23 px de altura mínima e a caixa de 18 era esticada pelo motor, o que fazia o rótulo invadir
os botões por 1 px na primeira tentativa da correção. O rótulo passou a ter 24 px e alinhamento
vertical central.

A altura de 760 cabe na altura lógica mínima de 780 usada por `scripts/ui/escala.gd`; o cartão é
fechado, com 34 px de margem interna em cada lado, e não depende da resolução. Em 3440 x 1440 o
conteúdo lógico fica em 1.887,95 x 790,30, com `content_scale_factor` 1,14, e o cartão cabe inteiro.

**Prova geométrica.** `tools/teste_escolha.gd` ganhou 24 provas de encaixe antes das provas de
conteúdo: cada linha de nação, o rótulo, os botões, a nota, o divisor, o rodapé e a dica são medidos
contra o cartão e entre si, inclusive a altura real do rótulo. A suíte fechou em **344 provas e 0
falhas**. O print novo é `build/partida_nova_depois_3440.png`, 3440 x 1440, com as nove linhas
visíveis, o bloco de dificuldade abaixo delas e nada desenhado por cima de nada.

## 2. O Começar: o mapa aparecia atrás da cortina

O segundo defeito tinha duas causas no mesmo caminho:

1. `scripts/ui/carregamento.gd` entrava em fade a partir de alfa 0. Enquanto o quadro congelava em
   `_reiniciar_partida()`, a cortina ainda estava em alfa 0,17 e o mapa antigo ficava visível.
2. `_comecar_partida_nova()` chamava `_carregar_o_mundo()`, que já fazia `_reiniciar_partida()`, e
   repetia o reset e o tutorial no fim. Eram dois quadros pesados, um antes e outro depois de a
   cortina aparecer; o segundo fazia a tela de carregamento voltar depois de o mapa já ter aparecido.

A correção tirou o fade de entrada e a duplicação:

- A cortina nasce opaca: `mostrar()` aplica alfa 1,0 e a árvore é montada no mesmo quadro, sem
  transparência. A saída continua com 0,18 s de fade e os tempos mínimo de 0,6 s e máximo de 2,4 s
  não mudaram.
- `_comecar_partida_nova()` só fecha a tela de partida nova e chama `_carregar_o_mundo()`. O único
  reset é o de `_carregar_o_mundo()`, seguido de `mostrar()` e da espera por `pronto_para_sair()`.

A sonda `build/sonda_cortina.gd` abre a tela pelo mesmo caminho do título, clica no Começar de
verdade e mede o alfa e o tempo de cada quadro. Os logs ficaram em `build/sonda_cortina_antes.log`
e `build/sonda_cortina_depois.log`:

| medida | antes | depois |
|---|---|---|
| alfa no clique | 0,00 | 1,00 |
| primeiro quadro pesado | 2.124 ms com alfa 0,17 | 1.713 ms com alfa 1,00 |
| segundo quadro pesado | 1.706 ms, depois do mapa já ter aparecido | não existe |
| total até a cortina sair | 4.323 ms em 76 quadros | 2.329 ms em 102 quadros |
| alfa durante o trabalho pesado | 0,17 a 0,19 | 1,00 |

Depois da correção, o clique já mostra a cortina opaca, o quadro de 1.713 ms passa coberto, a
cortina fica em alfa 1,00 até o quadro 71 e só então começa o fade de saída, que termina no quadro
102. O mapa antigo não aparece em nenhum quadro.

**Provas de regressão.** O `--autotest` passou a exigir alfa maior ou igual a 0,999 no primeiro
quadro em que a cortina aparece depois do clique em Começar, e fechou em **1.008 provas e 0
falhas**. `tools/prova_musica_jogo.gd` confere o mesmo no caminho da cena principal, no quadro em que
`_carregar_o_mundo()` começa, e fechou em **37 provas e 0 falhas**. Sem a correção, o primeiro
desses pontos mede alfa perto de 0,17 e o segundo mede 0,0.

## 3. O que mudou no código

| arquivo | mudança |
|---|---|
| `scripts/ui/escolha_de_partida.gd` | cartão 880 x 760; bloco de dificuldade em y 514 a 630; rodapé e dica rebaixados; getters de prova |
| `scripts/ui/carregamento.gd` | entrada opaca, sem fade; `alfa_atual()` para as provas |
| `scripts/main.gd` | `_comecar_partida_nova()` sem o reset duplicado; prova de alfa no autoteste |
| `tools/teste_escolha.gd` | 24 provas de encaixe geométrico, total de 344 |
| `tools/prova_musica_jogo.gd` | prova do alfa inicial da cortina, total de 37 |
| `docs/estudio/36-interface-estado.md` | seção da tela de carregamento atualizada |

## 4. Portões

A bateria inteira (`tools/portoes.ps1`) rodou depois das correções, com APPDATA isolado em
`build/appdata_portoes_fix` e logs próprios em `build/portoes_logs_fix/`, sem sobrescrever os logs
da release 1.3.0 em `build/portoes_logs/`. O espelho está em `build/portoes_fix.txt`. Os oito
portões passaram: as suítes fecharam **15.896 provas e 0 falhas** (eram 15.872 na 1.3.0, mais as 24
de encaixe do cartão), o autoteste fechou **1.008 provas e 0 falhas**, e as checagens de referências,
fontes, travessões, silhuetas e dados validaram sem apontamento. A rodada terminou com
`RESULTADO: ok`.

Naquele turno, nenhum save foi migrado ou apagado, e a versão do jogo não mudou: continuava 1.3.0 na
árvore. O zip da 1.3.0 no servidor era o anterior, sem estas correções. Para o dono receber as duas
correções era preciso gerar e publicar uma build nova; isso foi feito depois, com a 1.3.1, na
[nota 107](107-a-release-da-versao-1-3-1.md).
