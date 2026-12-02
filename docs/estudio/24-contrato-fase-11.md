# Contrato da fase 11: o ouro e a felicidade passam a cobrar

Escrito em 02/12/2026, depois da fase 10 fechada. A fase 10 segurou a espiral de unidades com
teto fixo e consertou a meta de ciência. O que ficou de fora foi o preço: hoje unidade não custa
nada por turno e cidade não fica infeliz, então o único limite para o exército é o teto, e o
edifício que não rende moeda não tem por que existir.

Este documento fixa as duas alavancas de `04-sistemas.md` que ainda não estavam no código, o item
5 (ouro e manutenção) e o item 9 (felicidade local como modificador), e a consequência que a fase
10 deixou aparecendo: com o teto de unidade em quatro por cidade, a IA do rival bate no teto e
congela a produção, porque ela só sabe enfileirar unidade.

## 1. Escopo e dono de cada arquivo

| item | onde | dono |
|---|---|---|
| manutenção, isenção, dívida e produção pela metade | `scripts/sim/jogo.gd` | lead |
| felicidade local, faixas e multiplicador | `scripts/sim/jogo.gd` | lead |
| defesa e manutenção como dado, esquema v2, validador | `data/`, `tools/validar.gd` | agente dados |
| IA enfileira edifício quando bate no teto | `scripts/sim/ia_rival.gd` | agente ia |
| painel com ouro líquido, dívida, felicidade e a conta da produção | `scripts/hud.gd` | agente hud |
| provas de cena e integração | `scripts/main.gd` | lead |

## 2. Manutenção de ouro

Medido em `tools/_diag_ouro.gd` (descartável, sai antes do commit), três sementes, turnos 20 a 120,
jogador 0 comandado pela mesma IA do rival:

| turno | cidades | unidades | população | ouro bruto |
|---|---|---|---|---|
| 20 | 2 | 3 | 9 | 4 |
| 40 | 4 | 15 | 30 | 6 |
| 60 | 5 | 19 | 53 | 10 |
| 120 | 5 | 20 | 117 | 22 |

Duas coisas apareceram na medição. A primeira é que o ouro bruto cresce com população e cidade,
de 4 para 22 por turno. A segunda é que o número de edifícios construídos pelo jogador comandado
pela IA foi **zero em todas as amostras**: a IA nunca enfileira edifício, só unidade. Isso é
defeito da fase 10, não desta, e está no escopo.

Regra fixada:

- Isenção de **duas unidades por cidade**. O que passar disso custa **um de ouro por unidade**.
- `manutencao_de_unidades(dono)` soma o campo `manutencao` de cada unidade do dono e desconta
  a isenção: `maxi(0, pagas - ISENCAO_POR_CIDADE * maxi(1, cidades_do_dono(dono)))`. A soma do
  campo, em vez da contagem de unidades, existe para uma unidade futura poder custar dois; hoje
  civil custa zero e militar ou naval custa um. O piso `maxi(1, ...)` é o que impede a unidade
  inicial de nascer devendo ouro antes da primeira cidade.
- `manutencao_de_edificios(dono)` soma o campo `manutencao` de cada edifício das cidades do dono.
- `manutencao_do_dono(dono)` é a soma das duas.
- `saldo_de_ouro(dono) = rendimento(dono).ouro - manutencao_do_dono(dono)`.

A isenção de duas por cidade é metade do teto de quatro por cidade da fase 10, e é isso que faz a
conta fechar: exército cheio custa dois de ouro por cidade, que é o que a cidade rende quando a
população passa de vinte. No turno 60 a conta fica em +1, no turno 40 em -1 por poucos turnos, no
turno 120 em +12. Dívida curta no meio do jogo é o que ensina a escolher entre exército e casa;
dívida permanente seria armadilha, e a saída é a população crescer ou o jogador construir edifício
de ouro, que existe no catálogo (Mercado rende 3, Banco rende 4).

Dívida é derivada, não guardada, para o retrato salvo não mudar de formato:

- `divida_do_dono(dono) = maxi(0, manutencao_do_dono(dono) - rendimento(dono).ouro)`.
- No fechamento do turno o ouro nunca fica negativo: `j.ouro = maxi(0, j.ouro + saldo_de_ouro(dono))`.
- Com dívida, a produção da cidade cai pela metade e a unidade não cura naquele turno.
- O aviso é `"Manutenção de %d não cabe no ouro: a produção caiu pela metade e as unidades não curam."`

## 3. Felicidade local

A felicidade é da cidade, não do império, como manda o item 9 do documento de sistemas.

- `felicidade_da_cidade(cidade_id) = FELICIDADE_BASE (2) + soma do campo felicidade dos edifícios - floor(populacao / 3)`.
- Faixas: **contente** com 4 ou mais, multiplicador 1,25 na produção; **neutra** de 1 a 3,
  multiplicador 1,0; **infeliz** com 0 ou menos, multiplicador 0,75.
- O multiplicador vale **só para a produção**. Ciência e cultura ficam de fora porque a meta de 14
  e o placar de 900 foram medidos na fase 10 sem felicidade, e o ouro fica de fora porque quem
  governa o ouro é a manutenção, para as duas alavancas não se atropelarem.
- Arredondamento com `roundi(float(producao) * multiplicador)`, igual ao multiplicador de ciência.

Com população 10 e nenhum edifício de felicidade a cidade fica infeliz, que é a pressão desejada:
Monumento dá 2, Templo 2, Teatro 1, Aqueduto 2, Catedral 2, então uma cidade grande precisa de dois
ou três edifícios de felicidade para voltar a ser contente.

## 4. Defesa e manutenção como dado, esquema v2

Hoje `scripts/sim/jogo.gd` tem `const BONUS_DEFESA := {"muralha": 3, "quartel": 2}` com o comentário
de que o esquema não tem campo de defesa. O item 4 de "Em aberto" de `05-backlog.md` pede exatamente
esse campo. Na fase 11 ele entra:

- `data/schema/v2.json`: em edifício, `defesa` (inteiro, obrigatório, de 0 a 20) e `manutencao`
  (inteiro, obrigatório, de 0 a 10); em unidade, `manutencao` (inteiro, obrigatório, de 0 a 10).
  O campo é obrigatório no contrato porque os dois catálogos são carregados por lista de campos:
  campo que falta no dado chega como zero na simulação, calado, e a defesa da muralha sumiria sem
  nenhum erro aparecer.
- `data/sim/edificios.json`: `defesa` 3 na Muralha e 2 no Quartel, os mesmos números de hoje, agora
  no dado; `manutencao` 0 para custo até 100 e 1 para custo acima de 100.
- `data/sim/unidades.json`: `manutencao` 0 para classe civil, 1 para classe militar e naval.
- `BONUS_DEFESA` sai do código e `_defesa_do_alvo` lê `defesa` do catálogo.
- `tools/validar.gd` passa a validar contra o v2 e ganha as provas dos campos novos: presença em
  todos os itens e as somas de defesa da muralha, do quartel e das duas juntas. O `v1.json` fica
  como está, porque contrato publicado não muda; quem ainda o lê é `tools/teste_conteudo.gd`, que
  compara o dado em uso com a proposta de conteúdo.

A manutenção de edifício vale zero para quase tudo de propósito: a medição mostrou que a IA não
constrói edifício nenhum, então esse campo só morde no lado humano até a fase 12. Ele entra agora
como dado para não virar número solto no código depois.

## 5. O que o painel passa a mostrar

`cidade_detalhe()` ganha, além do que já tem:

| chave | tipo | conteúdo |
|---|---|---|
| `producao_base` | int | produção das casas mais edifícios, sem modificador |
| `producao` | int | produção que o turno entrega, já com felicidade e dívida |
| `felicidade` | int | o número da cidade |
| `faixa_felicidade` | String | `"contente"`, `"neutra"` ou `"infeliz"` |
| `multiplicador_producao` | float | 1,25, 1,0 ou 0,75 |
| `felicidade_base` | int | a parcela fixa da conta |
| `felicidade_edificios` | int | a parcela dos edifícios |
| `felicidade_populacao` | int | a parcela da população, negativa |
| `manutencao` | int | quanto a cidade paga por turno |
| `divida` | int | quanto falta para a manutenção caber, zero quando cabe |

A barra de cima mostra o ouro por turno já líquido, no formato `Ouro 12 (+3, manutenção 4)`. Em
dívida o mesmo rótulo fica vermelho e escreve `Ouro 0 (manutenção 18, sobra -12)`, que é o motivo
escrito ao lado do número, não só a cor. O painel da cidade escreve a felicidade na linha da
população (`População 7 · Felicidade 1 (neutra)`) e, na linha do acumulado da fila, a produção que o
turno entrega ao lado da base quando as duas diferem: `8 / 20 · +5 por turno (base 7)`.

Essa linha do acumulado passou a ficar sozinha. Antes o aviso de perder o acumulado dividia a linha
com ela e, com a base ao lado, o texto do aviso cobria o número do acumulado: na captura de 1600 por
900 o `8 / 20` saía por baixo de "perde o acumulado" e ninguém lia quanto já tinha. O aviso subiu
para a linha do título, alinhado à direita, com reticências quando não couber, e a suíte de cena
ganhou duas provas de geometria que reprovam o painel se as duas linhas voltarem a se sobrepor.

## 6. Provas exigidas

- `tools/teste_economia.gd`, novo: isenção de duas por cidade, unidade acima da isenção, manutenção
  de edifício, dívida derivada, ouro nunca negativo, produção pela metade com dívida, cura bloqueada
  com dívida, as três faixas de felicidade, o multiplicador arredondado, a defesa vinda do dado e
  todos os campos novos do detalhe.
- `tools/teste_conteudo.gd` e `tools/validar.gd`: campos `defesa` e `manutencao` obrigatórios e
  dentro da faixa.
- `tools/teste_ia.gd`: cidade no teto de unidade enfileira edifício em vez de segurar a produção.
- Cena: a barra mostra ouro líquido, o painel da cidade mostra felicidade, a conta da produção
  ao lado da base, e as duas linhas da fila não se sobrepõem.

## 7. Fora do escopo

Maravilhas, recursos, promoções, bárbaros, doutrinas, embarque, seleção múltipla e o teste de
usabilidade continuam fora. A ordem de resolução dos dois lados também continua fora, por decisão
registrada na conversa: os modificadores que faltam mudam o peso dela.

## 8. Risco declarado, e o que a medição disse

A matriz da fase 10 foi medida sem manutenção e sem felicidade, então a leva de 20 sementes foi refeita
depois desta fase, com a mesma configuração padrão e as mesmas sementes. A tabela completa está em
`21-relatorio-balance.md`.

O que a previsão acertou: o número de unidades caiu, de 14 a 19 na fase 10 para **2 a 16, mediana 11**.
O que ela errou: a partida não ficou mais lenta, ficou mais curta, com turno mediano **93** em vez de 139
e a leva inteira em **144 s** em vez de 169 s, porque a cidade contente produz 25% a mais. O teto de
quatro por cidade não precisou subir, e a isenção de duas segurou a dívida: nenhuma partida ficou sem fim
e o ouro nunca entrou em laço de dívida permanente.

O que a leva mostrou e o contrato não previa: **19 das 20 partidas fecharam por cultura** (16 vitórias do
jogador 0 e as 3 derrotas), perto do turno 90, e a meta de ciência de 14 deixou de ser alcançável, com
mediana de 11 tecnologias no fim. A causa provável é a correção do rival em `_producao`, que passou a
construir edifício: antes dela o diagnóstico lia `ed=0` em toda amostra, e agora o jogador 0 fecha com 2 a
21 edifícios, mediana 10. Remedir o teto de cultura de 900, ou espaçar a ordem de construção do rival, é
decisão do autor e não foi feita aqui; o número que a fase fixou continua o que está no código.
