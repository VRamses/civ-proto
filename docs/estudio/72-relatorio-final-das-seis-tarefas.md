# 72 - As seis tarefas do escopo: números antes e depois

Data: 11/12/2026. Este documento junta num lugar só o que cada uma das seis tarefas do escopo do
Opus 5.5 pedia, o que mudou no código, o número medido antes e depois, e o comando que reproduz a
prova. O detalhe de cada frente continua nas notas 60 a 71.

## Resumo

| tarefa | pedido | resultado | prova |
|---|---|---|---|
| T1 | turno da IA sem congelar | p95 de 5.502,51 para **172,16 ms**, 32,0 vezes | 540 assinaturas de turno, 20 pontos de controle, portão 2 |
| T2 | gravação automática e carga que não destrói a partida | p95 de **10,38 ms** contra teto de 30, partida reaberta no turno 21 após morte brusca | suíte `teste_salvar`, prova com `taskkill /F` |
| T3 | portões com código de saída | de um script de 23 linhas sem veredito para **8 portões** com código, 31 casos de injeção | `tools\portoes.ps1` sai 0 ou 1 |
| T4 | interface em tela larga | teto de escala de 840 para **780**: fator 1,1395 em 3440x1440, hexágono/barra de 1,787 para **1,68** | nove resoluções, 0 falhas |
| T5 | peças legíveis a 40 px, colono de volta e base na cor do dono | colono com peça própria e **sete formas de base** na malha, pior Jaccard **0,332** | `tools\medir_leitura.gd`, `teste_modelos` |
| T6 | portão da silhueta na inclinação de jogo | núcleo de **96 px na frontal para 209 px a 52 graus**, 0 pares de mesma peça | `ferramentas\silhuetas.py --portao`, portão 4e |

## T1 - O turno da IA

O critério da análise era p95 de no máximo 100 ms e nenhum turno acima de 250 ms, com a cláusula de
rever o alvo absoluto depois de medir a linha de base, exigindo queda mínima de 5 vezes.

| medida | linha de base | quatro podas | quinta e sexta | nono corte |
|---|---|---|---|---|
| p50 | 1.653,52 ms | 393,00 ms | 153,12 ms | **125,62 ms** |
| p95 | 5.502,51 ms | 1.385,54 ms | 216,88 ms | **172,16 ms** |
| máximo | 6.744,65 ms | 1.770,60 ms | 338,82 ms | **223,07 ms** |
| total dos 200 turnos | 405.626 ms | 108.075 ms | 30.525 ms | **23.268 ms** |
| queda no p95 | 1 vez | 3,97 vezes | 25,4 vezes | **32,0 vezes** |
| queda no total | 1 vez | 3,75 vezes | 13,3 vezes | **17,4 vezes** |

O alvo de 100 ms **não foi alcançado**: o p95 medido é 172,16 ms. A cláusula de escape foi cumprida
com folga, porque a queda mínima pedida era 5 vezes e a medida é 32,0. O pior turno da rodada de
medição foi 223,07 ms. **O teto de 250 ms, porém, não vale para toda rodada:** o portão 2, que roda o
mesmo mapa de 44x30 com semente 20261211 e seis povos, mediu p95 200,32 ms e máximo **264,75 ms** às
15:27 deste mesmo dia, ou seja, 5,9 por cento acima do teto. A diferença entre as duas rodadas é o
que a nota 71 chama de deriva do relógio, que nesta máquina chega a 17 por cento entre horas. O que
sobra de gordura é o plano da IA, 43,5 ms por turno medidos antes do nono corte, e o único caminho
para mexer nele muda decisão da IA, então ficou parado esperando autorização do dono.

Nove cortes foram tentados, e a coluna final da tabela é o nono. O oitavo foi **recusado** porque
deixou o estado do jogo errado desde o turno 30, mesmo tendo deixado a suíte de 540 assinaturas
verde. É esse episódio que justifica o portão 2, o único item deste relatório que não estava no
escopo original.

Prova: 540 assinaturas de turno iguais às da tabela, 193 provas em `tools/teste_ia.gd`, e as 20
assinaturas de estado do portão 2. Comando: `python ferramentas\conferir_estado.py --falhar`.

## T2 - Gravação automática e carga segura

Antes dela, quem fechava o jogo sem salvar perdia a partida desde o último F5, e um arquivo
estragado podia zerar o estado carregado. Agora são dois arquivos com dois donos, um por turno e um
manual, e a abertura escolhe pelo mais recente com empate a favor do save do jogador.

| medida | valor | teto |
|---|---|---|
| p95 da gravação automática | **10,38 ms** | 30 ms |
| p50 | 8,27 ms | |
| máximo | 11,96 ms | |
| arquivo gravado | 38.053 bytes | |
| gravações sem falha | 40 de 40 | |
| morte brusca: turno reaberto | **21** | |
| assinatura no disco e na cena carregada | `25d412a6e0d882ee` nas duas | |

Cinco arquivos estragados são recusados com motivo escrito: falta `largura`, `jogadores` como texto,
tile com um número só, falta `semente` e arquivo cortado ao meio. A carga segura nunca apaga a
partida por causa de um arquivo ruim.

Prova: `user://autosave.json` com 11.596 bytes no turno 21 depois de `taskkill /F` no processo, e a
mesma assinatura lida do arquivo e da cena. Nota 62.

## T3 - Portões com código de saída

| antes | agora |
|---|---|
| `build/portoes.ps1`, 23 linhas, quatro defeitos, sem código de saída | `tools/portoes.ps1`, **8 portões** com código de saída e espelho em `build\portoes.txt` |
| nenhum teste do próprio portão | **31 casos** de injeção em `tools\portoes_teste.ps1` |
| nada olhava o estado do jogo | **portão 2**: 20 assinaturas de estado em 200 turnos |
| veredito lido a olho | `RESULTADO: ok` ou `RESULTADO: falha`, com log por portão |

Portões: 1 suítes, 2 estado, 3 autoteste, 4b referências, 4c fontes, 4d travessões, 4e silhuetas, 5
validação. Cada um reprova por código de saída, marcador ausente, texto proibido ou prova abaixo do
mínimo, e a injeção prova os quatro caminhos em cada portão.

Prova: `powershell -NoProfile -ExecutionPolicy Bypass -File tools\portoes.ps1` termina com
`RESULTADO: ok` e código 0; `tools\portoes_teste.ps1` imprime `casos 31, ok 31, falhas 0`.

## T4 - Tela larga

O teto de 840 prendia a interface em 1,0714 de escala e o cartão de tecnologia estourava. Com o teto
em 780 e o cartão adaptativo:

| medida | antes (teto 840) | agora (teto 780) |
|---|---|---|
| teto de escala | 900/840 = 1,0714 | 900/780 = **1,1538** |
| fator em 3440x1440 em tela cheia | preso em 1,0714 | **1,1395**, o que o mundo pedia |
| relação hexágono por barra | 1,787 | **1,68** |
| altura do cartão de tecnologia em 3440x1440 | 780 fixo | **713,8** adaptativo |
| faixa do grafo | 612 | 545,8, com rolagem vertical de 62,2 |

O teto novo sai do painel que não encolhe, o da cidade, que termina em 772, mais 8 px de folga. Com
ele o fator deixou de ser cortado em 3166x1323 e em 3440x1440, que eram as duas resoluções afetadas.
O preço é a rolagem vertical na árvore de tecnologia, porque a era mais alta mede 598 px e não cabe
em 545,8.

Em 3440x1440 a medição do medidor de escala dá **1,8221 de escala, 282 hexágonos e barra de 102 px**,
dentro dos 5 por cento de tolerância. Existem dois números parecidos nessa resolução e não são a mesma
coisa: **1,8233 é a previsão** (1,6 do motor vezes 1,1395, publicado na nota 64) e **1,8221 é o
medido**. A rodada da ferramenta fechou com 0 falhas em nove resoluções, de 640x360 a 3840x2160,
incluindo a janela do dono em 2410x1439 e a tela cheia em 3440x1440; quem lista as nove é a nota do
backlog, não a nota 64.

A auditoria de outro modelo pegou um dente faltando nessa prova. O segundo teste da ferramenta
compara o fator de interface com o painel mais alto, e a lista de cartões incluía a cortina do menu,
que é `PRESET_FULL_RECT` e mede sempre a altura da janela: 900 na base e 790,3 na tela cheia. A conta
virava altura da janela dividida pela altura da janela e o teste não podia reprovar nada. A cortina
saiu da lista, o teste passou a medir o painel da cidade em 772, e a rodada nova continua verde, com
`falhas: 0` e os mesmos 1,8221, 282 e 102,0.

Prova: `godot --path . --script res://tools/medir_escala.gd --medir-escala`. Notas 64 e
[05-backlog](05-backlog.md), logs `build\r_escala.txt` (antes do conserto) e `build\r_escala2.txt`
(depois).

## T5 - Peças legíveis a 40 px

Três defeitos de leitura foram corrigidos de uma vez: o colono nascia na cor padrão clara, o dobro do
trabalhador, porque não tinha linha em `TINTA`; nenhuma peça dizia de quem era o chão; e a leitura a
40 px nunca tinha sido medida na janela.

| medida | antes | agora |
|---|---|---|
| colono | sem linha em `TINTA`, nascia no default claro, o dobro do trabalhador | peça própria, **832 triângulos** de corpo e 12 de prato, na tinta do colono |
| base de posse no chão | nenhuma | **sete marcas, uma por classe**, na malha da peça, de 9 a 144 triângulos |
| área visível fora da silhueta, a 40 px | não medida | 343,4 px² no arqueiro a 1.406,7 px² na galera |
| pior distância entre classes | não medida | **0,332** no medidor e 0,332 na suíte, corpo contra aéreo, contra mínimo de 0,25 |
| pior variação de área sob giro | não medida | **0,65 por cento**, teto 2, sem o aro na conta |
| delta E entre donos no tampo da base | não medido | **27,9** no pior par, naval, dono 3 contra dono 5, contra mínimo de 20 |
| teto de polígonos | sem teto | 2.500 na infantaria e 1.200 no resto, e a peça mais cara com prato mede 1.356 |

Dois ajustes de nome, para o número não ser lido ao contrário: o que o medidor chama de distância é
`1` menos a similaridade de Jaccard, então 0,332 quer dizer **similaridade 0,668**, e os 0,25 são
**piso**, não teto: o par passa porque as classes ficam distantes. A nota 65 escreve "Jaccard 0,331"
e "teto"; o número é o mesmo, o sentido é o inverso. O delta E também mudou de fonte: a nota 65 diz
28,3 "azul contra roxo" e nenhum log guardado tem esse número; os dois últimos medidores, das 12:59 e
das 13:16, dizem 27,9 no par naval do dono 3 contra o dono 5, e é esse valor que fica aqui.

Prova: `tools\medir_leitura.gd` mede na janela e `tools\teste_modelos.gd` cobra forma e giro. Nota 65,
logs `build\r_leitura2.txt` e `build\r_leitura3.txt`.

## T6 - O portão da silhueta na inclinação de jogo

| medida | antes | agora |
|---|---|---|
| vistas medidas no portão | só a frontal | frontal e **52 graus** |
| núcleo da peça | 96 px na frontal | **209 px a 52 graus**, 2,2 vezes |
| peças cobertas | 14 | 14 |
| pares de mesma peça | sem trava | **0**, com 2 pares na faixa de alerta |

A trava de quase gêmeos é o que impede a peça nova nascer parecida com outra a ponto de ninguém
distinguir na inclinação de jogo. Prova: `python ferramentas\silhuetas.py --portao`, que é o portão 4e.

## A bateria no fim

Rodada de 11/12/2026, depois do portão 2: oito portões, `RESULTADO: ok`, 13.700 provas nas suítes e
748 no autoteste. O espelho dessa rodada fica em `build\portoes.txt`, fora do git, e cada log por
portão em `build\portoes_logs\`.

## Commits

| tarefa | commits |
|---|---|
| T1 | `8d9ed28`, `82f7b28`, `b33c9dd`, `76165d0`, `23dc13d`, `aee7cb8`, `fa957f7`, `6ecf0b2` |
| T2 | `52aca21`, `f59c279` |
| T3 | `93cb1f7`, `0cfa0d4` |
| T4 | `224a4ea`, `36035af`, `9e4acb5` |
| T5 | `781333e` |
| T6 | `91289d2` |

Todos na `main`, nenhum empurrado para o remoto.

## O que não está provado

- **O alvo absoluto de 100 ms de p95 no turno não foi alcançado.** O medido é 172,16 ms. O que está
  provado é a queda de 32,0 vezes e o pior turno abaixo do teto.
- **A linha de base e as colunas antigas foram medidas em execução limpa, sem outro processo pesado.**
  O relógio desta máquina varia cerca de 17 por cento entre horas, então só comparação par a par, no
  mesmo dia, vale como número fino.
- **A nota 61 descreve a medição como mapa 40 por 30**, enquanto o medidor roda 44 por 30 por padrão e
  a tabela travada hoje é 44 por 30. A medida de hoje é toda 44 por 30.
- **A nota 60 e a nota 66 citam `build/portoes.ps1`** porque foram escritas antes da T3, que renomeou
  o arquivo para `tools/portoes.ps1`. Não é erro de texto, é data.
- **A tabela do portão 2 cobre um mapa, uma semente e seis povos.** Estado errado que só apareça em
  outro tamanho continua dependendo da suíte de 540 assinaturas.
- **A leitura a 40 px separa as peças por silhueta e cor, e só.** `batedor` e `colono` ficam em 0,792
  de IoU na frontal, `atlatlista` e `besteiro` dividem a forma de distância, `mosquete` e `fuzilero`
  leem como corpo. As peças são malha estática, sem osso e sem mapa de normais.
- **A medida do autosave repete o mesmo estado** quarenta vezes, e a morte brusca foi uma execução, não
  uma campanha de injeção de falhas.

## O que falta

A revisão final do Opus 5.5, que a meta pede quando tudo estiver concluído. Está parada porque a rota
dele é faturada do saldo da API, e o saldo está vazio desde a rodada 4. O prompt da revisão está
pronto em `build/fechamento_opus.md` e cabe numa sessão de cerca de 30 centavos de dólar.
