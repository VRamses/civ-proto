# 73 - A auditoria final de outro modelo, no lugar do Opus 5.5

> `main`, motor Godot `4.7.2.stable.official.ed1daf0bf`, 11/12/2026, à tarde. Auditoria pedida pelo
> dono depois que o crédito do Opus 5.5 acabou.

## 1. Por que não foi o Opus, e quem foi

A revisão final das seis tarefas estava no escopo desde o começo, e o dono pediu que ela fosse feita
pelo Claude Opus 5.5. Ela foi tentada quatro vezes e não existe uma linha de resposta do Opus neste
repositório: a rota da API responde sempre a mesma coisa, "This model is from OpenCode API, which is
billed from your balance, not your Go subscription. Your balance is empty". A tentativa da sétima
rodada está guardada em `build/opus_final_rodada7.txt`, com código 1, e o mesmo texto apareceu para
`deepseek-v4-pro`.

O que ficou provado na sétima tentativa é que o CLI não tem rota de graça: `opencode models` lista 86
identificadores, todos com o prefixo `opencode/`, e nenhum é da assinatura Go. O único identificador
que respondeu sem saldo foi `deepseek-v4.1-flash-free`, que aceita o nome e devolve texto porque é de
graça por construção.

Por instrução do dono ("use o DeepSeek Pro para validar o que o Claude validaria"), a auditoria foi
feita por DeepSeek, em duas passadas independentes:

| passada | modelo | como | custo |
|---|---|---|---|
| auditoria principal | DeepSeek na rota `auto` do DSH, que roda na assinatura OpenCode Go | subagente `auditor`, sem tocar em arquivo, sem rodar o Godot | fora do saldo da API |
| conferência numérica | `deepseek-v4.1-flash-free` pelo CLI | leitura de `docs/estudio/60` a `72` e comparação número por número | zero |

O relatório inteiro das duas passadas ficou fora do git, em `build\`.

## 2. O veredito que ele deu

| tarefa | veredito | prova que ele citou |
|---|---|---|
| T1, turno da IA | **parcial** | 540 assinaturas conferidas e 193 provas verdes, mas o alvo absoluto não foi escrito e o teto de 250 ms estourou na rodada do portão 2 |
| T2, gravação e carga | **feito** | 40 gravações, p95 10,38 ms contra 30, e a prova de reabrir com a mesma assinatura `25d412a6e0d882ee` |
| T3, portões | **feito** | oito `[OK]` com código 0, 13.700 provas no portão 1 e 748 no 3, `RESULTADO: ok` |
| T4, tela larga | **feito** | nove resoluções, `falhas: 0`, 1,8221 de escala, 282 hexes, barra de 102,0 e relação 1,684 |
| T5, peças a 40 px | **parcial** | as sete medidas batem, mas o quinto critério da tarefa, capturas aprovadas pelo dono, não tem registro |
| T6, silhueta | **feito** | 14 peças, 0 gêmeos, 2 na faixa de alerta, núcleo de 96 para 209 px, e a prova negativa que reprova com 5 por cento de deformação |

## 3. O que ele pegou de verdade, e o conserto

**O teto de 250 ms não vale para toda rodada.** A nota 70 mede 223,07 ms no pior turno, e o relatório
72 repetia isso como se fosse a regra. O portão 2, que roda o mesmo mapa de 44x30 com semente
20261211 e seis povos às 15:27, mediu `p95 200.32 ms | max 264.75 ms`, 5,9 por cento acima do teto.
O relatório passou a dizer as duas coisas e a citar a deriva de relógio da máquina.

**O segundo teste do medidor de escala não podia reprovar nada.** A lista de cartões de
`tools/medir_escala.gd` incluía `_painel_menu`, que é `PRESET_FULL_RECT` como as outras cortinas
(`_painel_fim` e `_painel_pn`) e mede sempre a altura da janela: 900 na base e 790,3 na tela cheia. A
capacidade saía como altura da janela dividida pela altura da janela, e o teste que devia cobrar o
teto de 780 nunca mordia. A cortina saiu da lista, a ferramenta passou a medir `_painel_cidade` em
772, que é o que a nota 64 dizia desde o começo, e a rodada nova fechou com `falhas: 0` e os mesmos
1,8221, 282 e 102,0. Log de antes em `build\r_escala.txt`, de depois em `build\r_escala2.txt`.

**A métrica estava com o nome ao contrário.** `tools/medir_leitura.gd` mede `1` menos a similaridade
de Jaccard e cobra um **piso** de 0,25. O relatório e a nota 65 chamavam isso de "Jaccard 0,331,
teto 0,25", o que lido ao pé da letra reprova o que passa: 0,332 é similaridade 0,668, e o par é
bastante diferente. O texto do relatório foi corrigido e agora explica o sentido.

**O delta E de 28,3 não existe em log nenhum.** A nota 65 registra 28,3 "azul contra roxo"; os dois
medidores guardados, das 12:59 e das 13:16, dizem 27,9 no par naval do dono 3 contra o dono 5. O
relatório passou a usar 27,9, com o nome do par.

**Eram nove cortes, não oito.** A nota 69 recusa o oitavo e a nota 70 registra o nono, então o
relatório que dizia "oito cortes foram tentados, o oitavo foi recusado" se contradizia com a própria
tabela, que tem coluna de nono corte.

**O fechamento estava velho.** `build\fechamento_opus.md`, escrito às 13:25, dizia que a prova de
matar o processo e reabrir não tinha sido executada; ela foi feita às 13:41 e está em
`build\prova_autosave_reabrir.txt`. O mesmo arquivo falava em sete portões e 28 casos de injeção, e
são oito e 31.

## 4. O que ele errou

Ele marcou como divergência o 1,8221 do relatório contra o 1,8233 da nota 64. Não é divergência:
1,8233 é a previsão (1,6 vezes 1,1395) e 1,8221 é a medição, e a própria nota 64 diz que a captura de
tela cheia era anterior à rodada. O relatório passou a separar os dois por escrito, justamente para
essa leitura não voltar.

## 5. O que ficou aberto, com critério de aceite

| # | falta | aceite medível |
|---|---|---|
| 1 | T1: alvo absoluto escrito e linha de base no mesmo mapa | tabela com linha de base e nono corte ambos em 44x30, semente 20261211, 200 turnos, seis povos, na mesma máquina; quociente de p95 de pelo menos 5; três rodadas seguidas com p95 abaixo do alvo escrito e máximo de 250 ms ou menos |
| 2 | T2: morte brusca no mapa de produção, repetida | `taskkill /F` ao fim do turno 20 em 44x30, semente 20261211, seis povos; o processo novo reabre no mesmo turno e com a mesma assinatura no arquivo e na cena, duas execuções independentes, log em `build\` |
| 3 | ~~T3: log da suíte de injeção guardado~~ | **fechado nesta rodada:** `build\portoes_teste_31casos.txt` traz `teste de injecao: casos 31, ok 31, falhas 0` e `RESULTADO: ok`, com os oito portões reprovando sob injeção |
| 4 | T5: capturas aprovadas pelo dono | a nota 65 ou o relatório registra a aprovação com data e o nome das capturas antes e depois |
| 5 | T6: prova negativa reproduzível | um script em `ferramentas\` gera a peça deformada em 5 por cento e `silhuetas.py --portao` sai 1 com `FALHOU` e as mesmas falhas da nota 66, com log guardado |

## 6. A bateria depois do conserto

O conserto do medidor de escala mexeu em `tools\medir_escala.gd`, que é código, então a bateria
inteira rodou de novo: oito `[OK]`, `RESULTADO: ok`, 13.700 provas nas suítes e 748 no autoteste.
Espelho em `build\portoes.txt`, log da rodada em `build\portoes_rodada_auditoria.txt`.

A suíte de injeção rodou em seguida e ficou guardada: `build\portoes_teste_31casos.txt` tem os 31
casos, os oito portões reprovando com código 1 sob injeção e `teste de injecao: casos 31, ok 31,
falhas 0`, com `RESULTADO: ok`.

## 7. Como ler isto

O Opus 5.5 não auditou nada nesta rodada, e este documento não diz que auditou. A auditoria foi feita
por DeepSeek, a pedido do dono, e o que ela encontrou está na seção 3 com o conserto de cada item. O
que ela deixou aberto está na seção 5, com aceite que se mede.
