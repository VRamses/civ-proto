# 99 - O que a madrugada entregou

> Godot `4.7.2.stable.official.ed1daf0bf`, 14/12/2026, 02h25. O dono foi
> dormir com «Estou indo dormir. Defina a meta da madrugada» e nenhuma instrução além dessa: a meta
> foi escolhida por mim, executada sozinha, e cada frente fechou com prova na tela antes de abrir a
> seguinte. Quatro commits de entrega, `2a2194f`, `65bdee5`, `6058df1` e `723212c`, os quatro no
> `origin/main`, e este relatório por cima deles. O que ficou de fora de propósito está na seção 6,
> e as decisões que esperam o dono na seção 7.

## 1. A meta, e por que nesta ordem

O ponto de partida era o resultado das treze ressalvas da 1.1.0, entregue às 23h35. A lista
conhecida de lacunas tinha três itens que davam para atacar sem ninguém no teclado, e um que não
dava:

1. a faixa do topo da HUD, fatia 1 do §8 da [nota 96](96-a-hud-depois-do-rework.md), que muda o que o
   dono vê e tem prova em imagem;
2. o custo do turno, o único número da lista que ainda estava acima de um alvo declarado, com alvo e
   comando de medição já fixados;
3. a partida inteira até o painel de fim, a única lacuna de cobertura que nenhuma suíte tocava;
4. o cartão único, a fatia que reescreve os doze painéis de uma vez.

A ordem seguiu o risco: primeiro o que tem prova objetiva e reverte fácil; por último o que troca a
tela inteira e precisa de olho humano para dizer se ficou bom. Por isso o item 4 ficou para o fim, e
entrou depois deste relatório: a regra de um cartão por vez está na seção 10.2, e o que continua
esperando o dono é o desenho, na seção 6.

## 2. As entregas

| Commit | Hora | O que entrou | A prova |
|---|---|---|---|
| `2a2194f` | 23h52 | a faixa do topo refeita: quatro números numa linha, era por extenso, felicidade somada | imagem antes e depois em `2560x1440`, `teste_acessibilidade` de 831 para 841 provas |
| `65bdee5` | 00h19 | a lista de produção da IA montada uma vez por dono | p95 do turno de `94,10` para `86,02` ms no par, `89,04` ms na mediana de dez corridas, assinaturas 540 de 540 iguais |
| `6058df1` | 00h41 | a partida inteira até o painel de fim, 41 provas novas | duas partidas jogadas até o fim, as duas telas de fim capturadas do jogo em `2560x1440` |
| `723212c` | 02h19 | a prévia do combate ao lado do cartão, um cartão por vez entre cidade, casa, unidade e prévia | imagens de antes e depois, `teste_acessibilidade` de 841 para 861 provas e `teste_titulo` de 304 para 310 |

## 3. Frente 1, a faixa

`docs/estudio/96-a-hud-depois-do-rework.md` §11 guarda o antes e o depois na mesma janela, no mesmo
turno 1 de 300. A faixa ficou em `56` px, `6,2%` dos 900 px lógicos, com contraste `11,72`: era o
item mais reclamado da HUD e o que mais texto carregava.

O que mudou de conceito: os cinco rótulos em caixa alta saíram, cada número virou glifo mais valor
em `19` px com a conta em `13` px, a era aparece por extenso com o mesmo vocabulário da tela de
tecnologia, e a felicidade passou a ser a soma do império, com o número de cidades infelizes ao lado
quando existe alguma e a cor virando vermelho nesse caso. CIDADES e PESQUISA saíram da faixa: os dois
números continuam na tela, na tela cheia que já os mostra por extenso.

## 4. Frente 2, o custo do turno

`docs/estudio/97-a-lista-de-producao-sai-pronta-por-dono.md`. A meta era p95 abaixo de `100` ms no
comando `tools/medir_turno.gd` com `44x30` e semente `20261211`. O corte foi montar a lista de
produção uma vez por dono, em vez de montar por cidade a cada pergunta da IA.

| | p50 | p95 | máximo | média |
|---|---|---|---|---|
| antes do corte | 74,39 | 94,10 | 103,18 | 72,11 |
| depois do corte | 69,65 | 86,02 | 97,96 | 67,91 |
| mediana de dez corridas, com o corte | 71,94 | 89,04 | 110,52 | 70,10 |

A meta vale na mediana com `11` ms de folga, e a parte honesta está na nota: o p95 não é estável, uma
das dez corridas passou de `100` ms com o código novo (`102,23`), contra três do lado de lá. Nenhuma
decisão da IA mudou de resultado, e a prova disso são as duas tabelas de assinatura, `540` de `540`
turnos iguais e os `20` pontos de estado em `200` turnos.

## 5. Frente 3, a partida inteira

`docs/estudio/98-a-partida-inteira-ate-o-painel-de-fim.md`. Uma suíte nova joga duas partidas de
`24x18` com a IA comandando os dois lados e chega ao fim pela regra de verdade:

| Semente | Turnos | Fim | Tipo | Quem venceu |
|---|---|---|---|---|
| 7 | 130 | vitória | ciência | o jogador (`Brasil`) |
| 20261215 | 175 | derrota | ciência | o outro povo (`Roma`) |

![Painel de vitória](telas/fim-jogado-vitoria-painel.png)

![Painel de derrota](telas/fim-jogado-derrota-painel.png)

As duas telas saem de partidas jogadas dentro da cena do jogo, não de estado montado à mão, e os
números da tela batem com os da suíte: `Ciência 14 de 14` na vitória, `Ciência 12 de 14` na derrota,
Legado `2033` a `992` e `1230` a `1821`.

O achado que vale registrar: a primeira versão da suíte dava a ordem do jogador depois dos rivais,
dentro do mesmo turno, e a semente 7 fechava por cultura no turno 105. A ordem do jogo é o jogador
decidir e só então apertar N, e nessa ordem a mesma semente fecha por ciência no turno 130. As duas
versões terminam a partida, então a prova passava dos dois jeitos; o que estava errado era o
conteúdo que ela fixava.

## 6. O que não foi feito, e não é esquecimento

O **desenho do cartão único** é o que sobra da fatia 2 do §8 da nota 96. A regra que ela promete,
nunca dois cartões na tela, entrou depois deste relatório e está na seção 10.2, provada. O que não
entrou foi o desenho: o §4 pede o cartão único no canto inferior direito em `360` px, e esse reflow
arrasta o painel da cidade e a coluna de avisos junto, porque as provas de encaixe medem a cidade em
`828` com os avisos abertos, o vão de `16` px entre os dois e o retorno da coluna ao pixel fechado.

Fazer esse reflow com o dono dormindo seria trocar medida aprovada por gosto meu, e é justamente a
tela que ele vai olhar. Fica como a primeira da fila para quando ele estiver acordado, com o
critério de prova já escrito.

## 7. Decisões que esperam o dono

1. **O desenho do cartão único.** A regra de um cartão por vez entrou (seção 10.2); falta decidir se
   o cartão desce para o canto inferior direito em `360` px, arrastando o painel da cidade e a coluna
   de avisos junto, e se a prévia do combate fica ao lado do cartão, como ficou, ou volta para dentro
   dele no lugar das ações. Dentro, o clique no Atacar e no Parar morre, e só a tecla funciona.
2. **Preço da paz.** `OPINIAO_MINIMA_DA_PAZ` está em `30` e o rival só assina com a barra do nível:
   `40` no brando, `55` no normal e `70` no duro (`IA_RIVAL.LIMIAR_DE_PAZ`). Cada tributo custa `15`
   de ouro e vale `10` de opinião, e a mesa cobra mais `20` de ouro enquanto a opinião estiver abaixo
   de `45`. No normal, sair de `30` e chegar a `55` custa três tributos e mais os `20` da mesa: uns
   `65` de ouro. Está documentado na nota 94, não foi mudado: é decisão de desenho, não defeito.
3. **As fatias 3 a 6 da nota 96.** Avisos em fila com contador, texto que não vaza, atalhos com
   busca, e a divisão de `hud.gd` em quatro arquivos. As três primeiras mudam a tela; a última é
   dívida e vem depois.
4. **Margem do turno.** A meta de p95 abaixo de `100` ms foi batida com `11` ms de folga na mediana,
   mas a máquina ocupada passa de `100` em uma de dez corridas. Se ele quiser margem maior, o alvo
   seguinte é `75` ms e o caminho é o plano da IA, que continua sendo o maior item isolado.
5. **O que a partida inteira ainda não cobre.** O save no meio da partida: F5 e F9 não passam pela
   suíte, e a partida inteira roda numa sessão só. A outra metade desta lacuna, os seis donos do
   mapa grande, foi fechada depois deste relatório e está na seção 10. O save em si foi provado
   depois, na seção 10.1; o que continua sem prova é o caminho do menu (F5 e F9) dentro da cena.

## 8. Números da árvore no fim da madrugada

- o último commit de entrega é `723212c`, e este relatório vem depois dele, no mesmo `origin/main`,
  com a árvore limpa;
- `51` suítes e **`15.403` provas com `0` falhas** (`15.338` quando este relatório foi escrito, antes
  da seção 10; `15.377` depois da seção 10.1; `15.403` depois da seção 10.2);
- `--autotest` com `901` provas ok e `0` falhas;
- os oito portões de `tools/portoes.ps1` com `RESULTADO: ok`, espelho em `build/portoes.txt`;
- os seis arquivos de save do dono, em `%APPDATA%\Godot\app_userdata\Civ Proto`, byte por byte
  iguais ao backup de `build/save_backup` depois das capturas. Desta vez o `autosave.json` do dono
  voltou com `14.459` bytes no lugar dos `202.646`, e os seis foram restaurados e conferidos por
  sha256 antes de fechar a rodada.

## 9. O que a madrugada não tocou

- Nenhuma decisão da IA, nenhum preço, nenhum custo, nenhum texto de bloqueio.
- Nenhuma publicação: a `1.1.0` segue no ar como estava, `46.195.612` bytes de zip e o mesmo sha256.
- Nada no servidor, nenhuma tag, nenhum changelog de versão.
- O jogo em andamento do dono: os saves foram copiados antes das capturas e devolvidos depois.

## 10. O que veio depois deste relatório, com o dono dormindo

A fila da seção 7 tinha a lacuna de cobertura como a única coisa sem risco visual na frente. A
primeira metade dela fechou no commit `db1578f`: a suíte da partida inteira agora joga também no mapa
da cena, `34x24`, com os seis donos. Duas partidas novas, semente `14` em vitória no turno 89 e
semente `7` em derrota no turno 88, as duas por ciência e antes do limite de 300 turnos.

O que a prova diz, além de "terminou":

- o motor devolve seis donos e os seis são seis povos diferentes (Brasil, Roma, Egito, Estados
  Unidos, Índia, Inglaterra na semente 14);
- no último turno `passos_do_turno` guarda um passo por dono, os cinco rivais e o jogador, nesta
  ordem, o que prova que os seis jogaram e que a ordem do turno é a do jogo;
- a semente `7` vence no mapa pequeno e perde no grande: o tamanho do mapa muda a partida, e a suíte
  não está repetindo o mesmo caminho duas vezes;
- a captura da partida de seis donos saiu da cena inteira, `TURNO 90/300`, `Você venceu por ciência`,
  `Legado você 1822 · outro povo 591`, `Ciência 14 de 14 · Cultura 5 de 5`, em
  `docs/estudio/telas/fim-jogado-vitoria-grande.png`.

Isso é cobertura, não tela nova: nenhum pixel do jogo mudou. A imagem só existe porque a regra da
casa pede prova na tela, e ela mostra a partida de seis donos chegando ao painel pela cena de
verdade.

Fica para a próxima rodada a outra metade da lacuna: o save no meio da partida. F5 e F9 gravam e
leem `user://`, e a prova que falta é salvar no meio de uma partida jogada, continuar, e ver a
partida terminar igual. Enquanto isso não for provado, a frase honesta é "o save não foi conferido
ponta a ponta", e não "o save funciona".

### 10.1 O save no meio, agora provado

A outra metade fechou. `tools/teste_partida_completa.gd` ganhou `_conferir_save_no_meio`: salva no
turno 41 pelo `SalvarScript` do `main`, lê de volta, monta um `Jogo` novo pelo `carregar_retrato` e
continua as duas partidas, a que nunca parou e a que foi salva, até o fim.

- o retrato grava, lê e passa na `conferir` do próprio save;
- o `carregar_retrato` devolve verdadeiro, e turno, semente e tamanho do mapa voltam iguais;
- a `assinatura()` no instante do save sai idêntica à da partida sem parar, 5.340 caracteres de
  estado inteiro;
- as duas terminam em vitória no mesmo turno (90 turnos depois do save, 130 no total), mesmo motivo,
  mesmo vencedor;
- tirado o contador `eventos=`, a assinatura final também é a mesma.

A suíte foi de 65 para **80 provas em 30 s**, e a árvore ficou em 15.377 provas.

**Um achado que fica para o dono:** carregar a partida repete alguns avisos, porque a memória de
"já avisei" não vai no retrato. Na sonda de 106 turnos a partida carregada terminou com 690 eventos
contra 687 da que nunca parou: três avisos de teto de unidades e uma linha de missão de cidade-estado
repetidos no turno seguinte ao save, e uma entrada da partida sem parar que não apareceu na carregada.
O placar, o mapa, as peças e o fim saem iguais. Consertar exige guardar essa marca no arquivo, o que
muda o formato do save, então não foi mexido com o dono dormindo; virou a ressalva número um da
próxima conversa.

**Resolvido em 15/12/2026:** o save passou à versão 7 e guarda as marcas de teto por cidade e de
missão por casa; `tools/teste_avisos_salvos.gd` prova a ida e volta com 64 provas, e o save da versão
6 continua aceito. O detalhe está na [nota 104](104-o-que-faltava-depois-da-1-2-0.md).

Também verifiquei que o save do dono continua intacto: os seis arquivos de
`%APPDATA%\Godot\app_userdata\Civ Proto` saíram byte por byte iguais à cópia de `build/save_backup`
depois da rodada, e o arquivo da prova (`user://teste_save_no_meio.json`) é apagado no fim.

### 10.2 O cartão único, fatia 2, e o erro que o portão pegou

Entrou no commit `723212c`, com a seção §12 da [nota 96](96-a-hud-depois-do-rework.md) reescrita, a
rodada 82 na [nota 07](07-testes.md) e duas imagens de antes e depois.

O que a regra faz: cidade, casa, cartão da unidade e prévia do combate nunca aparecem juntos. O HUD
guarda o cartão do momento numa variável só, `_cartao_ativo`, e a leitura ganha da seleção. Abrir
cidade ou casa fecha o cartão do momento; fechar devolve o cartão da unidade que estava selecionada,
com o mesmo id, porque quem manda no cartão é a simulação; e o `mostrar_unidade` que o `main` chama a
cada atualização do HUD não fura a regra nem desenha um segundo cartão por cima do painel aberto.

O erro, e ele era real: a primeira versão fez o que o §4 pede ao pé da letra, com a prévia do combate
ocupando o lugar do cartão da unidade e o número no lugar das ações. O portão 3 reprovou com `898`
provas de `901`, e as três que faltavam eram as da rota cancelada. A sonda impressa no instante do
clique mostrou `cartao=previa vis=false`: o botão Parar não existia mais embaixo do ponteiro, porque o
`main` mantém a prévia na tela depois que o ponteiro sai do inimigo, de propósito, para o jogador levar
o número até o botão. A correção pôs a prévia ao lado do cartão: `380 x 150`, mesmo pé em `884`, `16`
px de vão, x em `412`, e o cartão fica com os cinco botões. Acima do cartão não cabia: o painel do
progresso ocupa `16..376` por `468..579` na captura do turno 2, e a faixa bateria nele em `47` px.

![A prévia do ataque antes e depois](telas/T7-previa-antes-depois.png)

![O painel da cidade antes e depois](telas/T7-cidade-antes-depois.png)

Números: `teste_acessibilidade` de `841` para `861` provas, `teste_titulo` de `304` para `310`, a
árvore em `51` suítes e `15.403` provas, `--autotest` com `901` ok e `0` falhas, e os oito portões com
`RESULTADO: ok`.
