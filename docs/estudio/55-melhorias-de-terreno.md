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
- suíte própria `tools/teste_melhoria.gd` com 47 provas, no `rodar_testes.cmd`.

Falta, nesta ordem:

1. ordem de comando `melhorar` no `jogo.gd`: trabalhador na casa, casa do próprio dono,
   tecnologia na mão, regra do `pode_construir`, custo de movimento do turno;
2. estado da obra: a peça guarda melhoria, turnos restantes e casa; o turno desconta e
   conclui, com aviso na pilha;
3. rendimento da cidade lendo a melhoria da casa (o `_rendimento` do `jogo.gd` passa a
   usar `melhorias.rendimento_do_tile`);
4. save: a melhoria da casa e a obra em andamento entram no arquivo, com a versão subindo
   de 4 para 5;
5. painel: botão de construir com o motivo do `pode_construir` na ajuda, e a ação
   `construir` na fileira do trabalhador (hoje a nota diz que não existe);
6. 3D e IA: peça da melhoria na casa e o adversário construindo como o jogador.

Cada passo entra com prova na suíte que já cobre aquele assunto, e o total esperado da
suíte sobe junto.
