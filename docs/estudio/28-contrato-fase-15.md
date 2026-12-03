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

A névoa é a **própria superfície do terreno**: ela é pintada no fragmento de
`shaders/terreno.gdshader`, sobre o hexágono que o jogador já vê. Não existe chapa flutuando, nem
malha nova, nem segundo material. A chapa que a fase 15 entregou foi reprovada na conferência visual
por dois defeitos somados. O primeiro é que o avanço que punha o plano sobre a projeção da própria
casa sai de uma conta ortográfica, e a câmera é perspectiva (fov 38 a 15 de distância), então fora do
centro do quadro ele errava alguns por cento de casa. O segundo é que a parede do degrau entre duas
casas cobertas de alturas diferentes é superfície da casa mais alta, e ficava acima da tinta da casa
mais baixa. O resultado lia como mosaico com rejunte brilhante: lascas de terreno iluminado de 5 a 20
px por todo o campo de névoa. Nenhum dos dois defeitos se conserta ajustando a constante do avanço, e
cobrir a parede esticando o hexágono por casa está proibido pelo contrato. Pintando a superfície, não
há plano para errar a projeção nem parede acima da tinta: a parede é a superfície da casa mais alta e
recebe a tinta dela.

O estado de cada casa viaja numa imagem do tamanho do mapa, em `scripts/nevoa3d.gd`, com dois bytes
por casa em `FORMAT_RG8`: `R` com o estado (0 desconhecida, 128 explorada, 255 em visão) e `G` com o
tom. O shader lê a casa do pixel pelo `UV` do vértice, que estava livre (o bioma viaja no `UV2` e o
`ajustar_textura` nunca usou `UV`), e amostra `(casa + 0.5) / tamanho` com filtro `nearest` e sem
repetição, então cada pixel lê exatamente o byte da casa dele, em qualquer canto do mapa.

| item | valor | por quê |
|---|---|---|
| `RAIO_DA_CASA` | 1.0 | o raio do hexágono em `hex_grid.gd`, espelhado no shader para a conta da borda |
| `RAIO_DO_MIOLO` | 0.985 | onde o corpo chapado termina e o anel de contorno começa: 1,5 % do raio |
| `COR_DESCONHECIDA` | `Color(0.015, 0.0165, 0.0195)` | 1,5 % da luz, no corpo da casa coberta. Era 10 % até a fase 18, e a 10 % o cume da serra atravessava a tinta como mancha cinza |
| `FATOR_DO_ANEL` / `COR_DO_ANEL` | 2.6 / `Color(0.039, 0.0429, 0.0507)` | o anel de contorno, 2,6 vezes o corpo, é o que faz o mosaico ler |
| `JITTER_MAXIMO` | 0.02 | variação de tom por casa, no canal `G`, tirada de uma conta com as coordenadas |
| `COR_EXPLORADA` | `Color(0.62, 0.64, 0.68)` | 62 % na multiplicação: lê-se o terreno, mas o relevo não compete com o que está em visão |
| casa desconhecida | `ALBEDO = 0`, `EMISSION = tinta`, `ROUGHNESS = 1`, `METALLIC = 0`, `NORMAL` achatada | com albedo zero o sol não entra, porque o motor multiplica o `DIFFUSE_LIGHT` pelo albedo no fim. Só isso não bastou: o **ambiente do céu** não multiplica o albedo e o peso que ele dá a cada face vem da `NORMAL`, então o cume da serra ia de 46 a 53 dentro da tinta. Achatar a `NORMAL` em "para cima" do mundo (uma conta por fragmento, sem leitura de textura a mais) deixa o ambiente igual em toda a superfície e o relevo some de verdade, sobrando só a cor da tinta; o especular já está desligado no `render_mode` |
| casa explorada fora de visão | `ALBEDO = cor * COR_EXPLORADA` | memória: o terreno continua ali, só escurecido, para o relevo conhecido continuar legível |
| casa em visão | nada | o fragmento não é tocado |

As três cores viajam para o shader como `vec3` linear, sem `source_color`: `Color` no GDScript já é
linear, e um `source_color` converteria de novo na subida da uniforme.

A borda do hexágono sai de uma métrica, não de uma máscara de tela: como a casa do pixel vem do `UV`,
o centro dela no mundo sai da mesma conta de `tile_to_world` (`x = raiz(3) * raio * (coluna + linha /
2)`, `z = 1,5 * raio * linha`), e a distância até a aresta é o maior dos três eixos normais dividido
pelo raio inscrito, então a aresta vale exatamente 1,0 e a tinta para no raio da casa, sem invadir a
vizinha.

O anel só vai no tampo. A parede do degrau recebe o corpo da tinta, e não o anel: pintada com o anel
ela virava uma cunha clara de 20 a 40 px entre duas casas cobertas, que é o rejunte brilhante que
reprovou a chapa. Quem separa os dois é a normal do mundo no fragmento, sem dado novo na malha: o
bisel do tampo sobe 0,03 em 0,12 de raio (`BISEL_ALTURA` e `BISEL_RAIO` de `hex_grid.gd`), então ele
é quase horizontal e cai no anel; a parede é vertical e cai no corpo.

`atualizar` escreve a imagem e só chama `texture.update(imagem)` quando um byte mudou. O estado
inteiro é reescrito quando a visão muda, do mesmo jeito que `fronteira3d.gd` reconstrói a malha da
fronteira. `contar_por_tinta()` conta as três tintas em cima da imagem, sem nó nenhum na cena.

Medido em `capturas/nevoa.png` (casa 12,3, distância 15) e `capturas/nevoa-geral.png` (casa 17,12,
distância 40), com `build/medir_prova_pixel.gd`, nos cinco recortes só de névoa das duas capturas:

| recorte | pixels com tom de terreno | pixels acima do nível 90 | pixel mais claro |
|---|---|---|---|
| geral, canto noroeste 300x260 | **0,00 %** | **0** | nível 76 |
| geral, faixa sul 420x260 | **0,00 %** | **0** | nível 76 |
| serra, faixa sul 420x260 | **0,00 %** | **0** | nível 76 |
| serra, canto nordeste 420x300 | **0,00 %** | **0** | nível 76 |
| serra, miolo coberto 200x150 | **0,00 %** | **0** | nível 76 |

O teto da tinta continua sendo o anel: o pixel mais claro de qualquer área coberta é o próprio anel,
nível 76 de 255, contra teto de 90. Varrendo o quadro inteiro das duas capturas em recortes de
400x300, os recortes da captura da serra dão zero em todos e os da captura geral só acusam terreno
onde está a memória e a visão do jogador, que não são cobertura. O `build/captura_depurar_cor.gd`
serve para conferir a classificação num quadro só: corpo em verde, anel em vermelho, e o que a máscara
de tampo tirou do anel aparece sem tinta.

O que a névoa esconde além da tinta:

- unidade de outro dono fora de visão: `visible = false` na vista;
- cidade de outro dono fora de visão: idem, com a barra de vida junto;
- peça de cenário em casa não explorada: sai da `MultiMesh` de árvore e de pedra.

A regra vale para tudo que é desenhado **por cima** do terreno, não só para peça e cenário. Cada
desenho de mundo que pode cair numa casa desconhecida consulta `_casa_mostravel()` antes de aparecer:

- realce do ponteiro (`hover_marker`): era o vazamento maior, 136 de brilho numa casa coberta contra
  53 do corpo da tinta; `hovered` continua acompanhando toda casa, porque o clique e a rota filtram
  por conta própria, mas o disco só acende no que o predicado deixa mostrar;
- disco de seleção: peça do jogador está sempre em casa explorada, então o caso real é o rival
  escondido, e ali o disco não acende;
- disco de alvo e cartão de prévia: a artilharia vê 2 casas e atira em 3, e mirar a terceira pintava
  disco e cartão sobre casa que o jogador nunca viu; os dois passaram a exigir o predicado e, com
  névoa ligada, também `visivel_para`;
- `_tem_inimigo_em` ficou intacto de propósito: mexer nele mudaria o clique (atacar cidade explorada
  mas fora de visão) e esconderia menos, não mais.

Fica aberto, registrado em `docs/estudio/36-interface-estado.md`: a grade de leitura da tecla G
desenha 12 vértices por casa do mapa, inclusive as desconhecidas, e sobe o brilho da casa coberta de
53 para 166 enquanto está ligada. A correção mora em `scripts/hex_grid.gd` (um filtro opcional em
`_add_grid_lines`), fora do escopo desta rodada.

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
| `scripts/main.gd` (`--autotest`) | névoa montada, contagem de casas por tinta, unidade rival escondida e revelada, cenário não explorado fora da malha, clique e tecla I em casa coberta que não entregam peça nem painel, e nenhum desenho por cima do terreno em casa que o predicado não deixa mostrar (realce do ponteiro, disco de seleção, disco de alvo, cartão de prévia) | 50 |

Toda prova de estado tem que ser provada nos dois sentidos quando o assunto for presença:
casa dentro do raio está visível e casa logo fora não está, com as duas distâncias ditas.

Medido no fecho: 150 no módulo puro, 141 no sim (230 para 371 na suíte), 50 no autoteste
(306 no total) e 2.830 provas headless nas dezenove suítes. As três provas novas de regra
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
