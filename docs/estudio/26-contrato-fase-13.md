# Contrato da fase 13: a cidade aparece

Escrito em 02/12/2026, depois da fase 12 e do relevo por hex, que fecharam os dois
primeiros itens da ordem de retomada do autor em `05-backlog.md`. O item seguinte
dessa ordem é o kit de asset, o E1.6 do Sprint 1, e é ele que dá o nome da fase:
prédio de verdade em cima da casa que tem cidade, com kit CC0 escolhido, decimado e
creditado, no lugar do marcador genérico de hoje.

Até esta rodada a cidade era um marcador de cinco primitivas do motor, com o mesmo
desenho para população 1 e população 25, e sem ler `populacao` nem `edificios`. A
fase troca o marcador por prédios assentes no tampo da casa, e o número de prédios,
o arquétipo de cada um e o nível de melhoria saem do que a simulação já guarda.
Nada de regra nova na hora de desenhar.

O contrato fixa cinco coisas, e todas são conferíveis por comando: o orçamento de
triângulo, o contrato de vista, a regra de licença e crédito, o que se pode fazer no
arquivo do kit para caber no orçamento, e as provas que a fase deixa prontas.

## 1. Escopo e dono de cada arquivo

| item | onde | dono |
|---|---|---|
| kit CC0, arquivos usados e licença copiada | `assets/kits/kenney-castelo/`, que saiu do repositório em 04/12/2026 (seção 11.2) | assets |
| linha de crédito do kit | `CREDITOS.md`, com entrada e saída em 04/12/2026 | assets |
| triângulos medidos por arquivo | `build/relatorio-kit.md`, gerado e fora do versionamento | assets |
| nível de melhoria, calculado do estado | `scripts/sim/jogo.gd` | sistemas |
| lista de prédios e malha do arquétipo | `scripts/construcao.gd` | lead |
| chamada da vista e assinatura da cidade | `scripts/main.gd` | lead |
| suíte nova e modo `--so-construcao` | `tools/teste_construcao.gd` | qa e lead |
| provas novas nas três suítes | `teste_cidade`, `teste_sim`, `teste_conteudo` | qa |
| suíte nova na bateria | `rodar_testes.cmd` | qa |
| documentação da rodada | `02-arte.md`, `05-backlog.md`, `README.md` | docs |

Nenhum arquivo desta lista é escrito por dois donos. O contrato em si só é escrito
por `docs`.

## 2. O orçamento de triângulo

### 2.1 A conta de hoje, sem cidade no mapa

O mapa é gerado por semente, 34 por 24 casas, 816 no total. Na semente padrão
20261129 são 462 casas de terra e 354 de água. A casa de terra custa 30 triângulos
desde o bisel da fase 12 (eram 18 antes dele), a de água custa 6, e a montanha com
pico pode chegar ao teto de 40 por casa:

| Parte do mapa | Conta | Triângulos |
|---|---|---|
| 396 casas de terra sem pico | 396 x 30 | 11.880 |
| 66 casas de montanha no teto | 66 x 40 | 2.640 |
| 354 casas de água | 354 x 6 | 2.124 |
| **total, pior caso** | soma das três | **16.644** |
| total com 462 casas de terra a 30 | 13.860 + 2.124 | 15.984 |

O mapa pesa entre 15.984 e 16.644 triângulos. O segundo número é o pior caso, com as
66 casas de montanha todas no teto de 40, e é a régua contra a qual o prédio da
cidade passa a ser medido.

### 2.2 O teto da fase

| Medida | Teto | De onde vem |
|---|---|---|
| um prédio desenhado | 200 | piso da faixa de 200 a 600 de `02-arte.md` |
| cidade de nível 1 | 600 | 3 prédios x 200 |
| cidade de nível 2 | 1.000 | 5 prédios x 200 |
| cidade de nível 3 | 1.200 | 6 prédios x 200 |
| as cidades do mapa | 14.400 | 12 cidades x 1.200 |
| total do mapa | 31.044 | 16.644 do terreno mais 14.400 |
| `--bench` a 1600 por 900 | 236 | metade dos 473 quadros de 02/12/2026 |

As doze cidades do pior caso saem de número medido mais constante de código: o
jogador terminou com até 8 cidades nas 80 partidas da leva padrão
(`balance-progresso-padrao.txt`) e o rival para em 4 pelo `MAX_CIDADES` de
`scripts/sim/ia_rival.gd`. Seis prédios por cidade é o que cabe num tampo de raio
0,70 com prédio de 0,46 de largura, como a seção 3.5 mostra.

### 2.3 Por que 200 e não os 600 do topo da faixa

A bíblia fixa de 200 a 600 triângulos por edifício de cidade. O contrato toma o
piso, por três motivos que se somam:

1. **A cidade é a peça mais cara do mapa.** Seis prédios no topo da faixa custariam
   3.600 por cidade, e doze cidades custariam 43.200, que é 2,6 vezes o mapa inteiro
   de hoje.
2. **O tampo da casa é pequeno.** O miolo do bisel tem raio 0,70 e recebe seis
   prédios, então cada prédio fica com cerca de 0,46 de largura. Nesse tamanho,
   triângulo acima de 200 não vira detalhe lido: vira custo de vértice.
3. **O kit vem de outro jogo.** Kit CC0 de construção costuma vir com o dobro do
   nosso orçamento, e a decimação só é obrigação se houver um número claro para onde
   decimar (`02-arte.md`, terceira regra da fonte de asset).

O piso de 200 é o mesmo número do teto, e isso é de propósito: abaixo de 200 o
prédio lê como caixa, e aí a fase entrega a dívida declarada, não a arte final. A
seção 10 assume essa dívida.

### 2.4 A conta que liga o terreno à cidade

Uma cidade de nível 3 custa 1.200 triângulos, que é exatamente o que custam 40 casas
de terra (1.200 / 30). O mapa com as doze cidades custa 31.044, que é 1,86 vez o
mapa de hoje (31.044 / 16.644). Cada casa que ganha cidade sai de 30 para 1.230 no
pior caso, então uma cidade custa o mesmo que quarenta casas: é o item mais caro do
mapa e o único que cresce com o jogo, porque a casa do terreno é fixa em 816 e a
cidade não.

## 3. O contrato de vista

### 3.1 O modelo é a única fonte

A vista lê três coisas de `jogo.cidades` e nada mais: `dono` (a cor do anel e do
telhado), `populacao` (quantos prédios) e `edificios` (quais arquétipos). Qual casa
tem cidade vem de `jogo.cidades`; a vista não guarda lista de cidade própria nem
decide que uma casa virou cidade. A vista escolhe posição e giro dentro do tampo, e
só isso.

### 3.2 O nível de melhoria nasce no modelo

Os três níveis moram em `scripts/sim/jogo.gd`, numa função `nivel_de_melhoria` que
devolve 1, 2 ou 3:

| Nível | População | Prédios |
|---|---|---|
| 1 | 1 e 2 | 3 |
| 2 | 3 a 5 | 5 |
| 3 | 6 ou mais | 6 |

O corte em 6 sai do próprio crescimento: o alvo de comida é `CUSTO_CRESCIMENTO_BASE`
10 mais `CUSTO_CRESCIMENTO_PASSO` 6 por passo, então chegar a população 6 custa 110
de comida somados os cinco degraus (10, 16, 22, 28 e 34). O nível não vira campo novo
e não muda o formato de salvamento: é função da população, que a versão 2 do
salvamento já grava desde antes desta fase.

Hoje a vista fatia a população por conta própria, com `clampi(populacao, 1, 3)` em
`scripts/construcao.gd`, e é isso que o contrato corrige: corte de população é regra
de jogo e mora no modelo, não em quem desenha.

### 3.3 A vista não tem limiar nem regra

Nenhum número de população, de comida ou de custo aparece em
`scripts/construcao.gd`. A prova varre o arquivo atrás dos limiares 3 e 6 e falha se
achar. O único número que a vista pode ter é de geometria: posição, escala e giro.

### 3.4 A vista é refeita por assinatura, não por quadro

A cidade é remontada só quando a assinatura dela muda, e a assinatura tem de
carregar tudo o que muda o desenho: `populacao`, `edificios` e `dono`. Hoje
`_assinatura_da_cidade` em `scripts/main.gd` monta `populacao|edificios` e esquece o
dono, então a cidade tomada pelo rival continua com o anel e o telhado na cor do dono
anterior. É defeito de contrato, não de gosto.

O custo do desenho é limitado por construção: um nó de desenho por prédio, no máximo
6 por cidade, todos com o mesmo material e as mesmas malhas em cache por arquétipo e
cor. Doze cidades custam no máximo 72 nós de desenho, contra as 5 primitivas do
marcador antigo.

### 3.5 Geometria dentro do tampo

O tampo da casa tem miolo de raio 0,70 (`BISEL_RAIO` em `scripts/hex_grid.gd`) e
nenhum prédio pode passar dele, senão o prédio flutua na borda do hexágono:

| Medida | Limite | Conta |
|---|---|---|
| centro do prédio ao centro | 0,21 | 0,46 x `ESPALHAMENTO` 0,45 |
| meia largura do prédio | 0,46 | 0,30 x `ESCALA_DA_VILA` 1,55 |
| pior caso somado | 0,67 | 0,21 + 0,46, abaixo de 0,70 |

O prédio assenta em `grid.tile_top(tile)` mais 0,12 de degrau de pedra, e a base
nunca fica abaixo do topo da casa: prédio enterrado não é opção, nem no nível 3.

## 4. Licença e crédito

### 4.1 A regra, copiada de `CREDITOS.md`

- Só entra asset CC0 (domínio público) ou comprado com uso comercial. Nada de
  CC-BY, nada de "grátis para uso pessoal", nada sem licença escrita no repositório.
- Todo asset entra em `CREDITOS.md` no mesmo commit do arquivo, com autor, origem,
  licença e link.
- O arquivo de licença do kit é copiado junto, porque link de página muda e arquivo
  no repositório não.

`CREDITOS.md` está hoje sem nenhum asset externo na tabela. A linha do kit de
construção é a primeira linha real dessa tabela, e a data entra na tabela "Registro
de mudança" no mesmo commit.

### 4.2 O que a linha de crédito precisa ter

| Campo | O que vai escrito |
|---|---|
| autor | nome do autor ou do estúdio do kit |
| origem | nome do kit e de onde foi baixado |
| licença | `CC0 1.0 Universal`, com o arquivo copiado |
| link | endereço da página do kit |
| o que entrou | arquivos usados e arquivos descartados |

### 4.3 Se o kit não chegar até o fim da fase

A fase não muda de escopo se o kit não chegar: o orçamento, o contrato de vista e as
provas são os mesmos, e a malha em código de `scripts/construcao.gd` fica como ponte
declarada, com a mesma interface de arquétipo. Nesse caso a linha de crédito não
entra, porque não entrou arquivo de terceiro, e a dívida vai escrita na seção 10. O
que não pode acontecer é entrarem arquivos de kit sem a linha de crédito, e a prova
da seção 7.1 cobre exatamente esse caso.

## 5. Decimação

### 5.1 O que é aceitável fazer no arquivo do kit

1. Simplificar a malha até o teto de 200 por prédio, medindo antes e depois, arquivo
   por arquivo.
2. Juntar as peças de um mesmo prédio numa malha só, para virar um nó de desenho.
3. Reescalar e reposicionar o prédio para assentar no tampo.
4. Remover o material do kit: todo prédio recebe o material do estúdio, pela regra 6
   da bíblia de arte, e a cor de parede e telhado entra por vértice.
5. Descartar arquivo do kit que não é usado, registrando o descarte no relatório.

### 5.2 O que não é aceitável

1. Trocar a proporção do prédio para "caber melhor": a proporção do kit é o que dá
   escala ao mapa.
2. Refazer o modelo à mão sem registrar, porque aí o crédito do autor deixa de valer
   para o que está no repositório.
3. Deixar arquivo de kit no repositório sem uso e sem crédito.
4. Reduzir a malha abaixo do que a silhueta aguenta e chamar de decimação: o teste de
   leitura da seção 7.3 é o que decide.
5. Baixar kit CC-BY e decimar até "não parecer mais o original": a licença vale para
   o derivado.

### 5.3 Onde os números ficam

`build/relatorio-kit.md`, com uma linha por arquivo: nome, triângulos originais,
triângulos depois da decimação, arquivo de licença e crédito correspondente. O
relatório é o que a prova headless lê para conferir o teto sem abrir o Godot.

## 6. Fora de escopo, de propósito

- **Maravilha.** As 6 maravilhas continuam fora do jogo, e com elas o orçamento de
  1.500 a 3.000 triângulos por peça.
- **Recurso no mapa e melhoria de terreno.** As 24 melhorias de terreno e os 12
  recursos continuam pendentes em `05-backlog.md`, e nenhum deles vira prop agora.
- **Unidade.** A unidade continua sendo cápsula com material próprio. Trocar por kit
  é item próprio, porque mexe em `_criar_unidade_view` e nas provas de unidade.
- **Contorno de 1,5 px por casco invertido.** A bíblia pede contorno em unidade e
  edifício, e hoje nenhum dos dois tem. Entra depois, num passe só, porque o passe é
  do material e não do prédio.
- **Três níveis de arquitetura por era.** O nível 1, 2 e 3 desta fase é tamanho de
  cidade, não estilo de era. Pedra, tijolo e metal por era exigem o mapa de era no
  modelo, que não existe.
- **Animação, fumaça, bandeira e gente andando.** Nada de prop animado nesta fase.
- **LOD por distância e oclusão.** Cidade longe continua desenhada inteira.
- **Imagem do prédio no painel da cidade.** O painel segue sendo lista com texto.

## 7. Provas

Todos os números desta seção com a palavra **previsto** são conta feita antes de a
suíte existir, com a origem declarada. Número sem a palavra **previsto** é medido e
tem data.

### 7.1 Suíte nova: `tools/teste_construcao.gd`, previsto 30 provas

A suíte segue o formato das outras dezesseis: `extends SceneTree`, um
`_ok(condicao, mensagem)` por prova, rodapé `provas: N | falhas: M` e saída 1 quando
alguma cai. A divisão por grupo é a origem da previsão de 30.

| Grupo | Provas previstas |
|---|---|
| malha e orçamento | 12 |
| vista e nível | 8 |
| licença e arquivo | 6 |
| assinatura e determinismo | 4 |

**Malha e orçamento (12).** Os seis arquétipos desenham malha com face; nenhum prédio
passa de 200 triângulos; cidade de nível 1 cabe em 600; nível 2 cabe em 1.000; nível 3
cabe em 1.200; a malha em cache não é remontada na segunda chamada; há um nó de desenho
por prédio; no máximo 6 por cidade; o telhado usa a cor do dono; arquétipo desconhecido
cai em casa; a contagem de triângulo sai da malha e não de tabela; a malha sai com
normal por face, como a casa do terreno.

**Vista e nível (8).** `nivel_de_melhoria` devolve 1, 2 e 3 nos cortes; é monótona na
população; os prédios por nível são 3, 5 e 6; a vista não tem os limiares 3 e 6 no
arquivo; cidade sem edifício desenha só casas; a lista é estável para a mesma cidade;
duas cidades de mesmo tamanho não saem iguais; nenhum prédio passa do miolo de 0,70.

**Licença e arquivo (6).** Nenhum arquivo de modelo em `assets/` sem linha em
`CREDITOS.md`; toda linha de crédito tem autor, origem, licença e link; nenhuma
licença fora de CC0 ou comprada; o arquivo de licença existe quando há kit;
`build/relatorio-kit.md` cobre todo arquivo usado; nenhum arquivo de kit sem uso
declarado.

**Assinatura e determinismo (4).** A mesma cidade gera a mesma malha em duas
chamadas; a assinatura muda quando a população muda; muda quando o dono muda; e não
muda quando nada muda.

### 7.2 Suítes existentes, previsto

| Suíte | Hoje | Previsto | O que entra |
|---|---|---|---|
| `teste_cidade.gd` | 196 | 204 | nível e prédios por nível |
| `teste_sim.gd` | 230 | 234 | nível, determinismo, salvamento |
| `teste_conteudo.gd` | 29 | 32 | todo edifício com arquétipo |

A coluna "Hoje" é do estado de 2 de dezembro de 2026, conferido em `README.md`.

### 7.3 Provas de cena no `--autotest`, previsto 208 para 219

Onze provas novas, na mesma varredura que hoje roda 208 provas de cena:

1. cada cidade da cena tem nó de vista com malha, e a contagem bate com
   `jogo.cidades`;
2. a malha da cidade cabe no teto do nível dela, contada por `triangulos()`;
3. a cidade do jogador e a do rival usam o mesmo arquétipo e diferem na cor;
4. crescer a população de 2 para 3 e para 6 muda a malha desenhada;
5. a malha só é remontada quando a assinatura muda, contando as chamadas de
   `montar`;
6. tomar a cidade do rival troca a cor do anel e do telhado no mesmo turno;
7. nenhum prédio desenhado passa do miolo de 0,70 da casa, medido no nó;
8. nenhum prédio desenhado fica abaixo do topo da casa;
9. a captura do enquadramento de abertura tem a cidade com área de pixel medível;
10. teste de leitura da bíblia: em preto e branco, a cidade separa do terreno;
11. teste de leitura da bíblia: na miniatura de 320 px, a cidade ainda aparece.

### 7.4 A bateria depois da fase, previsto

| Medida | Hoje | Previsto |
|---|---|---|
| suítes headless | 16 | 17 |
| provas headless | 2.391 | 2.436 |
| provas do validador | 25 | 25 |
| provas de script somadas | 2.416 | 2.461 |
| provas de cena | 208 | 219 |

A conta das 2.436: 2.391 mais 30 da suíte nova, 8 da cidade, 4 da simulação e 3 do
conteúdo. O validador da proposta não muda, porque a fase não mexe em `data/sim/`. A
coluna "Hoje" é do estado de 2 de dezembro de 2026.

### 7.5 O que prova nenhuma prova

Verde na bateria não prova que a cidade ficou legível. Quem decide isso é o teste de
leitura da bíblia de arte: preto e branco, miniatura de 320 px e olho novo, sobre a
captura de cada nível. É revisão de arte, não de código, e a fase só fecha com as
duas.

## 8. Comandos para reproduzir

```
set GODOT=Godot_v4.7.2-stable_win64_console.exe
rodar_testes.cmd
```

Roda as dezessete suítes headless e imprime o total de falhas. A suíte nova entra no
laço como `construcao`.

```
%GODOT% --headless --path . --script res://tools/teste_construcao.gd --quit
```

Roda só a suíte nova, que mede o orçamento de triângulo e as regras de crédito.

```
%GODOT% --path . --autotest
```

Roda as provas de cena e termina com `AUTOTEST OK` e código 0, ou `AUTOTEST FALHOU` e
código 1.

```
%GODOT% --path . --so-construcao
```

Modo novo, no mesmo espírito do `--so-textura`: roda só as provas de cena da cidade,
para quem mexe em `scripts/construcao.gd` não esperar a varredura inteira.

```
%GODOT% --path . --bench
```

Mede quadro por segundo com a cena parada. O limite da seção 2.2 é 236.

```
%GODOT% --path . --shot=capturas/cidade-3d.png
```

Grava a captura do enquadramento de abertura para o teste de leitura.

## 9. Medido hoje, estado de 2 de dezembro de 2026

Números desta seção no estado de 2 de dezembro de 2026, antes de a cidade entrar no
mapa. Nenhum deles é previsão. A bateria, as provas de cena e as casas do mapa vêm de
`README.md`; os quadros por segundo vêm de `02-arte.md` e de `25-contrato-fase-12.md`,
seção 9.4, medidos com vsync desligado a 1600 por 900.

| Medida | Valor |
|---|---|
| suítes headless | 16 |
| provas headless | 2.391 |
| provas da suíte de textura | 54 |
| provas do validador da proposta | 25, com 0 aviso |
| provas de cena no `--autotest` | 208 |
| `--bench` a 1600 por 900 | 461 e 473 quadros |
| casas no mapa | 816, 462 de terra e 354 de água |
| triângulos do mapa | 15.984 a 16.644 |
| população por cidade na leva padrão | 22,3 em média |

Os dois últimos números são conta, não leitura: os triângulos saem da conta da seção
2.1 e a média sai de `balance-progresso-padrao.txt`, com 7.409 de população somada em
332 cidades nas 80 partidas, o que dá 22,3 por cidade. A população somada de um lado
vai de 22 a 168, e o jogador termina com 1 a 8 cidades.

## 10. O que continua ruim

### 10.1 O prédio em código é ponte, não entrega de arte

A malha gerada em código tem 18 a 40 triângulos por prédio, muito abaixo do piso de
200 da faixa da bíblia, e hoje só entra quando falta o `.glb` do arquétipo. Ela resolve silhueta e
orçamento, e não resolve detalhe: não tem janela, porta, beiral trabalhado nem variação de telha. O
kit CC0 foi recusado e saiu do repositório em 04/12/2026 (seção 11.2), então a cidade continuou um
conjunto de caixas com telhado de duas águas até a fase 14 trocar a geometria pelos
`assets/modelos/construcao/*.glb`, que medem de 148 a 540 triângulos e mantêm a dívida de detalhe
escrita aqui.

### 10.2 O nível 3 é o normal da partida, não o raro

Nas 80 partidas da leva padrão a média por cidade é 22,3 e a população somada de um
lado chega a 168. Com o corte do nível 3 em população 6, quase toda cidade é nível 3
a partir do turno 20 ou 30, então os níveis 1 e 2 aparecem só no começo da partida.
Se o autor quiser cidade pequena por mais tempo, o corte é decisão de arte e de
balanceamento, não de código, e mexer nele muda a conta da seção 2.2.

### 10.3 A cidade não tem rua, muro nem desenho de conjunto

Seis prédios assentados em posições fixas dentro do hexágono dão impressão de vila, e
não de cidade com traçado. Muro acompanhando a fronteira do território, rua ligando
cidade vizinha e distrito fora do hexágono central são desenho de conjunto, e nenhum
deles cabe nesta fase.

### 10.4 A escala do kit nunca chegou a ser provada contra o mapa

O mapa tem 34 por 24 casas de raio 1,0 e a casa de terra é um prisma de 30
triângulos. Um prédio de kit com proporção de prédio grande poderia fazer a casa parecer
pequena demais, e é exatamente o risco que `05-backlog.md` registra para o item E1.6.
O kit saiu do repositório antes dessa prova (seção 11.2), então o risco do E1.6 passou a ser o do
`.glb` autoral: um prédio de 148 a 540 triângulos contra a casa de terra de 30, com a mesma dúvida de
proporção. A prova continua sendo a captura e o teste de leitura, não a bateria.

### 10.5 A dívida continua sendo a mesma do resto do mapa

Contorno de 1,5 px por casco invertido, sombra própria por prédio, variação de prop
procedural e unidade com material do estúdio continuam fora, como na fase 12. A
cidade aparece nesta fase; ela não fica pronta para uma captura de loja.

## 11. Fechamento da fase, medido em 2 de dezembro de 2026

A fase fechou no mesmo dia em que este contrato foi escrito. Esta seção é a
reconciliação entre o plano das seções 2, 3 e 7 e o que ficou no repositório; onde as
duas colunas divergem, vale a medida, e a linha diz por quê.

| Medida | Plano | Entregue |
|---|---|---|
| suítes headless | 17 | 17 |
| provas headless | 2.436 previstas | 2.451 |
| suíte nova de cidade | 30 previstas | 60 medidas |
| provas de cena no `--autotest` | 219 previstas | 224 |
| provas do validador | 25, 0 aviso | 25, 0 aviso |
| `--bench` | dentro do limite de 236 | 473 sem textura e 460 com textura |
| teto por prédio | 200 | 40 |
| teto por cidade | 600, 1.000 e 1.200 por nível | 192 fixo, sem nível |
| cidade mais cara medida | 1.200 pela conta do plano | 154 |
| arquivos de modelo no jogo | kit desenhado | nenhum |

A coluna Entregue é a medida do fecho da fase 13. A malha de hoje é outra: os `.glb` de
`assets/modelos/construcao/` medem de 148 a 540 triângulos por prédio, o teto por prédio é 600 e o
teto por cidade é 2190 (`scripts/construcao.gd:17-18`), e a cidade medida vai de 196 a 1.994
(`02-arte.md`).

### 11.1 O que saiu diferente do plano

**O nível de melhoria não nasceu no modelo.** A seção 3.2 pedia
`nivel_de_melhoria` em `scripts/sim/jogo.gd`, com corte em população 2 e 6, e a vista
lendo o nível. O que entrou foi a vista decidindo sozinha: `clampi(populacao, 1, 3)`
casas e até três edifícios da lista, sem campo novo no save e sem regra nova na
simulação. A conta do plano dava 3, 5 e 6 prédios por nível; a medida desenha de 1 a 6.
Mover o nível para o modelo continua valendo, porque a vista e o modelo precisam da mesma
regra de nível.

**O teto por prédio era 40, não 200.** A malha em código mede de 18 a 40 triângulos por
prédio, e o teto dela era 40 para deixar folga sem convidar detalhe. O 200 da
seção 2.3 era o teto da peça de kit, não desta malha: as composições do kit mediam de
348 a 586, todas acima de 200. Com o kit fora do repositório (seção 11.2), a cidade passou a usar os
`.glb` de `assets/modelos/construcao/`, que medem de 148 a 540, e o teto do arquivo hoje é 600 por
prédio e 2190 por cidade (`scripts/construcao.gd:17-18`).

**A suíte nova mede 60 provas em vez de 30.** A previsão de 30 supunha prova de tabela
chumbada. A suíte mede o arquivo: cada faixa de triângulo sai da malha montada, cada
contagem sai de `predios()`, e o mesmo arquivo roda 24 ids de catálogo, 6 arquétipos,
280 combinações de cidade e 168 lugares. Foi por isso que ela dobrou.

**Três das onze provas de cena do plano não existem como planejadas.** A contagem de
chamadas de `montar` virou prova de assinatura, que é o mesmo caminho que decide
refazer a peça e não exige instrumentar o arquivo. O teste de leitura em preto e
branco e o da miniatura de 320 px não foram rodados: são revisão de olho, não de
código, e ficam como dívida declarada. As provas de cena da cidade ficaram em
dezesseis, dez a mais que o plano, e cobrem assentamento no tampo, praça, material
único, teto, contagem e assinatura.

**As provas das suítes existentes não entraram.** A seção 7.2 previa provas de nível
em `teste_cidade.gd`, `teste_sim.gd` e `teste_conteudo.gd`. Como o nível não existe no
modelo, não havia o que provar: as três suítes seguem sem prova de nível.

### 11.2 O kit entrou no repositório e saiu dele sem entrar na cidade

O Kenney Castle Kit 2.0 é CC0 e foi importado em 02/12/2026: 64 peças, a paleta e o arquivo de
licença original, 11.606 triângulos medidos. Duas peças foram decimadas, `wall-corner-half-tower` de
632 para 556 e `tree-large` de 229 para 196, e o `LEIA.md` da pasta trazia doze composições medidas,
de 196 a 586 triângulos. Nenhuma peça dele apareceu no mapa.

O motivo de não ter entrado está na regra de material da seção 4: peça do kit vem com paleta de 512
por 512 e com material próprio, e a bíblia de arte proíbe modelo com material do kit dentro do jogo.
Usar o kit exigiria um shader de paleta que amostrasse a paleta pelo UV da peça e aplicasse a luz do
estúdio por cima, e esse shader nunca existiu. A cidade do mapa ficou na malha em código, que a seção
4.3 já autorizava como ponte declarada, e na fase 14 ela passou a usar os `.glb` autorais
(`02-arte.md`).

Em 04/12/2026 o dono recusou o kit: ele saiu do repositório na mesma data, a linha dele saiu do
`CREDITOS.md` junto, e `assets/kits/` deixou de existir. O que a próxima rodada herda não é a troca
arquétipo por arquétipo do kit, que não tem mais objeto: é o que falta na arte da cidade, na seção
11.3.

### 11.3 O que a próxima rodada herda

1. **`nivel_de_melhoria` no modelo**, para a vista parar de ter corte próprio.
2. **Custo de quadro da cidade no bench.** O `--bench` de hoje mede o quadro de
   abertura, que começa sem cidade, então a cidade tem custo de triângulo medido e
   custo de quadro desconhecido.
3. **Leitura em preto e branco e na miniatura de 320 px**, que decide se a vila lê de
   longe. Fechado em 5 de dezembro de 2026, com as duas imagens e os números em 11.4.
4. **Rua, muro e desenho de conjunto**, que a seção 10.3 já declarava fora de escopo.

O shader de paleta do kit saiu desta lista em 04/12/2026: sem kit no repositório, não há peça de kit
para ele amostrar, e o E1.6 fica com o que falta na arte da cidade, não com o shader.

### 11.4 Fechamento do item 3, medido em 5 de dezembro de 2026

A leitura em preto e branco e na miniatura de 320 px, que era o item 3 de 11.3, foi feita e passa.
As duas imagens saem da captura do `.exe` reexportado (`capturas/exe-vila.png`, 1600x900), não da
árvore de trabalho:

- `capturas/vila-cinza.png`, luminância Rec. 601 pixel a pixel. A vila continua legível sem cor: os
  telhados são a mancha clara, a praça é o tampo escuro em volta e a torre se distingue pela silhueta
  recortada. Nenhum prédio se confunde com o terreno.
- `capturas/vila-320.png`, 320 px de largura em vizinho mais próximo, sem reamostragem que invente
  pixel. A 320 px o conjunto lê como "uma cidade no tampo de um hex": o bloco de telhados claros
  ocupa 56x46 px no centro do hexágono da cidade.

O mesmo dia fechou a dúvida que a seção 10 tratava como arte solta: as seis peças que aparecem na
tela vêm dos `.glb` de `assets/modelos/construcao/`, provado em `tools/teste_construcao.gd` (104
provas, 7 delas de 05/12/2026): as seis carregam do disco, `_sem_arquivo` fica vazio, e o número de
triângulos da malha pintada é o do arquivo, então nenhuma cai na malha em código.

O arranjo também passou a ser medido, porque a captura de 05/12/2026 mostrava cinco prédios
encaixados um dentro do outro. Números de hoje, com a cidade cheia, medidos em `tools/_medir_arranjo.gd`
e presos pela prova permanente do mesmo `teste_construcao.gd`:

| medida | valor |
|---|---|
| prédios desenhados na cidade cheia | 6 |
| maior borda de prédio a partir do centro | 0,643 |
| raio da praça (`PRACA_RAIO`) | 0,66 |
| menor folga entre dois prédios | 0,067 |
| escala da peça em relação ao `.glb` (`ESCALA_DA_VILA`) | 0,68 |

O anel de lugares fica a 0,636 do raio da praça, o que dá 0,42 em unidade do mundo, com 72 graus
entre vizinhos. Antes da correção o lugar mais longe do centro ficava a 0,156 e as peças tinham até
0,30 de raio, então tudo se sobrepunha e a cidade lia como um casarão só.
