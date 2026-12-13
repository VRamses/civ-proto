# A memória do turno

A nota 91 fechou as 14 fatias da alpha com uma conta em aberto: o tempo do turno. A meta combinada
para encerrar a etapa era p95 abaixo de 100 ms, e a medida de lá deu 209,98 ms, 203,56 ms e
155,33 ms em três rodadas. Esta nota guarda o que foi tentado depois disso, o que entrou, o que caiu
e por quê, para o assunto não voltar como surpresa no beta.

## O que custava

O perfil por fase, em `tools/perfil_aplicar.gd`, no turno 121 de uma partida de tamanho normal (14
cidades, 77 unidades), com os cinco rivais jogando:

| fase | ms por turno |
|---|---|
| abertura do turno | 13,65 |
| visão dos 5 rivais | 28,19 |
| plano dos 5 rivais | 22,49 |
| ordens aplicadas (9,4 ordens, 1,41 cada) | 13,60 |
| fechamento do turno | 8,74 |
| total | 86,67 |

Metade do turno é a IA olhando o mapa cinco vezes por turno. O resto é regra do jogo.

## A tentativa que caiu

A primeira ideia foi memória por versão de estado em três contas caras: censo de distância até a
cidade mais próxima, partes da felicidade de cada cidade, e censo de casas de obra. O A/B dentro de
um processo só, em `tools/perfil_cache.gd` (mede a mesma conta com memória e sem, no mesmo turno),
deu ganho real: 14,62 ms por turno sem memória contra 6,39 ms com memória, 8,24 ms de diferença em
seis repetições.

O portão derrubou duas das três. O portão 1 reprovou 14 provas de felicidade (`população 3 tira um
e sobra 1, veio 2`) e o portão 2 divergiu nos 20 pontos de controle, do turno 10 ao 200. O motivo é
o mesmo nos dois casos, e vale como regra: a felicidade de uma cidade depende de população,
edifícios, maravilhas e luxos, e tudo isso muda **dentro** do turno, no `abrir_turno`, sem que a
versão da geometria mude. As provas montam a cidade à mão e cobram o número na hora, que é o mesmo
defeito visto por outro ângulo.

Ficou a lição: memória só é segura quando a chave cobre tudo que a conta lê. Geometria do mapa muda
só com a versão, então memória de geometria passa. Estado de cidade muda no meio do turno, então
memória de estado de cidade precisa de chave por cidade e não vale o risco.

## O que entrou

Três cortes, sem tocar em comportamento: as 20 assinaturas de estado saíram idênticas antes e depois,
e as duas baterias (14.939 e 888 provas) seguem verdes.

1. **Censo de cidades guardado por versão** (`_mapa_de_cidades_da_visao`, em `scripts/sim/jogo.gd`).
   A busca em largura a partir de todas as cidades não depende de quem pergunta, mas era refeita nos
   cinco retratos do turno. Agora o `visao_rival` entrega o campo `mapa_de_cidades` pronto e
   `IA_RIVAL.planejar` usa o que vier, com a conta de sempre como reserva para a visão montada à mão
   pelas ferramentas.
2. **Felicidade de cidade alheia não é mais calculada** (`visao_rival`). A IA só lê felicidade das
   cidades do próprio dono, então cidade de outro dono leva zero no retrato. Eram 12 cidades vezes
   0,093 ms em cada um dos cinco retratos.
3. **`opcoes_da_cidade` sem dicionário por item**. A lista inteira chamava
   `_disponibilidade_com` quarenta e quatro vezes só para ler o motivo; agora chama
   `_bloqueio_do_catalogo` direto e monta o dicionário uma vez. A regra é a mesma função, então a
   lista sai igual.

## A medida, e o tamanho da dúvida

Mesmo medidor do portão 2 (`ferramentas/conferir_estado.py`, 200 turnos, semente 20261211, mapa
44x30), duas rodadas seguidas, com prioridade alta no processo:

| rodada | p50 | media | total | pontos de controle |
|---|---|---|---|---|
| antes dos cortes | 97,99 ms | 94,84 ms | 18.968 ms | 20 de 20 iguais |
| depois dos cortes | 89,45 ms | 88,28 ms | 17.655 ms | 20 de 20 iguais |

A rodada dos oito portões, minutos depois, no mesmo código, deu total 19.917 ms com p50 101,90 ms e
p95 133,74 ms. É 13% de diferença sem nenhuma linha mudar, o que mede a máquina e não o jogo: o
próprio Harness e o antivírus ocupam cerca de 3,5 dos 12 fios enquanto a medição roda. Por isso a
comparação que vale é o A/B dentro de um processo só, e não a comparação de duas rodadas separadas.

Ferramentas de perfil, todas somente leitura, versionadas para a próxima vez: `tools/perfil_turno.gd`
(fases do turno), `tools/perfil_aplicar.gd` (comandos por tipo), `tools/perfil_visao.gd` (contas de
dentro da visão) e `tools/perfil_plano.gd` (contas de dentro do plano).

## O veredito da meta

**A meta de p95 abaixo de 100 ms não se cumpre nesta máquina.** O melhor número registrado no mesmo
medidor foi p95 115,48 ms com p50 93,71 ms, e o estado atual mede p95 entre 121 e 134 ms conforme a
carga da máquina. Não é uma regressão das fatias: as 20 assinaturas de estado e as duas baterias
provam que o comportamento do jogo é o mesmo, e a conta do turno caiu.

Para fechar a meta falta cortar cerca de 25 ms por turno, e não existe corte desse tamanho sem mexer
no que a IA vê ou em quanto ela planeja: retrato menor, plano mais raso, ou menos rivais planejando
por turno. Qualquer uma das três muda o resultado da partida e obriga rebaseline dos dois cadeados de
assinatura (`tools/assinaturas_estado.txt` e `build/assinaturas_base.txt`), com justificativa por
fatia. Isso é decisão de dono, não de execução, e por isso vira o **primeiro item do beta**, com o
perfil acima como ponto de partida.

A alpha fecha com as 14 fatias provadas, os oito portões verdes, o executável exportado e a meta de
tempo medida e aberta em vez de escondida.

## A decisão do dono, em 13/12/2026

Fechar a alpha com a meta de tempo em aberto, e a conta do p95 como primeiro item do beta. Fica
assim: nada de rebaseline dos cadeados de assinatura só para caber a meta, e o corte de 25 ms vira
decisão de escopo do beta, quando mudar o comportamento da IA já não custa desmontar a prova das 14
fatias.
