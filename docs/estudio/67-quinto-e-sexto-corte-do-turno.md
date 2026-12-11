# 67 - O quinto e o sexto corte do turno

Escrito em 11/12/2026. A nota 61 guardou as quatro primeiras podas do avanço de turno e deixou
registrado o que tinha sobrado: a nota do turno dizia onde estava o peso, e 1.385,54 ms de p95
estavam longe do critério de 100 ms que a análise propôs. Esta nota guarda as duas podas seguintes,
que mexeram em outros dois pontos e não mudaram nada do que o jogo faz.

Os arquivos tocados foram dois: `scripts/sim/jogo.gd`, na conta do rendimento das casas, e
`scripts/sim/territorio.gd`, na escolha das casas que a cidade trabalha. Nenhuma linha da interface,
do salvamento ou do planejamento do rival mudou nesta rodada.

## Onde o tempo estava depois das quatro podas

Perfil fino do turno inteiro, colhido com a instrumentação de `build/perfil2.py` numa execução
headless de 120 turnos, mapa 44 por 30, seis povos, semente 20261211, marcas acumuladas lidas no
turno 100:

| marca | antes do quinto corte | depois do quinto corte |
|---|---|---|
| visão do rival | 4.128,2 ms | 4.758,4 ms |
| plano do rival | 3.993,9 ms | 4.442,0 ms |
| execução do plano | 936,6 ms | 1.031,2 ms |
| produção das cidades | 3.945,0 ms | 374,7 ms |
| rendimento do dono | 837,6 ms | 873,9 ms |
| crescimento das cidades | 835,8 ms | 43,5 ms |
| laço das unidades | 850,6 ms | 26,1 ms |
| fim do turno | 284,4 ms | 306,7 ms |

O número que salta é a produção: 3.945,0 ms para uma fase que só acumula o que a cidade entrega. A
conta era esta. `_produzir_cidade` chama `producao_efetiva`, que chama `producao_turno` e depois, para
saber se o dono está em dívida, `divida_do_dono`. `divida_do_dono` chama `rendimento(dono)`, que
percorre todas as cidades do dono e recalcula o rendimento das casas de cada uma. Como
`_rendimento_das_casas` é a chamada mais cara do jogo, cada cidade com fila custava, por turno, uma
conta de rendimento do império inteiro. Com seis donos de quatro a seis cidades cada, isso era o
mesmo cálculo refeito dezenas de vezes por turno, sempre sobre a mesma população, o mesmo raio e o
mesmo mapa.

## O quinto corte: a memória do rendimento das casas

O rendimento das casas de uma cidade só depende de quatro coisas: o mapa, o centro, o raio e a
população, mais o extra das melhorias de terreno erguidas. Dentro do bloco dos donos do
`avancar_turno` o mapa não muda, o centro e o raio não mudam e melhoria de terreno não é escrita: a
única escrita de `melhorias_das_casas` no turno acontece em `_obra_do_turno`, que roda depois do
bloco. Sobra a população, que muda no laço de crescimento.

`_rendimento_das_casas` passou a guardar o resultado em `_casas_do_bloco`, com a chave sendo o id da
cidade e o valor guardando a população e o raio da conta. Acerto exige a mesma população e o mesmo
raio: cidade que cresceu no meio do bloco é conta nova, e não existe caminho em que a mesma chave
devolva número de outro estado.

A memória tem hora para acender e hora para apagar. `_memoria_das_casas_acesa` nasce falsa, vira
verdadeira no começo do bloco dos donos, volta a falsa antes de `_obra_do_turno` e é zerada também
em `iniciar` e em `carregar_retrato`, junto com o dicionário. Fora do bloco, nem leitura nem escrita:
a conta é sempre a do estado atual.

Ganho, com o mesmo comando de 200 turnos e ainda sem a trava descrita abaixo: p50 de 393,00 para
170,73 ms, p95 de 1.385,54 para 349,71 ms e total de 108.075 para 37.657 ms. A trava entrou depois e
o número final do código que ficou está na conta do fim da nota.

## A armadilha que a bateria pegou

A primeira versão da memória não tinha a chave da população nem a trava. Ela funcionava no jogo e
quebrava uma prova de `tools/teste_melhoria.gd`: a suíte ergue uma melhoria, confere o rendimento da
cidade, apaga a melhoria em `melhorias_das_casas` e espera um número menor. O apagamento acontecia
fora do bloco, mas a memória ainda estava com a entrada escrita durante `jogar_rival`, quando a visão
do rival pede o rendimento da cidade. A prova caiu com
`a melhoria erguida soma comida na conta da cidade, veio 5 e sem ela 5`, e o portão 1 fechou vermelho
em 112 provas de melhoria.

A correção foi a trava: memória desligada fora do bloco e chave com população e raio. Depois disso a
mesma prova fecha verde e a bateria inteira também. O registro fica aqui porque foi o portão, e não a
leitura do código, que mostrou o furo.

## O sexto corte: a escolha das casas lê cada valor uma vez

O perfil seguinte mostrou o rendimento do dono ainda em 873,9 ms. A causa não era repetição de conta,
era conta desperdiçada dentro de uma chamada só: `TERRITORIO.melhor_conjunto` escolhe as casas que a
cidade trabalha por seleção, e a cada rodada da seleção recalculava o rendimento de todas as casas
ainda disponíveis. O mesmo par de casas era comparado várias vezes por chamada, e cada comparação
montava um dicionário de cinco chaves.

Agora a função calcula o valor de cada casa uma vez, na ordem de `tiles_do_raio`, e anda com duas
listas lado a lado: a das casas e a dos valores. A seleção continua sendo seleção, na mesma ordem e
com o mesmo desempate, então o conjunto escolhido é exatamente o de antes; o que saiu foi a conta
repetida. Ganho isolado, medido sobre a versão ainda sem a trava: p50 de 170,73 para 153,12 ms, p95
de 349,71 para 216,88 ms e total de 37.657 para 30.525 ms.

## A conta final

Medido com `tools/medir_turno.gd`, mapa 44 por 30, seis povos, semente 20261211, 200 turnos, headless.
As três colunas da direita são três execuções do mesmo dia, com a mesma semente e o mesmo comando:

| medida | linha de base | quatro podas | quinta poda | quinta e sexta | final, com a trava |
|---|---|---|---|---|---|
| p50 | 1.653,52 ms | 393,00 ms | 170,73 ms | 153,12 ms | 145,75 ms |
| p95 | 5.502,51 ms | 1.385,54 ms | 349,71 ms | 216,88 ms | 196,59 ms |
| máximo | 6.744,65 ms | 1.770,60 ms | 401,46 ms | 338,82 ms | 216,91 ms |
| total dos 200 turnos | 405.626 ms | 108.075 ms | 37.657 ms | 30.525 ms | 27.769 ms |

A linha de base e a coluna das quatro podas são as da nota 61. Contra a linha de base, o código
final está 11,3 vezes melhor no p50, 28,0 no p95, 31,1 no pior caso e 14,6 no total. Contra as quatro
podas, são 2,70, 7,05, 8,16 e 3,89 vezes.

A última coluna é o código que ficou, com a trava. A diferença entre ela e a coluna anterior não é
ganho de poda: a trava não muda resultado nenhum, ela só impede que a memória valha fora do bloco, e
o que aparece ali é a trava mais a variação de rodada. Quem responde pelo ganho do sexto corte é a
coluna "quinta e sexta", medida antes da trava sobre a versão sem ela.

## A prova de que nada mudou

1. Assinatura de estado em 20 conferências ao longo dos 200 turnos: `10` igual a
   `f036bada9d3735c3`, `20` igual a `4526d58a26a6cd57`, `100` igual a `439c12054d309c9b` e `200`
   igual a `3bf087c83ffe2049`, os mesmos hashes da nota 61. As vinte assinaturas saíram idênticas nas
   duas medições desta rodada, antes e depois do sexto corte.
2. Tabela de 540 assinaturas por turno, gerada do `HEAD` anterior às podas: `tools/teste_ia.gd`
   imprimiu `equivalencia: assinatura conferida em 540 turnos de 540 da tabela, 0 divergentes`, com
   as nove configurações de semente, tamanho e oponente.
3. Bateria completa de `tools/portoes.ps1`: portão 1 com 34 suítes e 13.700 provas, portão 3 com 748
   provas de autoteste, 4b, 4c, 4d, 4e e 5 verdes, `RESULTADO: ok`, espelho em `build/portoes.txt`.

## O que ainda falta

O critério de p95 em 100 ms continua **não** atingido: 196,59 ms. O que sobrou está na visão do rival
e no plano dele, que juntos somam 9.200 dos 12.100 ms medidos no turno 100 do perfil de 120 turnos. A
grade da visão é remontada por dono, e são seis donos por turno, com 1.320 casas cada. Compartilhar a
grade entre os donos não é de graça como foi com o rendimento: fundação de cidade, tomada de cidade e
melhoria erguida mudam a grade no meio do turno, e é justamente entre um dono e o seguinte que isso
acontece. A próxima medição tem de responder se um contador de versão do território paga o que custa,
e o plano do rival depende de cortar a marcha, que ainda faz uma busca por peça.

A promessa que fica de pé é a de sempre: nenhuma poda entra sem as 540 assinaturas e as 20
conferências de 200 turnos iguais.
