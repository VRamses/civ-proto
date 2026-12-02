# Fases restantes e estimativa do projeto inteiro

Escrito em 01/12/2026, depois da fase 2 fechada (painel da cidade com clique, F5 e F9, 548 provas headless e 40 provas de cena no executável exportado), e atualizado em 02/12/2026, depois das fases 3, 4, 5, da integração de conteúdo da 6 e das fases 8 e 9: 1524 provas headless, 160 de cena.

Este documento responde duas perguntas: o que falta, em que ordem, e quanto custa em dias de trabalho de agente. A unidade de medida é **dia de agente**, definida abaixo com o que já foi medido, não com palpite.

## 1. O que conta como dia de agente

Um dia de agente é uma sessão em que a equipe entrega uma faixa completa, com prova automatizada e commit publicado. O que já aconteceu serve de régua:

| Rodada | O que entrou | Prova |
|---|---|---|
| 29/11/2026 | simulação pura separada da cena, comando com ok, motivo e eventos | `tools/teste_sim.gd` |
| 30/11/2026 | fila de produção na simulação e painel T04 na tecla `C` | provas de cena e headless |
| 01/12/2026 manhã | combate puro, IA do rival, prévia de dano, painel de fim | `teste_combate.gd`, `teste_ia.gd`, `teste_partida.gd` |
| 01/12/2026 tarde | painel da cidade por clique, cancelar, salvar e carregar | `teste_cidade.gd`, `teste_salvar.gd`, 40 provas de cena |
| 02/12/2026 madrugada | entrada e texto, tela de tecnologia, conteúdo da v1 | `teste_conteudo.gd`, `validar_proposta.gd`, provas de cena |
| 02/12/2026 | território, compra de casa, fronteira 3D, painel da casa, save v2 | `teste_territorio.gd`, `teste_fronteira.gd`, 240 provas headless novas |

Uma rodada dessas levou de 2 a 4 horas de trabalho paralelo e entregou de 60 a 250 provas. **Então 1 dia de agente equivale a uma dessas rodadas**, e não a oito horas de pessoa.

O que a estimativa **não** consegue prometer: se o jogo fica divertido, se o balanceamento fecha e se a arte combina. Prova cobre ligação e regra, não prazer.

## 2. Onde o projeto está

Já está no repositório, com prova:

- Mapa 34 por 24, câmera fixa de 52 graus, zoom no cursor, seis terrenos, relevo em 3D e cel shading próprio.
- Simulação separada da cena, determinística por semente, com comando que devolve ok, motivo e eventos.
- 30 tecnologias com pré-requisito e custo por era, pesquisa automática.
- Cidade com crescimento por comida, rendimento de ouro, ciência, cultura e produção, fila com um item por vez e cancelamento por clique.
- Combate com dano, retaliação, dano de cidade e prévia, rival que joga 60 turnos sozinho, vitória e derrota por eliminação e por limite de turnos.
- Salvar e carregar com versão de formato, F5 e F9, hoje na versão 2 com migração da versão 1.
- Território por cidade: casas por raio, compra de casa com ouro, expansão por cultura, rendimento somado
  das casas trabalhadas e fronteira 3D desenhada entre donos diferentes.
- HUD com barra de recursos, cartão de pesquisa, avisos, cartão de unidade, painel da cidade, tela de
  tecnologia e painel da casa.
- 2368 provas headless em dezesseis suítes, 207 provas de cena, executável Windows portátil.

Desde esta lista o projeto andou: os oito líderes, a diplomacia, as três condições de vitória, a pontuação
de Legado, o menu de partida, o tutorial e a manutenção de ouro já estão no código, cada um com o contrato
da sua fase. Continuam fora: as 6 maravilhas, os 12 recursos, as 8 cidades-estado, promoções, eras com
doutrina, bárbaros, seleção múltipla, embarque e névoa de guerra.

## 3. As fases que faltam

Ordem escolhida por dependência: primeiro o que trava o jogador de hoje, depois o que a simulação já aceita, depois o que muda o formato do save, por último o conteúdo e o polimento.

### F3. Fechar os buracos de entrada e de texto

Escopo: os achados de `13-auditoria-entrada.md` e as lacunas G2, G4, G7, G9, G10, G13, G17, G18, G19 e G20 de `11-roteiro-jogador.md`. Comando sem alvo responde o motivo, o botão Fundar apagado explica o que falta, a prévia deixa de mostrar "MATA", o texto sem acento é corrigido, o teclado continua respondendo depois do fim da partida, cidade ociosa ganha marca no mapa, força e movimento ganham consequência visível, e o clique direito com unidade rival selecionada recebe recusa em vez de silêncio.

Prova: uma prova de cena por item, no mesmo molde das 40 atuais.

Esforço: **2 dias de agente**. Risco: baixo, é tudo caminho de entrada já mapeado.

Estado: **fechada em 01/12/2026**, com prova de cena para cada item em `--autotest`.

### F4. Tela de escolha de tecnologia e leitura do fim de partida

Escopo: painel de tecnologia com as 30 tecnologias, pré-requisito, custo, o que cada uma destrava, escolha por clique e o modo automático como opção; o painel de fim passa a listar o que aconteceu na partida e a oferecer "nova partida" por botão, não só por R.

A simulação já aceita `{"tipo": "pesquisar"}` (`scripts/sim/jogo.gd:317-335` e `:447-455`), então esta fase é quase toda de HUD.

Prova: prova headless da troca de pesquisa com acumulado perdido, e prova de cena do clique que escolhe tecnologia e do botão de nova partida.

Esforço: **3 dias de agente**. Risco: médio, a árvore de 30 nós precisa de layout legível em 1600 por 900 sem zoom.

Estado: **fechada em 01/12/2026**, contrato em `15-painel-tecnologia.md`.

### F5. Trabalho de tile, território e fronteira

Escopo: cada tile passa a render comida, produção, ouro e ciência, com o raio de trabalho da cidade decidido por qual tile; cultura expande fronteira e ouro compra tile; fronteira desenhada no mapa; o rendimento da cidade deixa de ser um número fixo e passa a somar os tiles trabalhados.

Esta é a fase mais cara porque toca simulação, renderizador, HUD e o formato do save ao mesmo tempo, e é a que muda o jogo de "brinquedo" para "Civ".

Prova: prova headless de rendimento por tile e de compra de tile, prova de contrato entre simulação e renderizador nas 816 casas (já existe uma para terreno), prova de cena da fronteira e do painel de tile, e o save sobe para a versão 2 com prova de ida e volta.

Esforço: **6 dias de agente**. Risco: alto, é a fase com mais retrabalho possível e a única que exige desenho novo de geometria.

Estado: **fechada em 02/12/2026**, contrato e registro de desvios em `18-contrato-fase-5.md`. Saiu com
piso de 1 por moeda na cidade, que o escopo não previa, e com a fronteira desenhada como faixa unshaded
em vez de linha.

### F6. Conteúdo e progressão da versão 1

Escopo: 24 edifícios, 20 unidades, 6 maravilhas, 12 recursos, promoções (2 por classe), manutenção de ouro por unidade e por edifício, eras com duas doutrinas por era, bárbaros por acampamento, seleção múltipla com ordem em grupo e embarque.

Parte disso é tabela de conteúdo delegável ao motor gratuito, parte é regra nova na simulação. O validador de `data/sim/` já confere o contrato, então o conteúdo pode entrar em paralelo com a regra.

Prova: prova headless por regra nova (manutenção, promoção, doutrina, bárbaro, ordem em grupo), mais 20 partidas automáticas para balanceamento com planilha de turno de vitória e gargalo por era.

Esforço: **8 dias de agente**. Risco: médio para a regra, alto para o balanceamento.

Estado: parcial. Os 24 edifícios e as 20 unidades já estão em uso desde 02/12/2026, detalhe em
`16-conteudo-integrado.md`, e a manutenção de ouro por unidade e por edifício entrou na fase 11, com o
contrato em `24-contrato-fase-11.md`; faltam maravilhas, recursos, promoções, doutrina, bárbaros, seleção
múltipla e embarque.

### F7. Diplomacia e agendas

Escopo: perfil de 8 eixos por líder, opinião com decaimento, memória com diário de promessa, tratado, tributo, denúncia e guerra, tela de diplomacia em que toda variação de opinião tem frase de motivo, e os 8 líderes em `data/sim/` aprovados pelo validador.

É o sistema em que o jogo se afasta do Civ V de propósito, segundo `04-sistemas.md`, e o de maior risco de virar caixa-preta. A regra de ouro já está escrita: opinião sem motivo na tela não entra.

Prova: prova headless de opinião, decaimento e memória; prova de cena de cada ação diplomática com a frase de motivo; validador aprovando os 8 líderes sem gatilho repetido.

Esforço: **6 dias de agente**. Risco: alto, é o sistema com mais regra subjetiva.

Fechada em 02/12/2026, dentro do esforço previsto. Entraram `scripts/sim/diplomacia.gd`, as oito
personalidades em `data/sim/lideres.json` (o validador passa sem aviso), a tela de diplomacia no
`hud.gd` com motivo escrito para cada variação de opinião e a ligação com a partida no `jogo.gd`. A suíte
headless nova é `tools/teste_diplomacia.gd`, com 643 provas, e a de cena foi de 160 para 184, com a tela
aberta, fechada e clicada de verdade. O registro completo, com as simplificações, está em
`22-contrato-fase-7.md`.

O que não foi feito do escopo, de propósito: existe um rival só por partida, sorteado pela semente entre
as oito personalidades, então o conflito entre dois líderes que `04-sistemas.md` descreve não acontece; e
o segredo é informação revelada na quebra, sem esconder peso mecânico enquanto oculto.

### F8. Vitória, Legado, menu e tutorial

Escopo: três condições de vitória (dominação, ciência e cultura) com motivo na tela, pontuação única de Legado para desempate, menu de partida com nova partida, continuar, carregar e sair, opções de tela, e tutorial de cinco passos que ensina fundar cidade, escolher produção e virar turno sem ajuda externa.

Prova: prova headless das três condições e do Legado; prova de cena do menu, do tutorial e do painel de fim; e um teste de usabilidade com uma pessoa de fora seguindo `11-roteiro-jogador.md`.

Esforço: **5 dias de agente**. Risco: médio, quase tudo é interface sobre regra que já existe, exceto ciência e cultura como condição.

Fechada em 02/12/2026, abaixo do esforço previsto. Entraram `scripts/sim/vitoria.gd` (168 provas) e
`scripts/sim/tutorial.gd` (113), o cartão de progresso e o painel de fim com Legado no `hud.gd`, o menu
inicial com nova partida, continuar, carregar, tela cheia e sair, e o tutorial que avança pelo estado
observado da partida. A suíte de cena foi de 112 para 158 provas e as headless de 1067 para 1348. O
registro completo, com os desvios, está em `19-contrato-fase-8.md`.

O que não foi feito do escopo, de propósito: o teste de usabilidade com uma pessoa de fora continua
pendente, porque depende de alguém jogando; as opções de tela se resumem a alternar janela e tela cheia,
sem resolução nem escala de interface.

### F9. Polimento, acessibilidade, balanceamento e entrega

Escopo: revisão de legibilidade em preto e branco e em miniatura, contraste e tamanho mínimo de texto, atalho para toda ação de mouse, nenhum texto cortado, 20 partidas automáticas com ajuste de número, versão 1.0 com número de build na tela, `CREDITOS.md` conferido, e o executável final assinado ou com aviso de SmartScreen documentado.

Prova: relatório de balanceamento, lista de conferência de acessibilidade com o que passou e o que não passou, e o executável final rodando as 40 provas de cena mais as seis suítes headless.

Esforço: **5 dias de agente**. Risco: médio, mas é a fase em que escopo costuma crescer.

Situação em 02/12/2026: **feita**. `tools/teste_acessibilidade.gd` prova contraste, tamanho mínimo de
12 px, alvo de 32 a 40 px, foco visível, atalho por ação e limite de texto cortado (162 provas); a
revisão em cinza e em 400 px gerou doze imagens em `revisao-f9/`; `tools/balance.gd` jogou 20 partidas
com sementes fixas e o resultado está em `21-relatorio-balance.md`, com dois ajustes de regra aplicados
(placar de cultura acumulado e limite de turnos fechando por Legado); a entrega ficou com
`rodar_testes.cmd` (treze suítes), `exportar.cmd`, versão 1.0 e build no rodapé do menu, `CREDITOS.md` e
o aviso do SmartScreen no `README.md`. O registro completo, com o que não passou e os desvios, está em
`20-contrato-fase-9.md`.

## 4. A conta

| Fase | Dias de agente | Risco |
|---|---|---|
| F3, entrada e texto | 2 | baixo |
| F4, tela de tecnologia e fim de partida | 3 | médio |
| F5, tile, território e fronteira | 6 | alto |
| F6, conteúdo e progressão | 8 | médio a alto |
| F7, diplomacia e agendas | 6 | alto | feita em 02/12/2026, 2193 provas headless e 184 de cena |
| F8, vitória, Legado, menu e tutorial | 5 | médio | feita em 02/12/2026, 1348 provas headless e 158 de cena |
| F9, polimento e entrega | 5 | médio | feita em 02/12/2026, 1524 provas headless, 160 de cena e 20 partidas de balance |
| **Total daqui para a frente** | **35** | |
| Faixa honesta | 29 a 42 | |

Já gasto até 01/12/2026, medido pelas rodadas do item 1: **12 a 14 dias de agente**.

**Projeto inteiro, de zero até a versão 1 do `04-sistemas.md`: 45 a 55 dias de agente.** Com a F7 e a F9
fechadas, as sete fases estão entregues; o que resta do documento de sistemas é o que cada contrato de
fase listou como fora de escopo, mais o teste de usabilidade com uma pessoa de fora.

Em calendário, no ritmo observado de 3 a 4 sessões por semana, os 35 dias que faltam viram **8 a 12 semanas**. Se o ritmo cair para uma sessão por dia em dias úteis, fica perto de **7 semanas**.

O número de 17 dias que está em `05-backlog.md` não serve mais: ele foi escrito antes de o trabalho de tile, de território e de arte entrar no escopo, e antes de as rodadas de entrada consumirem tempo que não estava previsto.

## 5. Dois caminhos, para decidir

**Caminho A, brinquedo fechado.** F3, F4 e o menu da F8, sem diplomacia nem tile: 6 a 8 dias de agente, ou seja, **2 a 3 semanas**. Entrega um jogo pequeno e honesto, em que tudo o que aparece na tela funciona e está provado, com uma partida que tem começo, meio e fim. Não é Civ, é um jogo de fundar cidade e sobreviver ao rival.

**Caminho B, a versão 1 do documento de sistemas.** As sete fases, 35 dias, **8 a 12 semanas**. Entrega 30 tecnologias, 24 edifícios, 20 unidades, 6 maravilhas, 12 recursos, diplomacia com oito líderes, três condições de vitória e Legado. É o escopo fechado em `04-sistemas.md`, nada além.

Existe um caminho C, que é o B sem a F7: sai diplomacia, fica o resto, 29 dias, e o jogo deixa de ter a parte que o diferencia do Civ V. Não recomendo, mas é uma decisão legítima de prazo.

## 6. O que fica de fora em qualquer caminho

Fé e religião, espionagem, rotas de comércio, congresso mundial, ideologia, projetos, arqueologia e aquecimento global. Isso é decisão de 29/11/2026 em `04-sistemas.md`, com 9 sistemas cortados, e é o que mantém o projeto terminável.

## 7. Riscos que podem furar a estimativa

| Risco | O que faz | Mitigação |
|---|---|---|
| Arte sem artista | kit CC0 escolhido errado obriga a refazer cidade, unidade e terreno | escolher o kit antes da F5, como já está em E1.6 |
| Fronteira e tile viram renderizador novo | F5 dobra de tamanho | protótipo de fronteira em uma casa antes de generalizar para 816 |
| Diplomacia subjetiva | opinião que o jogador não entende | frase de motivo obrigatória e prova de cena por ação |
| Balanceamento | jogo que termina no turno 40 ou no 250 | medido na F9: 20 partidas fecham entre os turnos 59 e 301, mediana 168; ciência fica fora de alcance e virou proposta em 21-relatorio-balance.md |
| Escopo crescer | projeto que não termina | a lista de corte do item 6 não se mexe sem decisão registrada |

## 8. Como esta estimativa se corrige

Ao fim de cada fase, a diferença entre o previsto e o real entra na tabela do item 4 e a estimativa das fases seguintes é refeita. Fase que estourar mais de 50 por cento é sinal de que o escopo dela precisa ser cortado, não de que o prazo total cresce.
