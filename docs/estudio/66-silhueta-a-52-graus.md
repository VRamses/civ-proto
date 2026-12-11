# 66 - A silhueta a 52 graus: o portão da vista do jogo

Escrito em 11/12/2026. Este documento registra uma decisão e a medida que a sustentou: o portão da
silhueta, passo 4e de `build/portoes.ps1` e `ferramentas/silhuetas.py`, passou a medir duas vistas
em vez de uma. A frontal é o plano X por Y. A segunda é a inclinação de 52 graus, que é o
`pitch_deg` -52 de `scripts/camera_rig.gd` e portanto a vista que o jogador vê no mapa. A nota 60
conta a frente de trabalho que mexeu no código (seção 41); esta guarda a decisão, o número do
portão e o limite do que ele prova.

A razão é curta: o medidor antigo via a peça de frente, e a câmera do jogo vê de cima e de frente
ao mesmo tempo, então um par de peças podia passar no teste e colar na tela. O batedor e o colono
já vinham anotados em 0,792 de IoU na medição de 10/12/2026, com a ressalva de que ela era só
frontal. Na inclinação a conta muda, e a inclinação é a vista que o dono vê.

## O pivô do ângulo

A câmera do jogo recebe `cam.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)` em
`scripts/camera_rig.gd`, linha 109, com `pitch_deg := -52.0` na linha 27 e `yaw_deg` 0. Ela olha
pelo eixo -Z local e, nessa rotação, o eixo de cima dela é `(0, cos a, -sin a)`, com `a` o módulo
da inclinação, que é o pitch com o sinal trocado. O chão, que é o plano X-Z do mundo, entra
comprimido na vertical do quadro. O medidor virou esse número por dois motivos: é o ângulo em
que o dono olha o mapa, e é o único em que a profundidade entra no contorno lido a 40 pixels.

A tabela de ângulos ficou assim:

| rótulo | inclinação aplicada | o que mede |
|---|---|---|
| `frontal` | 0 grau | o plano X por Y, a vista que já existia |
| `52` | 52 graus | a inclinação do jogo, `pitch_deg` -52 |

No script, essa tabela é `ANGULOS`, com `("frontal", 0.0)` e `("52", PITCH_JOGO)` e
`PITCH_JOGO = 52.0` logo acima (`ferramentas/silhuetas.py`, linhas 68 e 70). Os três limites são
`LIMITE_GEMEO`, `LIMITE_ALERTA` e `LIMITE_PROPRIO`, nas linhas 63 a 65, e a lista de exceções é
`EXCECOES`, na linha 84. O rótulo é a chave: o relatório, a frase de falha e as exceções usam
`frontal` e `52`, nunca o número com sinal, para não misturar a inclinação com o pitch negativo.

O sinal negativo mora na câmera, não no medidor: a projeção usa o módulo, e a conta `u = x` e
`v = y * cos(a) - z * sin(a)` já carrega a direção de quem olha de cima. Com `a` 0 sobra `v = y`,
que é a frontal; com `a` 52 a profundidade entra na vertical, e a peça que está mais perto da
câmera cai mais embaixo no quadro, como acontece com qualquer câmera que olha o chão de cima. Foi
essa a conferência do sinal: a leitura oposta, `v = y * cos(a) + z * sin(a)`, põe a frente da peça
para cima e descreve uma câmera olhando para o céu, que não é a do jogo.

A perspectiva fica de fora, e isso é escolha medida: a peça ocupa 40 pixels de altura e a câmera
fica a 18 unidades, então a diferença de escala dentro da própria peça é menor que 1 pixel. A
projeção ortográfica mede o mesmo contorno que a câmera desenha.

Cada vista normaliza a própria altura para 40 pixels, porque a altura projetada muda com a
inclinação: o chão inclinado encurta a peça na vertical, e a escala sobe para ela voltar aos 40. É
por isso que a peça fica mais larga na vista de 52 graus. O batedor passa de 18 para 23 pixels de
largura, a legião de 22 para 31, e o núcleo comum, o pixel que as catorze dividem, sobe de 96 para
209 pixels porque a vista inclinada esconde mais o que cada peça tem de diferente.

## O que cada vista enxerga

Saída de `python -X utf8 ferramentas\silhuetas.py`, com a mesma peça nas duas vistas. `larg` é a
largura em pixels, `area` os pixels da máscara e `fracao` a parte da área que sobra depois de
tirar o núcleo comum, que é a assinatura própria de cada peça.

| peça | larg frontal | area frontal | fracao frontal | larg 52 | area 52 | fracao 52 |
|---|---|---|---|---|---|---|
| arqueiro | 18 | 402 | 0,76 | 24 | 576 | 0,64 |
| arqueiro_longo | 20 | 398 | 0,76 | 27 | 603 | 0,65 |
| atlatlista | 20 | 400 | 0,76 | 27 | 583 | 0,64 |
| batedor | 18 | 409 | 0,77 | 23 | 543 | 0,62 |
| besteiro | 15 | 322 | 0,70 | 21 | 549 | 0,62 |
| civil | 17 | 421 | 0,77 | 23 | 571 | 0,63 |
| colono | 18 | 437 | 0,78 | 23 | 622 | 0,66 |
| espadachim | 21 | 387 | 0,75 | 29 | 589 | 0,65 |
| fundibulario | 21 | 418 | 0,77 | 28 | 593 | 0,65 |
| fuzileiro | 19 | 418 | 0,77 | 26 | 615 | 0,66 |
| guerreiro | 23 | 460 | 0,79 | 30 | 645 | 0,68 |
| legiao | 22 | 560 | 0,83 | 31 | 733 | 0,71 |
| mosquete | 17 | 401 | 0,76 | 24 | 591 | 0,65 |
| piqueiro | 18 | 384 | 0,75 | 24 | 551 | 0,62 |

A largura vai de 15 a 23 pixels na frontal e de 21 a 31 a 52 graus; a área, de 322 a 560 e de 543
a 733; a assinatura própria, de 0,70 a 0,83 e de 0,62 a 0,71. Continua muito acima do piso de 0,12
que o portão cobra, então a vista nova não afrouxou a exigência de identidade: ela apertou, porque
o núcleo maior quer dizer que menos pixel distingue uma peça da outra.

## A faixa de alerta e a lista de exceções

Três limites governam o portão. Assinatura própria abaixo de 0,12 da área reprova, porque a peça
deixou de ter identidade. Duas peças que se contêm em 0,80 ou mais e têm IoU de 0,80 ou mais são
gêmeas e reprovam em qualquer vista. Entre 0,75 e o limite de gêmeo fica a faixa de alerta: o par
ainda não é gêmeo, mas já perde leitura a 40 pixels, e par nessa faixa só passa se estiver na
lista `EXCECOES` do script com o valor medido.

A lista é piso, não passe livre. Ganha entrada o par que a medição colocou na faixa, com o IoU da
data, por vista, e a entrada reprova assim que a medição sobe acima do valor registrado. Par fora
da lista que entre na faixa reprova na hora. Foi assim que os dois pares entraram em 11/12/2026,
nenhum por escolha:

| par | IoU frontal | IoU 52 graus |
|---|---|---|
| batedor e colono | 0,792 | 0,631 |
| atlatlista e fundibulario | 0,725 | 0,775 |

- Batedor e colono: capa e fardo em volta do mesmo corpo, e a inclinação separa mais, porque a capa
  sobe e o fardo fica atrás.
- Atlatlista e fundibulario: prancha e funda saem do punho para o mesmo lado; de frente passam, na
  inclinação encostam.

O batedor e o colono é o par que a medição de 10/12/2026 já tinha em 0,792, e o valor da frontal
continua o mesmo: a vista nova não mexeu na antiga. O atlatlista e o fundibulario não estava em
nenhuma lista e apareceu a 0,775 na inclinação; sem o registro a rodada ficaria vermelha no
primeiro dia, e o registro é a medida do dia, não o perdão do par.

## O número do portão

Na árvore de 11/12/2026, com os catorze `.glb` de `assets/modelos`:

```text
python -X utf8 ferramentas\silhuetas.py --portao
silhuetas: 14 pecas, nucleo de 96 px no frontal e de 209 px a 52 graus
4e: PASSOU
```

A linha que fecha a conta traz 0 pares de mesma peça, 2 na faixa de alerta registrada, 0 na faixa
sem registro e 0 falhas. São 91 pares medidos nas duas vistas, e o script devolve 0 nesse caso, 1
quando há falha. O passo 4e do `build/portoes.ps1` guarda as últimas quatro linhas em
`build/portoes.txt`, então o veredito `4e: PASSOU` ou `4e: FALHOU` é sempre a última linha do
bloco.

## A prova de que ele reprova

Um portão que nunca reprova não prova nada. A prova foi feita fora do repositório, em
`%TEMP%\silhuetas-deformado`, com os catorze `.glb` copiados e só o batedor reescrito: os 1.644
vértices de posição dele escalados em 1,05 num eixo. Escala uniforme não serve, porque a
normalização por altura cancela o fator e a máscara sai idêntica.

| deformação | frontal | 52 graus | veredito |
|---|---|---|---|
| 5 % em Y | 0,947 e 0,801 | 0,640 contra 0,631 | FALHOU, 2 falhas |
| 5 % em Z | 0,923 e 0,792 | 0,639 contra 0,631 | FALHOU, 1 falha |
| 5 % em X | 0,880 e 0,773 | 0,797 e 0,605 | PASSOU |

Na frontal, os pares de números são contenção e IoU do batedor contra o colono; a 52 graus, o
primeiro número é o IoU medido e o segundo é o valor registrado. A primeira linha é o que o portão
existe para pegar: a peça mais alta vira gêmea do colono na frontal, e sobe acima do teto na
inclinação. A segunda é o argumento da vista nova: na frontal o IoU fica exatamente o mesmo,
porque mexer em Z não mexe na projeção frontal, e só a inclinação vê a mudança. A terceira é o
controle: estreitar a peça a afasta do colono, os dois IoU caem, e o portão não reprova por
qualquer mudança.

## O que mudou nos documentos vizinhos

Em `docs/estudio/07-testes.md`, a seção do portão 4e foi reescrita para as duas vistas e com a
frase errada corrigida. Ela dizia que o medidor projetava no plano X-Z; a frontal é X por Y, e
projetar em Z lia a peça deitada, porque o glTF exporta com Y para cima. O registro de 10/12/2026
continua lá, agora qualificado como medição com a vista frontal só, e o parágrafo de 11/12/2026
traz o núcleo de 96 e 209 pixels, os dois pares na faixa e a prova do `.glb` deformado.

Em `docs/estudio/60-modelos-3d.md`, a seção 41 é a frente que mudou o código: a conta e o sinal da
segunda vista (41.1), a faixa de alerta e a lista de exceções (41.2), a prova de reprovação (41.3)
e as limitações (41.4). A seção 38.4, que registrou o nascimento do portão em 10/12/2026, dizia
plano X-Z e foi corrigida para X por Y, com um ponteiro para a 41 e a ressalva de que ela fala da
vista frontal só.

## O limite honesto

O portão mede a projeção da malha estática, em Python, com a conta da câmera do jogo. Ele não mede
pixel renderizado nem silhueta com sombra, e a diferença importa. O que fica de fora:

- **Peça sem osso.** As catorze `.glb` têm zero skins, um nó e nenhuma animação, medido nesta
  rodada lendo o JSON de cada uma. O portão vê a pose única que está no arquivo; se a peça ganhar
  esqueleto, membro animado ou troca de arma em tempo de execução, o contorno que o jogador vê
  deixa de ser o que o portão mediu.
- **Sombra.** O sol da cena não desenha sombra de unidade, porque a peça é pequena demais para o
  mapa de sombra de 90 unidades (medido em 08/12/2026 nas capturas). A única sombra que existe é o
  disco desenhado para as peças aéreas: 24 lados, raio 0,34, duas coroas para a borda não virar
  contorno de adesivo, montado em tempo de execução em `scripts/modelos3d.gd`, fora do `.glb`. O
  portão não vê esse disco, e as aéreas também não estão nas catorze.
- **O prato de posse.** Toda peça de unidade assenta num prato que entra na mesma malha do jogo e
  varia de forma por classe (disco, losango, triângulo, barra, anel, seis pontas, quatro pontas).
  Ele não está no `.glb` que o portão lê. O próprio código já mediu o efeito dele: de 506 a 1.550
  pixels quadrados de área projetada a 40 pixels de altura, com Jaccard mínimo de 0,326 entre duas
  classes, em 12/12/2026. O que eu não medi é a direção do efeito nos pares: batedor e colono
  dividem o mesmo prato de corpo, e atlatlista e besteiro o mesmo prato de distância, então é
  provável que na tela eles fiquem mais parecidos do que o portão diz, mas provar isso exige
  rasterizar o prato junto, o que a ferramenta de hoje não faz.
- **Cor.** O portão compara máscara, não tinta. Duas peças com silhueta distinta e cor igual passam,
  como sempre passaram, e duas peças que só se separam por cor a 40 pixels passam sem aviso. O dono
  entra na cor da faixa de time e no prato, e nada disso está na conta. O caso conhecido é do
  próprio prato: mosquete e fuzileiro leem como corpo, porque o alcance deles no json é 1 e o prato
  não tem como saber que são de fogo.

Fica dependendo de olho humano o que o número não decide: se a peça a 40 pixels, com luz, sombra,
prato e barra de vida em cima, ainda lê como a classe dela; qual silhueta mexer quando um par
entra na faixa; e se o par registrado é aceitável de verdade ou só foi aceito no dia da medida. O
portão fecha o que a conta fecha, e o resto continua sendo leitura de tela.

## Como rodar

```text
python -X utf8 ferramentas\silhuetas.py --portao
python -X utf8 ferramentas\silhuetas.py
python -X utf8 ferramentas\silhuetas.py --ascii batedor --angulo 52
python -X utf8 ferramentas\silhuetas.py --portao --pasta %TEMP%\silhuetas-deformado
```

O primeiro roda o portão e é o que o passo 4e chama. O segundo imprime as tabelas das duas vistas
e os 91 pares. O terceiro desenha a máscara em ASCII para conferir a vista com o olho, e o quarto
roda o portão numa pasta alternativa, que é como a prova do `.glb` deformado foi feita.

## Pendências

- A projeção assume yaw 0. Hoje é o que a câmera usa, e nenhum script gira a malha da unidade, mas
  se alguém girar a peça na cena a conta precisa do yaw.
- A lista `EXCECOES` é manual: par que sair da faixa gera aviso sem reprovar, e a entrada deve sair
  na rodada seguinte para o teto velho não proteger um par que já não é problema.
- O passo 4e do `build/portoes.ps1` ainda não lê o código de saída do Python. O veredito já está na
  última linha, mas quem faz o portão reprovar de fato é a tarefa que fecha essa leitura.
- `docs/estudio/02-arte.md` e `docs/estudio/05-backlog.md` ainda dizem plano X-Z. Estão fora desta
  nota, que só registra a decisão da silhueta.