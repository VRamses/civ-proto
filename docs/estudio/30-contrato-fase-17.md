# Contrato da fase 17: o que o jogador decide

Este contrato fecha a lista que o Ramses passou depois de jogar o protótipo. São oito pedidos, em
três grupos: movimento, decisão de pesquisa e cidade. O que já foi feito antes de o contrato
existir está na seção 7, com a prova que sustenta cada item.

## 1. Pedido, nas palavras do Ramses

Movimento:

- "Atualmente, se a quantidade tiles selecionados para mover for maior do que a de movimentos
  disponíveis é mostrado um erro. O ideal seria agendar o movimento para os próximos turnos."
- "Seria interessante mostrar uma linha ou pontilhado da unidade até o local clicado no mapa."

Tecnologia:

- "Atualmente não é possível escolher o que pesquisar. O usuário é quem deve decidir o que será
  pesquisado levando em conta as possibilidades disponíveis."

Cidade:

- "Atualmente elas não atacam/defendem de unidades hostis ao redor."
- "Não é possível renomear a cidade."
- "Há construções (como banco) disponíveis desde o início. Isso deve ser liberado através de
  pesquisa."
- "Apenas cidades costeiras devem conseguir construir navios, como trirremes."

Câmera:

- "Atualmente a única forma de se mover pelo mapa é dando zoom. Quero poder mover a câmera usando
  o 'clicar e arrastar'."

## 2. Fora de escopo nesta fase

- Arte, textura e cor de qualquer peça. O que está em `docs/estudio/02-arte.md` continua valendo.
- Nome do jogo, INPI, trilha sonora e tutorial de névoa, que seguem em aberto.
- Rebalancear custo de edifício ou de tecnologia: o pedido é liberar por pesquisa, não mudar preço.
- Fazer o rival usar a fila agendada. O rival já joga com a regra de hoje e continua assim; se isso
  virar problema de balanceamento, entra na fase 18.

## 3. Divisão por arquivo, para não haver dois agentes no mesmo arquivo

| frente | arquivos | dono |
|---|---|---|
| movimento em vários turnos | `scripts/sim/jogo.gd`, `scripts/sim/salvar.gd`, `tools/teste_sim.gd`, `tools/teste_partida.gd`, `tools/teste_salvar.gd` | agente de modelo 1 |
| dados de desbloqueio e de costa | `data/sim/edificios.json`, `data/sim/unidades.json`, `data/schema/v2.json`, `tools/teste_conteudo.gd`, `tools/validar.gd` | agente de conteúdo |
| defesa de cidade, nome, uso do desbloqueio | `scripts/sim/jogo.gd`, `tools/teste_cidade.gd`, `tools/teste_combate.gd` | agente de modelo 2, depois do 1 |
| linha pontilhada e arrastar da câmera | `scripts/main.gd` | agente de cena, depois do 16 |
| escolha de tecnologia e renomear | `scripts/hud.gd`, `tools/teste_hud.gd` | agente de interface, depois do 16 |
| névoa sem borda | `scripts/nevoa3d.gd` | raiz (feito, seção 7) |

Regra dura: um arquivo tem um dono por rodada. `scripts/main.gd` e `scripts/hud.gd` estavam com o
agente da fase 16 até ele entregar; só depois disso a frente de cena e a de interface começam.

## 4. Modelo e API

### 4.1 Ordem de movimento com rota

`jogo.executar({"tipo": "mover", "unidade": id, "destino": Vector2i})` deixa de recusar por falta de
movimento. Ele guarda a rota inteira na unidade e gasta o que couber no turno. No começo de cada
turno a unidade continua de onde parou, sem ordem nova. Cancelar é uma ordem própria, com nome
escolhido pelo dono da frente e documentado no comentário de `executar`.

Recusa continua valendo para o que é impossível: destino fora do mapa, casa não passável, destino
ocupado, unidade inexistente, rota inexistente, unidade sem movimento e sem rota.

Leitura para a interface: uma função pura que devolve a rota que falta, começando pela casa atual.

### 4.2 Escolha de tecnologia

O jogador escolhe entre as tecnologias que o modelo já considera disponíveis. Sem escolha, o jogo
não sorteia sozinho: a primeira tecnologia da lista fica pendente até o jogador decidir, e a tela
abre no começo da partida e quando a pesquisa anterior termina. A escolha é guardada e sobrevive a
salvar e carregar.

### 4.3 Cidade que se defende

Desde 10/12/2026 (rodada 74) o ataque não é mais automático para toda cidade. A cidade revida no
começo do turno do dono, contra a unidade hostil adjacente de menor vida, quando tem Muralha
construída ou uma unidade militar estacionada na casa dela; é a regra pedida pelo dono, que limitou
a defesa a essas duas portas. Cidade sem muralha e sem guarnição não ataca, e a defesa de edifício
como o quartel só soma quando a cidade já se defende. Cidade que se defende e está sem alvo não faz
nada e não consome nada. A regra é a mesma para a cidade do jogador e para a do rival, e
`cidade_se_defende(cidade_id)` responde sim ou não antes de qualquer dano.

> Histórico: até 09/12/2026 toda cidade atacava sem condição nenhuma, e o contrato dizia isso. Esta
> nota corrige o texto do contrato para a regra que está no código hoje.
>
> Desde 13/12/2026 (ressalva 12 de `docs/estudio/94-ressalvas-do-dono.md`) a cidade também **revida
> na hora em que é atacada**, no modelo do Civ V, e essa parte não pede muralha nem guarnição. São
> duas defesas diferentes convivendo: o tiro de início de turno continua condicionado como acima, e o
> revide vale sempre. O revide mora em `combate.gd` (`revide_da_cidade`) e o contrato dele está em
> `docs/estudio/08-contrato-combate-ia.md` §1:
>
> - o pedido traz a distância e a função aceita até 2 casas, mas quem chama só monta o pedido no
>   ataque de corpo a corpo (`jogo.gd:4226`), porque no Civ V quem bombardeia de duas casas não leva
>   troco da cidade e é isso que dá função ao arqueiro no cerco;
> - dano pela defesa da cidade, `maxi(defesa_de_cidade(populacao), defesa)`, sem usar a fórmula de
>   unidade (a vida da cidade passa de `VIDA_MAX` e jogaria o fator de vida no teto);
> - **um revide por turno por cidade**, marcado em `turno_do_revide` no dicionário da cidade; a marca
>   é o turno do último revide, é gravada só no ato (a prévia não consome o revide) e é de propósito
>   que ela não vá para o save, porque o save já carrega o turno;
> - cidade destruída não revida, atacante já derrubado não leva segundo golpe e distância negativa
>   conta como fora de alcance.

### 4.4 Nome da cidade

`jogo.executar({"tipo": "renomear", "cidade": cid, "nome": "..."})`. Nome vazio, só espaço ou com
mais de 24 caracteres é recusado, com mensagem própria. O nome entra no painel da cidade, no
relatório e no save.

### 4.5 Desbloqueio por pesquisa e navio só em cidade costeira

Edifício com `requer_tecnologia` só entra na lista de construção quando o jogador tem a tecnologia.
Unidade com `precisa_costa` só entra na lista da cidade que tem casa de água vizinha. A lista de
construção passa a mostrar o motivo da ausência: falta tecnologia ou falta costa. Desde 07/12/2026
(turno 52) o campo é usado por quatro edifícios da era antiga: `mina_ouro` com `mineracao`, `olaria`
com `ceramica`, `escola_escribas` e `biblioteca` com `escrita`; os outros quatro da era antiga
(`monumento`, `celeiro`, `granja`, `muralha`) continuam sem tecnologia.

### 4.6 API que ficou de pé (para a fase 18 não redescobrir)

| função ou ordem | o que devolve |
|---|---|
| `tecnologias_disponiveis(jogador := 0)` | ids na ordem do arquivo, sem as concluídas e sem as de pré-requisito pendente |
| `pesquisa_atual(jogador := 0)` | id em pesquisa, `""` quando não há escolha |
| `{"tipo": "pesquisar", "tecnologia": id}` | recusa com motivo: inexistente, já pesquisada, pré-requisito não cumprido |
| `disponibilidade(cidade_id, alvo)` | `{"pode": bool, "motivo": String}`, leitura pura, sem validar dono |
| `{"tipo": "renomear", "cidade": cid, "nome": texto}` | recusa com motivo: cidade inexistente, de outro jogador, nome vazio, nome longo demais |
| `{"tipo": "parar", "unidade": id}` | cancela a rota, idempotente, não custa movimento |
| `rota_da_unidade(id)` | casa atual mais o que falta da rota, vazio quando parada ou inexistente |
| `avancar_turno()["ataques_de_cidade"]` | um registro por cidade que bateu: alvo, tipo, dano, vida restante e se derrubou |

Dois motivos que parecem existir e não existem: **não há recusa por falta de produção** (a produção
se acumula por turno, nada é recusado por custar mais de um turno) e **não há motivo de distância**
para fundar cidade (a regra continua sendo só "já existe cidade aqui").

## 5. Provas exigidas

Modelo (movimento): rota longa agendada chega em N turnos gastando o movimento certo por turno;
ordem nova vence a antiga; cancelar para a unidade; recusas continuam recusando o impossível; a
rota encolhe a cada turno e fica vazia ao chegar; save no meio da rota e save antigo carregando.

Modelo (cidade): cidade ataca hostil adjacente e o dano bate com a conta; cidade sem alvo não faz
nada; cidade do rival também ataca; cidade com edifício de defesa bate mais forte; renomear aceita
nome bom e recusa vazio, espaço e nome longo; nome sobrevive ao save.

Conteúdo: todo requisito aponta para tecnologia existente; Banco tem requisito; na era antiga só os quatro do turno 52 têm;
naval tem costa e terrestre não; nenhum JSON de `data/sim` com chave duplicada; esquema declara os
campos novos.

Cena e interface: linha pontilhada aparece do centro da unidade até o destino e some ao soltar;
arrastar com o botão esquerdo move a câmera sem girar e sem dar zoom; arrastar não seleciona casa
nem move unidade; a tela de escolha de tecnologia lista só o que está disponível, aceita escolha e
fecha; o campo de nome da cidade aceita texto e o painel passa a mostrar o nome novo.

## 6. Como a fase é considerada pronta

Todas as suítes headless em zero falha, validador em zero aviso, autoteste de cena em zero falha
sem `--headless`, captura nova de cada tela tocada, e `docs/estudio/07-testes.md` com a contagem
atualizada. O que sobrar entra na fase 18, escrito na seção 8.

## 7. Feito antes do contrato, com prova

Névoa de guerra com borda escura em cada casa. Diagnóstico medido, em ordem: escondendo a camada da
névoa a borda desaparece; pintando toda tinta de branco o perfil de luz fica idêntico ao da captura
sem névoa, então a borda nasce da multiplicação da névoa e não da geometria; com tinta vermelha e
azul a borda sai azul, ou seja, é tinta de casa desconhecida aparecendo na emenda.

Causa: o plano da névoa ficava 0.03 acima do topo da casa, mas o tampo da casa tem um miolo
levantado de 0.03. O plano cortava o miolo, o terreno ganhava a disputa de profundidade no meio da
casa e a névoa só aparecia no anel do bisel, que é a borda. Correção em `scripts/nevoa3d.gd`: a
tinta sobe para 0.06, acima do miolo; a malha ganha uma saia que desce 1.4 para a face vertical
também receber tinta; a sobra do raio cai de 1.03 para 1.005, que tira a tinta dupla da emenda.

Prova: captura `build/teste-nevoa-saia.png` e os recortes `build/zoom-saia-a.png` e
`build/zoom-saia-b.png`. Perfil de luz em `y = 700`, `x = 1220..1280`, antes `20,28,17` em faixas de
15 px alternando com `95,104` nos picos; depois `19,20,20,25,25,25`, faixa uniforme. Suítes
`teste_visao` 150 e `teste_fronteira` 58 em zero falha depois da troca.

O que continua imperfeito na névoa: o pico de colina e de montanha fura a tinta, porque a folga é
calculada pelo tampo e não pelo ponto mais alto da casa.

## 8. O que sobra para a fase 18

- Pico de colina e de montanha furando a tinta da névoa.
- Rival que se desgasta contra cidade que não pode derrubar, medido na fase 16: no mapa pequeno ele
  perde todas as unidades entre os turnos 48 e 60.
- Escolha de tecnologia do rival: hoje ele segue a ordem do arquivo.
- A tela de partida nova mudou depois deste contrato: são seis slots de jogador, com o seletor de
  adversária por slot, e a partida não começa sem ao menos uma adversária sentada. O registro
  completo, com as medidas, está em `36-interface-estado.md`, na nota de 10/12/2026.
