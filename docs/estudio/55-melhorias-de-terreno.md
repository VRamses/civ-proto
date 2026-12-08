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
- suíte própria `tools/teste_melhoria.gd` com 101 provas (tabela e jogo), no
  `rodar_testes.cmd`;
- `tools/teste_acoes.gd` com 207 provas: a fileira do trabalhador e o cartão montado num HUD
  de verdade, aceso com "Fazenda: 4 turnos de obra", apagado com o motivo da regra e também
  com um trabalhador de partida real, que é o caminho que a cena usa.

Falta, nesta ordem:

1. 3D e IA: peça da melhoria na casa e o adversário construindo como o jogador.

Cada passo entra com prova na suíte que já cobre aquele assunto, e o total esperado da
suíte sobe junto.
