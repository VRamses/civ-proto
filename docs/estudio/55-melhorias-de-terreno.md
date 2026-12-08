# 55 - Melhorias de terreno

Contrato da frente que dá ao trabalhador o que fazer. O trabalhador anda, dorme, explora e,
desde esta entrega, constrói: o cartão dele tem o botão Construir, apagado com o motivo quando
a casa não aceita a obra. Este documento é a tabela de dado, a regra, a interface e a ordem de
implementação.

## Tabela

O dado mora em `data/sim/melhorias.json` e a leitura em `scripts/sim/melhorias.gd`.

| id | nome | tecnologia | turnos | onde | rendimento |
|---|---|---|---|---|---|
| fazenda | Fazenda | agricultura | 4 | planície, campo | +1 comida |
| mina | Mina | mineracao | 5 | colina | +1 produção |
| serraria | Serraria | alvenaria | 6 | floresta | +1 produção |

Regras do arquivo, cobradas pela prova:

- toda melhoria exige uma tecnologia que existe em `data/sim/tecnologias.json`;
- todo terreno de `onde` existe na tabela de `scripts/sim/territorio.gd`;
- água e montanha não recebem obra;
- delta nunca negativo e sempre com pelo menos um ponto somado;
- turnos entre 1 e 12.

## Regra única

`melhorias.pode_construir(melhorias, id, tipo, concluidas, melhoria_da_casa)` devolve
`{"pode": bool, "motivo": String}`, no mesmo formato que o painel já lê em outras telas.
A ordem de comando da simulação e o botão do cartão chamam essa função, então não existe a
versão do texto e a versão do clique. Os motivos, escritos para o jogador:

- "melhoria inexistente"
- "não se constrói aqui"
- "não se constrói na água"
- "<melhoria> não cabe em <terreno>"
- "a casa já tem <melhoria>"
- "exige a tecnologia <id>"

## Interface

O jogador vê, no cartão do trabalhador, o botão **Construir  M** na primeira posição da
fileira, antes de Dormir; a tecla M faz o mesmo que o clique. O botão nunca some: ação que a
classe tem e o momento recusa continua na fileira, apagada, com o motivo escrito na linha de
ajuda do cartão, que é a mesma doutrina do Atacar sem alvo e do Fundar sobre cidade.

- aceso, a ajuda diz o que a obra vai ser e quanto custa: "Fazenda: 4 turnos de obra";
- apagado, a ajuda diz por que não dá: "Exige a tecnologia agricultura", "Não se constrói na
  água", "A casa já tem Fazenda", "Obra de Fazenda em andamento: faltam 2 turnos", "Não se
  constrói no centro da cidade", "A casa está fora do território";
- o motivo do terreno é o da regra única, com a primeira letra em maiúscula porque a linha de
  ajuda é frase; a tela não reescreve o texto da regra.

O `hud.gd` monta o veredito com o `pode_construir` e com as três recusas que não são do
terreno (obra em andamento, centro da cidade, fora do território), na mesma ordem do
`_comando_melhorar` de `jogo.gd`. É a duplicação aceita desta frente: o `jogo.gd` não estava no
escopo, e a prova do cartão compara a frase da ajuda com o motivo que a regra devolve.

O clique pede `{"tipo": "melhorar", "unidade": id, "melhoria": id}` com o id que o cartão
sugeriu, e a cena limpa a linha de rota como faz em toda ordem de unidade. Sem melhoria
sugerida (botão apagado), a cena avisa em vez de mandar ordem vazia.

## Rendimento

`melhorias.rendimento_do_tile(melhorias, tipo, melhoria_id)` devolve a base de
`territorio.rendimento_do_tile` mais o delta, nas cinco chaves. Casa sem melhoria devolve
a base intacta, então o jogo pode chamar sempre a mesma função em vez de perguntar antes.

## Peça no mapa

A obra concluída aparece na casa: cada melhoria desenha uma peça 3D no tampo do hexágono da própria
casa, montada junto com a cidade. A escolha da peça mora numa tabela do módulo de modelos, e não na
vista.

| melhoria | peça | o que desenha | triângulos | medida |
|---|---|---|---|---|
| fazenda | `fazenda` | casa, celeiro com telhado de duas águas e silo | 56 | 0,415/0,320/0,185 |
| mina | `mina` | maciço de pedra com pico, boca funda e viga de madeira | 54 | 0,380/0,347/0,220 |
| serraria | `serraria` | galpão com telhado de duas águas e duas toras na frente | 56 | 0,320/0,329/0,200 |

A medida é largura por profundidade por altura, em unidade de jogo.

As três são cenário, não unidade: classe `cenario` em `scripts/modelos3d.gd`, sem faixa de time, sem
sombra e sem deslocamento de voo, base em y=0 e teto de 60 triângulos. A fonte é
`ferramentas/forma/<melhoria>.forma`, o `.glb` mora em `assets/modelos/` e sai do pipeline do
`LEIA.md`, como a árvore e a rocha. A tabela `PECA_DA_MELHORIA` é o único ponto que junta o id de
`data/sim/melhorias.json` ao arquétipo desenhado, e `arquetipo_da_melhoria` devolve vazio para id
desconhecido, então melhoria nova sem peça não derruba a cena.

O que a cena faz no redesenho (`scripts/main.gd`):

- `_criar_cidade_view` monta um nó `Melhorias` sempre, com obra ou sem, e `_montar_melhorias`
  percorre `c.tiles`, o território da cidade, pergunta `jogo.melhoria_da_casa(casa)` e monta a peça
  do arquétipo que `modelos.arquetipo_da_melhoria` devolve;
- a peça é filha da vista da cidade, então a reconstrução (`queue_free` mais montar de novo) leva a
  peça junto e não existe caminho que duplique a peça no mapa;
- a peça é `top_level`, e por isso a posição não passa pela escala de 1,30 da praça: ela assenta em
  `grid.tile_to_world` mais `grid.tile_top` da casa, o mesmo ponto que a unidade usa;
- `_assinatura_da_cidade` ganhou o texto das melhorias erguidas (`x,y:id` ordenado), então a obra
  concluída muda a assinatura e a cidade é refeita para a peça nascer; cidade sem obra continua com
  a assinatura de antes e não é refeita à toa;
- a visibilidade sai da cidade, pela regra que já existia (`_peca_visivel`).

## Situação

Pronto neste commit:

- `data/sim/melhorias.json` com as três melhorias;
- `scripts/sim/melhorias.gd` (carregar, ids, onde, da_casa, rendimento, rendimento_do_tile,
  pode_construir);
- ordem `melhorar` no `jogo.gd`: só trabalhador, só casa do próprio dono, fora do centro da
  cidade, com a tecnologia na mão, gastando o movimento do turno;
- estado da obra na própria unidade (`obra_id`, `obra_turnos`, `obra_casa`): o turno desconta
  um por virada, avisa a conclusão na pilha e cancela a obra de quem sai da casa;
- rendimento: `territorio.rendimento_da_cidade` e `melhor_conjunto` recebem os extras das
  melhorias, e `dados_da_casa` mostra a melhoria e o rendimento dela no painel da casa;
- save: `melhorias` e a obra em andamento entram no retrato, versão de 4 para 5, com migração
  que completa as chaves vazias em vez de recusar o arquivo antigo;
- interface: botão Construir M no cartão do trabalhador, apagado com o motivo na linha de
  ajuda, tecla M e ordem `melhorar` encaminhada pela cena com o id da melhoria sugerida;
- suíte própria `tools/teste_melhoria.gd` com 112 provas (tabela e jogo), no
  `rodar_testes.cmd`; o número sai da própria suíte, rodada em 08/12/2026;
- `tools/teste_acoes.gd` com 207 provas: a fileira do trabalhador e o cartão montado num HUD
  de verdade, aceso com "Fazenda: 4 turnos de obra", apagado com o motivo da regra e também
  com um trabalhador de partida real, que é o caminho que a cena usa;
- 3D: as três peças de melhoria em `ferramentas/forma/`, os `.glb` em `assets/modelos/`, a tabela
  `PECA_DA_MELHORIA` em `scripts/modelos3d.gd` e a montagem no tampo da casa em `scripts/main.gd`,
  lida do estado da simulação a cada redesenho; prova na suíte de modelos (220 provas, 21 a mais)
  e no autoteste de cena (peça no tampo da casa melhorada).

O adversário construir com a mesma regra do jogador entrou no commit `ee29c93`, com 155 provas em
`tools/teste_ia.gd`, então o item que estava nesta lista saiu. O que continua fora do escopo desta
frente, e não é dívida dela:

1. As três peças 3D da melhoria são malha estática, sem osso e sem parte separada, então não existe
   como animar obra em andamento. Animar exige refazer a peça em partes e montar a peça na cena, que
   é a frente de movimento das peças 3D.

Cada passo entra com prova na suíte que já cobre aquele assunto, e o total esperado da
suíte sobe junto.
