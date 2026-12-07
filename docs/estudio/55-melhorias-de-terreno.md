# 55 - Melhorias de terreno

Contrato da frente que dá ao trabalhador o que fazer. Hoje o trabalhador anda, dorme,
explora e não constrói nada: o cartão dele escreve "Melhoria de terreno ainda não existe
no jogo". Este documento é a tabela de dado, a regra e a ordem de implementação.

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
A ordem de comando da simulação e o botão do painel vão chamar essa função, então não
existe a versão do texto e a versão do clique. Os motivos, escritos para o jogador:

- "melhoria inexistente"
- "não se constrói aqui"
- "não se constrói na água"
- "<melhoria> não cabe em <terreno>"
- "a casa já tem <melhoria>"
- "exige a tecnologia <id>"

## Rendimento

`melhorias.rendimento_do_tile(melhorias, tipo, melhoria_id)` devolve a base de
`territorio.rendimento_do_tile` mais o delta, nas cinco chaves. Casa sem melhoria devolve
a base intacta, então o jogo pode chamar sempre a mesma função em vez de perguntar antes.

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
- suíte própria `tools/teste_melhoria.gd` com 101 provas (tabela e jogo), no
  `rodar_testes.cmd`.

Falta, nesta ordem:

1. painel: botão de construir com o motivo do `pode_construir` na ajuda, e a ação
   `melhorar` na fileira do trabalhador (hoje a nota diz que não existe);
2. 3D e IA: peça da melhoria na casa e o adversário construindo como o jogador.

Cada passo entra com prova na suíte que já cobre aquele assunto, e o total esperado da
suíte sobe junto.
