# Contrato da fase 7

Referência: F7 de `14-fases-e-estimativa.md`, "Diplomacia e agendas", e o modelo de quatro camadas de
`04-sistemas.md`. É a fase em que o jogo deixa de ser um Civ V menor: o rival passa a ter personalidade
declarada, memória com prazo e uma tela onde toda variação de opinião tem frase de motivo.

O escopo declarado na fase, item por item, e onde cada um foi conferido:

| Item do escopo | Como foi conferido | Onde está a prova |
|---|---|---|
| Perfil de 8 eixos por líder | 8 líderes em `data/sim/lideres.json`, cada um com um eixo dominante distinto, todos dentro de 0 a 10 | `tools/validar.gd` (`lider: 8 itens`, `RESULTADO: ok, 0 aviso(s)`) e `tools/teste_diplomacia.gd` |
| Opinião com decaimento | 643 provas headless, entre elas meia-vida de 20 turnos e teto de dano em -40 | `tools/teste_diplomacia.gd`, seções 3 e 4 |
| Memória com diário de promessa | 12 registros no máximo, sem ato repetido no mesmo turno, promessa com prazo e estado | `tools/teste_diplomacia.gd`, seções 5 e 6 |
| Tratado, tributo, denúncia e guerra | quatro ações com custo em ouro, trava de 20 turnos e recusa com motivo escrito | `tools/teste_diplomacia.gd`, seção 7, e `scripts/sim/jogo.gd` |
| Tela de diplomacia com motivo em toda variação | 24 provas de cena abrindo a tela com tecla e clicando nos botões de verdade | `--autotest`, suíte `_autotest_diplomacia` |
| 8 líderes aprovados pelo validador | arquivo lido pelo validador, campo por campo do contrato `lider` | `tools/validar.gd` |
| Promessa verificável | sorteio do tipo pelo eixo dominante, cumprida ou quebrada lida da memória dentro da janela | `tools/teste_diplomacia.gd`, seção 8 |
| Segredo e revelação | segredo só aparece depois da quebra, e a quebra revela | `tools/teste_diplomacia.gd`, seção 9 |
| Efeito na IA | rival não ataca com tratado em vigor | `tools/teste_ia.gd` e `scripts/sim/ia_rival.gd` |

## 1. O modelo que entrou

`scripts/sim/diplomacia.gd` é o módulo inteiro e não conhece tela nem partida: recebe retrato do
jogador, relação, líder e turno, e devolve números e frases. A regra que dá identidade ao sistema está
no formato de retorno de `avaliar()`: opinião, faixa e a lista de motivos, cada motivo com turno, delta
e frase. Não existe caminho no código que mude a opinião sem produzir motivo.

- **Eixos.** Oito, de 0 a 10: expansão, militar, ciência, cultura, fé, comércio, indústria, ecologia. O
  traço é a leitura que o líder faz do jogador em cada eixo, ponderada pelo valor do eixo, e soma no
  máximo 40 pontos para cada lado.
- **Memória.** Cada ato entra como registro com tipo, turno, peso e frase, no máximo 12, e o mesmo tipo
  no mesmo turno não conta duas vezes. O peso cai pela metade a cada 20 turnos, e o total de dano por
  memória para em -40, para sempre haver caminho de volta.
- **Política.** O que já existe entre os dois entra sem depender de ato: guerra pesa contra, tratado em
  vigor pesa a favor, promessa correndo pesa a favor.
- **Faixas.** Hostil (abaixo de 20), cauteloso (20 a 39), neutro (40 a 59), cordial (60 a 79) e aliado
  (80 ou mais). A tela escreve o número e a palavra da faixa, nunca só a cor, então quem não distingue
  cor lê a mesma informação.
- **Ações.** Propor tratado custa 20 de ouro e exige opinião de 40 ou mais; pagar tributo custa 15, uma
  vez por turno; aceitar e recusar promessa não custam ouro; denunciar tratado exige tratado em vigor;
  declarar guerra não tem custo. Cada ação devolve `ok`, `custo` e `motivo`, e a tela desabilita o botão
  escrevendo o motivo ao lado.
- **Trava.** Denunciar tratado ou quebrar promessa deixa o líder sem assinar nada por 20 turnos, e a
  tela diz até que turno.

## 2. O que a tela mostra

A tela de diplomacia abre com D e fecha com D, Esc ou o botão Fechar. Ela cobre o mapa com uma cortina
escura, então não há clique atravessando para o mapa por engano. De cima para baixo:

1. Nome e título do líder, e a opinião em número com a faixa entre parênteses.
2. "Por que ele pensa isso": até oito linhas, ordenadas pelo tamanho do efeito, cada uma com o turno, a
   frase do motivo e o delta com sinal.
3. "Promessa": o estado da promessa em curso, e a frase do que ele pede quando há proposta.
4. "Tratado, guerra e segredo": tratado em vigor ou a trava até tal turno, guerra ou paz, e o segredo
   quando já foi revelado.
5. Seis botões em duas colunas, cada um com o motivo escrito à direita: o custo quando pode ser feito, a
   recusa por extenso quando não pode.
6. Rodapé com Fechar e o lembrete de que D e Esc fecham a tela e N vira o turno.

O foco do teclado começa na primeira ação liberada; se nenhuma estiver liberada, começa no Fechar. Abrir
a tela de tecnologia, o painel da cidade, o painel da casa ou o menu fecha a diplomacia, e abrir a
diplomacia fecha os outros: nunca há dois cartões acesos disputando o teclado.

## 3. Ligação com a partida

`jogo.gd` ganhou `visao_diplomacia()` (o que a tela desenha) e `executar_diplomacia()` (o que o clique
faz). O comando valida jogador, relação, ação conhecida, aceitação do líder e ouro antes de cobrar
qualquer coisa, e devolve falha com motivo em vez de aplicar pela metade. O tributo credita o rival, o
tratado zera guerra, e o ataque sem declaração registra guerra do jeito certo: quem atacou é o culpado,
mesmo quando quem atacou foi o rival.

O rival não ataca com tratado em vigor, e essa é a única mudança de comportamento da IA nesta fase: as
outras regras de agressão continuam as da fase anterior, para o balanceamento não mudar de causa.

## 4. Provas

- **Headless.** `tools/teste_diplomacia.gd`, 15 seções e 643 provas. Cobre faixas, traço por eixo,
  decaimento, teto de dano, memória cheia, ato repetido no mesmo turno, aceitação e recusa de cada ação,
  custo em ouro, trava por quebra, promessa cumprida e quebrada, segredo revelado, formato do arquivo de
  líderes e sobrevivência da relação ao salvar e carregar.
- **Cena.** 24 provas novas em `--autotest`, na suíte `_autotest_diplomacia`, pela mesma porta do
  jogador: tecla D de verdade, `pressed.emit()` nos botões de verdade e o aviso lido na pilha do HUD. A
  suíte guarda ouro e relação no começo e devolve no fim, para não contaminar as provas seguintes.
- **Validador.** `data/sim/lideres.json` com 8 líderes, campos do contrato `lider` conferidos, zero
  aviso.
- **Build exportado.** `exportar.cmd` gerou `build/CivProto.exe` (109 MB) e o binário rodou
  `--headless --autotest` com `log provas_ok=184 falhas=0` e `AUTOTEST OK`, igual à cena do editor.
- **Captura.** `capturas/diplomacia.png`.

Números depois desta fase: 2193 provas headless nas 14 suítes e 184 provas de cena, contra 2167 e 160
antes. A suíte de acessibilidade subiu de 162 para 188 porque a tela nova entra na varredura de
contraste, tamanho mínimo, alvo de ponteiro e tecla por ação.

## 5. Desvios

**Um líder por partida.** O arquivo tem oito personalidades, mas cada partida sorteia uma pela semente
(`ids` ordenados, resto da divisão da semente pelo tamanho da lista). A simplificação é honesta e está no
código com comentário: o jogo tem um rival só, e um rival com oito personalidades possíveis é o que o
escopo de uma partida comporta. Com mais de um rival, cada um precisaria da própria relação, da própria
memória e da própria tela.

**Agenda é o eixo dominante.** Em `04-sistemas.md` a agenda é uma camada à parte. Aqui ela é o eixo
dominante do líder: ele gosta e desgosta conforme o perfil, e a promessa que ele cobra sai do mesmo eixo
(expansão e ecologia pedem fronteira, militar e fé pedem guerra, ciência e indústria pedem tropa, cultura
e comércio pedem tratado). É menos do que o documento pedia e mais do que uma frase fixa.

**Segredo sem peso oculto.** O segredo aparece na tela depois de revelado e a revelação acontece na
quebra de promessa ou na denúncia. O efeito mecânico de esconder um peso enquanto oculto, que o
documento descreve, não entrou: o segredo hoje é informação e contexto, não modificador.

**Conflito entre IA.** Dois rivais se odiarem por perfil e isso aparecer no mapa não existe, porque
existe um rival só.

## 6. Um defeito que a prova de cena achou

A primeira versão de `esconder_diplomacia()` limpava os mapas que apontam para os seis botões e para os
seis rótulos de motivo. Como esses controles são fixos do cartão e continuam existindo, o efeito era o
contrário do pretendido: na segunda abertura da tela os botões existiam, mas o desenho não os encontrava
mais, e a tela ficava sem estado nenhum, com o motivo velho congelado. Nenhuma prova headless pegaria
isso, porque o módulo de simulação está certo; pegou a prova de cena, que abre, fecha e abre de novo. A
correção foi parar de limpar esses dois mapas, com comentário no código explicando por quê.

## 7. O que ficou de fora, de propósito

- Mais de um rival com relações independentes.
- Espionagem e revelação do segredo por outra via que não a quebra.
- Histórico diplomático completo em tela própria: hoje o diário aparece como os motivos da opinião.
- Aliança formal, com obrigação de entrar em guerra do lado do aliado.
- Teste de usabilidade com uma pessoa de fora, que o pedido deixou para depois.
