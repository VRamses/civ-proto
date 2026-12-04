# Revisao de telas: o cartao de diplomacia

Revisão de uma tela, com o pedido do dono do projeto nas palavras dele: "As telas não estão legais.
Duvido que um UX designer sênior aprovaria isso". A frase é a hipótese deste documento, e o método é
o da skill declutter: medir a captura, comparar com as regras de UX por nome, dar conceito, rubricar
de 0 a 50 e listar o que fica para depois. A tela escolhida é o cartão de diplomacia, o que abre com
D. O resultado, adiantado: 22 de 50, reprovada no critério de conteúdo honesto, com 14 achados
medidos e um conceito que aproveita o que o modelo já guarda.

## 1. O que foi olhado

**A tela.** Uma: o cartão de diplomacia, aberto pela tecla D, com o líder `forjador_do_vale`
(Inglaterra, Vitória, a Rainha do Império) e a opinião em 49 de 100 (neutro). Título, lista de
motivos, promessa, tratado/guerra/segredo, 6 botões de ação e o rodapé.

**A captura.** `build/antes-diplomacia.png`, 1600 x 900, 167.107 bytes, gravada em 03/12/2026 às
21:02:07, sha256 `923E238D8D0CC41B0162893A830F9B32A481E46163B10CBE2FDD99EAEB547D59`. Conferi às
21h14 que o arquivo não mudou desde a gravação e que o `git status` só tinha `scripts/hud.gd` e
`tools/teste_acessibilidade.gd` modificados, este segundo por trabalho em andamento na suíte de
acessibilidade. A captura é, portanto, do estado do commit `ccfdf2b`.

**O código de referência.** `scripts/hud.gd` com 3607 linhas nesse commit, `scripts/main.gd`,
`scripts/sim/diplomacia.gd`, `scripts/ui/tokens.gd` e `data/sim/lideres.json`. Às 21h20 o agente
`dossie` já tinha `scripts/hud.gd` em 3628 linhas e, às 21h26, `scripts/ui/tokens.gd` também
aparecia modificado, reescrevendo o cartão: os números de linha deste documento são do commit
`ccfdf2b` e podem ter andado. A prova do antes não anda, porque é o PNG.

**A medição.** Duas ferramentas que já existiam em `build/`: `medir_diplomacia.py` (73 linhas), que
devolve o retângulo do cartão, as faixas de conteúdo e os preenchimentos, e `contraste_hud.py` (39
linhas), que compara as tintas do HUD com o fundo do cartão. Não escrevi script novo. As razões de
contraste que não estavam nas duas saídas foram calculadas com a fórmula do WCAG 4.5 sobre os pixels
que elas devolvem: luminância relativa e razão entre a tinta e o fundo, texto normal em 4,5:1, texto
grande e peça de interface em 3:1.

**A resolução.** 1600 x 900 fixos, sem escala, jogo de desktop. É a única resolução que existe no
projeto (`project.godot`, `viewport_width` 1600, `viewport_height` 900, sem `stretch`).

**O que não foi olhado, e o que isso proíbe:**

- As outras 16 telas do inventário (`docs/estudio/36-interface-estado.md:60-90`). Esta revisão mede 1
  de 17 e não autoriza nenhuma afirmação sobre as demais.
- O estado de erro e de aviso deste cartão. O rótulo de aviso existe (`scripts/hud.gd:2202-2208`),
  mas não há captura dele nesta rodada.
- Outra resolução ou janela redimensionada. Não testei, e o projeto é 1600 x 900 fixo.
- Texto em inglês no jogo. A tela está em português e eu não conferi o resto.
- Jogo de verdade com mouse e teclado: hover, foco, clique, tempo de resposta, som, dica flutuante.
  A captura é estática e, nela, as dicas flutuantes estão desligadas de propósito
  (`scripts/hud.gd:2322-2323`). O que dependia disso não virou achado.
- Os outros 7 líderes. Só o cartão de `forjador_do_vale` aparece na captura.

**Consequência de escopo.** Todo número aqui vale para esta captura, deste cartão, neste estado. Onde
o problema é de componente compartilhado, digo que é e cito o documento que o define; não estendo a
medição às telas que não vi.

## 2. Achados

Quatorze achados, ordenados por impacto. "Impede" é o que faz a tela não embarcar, "confunde" é o que
faz o jogador ler errado, "acabamento" é o que faz a tela parecer inacabada. A coluna do número só
tem medida: pixel da captura, linha do código ou conta de contraste. Nenhuma estimativa.

| # | Impacto | Achado | Número medido | Regra de UX | Arquivo:linha | Conserto |
|---|---|---|---|---|---|---|
| 1 | impede | Vão morto no meio do cartão | 121 px entre a última lembrança e o rótulo "Promessa"; 5 das 8 vagas reservadas vazias | Uma régua de espaço | `scripts/hud.gd:2122` e `:155-157` | o bloco mede o conteúdo; promessa sobe 100 px |
| 2 | impede | Texto do botão apagado ilegível | 2,36:1 (AA pede 4,5:1), em 2 dos 6 botões e nos 2 motivos das ações apagadas | Contraste | `scripts/hud.gd:3537` sobre `:3479` | sem o fade, FRACO mede 5,09:1 |
| 3 | impede | Guerra em 1 clique, sem confirmação e sem volta | 1 clique; 0 comandos de paz; 3 menções a "paz", 0 executáveis | Toda ação responde | `scripts/hud.gd:2181`, `scripts/sim/diplomacia.gd:463` | confirmação na linha; tirar "Faça a paz primeiro" |
| 4 | impede | A promessa vende aço que o modelo não paga | 1 dos 8 líderes; 0 recursos pagos; 1 efeito, +12 de opinião | Conteúdo honesto | `data/sim/lideres.json:124`, `scripts/sim/diplomacia.gd:44`, `:520-523` | a promessa só pede condição, ou o modelo paga |
| 5 | confunde | A "memória" não é memória | 3 de 3 linhas carimbadas com o turno de agora; 0 de 3 são lembranças | Conteúdo honesto | `scripts/sim/diplomacia.gd:344`, `:357-358`, `scripts/hud.gd:2322` | separar "o que ela acha agora" de "o que ela anotou" |
| 6 | confunde | Opinião sem régua | 1 número e 1 palavra; 4 limiares só no código; 49 está a 9 pontos do tratado (40) e a 11 de cordial (60) | Efeito de isolamento | `scripts/hud.gd:2106`, `:2289-2290`, `scripts/sim/diplomacia.gd:109-118`, `:466` | régua de 0 a 100 com 4 marcas e agulha |
| 7 | confunde | 6 botões iguais, 3 duplas partidas | 6 peças de 250 x 40; 0 de 3 duplas por assunto adjacentes; 2 de 6 apagados | Perto é junto | `scripts/hud.gd:2164-2177` | 2 x 2 por assunto, guerra separada |
| 8 | confunde | "Recusar promessa" não recusa a proposta | 1 proposta pendente na tela; botão apagado com motivo que nega a proposta | O botão diz o que faz | `scripts/sim/diplomacia.gd:483-487` | recusar a proposta; o cancelamento ganha outro nome |
| 9 | confunde | "Ele" para uma rainha | 4 rótulos com pronome masculino visíveis; 2 de 8 líderes são mulheres; 0 campos de gênero | Uma voz no app inteiro | `scripts/hud.gd:2114`, `:2347`, `:2360`, `:2367` | concordância pelo gênero do líder |
| 10 | confunde | Identidade do líder em 14 px, em forma de lista | 14 px sob um título de 22 px; 2 vírgulas; 0 retratos; 8 eixos por líder e 0 leituras de eixo na tela | Hierarquia | `scripts/hud.gd:2099`, `:2285` | nome 22, civilização 13, monograma 56 |
| 11 | acabamento | 5 degraus de fonte, 1 fora da escala | 22, 18, 14, 13, 12; 3 rótulos em 14; 13 de 13 rótulos com número literal; TEXTO_3 (16) com 0 usos | Poucos pesos, e o certo para ler | `scripts/hud.gd:2095-2203`, `scripts/ui/tokens.gd:44-56` | 22, 16, 13 e 12 por token |
| 12 | acabamento | 21 vãos com 11 valores | 11 valores distintos (5, 6, 7, 8, 9, 10, 11, 14, 15, 16, 120) contra a escala de 6; 0 vãos de 12, 24 ou 32 | Uma régua de espaço | `scripts/hud.gd:145-162` | vãos de 8, 12, 16 e 24 |
| 13 | acabamento | Vermelho em 3 papéis, 2 deles abaixo do mínimo | rótulo da guerra 4,12:1; borda da guerra 1,32:1; o vermelho a 35% que o documento 38 fixou mede 1,68:1 | Contraste | `scripts/hud.gd:3503`, `docs/estudio/38-acoes-e-consistencia.md:146` | vermelho só em destruição; tinta clara a 5,80:1 |
| 14 | acabamento | A tecla mora dentro do rótulo | 1 botão com 2 teclas no texto; 7 peças de tecla com 0 usos em `scripts/`; 9 pontos no código escrevem tecla no rótulo | Botão parece botão; etiqueta não | `scripts/hud.gd:2187`, `scripts/ui/tokens.gd:127`, `docs/estudio/38-acoes-e-consistencia.md:527` | peça de tecla de 20 x 20 com texto 12 |

**Os quatro que impedem, por extenso.**

**2.1 O vão de 121 px.** O bloco de lembranças é um `Control` de 1152 x 160 (`scripts/hud.gd:2122`),
medida fixa de 8 linhas de 20 px, para no máximo 8 motivos (o modelo corta em 8,
`scripts/sim/diplomacia.gd:360-363`). Na captura há 3 linhas, de 60 px: as outras 5 vagas, 100 px,
ficam vazias. A última linha termina em y 250 e o texto "Promessa" começa em y 371. Não é respiro: é
espaço reservado que ninguém usa, e o efeito é que a única coisa com prazo no cartão, a proposta,
aparece 121 px abaixo do que a leitura pede. A regra "Uma régua de espaço" pede uma escala só; o
cartão tem 11 valores de vão e um deles é 120.

**2.2 O apagado a 2,36:1.** O botão desabilitado pinta o rótulo em `FRACO` (`scripts/hud.gd:3479`) e
depois aplica 50% de opacidade no controle inteiro (`scripts/hud.gd:3537`), o que é a mesma regra
que o documento 38 escreveu (`docs/estudio/38-acoes-e-consistencia.md:150`). O pixel composto do
rótulo é (94, 101, 110) sobre (38, 45, 52): 2,36:1. São os dois botões apagados e, pior, os dois
motivos que explicam por que a ação não existe (`scripts/hud.gd:2388-2389`), texto de 12 px. A suíte
de acessibilidade tem 402 provas verdes (`docs/estudio/36-interface-estado.md:503-505`) e o texto
continua ilegível porque a prova compara o token `FRACO` com o cartão, 5,29:1, e o fade entra
depois, por cima. Sem o fade, o mesmo `FRACO` sobre o fundo apagado mede 5,09:1. Na árvore de
trabalho, `tools/teste_acessibilidade.gd:764` já foi mudado para exigir `modulate.a == 1.0` e 4,5:1
no rótulo apagado; com `scripts/hud.gd:3537` ainda em 0,5, a prova nova só passa depois que o HUD
mudar. É o achado mais sistêmico dos catorze: o mesmo `_apagar_controle` é chamado 7 vezes em 5
telas de `scripts/hud.gd`.

**2.3 A guerra sem volta.** `_pedir_diplomacia` executa a ação no clique, sem confirmação
(`scripts/main.gd:1786-1809`). A permissão da guerra é sempre "sim" enquanto não se está em guerra
(`scripts/sim/diplomacia.gd:492-495`), e aplicá-la rompe o tratado, trava 20 turnos e liga `guerra =
true` (`:536-541`). Não há comando que desligue: procurei "paz" nos quatro arquivos da tela e achei
3 menções (hud.gd 1, diplomacia.gd 2), nenhuma executável. Uma delas é a recusa do tratado, que
manda fazer o que não existe: "Ele não assina tratado em guerra. Faça a paz primeiro."
(`scripts/sim/diplomacia.gd:463`). A regra "Erro diz o que houve e o que fazer" não se cumpre quando
o "o que fazer" não é um caminho. Depois da guerra, 4 das 6 ações ficam apagadas com motivo, e o
cartão vira um beco com um botão de fechar.

**2.4 A promessa que vende aço.** O texto da promessa do `forjador_do_vale` pede que o jogador não
deixe tropa na fronteira por 9 turnos e promete: "as minhas forjas fornecerão o aço da sua obra"
(`data/sim/lideres.json:124`). O modelo, ao cumprir, registra memória e soma +12 de opinião
(`scripts/sim/diplomacia.gd:44`, `:421-425`). Não existe aço, forja nem recurso pago: o prêmio é 0.
É 1 dos 8 líderes, mas é o que a captura mostra, e é o tipo de linha que o jogador cobra depois. O
cartão também não mostra as consequências que existem: cumprir vale +12, quebrar custa -25 e trava
tratado por 20 turnos (`:44-46`, `:34`). O jogador decide sem saber o preço.

**2.5 A raiz dos seis "confunde".** A tela mostra o que o modelo calcula, no formato em que ele
calcula, e não o que o jogador fez. O jogador lê "Não gosta (cultura 2): Cultura acumulada sua: 1.
(-1)"; o modelo tem uma leitura por eixo com peso 2 de 9 (`scripts/sim/diplomacia.gd:291-309`). O
jogador lê "Turno 1" em três linhas; o modelo carimbou o turno de agora nelas
(`scripts/sim/diplomacia.gd:344`) e as lembranças de verdade, que vêm com "turno N, hoje vale M"
(`:357-358`), não estão na tela. O jogador lê "Recusar promessa" apagado com "Não há promessa
pendente para recusar." e uma proposta pendente logo acima (`scripts/sim/diplomacia.gd:483-487`).
O jogador lê "ele" para uma rainha. É a mesma falha quatro vezes: o cartão é um espelho do
dicionário interno, não uma página sobre duas pessoas.

**O que não é achado, e eu conferi.**

- O fechar segue a regra do documento 38 (`:219-222`): 1 botão, rodapé direito, 128 x 36, tecla no
  rótulo, e 0 fechar no topo.
- A dica do rodapé não está desalinhada. O centro do texto fica em 685 e o do botão em 686, 1 px de
  diferença, e ela termina 16 px antes do botão, que é `ESPACO_4`. A hipótese de desalinhamento não
  se sustenta na medição.
- A guerra não é âmbar: o cartão tem 0 âmbares, como o documento 38 pediu (`:200`).
- Nada é dito só por cor: a faixa tem a palavra "neutro" ao lado do número e todo botão apagado tem
  motivo escrito (`scripts/hud.gd:2388-2392`).
- Nenhum botão morto: 6 de 6 chamam `_pedir_diplomacia`, e o foco de teclado começa na primeira ação
  liberada (`scripts/hud.gd:2395-2399`), com anel de 3 px.
- O corte em 8 do modelo e as 8 vagas do cartão combinam: o problema não é o corte, é o vão.

## 3. Conceito

**Conceito: "Diplomacia é o caderno que fica entre dois líderes: de um lado o que ela anotou de você,
com data e peso; do outro o que vocês assinaram; a opinião é a soma das duas páginas."**

A frase decide a forma antes de qualquer pixel: uma página de livro-caixa, com linhas datadas, uma
coluna de efeito à direita e uma soma no fim, não um painel de medidores. Ela vem do material, não do
gosto: o modelo guarda atos com turno e peso e calcula a opinião somando o perfil, a política e a
memória com decaimento (`scripts/sim/diplomacia.gd:291-309`, `:334-373`). Um caderno é o desenho que
esse cálculo já tem.

O que a forma decide, em ordem:

1. A linha é a peça, não o cartão de ação. Cada linha tem turno, ato, assunto e efeito, e a coluna
   de efeito é a única coisa alinhada à direita. É a mesma peça em qualquer tela que mostre conta.
2. A soma fica visível e perto das linhas, com marcas nos limiares que decidem ação (20, 40, 60, 80,
   `scripts/sim/diplomacia.gd:109-118`). Hoje o número é 18 px e não tem régua.
3. A proposta é a próxima linha em branco: fica no alto da coluna da direita, com prazo e
   consequências, e não enterrada entre seis botões iguais.
4. O segredo é a linha que ela não mostra: uma linha com o texto coberto até o modelo revelar
   (`scripts/hud.gd:2367-2375` hoje diz só que existe).
5. O que a forma proíbe: medidor redondo, ícone decorativo, retrato como enfeite, uma caixa por ação.
   Nenhuma dessas peças carrega data nem peso.

A frase segura nas telas irmãs (regra C4): a mesma linha de livro-caixa serve ao cartão da cidade,
que já mostra a fila e o "+N por turno" (`scripts/hud.gd:3266-3268`), e ao cartão da unidade, que
lista ordens. Vira peça do sistema, não desenho de uma tela.

O conceito está a uma mudança de modelo de distância, não a um redesenho: o modelo já tem as
lembranças datadas (`scripts/sim/diplomacia.gd:348-359`); o cartão é que mostra a leitura de agora no
lugar delas (`:344`). Sem essa correção, o caderno seria uma metáfora com conteúdo falso, e o
critério de conteúdo honesto continuaria abaixo de 6.

## 4. Antes e depois

Doze mudanças, na ordem do impacto. Cada uma diz o que muda, por que muda e em que classe cai. A
grade do depois cabe nos 1152 px internos do cartão de 1200 x 700: duas colunas de 564 px com 24 px
de vão, ou outra divisão que some 1152. O desenho da direita é o que a captura não tem:

```
+--------------------------------------------------------------------+
| Diplomacia                                                    13 px |
| [ VI ]  Vitória, a Rainha do Império                          22 px |
|         Inglaterra . indústria 9 de 9            Em paz       13 px |
| Opinião 49 de 100  neutro                                     22 px |
| 0         20         40         60         80        100             |
| ............|..........^...........|..........|..........          |
| O que ela anotou de você                          3 de 12     13 px |
| Turno 1  Não gosta: cultura 1 sua    cultura 2 de 9     -1   24 px  |
| Turno 1  Gosta: comércio 5 seu       comércio 5 de 9    +1   24 px  |
| +------------------------------+  +-------------------------------+ |
| | O que ela pede               |  | Propor tratado     20 de ouro | |
| | texto da proposta, 2 linhas  |  | Pagar tributo      15 de ouro | |
| | cumprir +12 . quebrar -25    |  | Denunciar tratado             | |
| | [ Aceitar ]    [ Recusar ]   |  | Desistir da promessa          | |
| +------------------------------+  +-------------------------------+ |
| N continua virando o turno                   [ Declarar guerra ]     |
+--------------------------------------------------------------------+
```

**4.1 O vão de 121 px (impede).** O bloco de lembranças passa a medir o conteúdo: 3 linhas de 24 px,
72 px, e o rótulo "Promessa" sobe de y 306 para y 230, porque o vão cai de 121 px para 24 px. Por quê:
100 px de vagas vazias e um vão de 121 px fazem o cartão parecer quebrado e separam a proposta do que
a explica. Regra: "Uma régua de espaço".

**4.2 O apagado legível (impede).** `_apagar_controle` deixa de aplicar 0,5 no controle inteiro: o
botão apagado fica com o rótulo `FRACO` sobre `CARTAO_ALTO` (5,09:1 medido) e sem borda, para não
prometer clique, e o motivo escrito fica em `SECUNDARIO` fora do botão (7,66:1 sobre o fundo
apagado). Por quê: 2 botões e 2 motivos explicativos hoje medem 2,36:1. Regra: "Contraste". O
conserto vale para as 5 telas que chamam a mesma função, e esta é 1.

**4.3 Guerra com confirmação e sem instrução impossível (impede).** O botão "Declarar guerra" vira
dois na própria linha: "Confirmar guerra" (perigo, sem foco inicial) e "Cancelar" (neutro, com foco),
no mesmo passo de 36 px do documento 38 (`:109-135`). A recusa do tratado deixa de mandar fazer a paz
enquanto não houver paz e passa a dizer o que é verdade: "Em guerra não há tratado nesta versão".
Por quê: 1 clique hoje destrói a relação inteira e o texto aponta para um comando com 0 ocorrências.
Regra: "Apagar: desfazer ou confirmar" e "Erro diz o que houve e o que fazer".

**4.4 Promessa honesta (impede).** A proposta ganha bloco próprio com 3 linhas: o que ela pede (até 2
linhas, 14 px), o prazo ("até o turno 10") e o preço ("cumprir +12 de opinião; quebrar -25 e 20
turnos sem tratado", 13 px). A cláusula do aço sai de `data/sim/lideres.json:124`, ou o modelo passa a
pagar o aço. Um nome só para a coisa: "promessa" no rótulo, no pedido e nos botões (hoje a mesma coisa
se chama "Promessa", "Ele pede:", "promessa_proposta" e "Aceitar promessa"). Por quê: a tela vende o
que o jogo não entrega e esconde o preço que ele cobra. Regra: "Conteúdo honesto" e "Cada coisa com um
nome só".

**4.5 Memória de verdade (confunde).** Duas listas com nomes diferentes: "O que ela acha agora", com
as leituras por eixo em português e o peso do líder ("cultura, peso 2 de 9"), e "O que ela anotou",
com as lembranças datadas de verdade, "turno N" e "hoje vale M". O eixo cru sai da linha; o efeito vai
para a coluna da direita, com sinal. Por quê: 3 de 3 linhas hoje são leituras de agora carimbadas com
o turno de agora, sob um título que promete história. Regra: "Conteúdo honesto".

**4.6 A régua da opinião (confunde).** "Opinião 49 de 100" passa de 18 para 22 px, com a faixa como
etiqueta e régua de 564 px com 4 marcas (20, 40, 60, 80) e agulha em 49; quando uma ação estiver
travada por opinião, uma linha de 13 px diz quanto falta ("faltam 9 pontos para o tratado"). Por
quê: 4 limiares classificam a relação (`scripts/sim/diplomacia.gd:109-118`), 1 deles, 40, é a única
porta de opinião de ação (`:466`) e a tela mostra 0 marcas; 49 está a 9 pontos do tratado e a 11 de
cordial, e o jogador não tem como saber. Regra: "Efeito de isolamento".

**4.7 Ações agrupadas por assunto (confunde).** Quatro ações gerais em 2 x 2: propor e denunciar
tratado na mesma coluna, pagar tributo e desistir da promessa na outra; a guerra fica separada, no
rodapé da coluna, com uma linha de consequência ("rompe o tratado e trava 20 turnos"). Hoje a ordem é
par/ímpar (`scripts/hud.gd:2168`), o que parte as 3 duplas por assunto e deixa 0 adjacentes. Regra:
"Perto é junto".

**4.8 Aceitar e recusar a proposta (confunde).** No bloco da proposta, "Aceitar" e "Recusar" lado a
lado, 244 x 36 cada. Recusar a proposta tira a proposta e custa 0 de opinião; desistir de uma promessa
em curso vira "Desistir da promessa", com o -4 que já existe (`scripts/sim/diplomacia.gd:46`) e
confirmação. Por quê: o botão "Recusar promessa" hoje só cancela promessa em curso e fica apagado com
uma frase que nega a proposta visível. Regra: "O botão diz o que faz".

**4.9 Identidade e pronome (confunde).** Nome em 22 px, civilização e epíteto em 13 px numa linha
("Inglaterra . Rainha do Império"), monograma de 56 x 56 com 2 letras (não há retrato em `assets/`,
e o retrato é trabalho de arte), e o eixo dominante como etiqueta ("indústria 9 de 9"), que o dado
do líder já declara e a tela não usa. O pronome segue o gênero do líder, com campo novo em
`data/sim/lideres.json`: 8 líderes revisados, 2 mulheres, 4 rótulos visíveis corrigidos. Por quê: a
identidade é 14 px sob um título de 22 px, tem 2 vírgulas e lê como lista de 3 nomes, e o perfil do
líder, que é o diferencial do jogo, não aparece em lugar nenhum (0 ocorrências de `eixos` e
`dominante` em `scripts/hud.gd`). Regra: "Hierarquia" e "Uma voz no app inteiro".

**4.10 Escala e vãos (acabamento).** Quatro degraus: 22, 16, 13 e 12 (`TEXTO_5`, `TEXTO_3`,
`TEXTO_2`, `TEXTO_1`), 0 número literal no cartão; vãos de 8, 12, 16 e 24. Por quê: 5 tamanhos, 14 px
fora da escala em 3 rótulos, 13 de 13 rótulos com número literal e 11 valores de vão. Regra: "Poucos
pesos, e o certo para ler" e "Uma régua de espaço".

**4.11 Vermelho com um papel (acabamento).** O vermelho fica na guerra (destruição) e na recusa
depois do clique; o delta negativo da memória passa a sinal "-" em `TEXTO_SECUNDARIO`, porque o sinal
já carrega a direção. A guerra usa tinta clara (245, 150, 138, que mede 5,80:1 sobre o fundo de 10%) e
barra cheia de 3 px à esquerda em vez de borda de 20% (1,32:1). Por quê: 3 papéis para uma cor só, e
o rótulo de 13 px em 4,12:1 abaixo de 4,5:1. Regra: "Contraste" e "Cor de estado tem um significado
só".

**4.12 Peça de tecla (acabamento).** A tecla sai do rótulo e vira peça de 20 x 20, raio 2, texto 12,
com os tokens que já existem (`scripts/ui/tokens.gd:127-133`). "Fechar  Esc  D" vira "Fechar" com 2
peças, e o mesmo vale para os outros 8 pontos do HUD (`docs/estudio/38-acoes-e-consistencia.md:133-135`).
Por quê: 7 tokens de tecla com 0 usos e a tecla escrita com dois espaços em 9 pontos, que é o que o
jogador não lê como tecla. Regra: "Botão parece botão; etiqueta não".

## 5. Rubrica de 50 pontos

Rubrica da skill declutter: cinco qualidades, 10 pontos cada. Abaixo de 6 em "conteúdo honesto" ou em
"legível no celular", a tela não embarca, qualquer que seja o total. O "celular" aqui é a janela fixa
de 1600 x 900, que é o único tamanho do jogo.

Conceito: "Diplomacia é o caderno que fica entre dois líderes: de um lado o que ela anotou de você,
com data e peso; do outro o que vocês assinaram; a opinião é a soma das duas páginas."

Nota: **22/50**, medida na captura de 03/12/2026 às 21:02. A nota do depois é **29/50**, medida na
captura de 21:38 e detalhada na seção 7.

- **Desenho próprio, 3.** A paleta e os tokens são do projeto, mas o cartão não tem 1 peça
  desenhada para ele: são 13 rótulos empilhados e 6 botões idênticos de 250 x 40. Comparação: o
  cartão da unidade tirou 8 no depois do documento 38 porque ganhou grupo fundido e peça de tecla;
  aqui nada disso chegou.
- **Cara de IA sumida, 5.** Não há gradiente nem ícone decorativo, e o texto fala com o jogador. Mas
  há 2 marcas de texto de sistema (o carimbo "Turno 1" numa leitura de agora e o eixo cru "(cultura
  2)") e uma rainha tratada como "ele" em 4 rótulos.
- **Conteúdo honesto, 4.** A promessa vende aço que o modelo não paga (1 de 8), a memória não é
  memória (0 de 3 linhas), "Recusar promessa" nega a proposta que está na tela e a recusa do tratado
  manda fazer a paz com 0 comandos de paz. Quatro mentiras de tipos diferentes. Abaixo de 6, então a
  tela não embarca como está.
- **Legível no celular, 5.** 12 e 13 px se leem em 1600 x 900 a 100%, e os contrastes de texto
  normal passam (título 11,62:1, secundário 7,97:1, fraco 5,29:1). Mas 2 rótulos e 2 motivos medem
  2,36:1, a linha da memória corta em 1152 px com reticências e sem dica na captura, e a identidade
  do líder tem 2 vírgulas em 14 px.
- **A entrega, 5.** Das 6 ações, 6 estão ligadas e 0 são botão morto; o fechar é único, no rodapé
  direito, 128 x 36; o foco começa na primeira ação liberada; os 2 botões apagados têm motivo
  escrito. Falta a confirmação da guerra, falta o caminho de paz, e depois da guerra 4 de 6 ações
  apagam (tratado, denúncia, guerra e recusar), sem caminho de volta.

**Total: 22/50.** A reprovação não é o total: é o critério de conteúdo honesto em 4, abaixo do piso
de 6. Um UX designer sênior não aprovaria por isso, e a lista do que ele reprovaria está na seção 2,
com número.

Furou: o total mede a captura de 03/12/2026, não a tela que o `dossie` está escrevendo. A nota do
depois se mede com a captura nova, na seção 7, e não antes.

## 6. O que fica para depois

O que não é desta tela, ou que depende de decisão de outra frente. Cada linha tem o arquivo, a linha,
a regra e o que fazer. Estado em 03/12/2026, depois da reescrita do cartão: 4 itens fechados e 13
abertos.

- [x] `scripts/hud.gd:3802` (`_apagar_controle`)  Regra: Contraste: o `modulate` de 0,5 saiu. O controle
  apagado fica com opacidade 1, sem borda e com o rótulo em `FRACO` sobre `CARTAO_ALTO`: 4,87:1 medidos
  no pixel por `build/prova_tinta.py`, contra 2,41:1 antes.
- [x] `tools/teste_acessibilidade.gd:797-808`  Regra: Contraste: a prova agora mede o pixel composto
  (tinta com alfa sobre o cartão) e falha se a opacidade do controle apagado descer de 1, então a suíte
  não fica mais verde com texto ilegível.
- [x] `scripts/hud.gd:2204`  Regra: Uma régua de espaço: o bloco de lembranças voltou a medir o
  conteúdo, e o rótulo "O QUE ELE PEDE" sobe para o fim da lista: o vão entre a última lembrança e ele
  mede 24 px, contra 121 px antes.
- [x] `docs/estudio/38-acoes-e-consistencia.md:150`  Regra: Contraste: a regra escrita dizia que o
  controle inteiro vai a 50%; agora diz o contrário e guarda a medição de 2,41:1 que derrubou a regra,
  então a próxima tela não repete o erro com a bênção do documento.
- [ ] `docs/estudio/38-acoes-e-consistencia.md:146`  Regra: Contraste: a borda de perigo a 0,35 mede
  1,42:1 na tela nova (era 1,32:1) e o preenchimento mede 1,23:1, então nenhuma aresta chega a 3:1; o
  vermelho de perigo precisa de outra forma (barra cheia, tinta clara). A tinta do rótulo também caiu,
  de 4,12:1 para 3,82:1.
- [ ] `scripts/hud.gd:2328` (`_ordem_das_acoes`)  Regra: Perto é junto: a ordem das ações é por clima, não
  por assunto, então 0 de 3 duplas por assunto ficam adjacentes; "Propor tratado" fica a 4 linhas de
  "Declarar guerra".
- [ ] `scripts/hud.gd:2636` (`_desenhar_acoes`)  Regra: Apagar: desfazer ou confirmar: guerra pede
  confirmação na própria linha (Confirmar e Cancelar), sem inventar diálogo novo.
- [ ] `scripts/sim/diplomacia.gd:463`  Regra: Erro diz o que houve e o que fazer: enquanto não houver
  comando de paz, tirar "Faça a paz primeiro" e dizer o que existe.
- [ ] `scripts/sim/diplomacia.gd:492`  Regra: Toda ação responde: a guerra precisa de caminho de saída
  (paz por tributo de 20 turnos ou por tratado) ou o botão precisa dizer que é definitivo.
- [ ] `data/sim/lideres.json:124`  Regra: Conteúdo honesto: a promessa ou só pede condição, ou o modelo
  paga o aço; 1 de 8 vende o que não existe.
- [ ] `scripts/sim/diplomacia.gd:344`  Regra: Conteúdo honesto: a tela nova passou a mostrar o turno de
  cada lembrança, mas o modelo grava o turno 1 em todas, então as 8 linhas de todos os líderes dizem
  "T1"; "agora" e "anotado" precisam virar duas listas, com o texto de `:357-358` na segunda.
- [ ] `scripts/sim/diplomacia.gd:483`  Regra: O botão diz o que faz: meio feito. A linha apagada agora
  escreve "Nenhuma promessa pendente para recusar", mas cancelar a promessa em curso (com o -4) continua
  sem nome próprio e sem lugar na lista.
- [ ] `data/sim/lideres.json:5`  Regra: Uma voz no app inteiro: campo de gênero e concordância por
  líder; 2 de 8 são mulheres, e a tela nova subiu de 4 para 7 rótulos visíveis dizendo "ele".
- [ ] `scripts/ui/tokens.gd:127`  Regra: Botão parece botão; etiqueta não: 7 peças de tecla existem e
  têm 0 usos; 9 pontos escrevem a tecla no rótulo, e a tela nova não melhorou nenhum deles
  (`docs/estudio/38-acoes-e-consistencia.md:133-135`).
- [ ] `docs/estudio/36-interface-estado.md:488`  Regra: Hierarquia: a tela nova existe e está medida na
  seção 7; falta fechar o item e acertar T07 (linha 69) com T10 (linha 488), que são a mesma tela com
  dois números e dois estados.
- [ ] `docs/estudio/36-interface-estado.md:484-489`  Regra: Toda tela tem todos os estados: faltam 5
  telas (T05, T09, T11, T14, T16) e 4 estão pela metade (T03, T08, T10, T12); esta revisão cobre 1
  de 17, e as outras 16 não foram olhadas.
- [ ] `docs/estudio/36-interface-estado.md:169`  Regra: Um estilo por papel: 63 de 85 chamadas de
  `_rotulo()` ainda passam tamanho literal (`:238`), e a contagem não caiu a zero (`:500`); a escala
  da seção 4.10 só vale se o resto do HUD entrar nela.

## 7. Medicao da tela nova

A captura do depois existe: `build/depois-diplomacia.png`, 1600 x 900, 03/12/2026 às 21:38, gerada com
`--diplomacia` sobre o HUD real do jogo. As ferramentas são as de `build/`: `medir_colunas.py`,
`prova_tinta.py`, e duas escritas nesta rodada, `medir_cartao.py` (caixa do cartão e fração da tela) e
`prova_borda2.py` (arestas da linha da guerra). O antes é a captura de 21:02, medida pelo mesmo método.

| O que medir | Como | Antes (03/12/2026 21:02) | Depois |
|---|---|---|---|
| Cartão: x, y, largura, altura | `build/medir_cartao.py` (novo) | 200, 60, 1200, 700 | 201, 153, 1198, 595: 74,9% da largura, 66,1% da altura e 49,5% da área da tela |
| Vão entre a última lembrança e "Promessa" | faixas do mesmo script | 121 px | 24 px, da última lembrança (434) ao rótulo "O QUE ELE PEDE" (458); o maior vão interno do cartão é 31 px, do fim da coluna esquerda ao separador do rodapé |
| Contraste do rótulo apagado | `build/prova_tinta.py`, no pixel composto | 2,36:1 | 4,87:1, fundo (41, 48, 56) e tinta (149, 157, 167) |
| Contraste do rótulo da guerra | idem | 4,12:1 | 3,82:1, tinta (236, 107, 92) sobre (60, 54, 60): piorou e continua abaixo de 4,5 |
| Contraste da borda da guerra | `build/prova_borda2.py` (novo) | 1,32:1 | 1,42:1 na aresta inferior (80, 60, 63); o preenchimento mede 1,23:1 e nenhuma aresta chega a 3:1 |
| Degraus de fonte usados no cartão | leitura dos rótulos | 5 (22, 18, 14, 13, 12) | 4 (26, 22, 13, 12), todos da escala do `scripts/ui/tokens.gd` |
| Valores distintos de vão | mesma leitura | 11 | 14 medidos nas faixas, porque o cartão ganhou 4 blocos; no código, todo vão sai de 4 constantes: 12, 24, 34 e 52 |
| Régua da opinião: x das marcas e da agulha | faixas, `build/prova_marcas4.py` (novo) | 0 marcas e 0 agulha | 3 marcas de 1 px em x 379, 534 e 689, que são 25%, 50% e 75% da coluna, a 3,37:1 contra o trilho; 0 agulha, porque a leitura é o fim do preenchimento, que mede 5,04:1 contra o trilho |
| Duplas de ação por assunto adjacentes | posição dos 6 botões | 0 de 3 | 0 de 3: a ordem agrupa por clima, 4 ações cooperativas e depois 2 hostis, então "Propor tratado" e "Denunciar tratado" ficam a 4 linhas de distância |
| Linhas de memória com data de verdade | texto das linhas | 0 de 3 | 3 de 3 com faixa "T1", e 8 de 8 quando há 8 motivos; a data existe, mas é sempre T1, porque o modelo só grava o turno 1 |
| Pronome masculino para líder mulher | texto dos rótulos | 4 visíveis | 7 visíveis: "OPINIÃO DELE", "Ele pede", "Ele aceita o tratado", "Ele aceita a promessa", "Ele aceita o tributo", "Sem tratado com ele" e "Ele ainda guarda" |
| Tecla em peça própria | contagem de peças de 20 x 20 | 0 de 1 botão | 0 de 1: "Fechar Esc D" continua escrevendo a tecla dentro do rótulo |

**Balanço das 12 linhas:** 7 melhoraram, 3 pioraram e 2 ficaram iguais. Pioraram a tinta do rótulo da guerra
(4,12 para 3,82), o número de vãos distintos (11 para 14) e o pronome masculino (4 para 7 visíveis), este
último porque a tela nova escreve mais frases em torno do líder; a causa é a mesma e continua na seção 6.
Ficaram iguais as duplas de ação por assunto e a tecla dentro do rótulo.

**Nota do depois: 29/50**, medida na captura de 21:38 pela mesma rubrica da seção 5.

- **Desenho próprio, 6** (era 3). A régua ganhou 3 marcas e a leitura de posição; o motivo ganhou faixa de
  turno e emblema de delta; a ação virou linha de 500 x 34 com custo à direita e uma frase de consequência
  embaixo; a placa de ações tem raio, separador e título próprio. Falta a peça principal: o líder.
- **Cara de IA sumida, 5** (era 5). Sumiram o carimbo solto e o eixo cru, mas entraram 6 faixas "T1"
  idênticas, que são carimbo de sistema com outra roupa, e o pronome masculino para a rainha subiu de 4
  para 7.
- **Conteúdo honesto, 5** (era 4). A memória ganhou data e a recusa agora diz por que não há o que recusar.
  Continuam de pé: a promessa vende forja que o modelo não paga, a paz não existe como comando e a guerra
  sai em 1 clique sem confirmação e sem volta. Abaixo de 6, então **a tela continua reprovada pelo mesmo
  critério da seção 5**, apesar de o total subir.
- **Legível no celular, 7** (era 5). Todo texto do cartão mede 4,87:1 ou mais, menos a tinta da guerra
  (3,82:1). Os 12 e 13 px continuam, e a elipse do motivo continua.
- **A entrega, 6** (era 5). As 6 ações estão ligadas, o fechar é único, as 2 linhas apagadas têm motivo
  escrito e o foco abre no painel do cartão em vez de fingir um botão escolhido. Falta a confirmação da
  guerra e o caminho de paz.

**Total: 29/50.** De 22 para 29, e a reprovação continua no mesmo lugar: conteúdo honesto em 5, abaixo do
piso de 6.

**O que continua ruim, com número:**

- O cartão ocupa 49,5% da área da tela. O diálogo equivalente do Civ V ocupa 3,2% e o do Anno 1800, 8,5%
  (documento 40, seção 11). Nas referências o líder ocupa a tela e o texto é uma faixa; aqui o texto ocupa
  a tela e o líder não aparece.
- Nenhum retrato nesta tela, com `scripts/ui/retrato.gd` escrito, medido e sem uso.
- Guerra com tinta de 3,82:1, borda de 1,42:1 e 1 clique sem confirmação e sem caminho de volta.
- Com 3 motivos sobram 46 px de cartão vazio sob a placa; com 8 motivos, 157 px, porque a coluna direita
  não cresce junto com a esquerda.
- A frase do motivo corta com reticências em 5 dos 8 líderes, e o texto inteiro só existe no ponteiro, que
  não aparece em captura.
- "neutro" fica a 570 px do número que ele qualifica.
- "T1" em todas as linhas de todos os líderes: a data existe e não informa nada, porque o modelo grava o
  turno 1 em tudo.

Nenhum arquivo de `scripts/` foi tocado nesta rodada: as medições saíram da captura e dos scripts de
`build/`, e o trabalho de código desta tela é a lista da seção 6.
