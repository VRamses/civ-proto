# Tom de voz e microtexto

Como o jogo fala com quem joga. Vale para botão, aviso, tooltip, erro, tela vazia, tutorial e diálogo de líder. O texto é curto porque a tela é pequena e o jogador está no meio de uma decisão.

Este documento é contrato: texto que viola uma regra daqui volta para revisão, mesmo que esteja bonito.

## As sete regras duras

1. **Sem travessão.** Use ponto, vírgula ou dois pontos. Travessão em interface vira pausa dramática e o jogador lê como propaganda.
2. **Sem exclamação.** Entusiasmo se mostra com número e consequência, não com `!`. Exceção: nenhuma.
3. **Botão é imperativo e cabe em 8 palavras.** "Fundar cidade", "Encerrar turno", "Cancelar". O botão diz o que acontece quando se clica nele, não o que a tela é.
4. **Número sempre com unidade.** "Custa 60 de produção", "leva 4 turnos", "mais 2 de ciência por turno". Número solto é adivinhação.
5. **Jargão se traduz na primeira menção.** Na primeira vez que o termo aparece na partida, a frase explica em português comum. Depois disso pode usar a palavra curta. A tabela de vocabulário abaixo é a tradução oficial.
6. **Erro diz o que impede e qual é o próximo passo.** Nunca só "ação inválida". Sempre "não pode: motivo. Tente: alternativa".
7. **Quem fala é o jogo, não a pessoa.** Sem "nós", sem "vamos", sem "você precisa". O sujeito é a regra ou a unidade: "o colono funda a cidade", "a pesquisa precisa de Escrita".

## Vocabulário oficial

Termo que aparece na interface e a explicação que acompanha a primeira menção.

| Termo curto | Explicação na primeira menção |
|---|---|
| Ouro | "dinheiro do império, gasto em manutenção e compra" |
| Ciência | "o quanto seu povo estuda por turno" |
| Cultura | "o quanto seu povo cria por turno, e destrava políticas" |
| Produção | "o esforço de construção de cada cidade por turno" |
| Comida | "o que faz a cidade crescer de população" |
| Felicidade | "o ânimo do império, que trava crescimento quando cai" |
| Território | "as casas em volta da cidade que ela controla" |
| Melhoria | "obra construída numa casa, como fazenda ou mina" |
| promoção | "habilidade extra que a unidade ganha com experiência" |
| Era | "o período histórico que limita o que pode ser pesquisado" |
| Opinião | "o quanto um líder gosta de você, de 0 a 100" |
| Agenda | "o jeito fixo de um líder julgar o mundo, que ele nunca esconde" |

Regra prática: se o termo curto tem mais de duas sílabas e a frase ficaria truncada com a explicação, reescreva a frase. Não invente abreviação.

## Palavras proibidas

| Não use | Use |
|---|---|
| Bora, vamos lá, mãos à obra | o verbo direto: "fundar", "escolher", "encerrar" |
| Ops, opa, eita | "não foi possível" |
| Épico, lendário, incrível, demais | o efeito medido: "mais 3 de produção" |
| Parceiro, amigo, comandante | "seu império", ou nada |
| Buff, nerf, debuff, rushar, upar | "bônus", "penalidade", "acelerar", "melhorar" |
| Build, early game, late game | "formação de cidade", "começo da partida", "fim da partida" |
| Clique aqui | o nome da ação: "ver detalhes", "abrir pesquisa" |
| Sim / Não como rótulo de botão | o verbo da ação: "declarar guerra", "manter paz" |

Palavra em inglês só quando é nome próprio de motor ou de arquivo. Nome de tecnologia, edifício e unidade segue o `data/sim/` e é sempre em português.

## Microtexto por lugar

### Botão

- Até 8 palavras, no imperativo.
- O botão principal da tela é o único com cor de destaque.
- Botão desabilitado continua visível e o tooltip explica o que falta.
- Exemplos: `Fundar cidade`, `Encerrar turno`, `Pesquisar Escrita`, `Declarar guerra`, `Voltar ao mapa`.

### Tooltip

Três partes, nesta ordem: o que é, o que faz, o que custa. Sem artigo no começo.

```
Muralha
mais 5 de defesa na cidade
custa 60 de produção
```

### Aviso de turno

Uma linha, sujeito primeiro, sempre no passado do que já aconteceu. No máximo 60 caracteres. Se precisa de duas linhas, são dois avisos.

```
Roma cresceu para 2.
Jogador concluiu a pesquisa de Agricultura.
O guerreiro chegou ao destino.
```

### Erro

Estrutura fixa: o que impediu, em seguida o caminho.

```
Não foi possível fundar: há uma cidade a menos de 3 casas.
Escolha uma casa livre e tente de novo.
```

### Tela vazia

Nunca só "nada aqui". Diga o estado e a ação que o resolve.

```
Nenhuma unidade selecionada.
Clique numa unidade no mapa para ver as ordens.
```

### Tutorial

Uma instrução por passo, no imperativo, com o alvo nomeado. Nada de explicar sistema inteiro antes do primeiro clique.

```
1. Clique no colono.
2. Clique com o botão direito numa casa de planície.
3. Clique em Fundar cidade.
```

### Diálogo de líder

Frase curta, em primeira pessoa, com o motivo da opinião colado na fala. A fala nunca promete o que a simulação não faz.

```
"Você fundou cidade perto da minha fronteira. Isso me incomoda."
```
Nesse caso a linha de motivo abaixo da fala é obrigatória: `Motivo: cidade a 3 casas da capital, menos 12 de opinião.`

## Números, datas e pontuação

- Número até nove por extenso em frase corrida, algarismo em painel e em tooltip. "duas cidades" no aviso, `Cidades 2` na barra.
- Sempre `por turno` quando é taxa, nunca só `+3`.
- Percentual com o símbolo: `mais 15%`.
- Data e hora não aparecem na interface do jogo.
- Uma frase, um ponto final. Reticências só em carregamento, nunca em fala.
- Maiúscula só na primeira letra e em nome próprio. Título de painel em caixa alta é decisão visual, não texto: nesse caso a caixa alta vem do estilo, com o texto gravado normal.

## Antes e depois

Exemplos de microcopy. Alguns citam efeito que ainda não existe no protótipo; servem para fixar a forma, não como promessa de conteúdo.

| Antes | Depois |
|---|---|
| "Uau! Você descobriu a roda! 🎉" | "Pesquisa concluída: Roda. Caravanas ficam 1 de movimento mais rápidas." |
| "Ops, não pode fundar aqui." | "Não foi possível fundar: a casa é montanha. Escolha uma casa de planície, campo ou floresta." |
| "Buffs de cidade ativos!" | "Roma tem mais 2 de produção pelo edifício Quartel." |
| "Clique aqui para continuar" | "Encerrar turno" |
| "Seu império está feliz :)" | "Felicidade 12. O império cresce normalmente." |

## Checklist de revisão

Dez perguntas antes de aprovar qualquer texto de interface.

1. Tem travessão ou exclamação? Volta.
2. O botão começa com verbo e cabe em 8 palavras?
3. Todo número tem unidade e, se for taxa, diz `por turno`?
4. O erro diz o motivo e o próximo passo?
5. A tela vazia diz o que fazer para sair do vazio?
6. Alguma palavra da lista proibida apareceu?
7. O jargão apareceu antes da tradução oficial?
8. A frase fala com o jogador na segunda pessoa do singular sem "você precisa"?
9. A promessa do texto existe na simulação? Se não, o texto sai.
10. Cabe na largura do componente em 1600 por 900 sem cortar? Se não, encurta.

## Como isso entra no código

- Todo texto de interface mora em constante ou em `data/`, nunca solto no meio de uma função de desenho. Assim o mesmo texto é reusado e revisado uma vez.
- Aviso de turno é gerado pela simulação, então a regra vale também para `scripts/sim/`: `_avisar` recebe frase pronta, no passado, com número e unidade.
- Quando um texto novo é criado, ele entra no teste de forma: o `tools/teste_sim.gd` roda 24 turnos com cidade fundada e confere que todo evento tem `turno` e `tipo` preenchidos, termina em ponto, não passa de 90 caracteres e não usa exclamação nem travessão. Texto novo que quebra a regra reprova o teste na origem.
