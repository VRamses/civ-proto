# Contrato da fase 15: a névoa de guerra

Escrito em 02/12/2026, depois do fechamento da fase 14. A fase 14 deu silhueta autoral
a tudo que estava no mapa. A fase 15 muda outra coisa: o que o jogador vê do mapa.

Hoje a partida abre com o mapa inteiro revelado. O rival é visível no turno 1, a cidade
dele aparece antes de qualquer contato, e a exploração não existe como decisão. O batedor
é um guerreiro pior: custa o mesmo, bate menos e tem um movimento a mais, sem que nada no
jogo recompense isso. A névoa resolve as duas coisas de uma vez, porque é ela que dá
função ao batedor e transforma andar pelo mapa em informação.

A regra é toda derivada de posição: visão sai da posição das unidades e das cidades, e a
memória do que já foi visto é o único estado novo. Não existe campo de névoa no mapa, nem
sorteio, nem ruído.

## 1. Escopo e dono de cada arquivo

| item | onde | dono |
|---|---|---|
| regra pura da visão | `scripts/sim/visao.gd` | sim |
| prova da regra pura | `tools/teste_visao.gd` | qa |
| estado da visão, consultas e retrato | `scripts/sim/jogo.gd` | lead |
| envelope v3 e migração | `scripts/sim/salvar.gd` | lead |
| camada visual da névoa | `scripts/nevoa3d.gd` | vista |
| chamada da vista, peças escondidas e provas de cena | `scripts/main.gd` | lead |
| provas de estado no sim | `tools/teste_sim.gd` | qa |
| provas do arquivo salvo | `tools/teste_salvar.gd` | qa |
| contagem de suítes na bateria | `rodar_testes.cmd` | qa |
| envelope e limites do arquivo | `docs/estudio/10-salvar-carregar.md` | docs |
| sistema no doc de sistemas | `docs/estudio/04-sistemas.md` | docs |
| este contrato | `docs/estudio/28-contrato-fase-15.md` | docs |

Nenhum arquivo desta lista tem dois donos na mesma rodada. `scripts/main.gd` e
`scripts/sim/jogo.gd` são do lead porque a mudança atravessa a vista e o modelo.

## 2. O problema que a fase resolve

### 2.1 O mapa inteiro é conhecido no turno 1

O `scripts/main.gd` desenha todas as casas da grade e todas as peças do jogo sem
consultar nada. Isso vale para terreno, cidade, unidade e cenário. A consequência é que
a partida começa com a informação que o jogador deveria conquistar: onde está o rival,
qual o caminho até ele, onde ficam as montanhas que atrapalham o avanço.

### 2.2 O batedor não tem função

`data/sim/unidades.json` tem o batedor com `forca 5` contra `forca 8` do guerreiro, mesmo
custo de 15 e um movimento a mais. Nada no jogo usa esse movimento extra como vantagem:
ele anda mais rápido para lugar nenhum, porque não há nada para descobrir.

### 2.3 A captura do mapa mostra a partida inteira

As capturas de tela do projeto mostram o mapa completo, o que é bom para revisar terreno
e cidade e péssimo para mostrar o jogo: um jogador que abre a captura vê um tabuleiro
resolvido em vez de um mapa a explorar.

## 3. A regra da visão

Toda a regra mora em `scripts/sim/visao.gd`, sem estado e sem nó de cena, para rodar no
headless.

| constante | valor | significa |
|---|---|---|
| `RAIO_DA_UNIDADE` | 2 | casa a até 2 de distância hex da unidade aparece |
| `RAIO_DA_CIDADE` | 2 | idem, contado do centro da cidade |
| `BONUS_DO_BATEDOR` | 1 | unidade de id `batedor` soma 1 ao próprio raio |
| `NIVEL_QUE_AUMENTA` | 3 | origem em casa de relevo nível 3 ou mais soma `BONUS_DA_ALTITUDE` |
| `BONUS_DA_ALTITUDE` | 1 | o que a altitude soma |
| `RAIO_MAXIMO` | 4 | teto do raio somado, para o bônus não empilhar sem limite |

Distância é a do projeto: `(abs(dq) + abs(dr) + abs(dq + dr)) / 2`, a mesma de
`jogo._distancia_hex` e `territorio.gd`. O módulo não conhece a grade, então casa fora do
mapa é filtrada por quem é dono do mapa: `jogo._so_casas_do_mapa`, aplicado na visão e na
memória. Sem esse filtro, peça parada na borda revelava coordenada que não existe, e o
conjunto do HUD contava casa inventada.

Três estados de casa, e é a memória que separa dois deles:

1. **visível**: casa dentro do raio de alguma origem do jogador, agora.
2. **explorada**: já esteve visível alguma vez nesta partida. Fica escurecida, e a peça
   que estava nela some quando sai de visão.
3. **desconhecida**: nunca esteve visível. Fica coberta.

O conjunto explorado só cresce. Unidade que anda para longe deixa a casa no estado
explorado, e é isso que dá memória de mapa ao jogador em vez de amnésia a cada turno.

### 3.1 Atacar depende de ver

Casa explorada mas fora da visão de agora guarda memória, não alvo: o rival anda e bater
no que se lembra seria bater no vazio. Por isso `_comando_atacar` recusa alvo fora da
visão de quem ataca, com motivo `"alvo fora de vista"`, e a recusa vem depois das recusas
de sempre para o motivo delas não mudar de texto. O rival não sofre a regra, porque
`visivel_para` responde sempre verdadeiro para ele (seção 6).

Efeito medido que a fase aceita: fundar cidade não abre casa nova, porque colono e cidade
têm o mesmo raio na mesma casa; o que entra em visão é o território de sete casas que
nasce com a cidade. Tomar cidade também não acrescenta casa, porque quem toma fica em cima
do centro e o disco da unidade desloca o da cidade. Nos dois casos o que a névoa entrega é
permanência: a cidade continua revelando sozinha depois que a unidade sai de cima.

## 4. A regra da tinta

A camada visual é um `MultiMeshInstance3D` com um hexágono de 6 triângulos por casa
coberta, filho de um nó próprio, e material próprio:

| item | valor | por quê |
|---|---|---|
| `SOBRA` | 1.005 | meio por cento, e só no fundo da saia: o tampo fecha no raio exato da casa para a emenda não escurecer duas vezes |
| `DESLOCAMENTO_Y` | 0.06 | fica acima do tampo e da folga do bisel, que tem 0,02 |
| `COR_DESCONHECIDA` | `Color(0.015, 0.0165, 0.0195)` | 1,5 % da luz. Era 10 % até a fase 18, e a 10 % o cume da serra atravessava a tinta como mancha cinza, porque a mistura multiplica e a razão de luz do cume sobrevive à multiplicação |
| `COR_EXPLORADA` | `Color(0.62, 0.64, 0.68)` | 62 %: lê-se o terreno, mas o relevo não compete com o que está em visão |
| mistura | `BLEND_MODE_MUL` | multiplica em vez de cobrir, então a cor do terreno e o bisel continuam valendo |
| sombreamento | `UNSHADED` | névoa não recebe sol; tinta constante é o que faz o mapa ler como mapa |

A tinta sobe até o relevo da casa (`tile_top + altura_do_relevo + DESLOCAMENTO_Y`) e a saia
desce até abaixo do tampo da vizinha mais baixa, com profundidade calculada por casa, entre
1,4 e 2,5 neste mapa. A tabela acima é a da fase 15; a segunda passada da fase 18 está em
[35-terreno-entrega.md](35-terreno-entrega.md).

Uma malha só, com `use_colors` ligado e cor por instância: o estado de cada casa é a cor
da instância, e a reconstrução inteira acontece quando a visão muda, do mesmo jeito que
`fronteira3d.gd` reconstrói a malha da fronteira.

O que a névoa esconde além da tinta:

- unidade de outro dono fora de visão: `visible = false` na vista;
- cidade de outro dono fora de visão: idem, com a barra de vida junto;
- peça de cenário em casa não explorada: sai da `MultiMesh` de árvore e de pedra.

## 5. O que muda no retrato

`scripts/sim/salvar.gd` sobe de `VERSAO 2` para `VERSAO 3`. O estado ganha uma chave
nova, `explorado`, com a lista de casas já vistas do jogador em ordem estável de leitura
(y e depois x), cada casa como objeto `{"x": int, "y": int}`. Não é texto `"x,y"` como o
território: a lista de objetos é o que o retrato já usa para unidade e cidade, e a
conferência do arquivo valida cada entrada com motivo próprio ("casa %d do explorado nao
tem dois numeros").

Arquivo v1 e v2 continua aceito. A migração não inventa memória: partida antiga carrega
com o explorado que a visão do momento cobre, e o resto do mapa fica desconhecido. É a
única leitura honesta, porque o arquivo antigo não guardava o que o jogador já tinha
visto.

## 6. O que a névoa não faz, e por quê

- **O rival continua com visão total.** `scripts/sim/ia_rival.gd` recebe o retrato do
  jogo e decide com ele inteiro. Dar névoa ao rival mudaria o balanceamento medido no
  `docs/estudio/21-relatorio-balance.md` (20 partidas, 11 vitórias por cultura, 4 por
  domínio, 5 por legado), e essa mudança não cabe nesta fase. Fica registrado como
  divergência consciente, não como esquecimento.
- **Névoa não custa movimento nem recurso.** Não existe unidade de reconhecimento paga,
  nem custo para revelar. O que existe é o raio diferente por tipo de unidade.
- **A névoa não esconde território próprio.** Casa do jogador é sempre visível, mesmo sem
  unidade perto: o mapa que o jogador paga para expandir não pode sumir da tela.
- **Não existe névoa no menu nem na captura de arte.** A cena de partida tem névoa por
  padrão. O autoteste desliga a névoa antes das provas de cena antigas, para não invalidar
  prova de peça que já existia, e religa na seção nova; o argumento `--nevoa` monta a
  captura de `capturas/nevoa.png`, com a cidade fundada e a trilha andada antes do clique.
- **A prévia de movimento ainda pensa com o mapa inteiro.** O caminho que o HUD desenha ao
  passar o mouse não consulta a névoa, então ele pode antecipar terreno que o jogador ainda
  não viu. Fica para a fase seguinte, junto com custo de reconhecimento.

## 7. As provas

| onde | o que prova | quantidade |
|---|---|---|
| `tools/teste_visao.gd` | distância hex, alcance por raio, bônus de batedor e de altitude, teto do raio, união de origens, conjunto explorado que só cresce, determinismo | 150 |
| `tools/teste_sim.gd` | visão nasce com as unidades iniciais, andar revela, memória sobrevive ao afastamento, fundar mantém o conjunto e revela o território, capturar mantém a casa da cidade visível depois que a unidade sai, virar turno recalcula, batedor vê mais que guerreiro em todo relevo, casa fora do mapa nunca entra, atacar alvo fora de vista é recusado, rival isento da regra, unidade nova é origem na hora | 141 |
| `tools/teste_salvar.gd` | retrato v3 leva e traz o explorado, arquivo v2 carrega e o explorado nasce do momento | bloco v3 da suíte de 209 |
| `scripts/main.gd` (`--autotest`) | névoa montada, contagem de casas por tinta, unidade rival escondida e revelada, cenário não explorado fora da malha, clique e tecla I em casa coberta que não entregam peça nem painel | 31 |

Toda prova de estado tem que ser provada nos dois sentidos quando o assunto for presença:
casa dentro do raio está visível e casa logo fora não está, com as duas distâncias ditas.

Medido no fecho: 150 no módulo puro, 141 no sim (230 para 371 na suíte), 31 no autoteste
(287 no total) e 2.830 provas headless nas dezenove suítes. As três provas novas de regra
foram conferidas por reversão: tirando cada conserto do `jogo.gd` a suíte acusa 4, 2 e 12
falhas, respectivamente.

## 8. Critério de aceite

A fase só fecha com tudo isto medido:

1. as dezenove suítes de `rodar_testes.cmd` verdes, com o número de provas anotado em
   `docs/estudio/07-testes.md`;
2. `tools/validar.gd` com `RESULTADO: ok` e zero aviso;
3. `--autotest` com `AUTOTEST OK` no editor e no `build/CivProto.exe` exportado;
4. `--bench` sem queda de quadro maior que 5 % contra a medição da fase 14 (165 fps);
5. uma captura nova em `capturas/nevoa.png` mostrando o mapa com as três tintas;
6. commit em português, minúsculo, sem travessão, e push para `main`;
7. `build/CivProto.exe` regerado depois do commit.

Fecho medido em 03/12/2026: as dezenove suítes verdes com 2.830 provas, validador
`RESULTADO: ok, 0 aviso(s)`, autoteste com 287 provas no editor e no exe exportado de
105,01 MB, bench em 165 fps (teto de vsync) com `sem=466 fps com=466 fps` no teste de
textura, e a captura de 654.595 bytes com `visiveis=38 exploradas=23 desconhecidas=755`.

## 9. O que fica para depois

- névoa para o rival, com balanceamento medido de novo;
- maravilhas e recursos, que continuam fora do jogo;
- opções de tela além da alternância de janela cheia;
- teste de usabilidade com pessoa de fora do projeto, adiado pelo autor.
