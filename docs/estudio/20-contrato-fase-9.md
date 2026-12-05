# Contrato da fase 9

Referência: F9 de `14-fases-e-estimativa.md`, "Polimento, acessibilidade, balanceamento e entrega". É a
fase que transforma o brinquedo que funciona numa entrega que outra pessoa consegue abrir, ler e jogar
sem o autor por perto: texto legível, teclado alcançando tudo, nenhuma palavra cortada, número de
balanceamento medido em vez de estimado, versão na tela e executável com o aviso do Windows documentado.

O escopo declarado na fase, item por item, e onde cada um foi conferido:

| Item do escopo | Como foi conferido | Onde está a prova |
|---|---|---|
| Legibilidade em preto e branco | capturas convertidas em cinza e em miniatura de 400 px, olhadas uma a uma | `revisao-f9/`, seção 2 deste documento |
| Contraste de texto | 4,5:1 para texto normal e 3:1 para texto grande, calculado sobre a cor real do fundo do cartão | `tools/teste_acessibilidade.gd` |
| Tamanho mínimo de texto | nenhum rótulo do HUD abaixo de 12 px | `tools/teste_acessibilidade.gd` |
| Atalho para toda ação de mouse | cada botão do HUD e da barra tem tecla equivalente, provada pelo texto do próprio controle | `tools/teste_acessibilidade.gd` |
| Nenhum texto cortado | rótulo que corta mostra reticências; rótulo que não corta cabe na largura que tem | `tools/teste_acessibilidade.gd` |
| 20 partidas automáticas com ajuste de número | 20 sementes, turno de vitória medido, condição que fechou cada partida | `21-relatorio-balance.md` |
| Versão 1.0 com número de build na tela | `texto_da_versao()` (`scripts/hud.gd:3059-3064`) lê `application/config/version` e `application/config/build`; a decisão de 04/12/2026 tirou o número da tela, e ele ficou só como texto de API | `tools/teste_acessibilidade.gd:348-350` |
| `CREDITOS.md` conferido | fonte, motor e assets batem com o que está no repositório | `CREDITOS.md` |
| Executável assinado ou com aviso documentado | decisão de não assinar registrada, com o caminho do SmartScreen escrito para o jogador | `README.md`, seção "Aviso do Windows na primeira execução" |
| Executável final rodando as suítes | `--autotest` no `.exe` exportado | seção 5 deste documento |

## 1. Acessibilidade: o que passou e o que não passou

A suíte `tools/teste_acessibilidade.gd` roda headless, em 162 provas, e é a lista de conferência
pedida pela fase. Ela mede o HUD montado de verdade, não um retrato do código:

- **Contraste.** Todo rótulo com texto é comparado com a cor do fundo que está atrás dele, subindo a
  árvore até achar um `ColorRect` ou `PanelContainer` sólido. Texto normal exige 4,5:1; texto com 18 px
  ou mais exige 3:1. Fundo do cartão: `(0.141, 0.165, 0.192, 0.96)`.
- **Tamanho.** Nenhum rótulo abaixo de 12 px. O menor texto do HUD tem 12 px e o mínimo era 11 px antes
  desta fase; os onze rótulos que estavam em 11 px subiram para 12.
- **Alvo de ponteiro.** Todo botão com texto tem pelo menos 32 px de altura, e os botões de ação
  principal (fundar, cancelar fila, fechar, automação de tecnologia) ficaram entre 36 e 40 px.
- **Foco de teclado.** Botão habilitado aceita foco (`FOCUS_ALL`); botão desabilitado sai da roda do
  teclado (`FOCUS_NONE`). Sem isso o `find_next_valid_focus()` parava em "Sem jogo salvo" e o jogador
  apertava Enter num controle que não faz nada.
- **Anel de foco visível.** O estilo de foco de botão é um contorno de 2 px na cor do texto, distinto do
  estilo normal: quem anda de teclado vê onde está.
- **Tecla para cada ação.** A prova lê o texto de cada botão e confere que ele anuncia a tecla
  equivalente (por exemplo "Próximo turno N", "Fundar cidade B", "Fechar Esc C").
- **Nenhum texto cortado.** Rótulo com `clip_text` tem `text_overrun_behavior` em reticências, para o
  corte ser visível em vez de comer a palavra pela metade; rótulo sem corte tem a largura do texto
  comparada com a largura do controle, com tolerância de 1 px.
- **Tela.** As capturas de conferência são feitas em 1600x900, que é a resolução declarada do jogo.

### O que não passou, e por quê

| Item | Situação | Motivo |
|---|---|---|
| Escala de interface configurável | não feito | O HUD é montado em pixels absolutos; uma escala exigiria refazer a montagem inteira. Fica registrado como dívida, não como pendência desta fase |
| Alto contraste do sistema operacional | não feito | O jogo não lê tema do Windows; a paleta é fixa. A conferência em cinza mostra que a hierarquia sobrevive sem cor, que é o caso de uso realista |
| Narração de tela | não feito | Exigiria camada de acessibilidade por cima da simulação; fora do escopo declarado |
| Texto do próprio tutorial em 12 px | passou, mas no limite | O cartão do tutorial usa 12 px em fundo escuro, com contraste acima de 7:1; ler não é o problema, e sim o tamanho. Se o teste de usabilidade reclamar, o número sobe para 14 |

Nenhum item do escopo declarado ficou de fora. Os quatro itens acima são escopo maior do que a fase
pediu, listados para não fingir cobertura.

## 2. Revisão de legibilidade em cinza e em miniatura

Toda captura de tela do jogo foi convertida em duas versões, gravadas em `revisao-f9/`:

- `*-cinza.png`: escala de cinza pela fórmula de luminância (0,299 R + 0,587 G + 0,114 B), para conferir
  se a informação depende só de cor.
- `*-mini.png`: 400 px de largura, que é o tamanho em que a miniatura aparece numa loja ou numa lista,
  para conferir se a hierarquia da tela se sustenta de longe.

O que a revisão achou, tela por tela:

- **Menu.** A hierarquia sobrevive sem cor: "Nova partida" continua sendo o botão preenchido, os outros
  são contorno, e o anel de foco em "Continuar" continua visível como contorno claro de 2 px. O rodapé
  `v1.0.0 · build 2026.12.02` era legível em cinza (o rodapé saiu da tela em 04/12/2026). Em miniatura o título do jogo e o bloco de botões
  dominam a tela, que é o que deve acontecer.
- **Mapa com HUD.** Em miniatura o mapa lê como mapa e os dois cartões de canto leem como cartões. Em
  cinza, a barra de vida e a barra de produção continuam distinguíveis pela posição e pelo comprimento,
  não pela cor.
- **Painel da cidade.** Em cinza, a lista de produção mantém a leitura: nome grande, tipo pequeno, custo
  à direita. O item em produção se distingue dos disponíveis pelo bloco no topo e pela barra, não só
  pelo âmbar.
- **Combate.** As três faixas de vida (verde, âmbar, vermelha) viram três tons de cinza distintos; o
  texto de dano continua legível porque não depende de cor.
- **Fim de partida.** Título colorido por resultado ("Vitória" em verde, "Derrota" em vermelho) perde a
  cor em cinza, mas o texto do motivo diz o resultado por escrito, então a informação não se perde.

Um defeito foi achado nesta revisão e corrigido: o painel de fim escrevia o nome interno do jogador,
"Jogador venceu por cultura", e agora escreve "Você venceu por cultura". A troca é na apresentação
(`hud.gd`), não na simulação: `jogo.gd` continua chamando o dono 0 de "Jogador", porque nome de
jogador é dado de partida e não texto de tela.

![Menu em escala de cinza](revisao-f9/menu-cinza.png)

## 3. Paleta e alvos: o que mudou

As três cores de texto mudaram. O contraste abaixo é medido contra o fundo do cartão
`(0.141, 0.165, 0.192)`, com a mesma conta da suíte (luminância relativa pela fórmula sRGB):

| Constante | Antes | Contraste antes | Depois | Contraste depois | Motivo |
|---|---|---|---|---|---|
| `FRACO` | `(0.365, 0.392, 0.427)` | 2,42:1 | `(0.585, 0.617, 0.657)` | 5,30:1 | reprovava em 4,5:1 com folga para baixo |
| `SECUNDARIO` | `(0.604, 0.639, 0.682)` | 5,66:1 | `(0.725, 0.755, 0.795)` | 7,93:1 | passava, mas com a mesma cor de detalhe pequeno precisava de margem maior e de degrau visível acima do `FRACO` |
| `VERMELHO` | `(0.753, 0.224, 0.169)` | 2,66:1 | `(0.925, 0.420, 0.360)` | 4,70:1 | reprovava; a versão clara é a única das três que chega perto do limite, e ainda passa |
| Fonte mínima | 11 px | | 12 px | | 11 px em 1600x900 é ilegível a um metro da tela |
| Alvo mínimo | sem mínimo declarado | | 32 px de altura | | alvo de ponteiro confortável |

A ordem de leitura `TEXTO` > `SECUNDARIO` > `FRACO` continua valendo, e agora com três degraus que não
se confundem em cinza: 7,93, 5,30 e o texto principal acima dos dois.

As barras de vida e as faixas coloridas continuam usando as mesmas três cores, porque cor de gráfico não
tem exigência de contraste de texto: a exigência vale para o texto que acompanha a barra.

## 4. Balanceamento

Ver `21-relatorio-balance.md`, escrito a partir de 20 partidas automáticas com sementes fixas, turno de
vitória, condição de vitória e tempo por partida. O resumo: as 20 partidas fecham, 11 por cultura (turnos
116 a 196), 4 por dominação (59 a 116) e 5 pelo Legado no limite de turnos. O gargalo é a ciência, que
termina com 11 tecnologias de 30 na mediana e não fecha partida nenhuma. Dois ajustes entraram nesta
fase e estão lá com o número antes e depois: o placar de cultura passou a ser o acumulado (`cultura_total`)
em vez do saldo que a expansão gasta, e o limite de turnos passou a fechar por Legado com vencedor em vez
de declarar derrota sem vencedor. As quatro propostas que sobraram (teto de unidade, meta de ciência,
fim imediato quando os dois lados ficam sem cidade e compensação da segunda posição) ficam medidas mas
não aplicadas, porque mexem em regra e não em número.

## 5. Entrega

- **`rodar_testes.cmd`**: roda as treze suítes headless em sequência, uma por processo, e termina com o
  número de suítes que falharam. Serve de conferência de máquina limpa: não depende de IDE, de caminho
  relativo nem do Godot estar no PATH.
- **Executável**: exportado por `exportar.cmd` com os templates 4.7.2, rodado com `--autotest` para
  provar que a build exportada passa as mesmas provas de cena do editor.
- **Versão na tela**: `application/config/version` e `application/config/build` em `texto_da_versao()`; desde 04/12/2026 o número não é escrito na tela, só devolvido por essa função.
- **Aviso do Windows**: o executável não é assinado, e o motivo está escrito no `README.md` com o caminho
  exato do SmartScreen. Assinatura custa certificado anual e não muda nada para quem só quer testar o
  brinquedo; a decisão fica registrada aqui para não ser reaberta por esquecimento.

## 6. Provas da fase

Situação em 02/12/2026, todas rodadas nesta máquina:

- **Treze suítes headless, 1524 provas, zero falhas**: simulação 220, salvar 186, cidade 178, vitória 179,
  acessibilidade 162, tutorial 113, partida 104, rival 103, território 76, combate 63, tecnologia 60,
  fronteira 58, conteúdo 22.
- **25 provas do validador de conteúdo**, dentro das 22 de conteúdo mais as de integração: 1549 provas de
  script.
- **160 provas de cena** no `--autotest`: 1709 provas no total.
- **Acessibilidade**: 162 provas, incluindo as 37 de texto cortado e as 6 da barra de cultura.

## 7. Riscos

- **Acessibilidade medida no HUD, não na partida inteira.** As provas montam o HUD e o alimentam com
  estado de partida, mas não percorrem 300 turnos olhando cada cartão em cada estado. Um texto longo de
  nome de cidade ou de tecnologia pode caber no estado de prova e não caber num estado raro.
- **Cinza e miniatura foram olhados por uma pessoa, o autor.** É revisão de olho, não medida; o que é
  medido é contraste e tamanho, na seção 1.
- **Balanceamento com a IA jogando dos dois lados.** As 20 partidas não medem dificuldade para humano,
  medem se o jogo fecha. Dificuldade de verdade só o teste de usabilidade responde.
- **Certificado ausente é decisão, não pendência.** Se o jogo for distribuído para muita gente, o aviso
  do SmartScreen passa a custar instalação, e a decisão muda de preço.

## 8. O que ficou pronto

- `tools/teste_acessibilidade.gd`, 162 provas: contraste, tamanho, alvo, foco, tecla por ação, texto
  cortado, `texto_da_versao()` e limites de tela.
- `hud.gd`: paleta clareada nas três cores de texto, fonte mínima de 12 px, alvos de 32 a 40 px, anel de
  foco de 2 px, botão desabilitado fora da roda do teclado, reticências nos rótulos que cortam e o motivo
  do fim escrito na segunda pessoa.
- `hud.gd`, barra de cultura: passou a mostrar o placar acumulado contra a meta (`Cultura 700/900 (+12)`)
  em vez do saldo, porque a expansão de território gasta o saldo e a vitória cultural lê o acumulado. Sem
  o campo novo a barra cai no saldo, então partida antiga e save v1 continuam abrindo.
- `rodar_testes.cmd`: treze suítes em sequência, com contagem de falhas no fim.
- `README.md`: aviso do SmartScreen, versão e build, e a tabela de controles com F1, F10 e as setas do
  menu.
- `CREDITOS.md`: fonte padrão do tema do Godot declarada, sem arquivo de fonte de terceiro no
  repositório.
- `revisao-f9/`: doze imagens de conferência, seis em cinza e seis em miniatura.
- `21-relatorio-balance.md`: 20 partidas, turno de vitória, condição que fechou cada uma, gargalo por
  caminho e a proposta de ajuste.
- `tools/balance.gd` e `tools/rodar_balance.ps1`: a bateria de 20 partidas com sementes fixas e a saída
  bruta em `docs/estudio/balance-saida.txt`.
- `jogo.gd` e `vitoria.gd`: placar de cultura acumulado (`cultura_total`) que não cai quando a expansão
  gasta cultura, e limite de turnos que fecha por Legado com vencedor e motivo.

### Desvios do contrato

- **A revisão de legibilidade não virou suíte automática.** Ela é olho humano sobre captura convertida,
  com as imagens gravadas no repositório. Medir "legível em miniatura" por código daria um número
  inventado.
- **A lista de conferência de acessibilidade é a própria suíte**, e não um documento separado: a seção 1
  é a leitura dela, com o que passou e o que não passou.
- **O executável não é assinado**, com o motivo e o caminho do SmartScreen no `README.md` e na seção 5.
- **O teste de usabilidade com uma pessoa de fora não foi feito nesta fase.** Ele depende de alguém
  jogando, foi adiado pelo autor e continua sendo a única prova de dificuldade que falta.
