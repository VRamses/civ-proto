# Civ Proto

Protótipo de jogo 4X com grade hexagonal 3D e câmera de inclinação fixa, no estilo do Civ V.
Todo o código é próprio: o único componente externo é o motor Godot (MIT), usado como biblioteca.
Nada foi copiado do Unciv, do OpenCiv3 ou de qualquer outro projeto.

![Mapa hexagonal com unidades e cidade](capturas/shot3.png)

![Barra de recursos, pesquisa e avisos sobre o mapa](capturas/hud.png)

![Prévia de ataque sobre um inimigo ferido](capturas/combate.png)

![Tela de tecnologia com as 30 tecnologias nas cinco eras](capturas/painel-tecnologia.png)

![Cidade desenhada em 3D sobre o hexágono, com praça e casario](capturas/cidade-3d.png)

Requer Godot 4.7 ou mais novo.

## Como abrir

- `jogar.cmd` abre o jogo direto.
- `editor.cmd` abre o editor do Godot no projeto.

Se o Godot estiver em outro lugar, troque o caminho dentro dos dois arquivos.

## Executável

`exportar.cmd` gera `build/CivProto.exe`, um arquivo único de cerca de 104 MB com o pacote de dados embutido: copia para qualquer pasta do Windows e abre com duplo clique, sem editor e sem instalar nada. O binário não é versionado.

Para exportar é preciso ter os templates de exportação do 4.7.2 em `%APPDATA%\Godot\export_templates\4.7.2.stable`. Sem eles o script avisa e para. O preset fica em `export_presets.cfg`, com recursos todos incluídos e capturas e documentação de fora.

O número da versão e o do build aparecem no rodapé do menu, lidos de `application/config/version` e `application/config/build` no `project.godot`. Relato de defeito deve citar os dois.

### Fontes no pacote

`scripts/ui/tema.gd` lê o `.ttf` cru com `FileAccess`, e não por `preload`, porque a fonte variável precisa dos bytes para montar cada peso por eixo. No `.exe` isso só funciona com os arquivos dentro do pacote: o preset traz `include_filter="*.ttf, assets/ui/fontes/LICENCA-*.txt"`, porque o `.ttf` importado é guardado só como `.fontdata` e o caminho original volta vazio. Sem o filtro o jogo inteiro cai na fonte padrão do motor, sem erro na tela, e a única pista é `ERROR: tema: nao consegui ler a fonte` no `stderr`; a conferência é rodar o `.exe` com `--shot=` e comparar o quadro com o do editor, que tem de dar diferença zero.

### Ícone

O `.exe` carrega a marca da tela de título: o hexágono de contorno duplo cortado pelo eixo vertical de `scripts/ui/marca.gd`, rasterizado em `icone/CivProto.ico` (372.526 B) e guardado em seis tamanhos, 16, 32, 48, 64, 128 e 256 px, todos em DIB de 32 bits. O `project.godot` usa `icone/CivProto.png` (256 px, 19.081 B) como `config/icon`, e o `export_presets.cfg` aponta `application/icon` para o `.ico` com `application/modify_resources=true`, que é o que faz o Windows trocar o ícone padrão do Godot.

O arquivo `.ico` tem sete tamanhos, porque traz também o de 24 px para a lista de arquivos em detalhes; o exportador do Godot grava no `.exe` seis, medido lendo o `RT_GROUP_ICON` do binário exportado. Se o ícone antigo continuar aparecendo no Explorer, é cache: renomear ou recopiar o `.exe` força a releitura.

### Aviso do Windows na primeira execução

O executável não é assinado digitalmente. Na primeira vez que abre, o Windows mostra "O Windows protegeu o computador" (SmartScreen) porque o arquivo não tem certificado de assinatura de código e ainda não tem histórico de download. Para abrir: **Mais informações** e depois **Executar assim mesmo**. O aviso é do Windows, não do jogo, e não aparece se o arquivo for gerado na própria máquina.

Assinar custaria um certificado de assinatura de código (a partir de algumas centenas de reais por ano, com validação de identidade pela autoridade certificadora) e a reputação do SmartScreen só sobe depois de muitos downloads. Ficou fora do escopo da versão 1.0 e está anotado como decisão no contrato da fase 9.


## Controles

| Ação | Tecla |
|---|---|
| Mover a câmera | W A S D, setas, arrastar com o botão esquerdo ou arrastar com o botão do meio |
| Aproximar e afastar | roda do mouse (aproxima no ponto do cursor) |
| Selecionar unidade | clique esquerdo |
| Mover unidade | clique direito no destino, que agenda a rota quando o destino está longe demais para um turno |
| Parar a rota marcada | P, com a unidade selecionada |
| Atacar | clique esquerdo ou direito sobre o inimigo com a prévia válida |
| Fundar cidade | B, com uma unidade do jogador selecionada |
| Abrir o painel da cidade | clique na cidade ou C |
| Renomear a cidade aberta | F2, e Enter confirma e Esc cancela |
| Escolher a pesquisa | T, que abre a tela de tecnologia |
| Liga e desliga a grade de leitura | G |
| Escolher a produção | clique no item da lista do painel da cidade |
| Cancelar a produção da fila | botão Cancelar, no rodapé do painel |
| Próximo turno | N ou o botão no canto |
| Salvar e carregar a partida | F5 salva, F9 carrega |
| Novo mapa | R, e R de novo em até 4 segundos para confirmar |
| Cancelar seleção | Esc, que também fecha o painel da cidade |
| Abrir a tela de diplomacia | D, e D ou Esc fecham |
| Dica do tutorial | F1 |
| Abrir e fechar o menu | F10, e Esc fecha |
| Andar no menu | setas para cima e para baixo, Enter confirma |

Toda ação que tem botão tem tecla: o menu abre em `F10`, anda de seta, confirma com Enter e fecha com Esc; o jogo mostra a lista de teclas na barra superior e no rodapé de cada painel.


## O que já funciona

- Mapa 34 por 24 hexágonos gerado por ruído, com seis tipos de terreno: água, planície, campo, floresta, colina e montanha.
- Relevo em 3D: cada hexágono é um prisma com altura própria, e montanha tem pico.
- Terreno com cel shading em três bandas: shader próprio em `shaders/terreno.gdshader`, com luz quantizada e sem gradiente suave.
- Câmera em perspectiva com inclinação fixa de 52 graus, pan e zoom no cursor, sem rotação (a rotação existe no código atrás de `allow_rotation`, desligada).
- Simulação separada da cena, em `scripts/sim/`: mesma semente gera o mesmo mapa e a mesma partida, e toda ação passa por comandos (`mover`, `fundar`, `pesquisar`, `produzir`, `turno`) que devolvem ok, motivo e eventos.
- Unidades com seleção, caminho por busca em largura, animação de movimento e gasto de movimentos. Clique longe da unidade agenda a rota: ela anda o que os movimentos do turno alcançam, continua no turno seguinte e desenha uma linha pontilhada do pé da unidade até o destino, com `P` para parar.
- Fundação de cidade, crescimento por comida, rendimento de ouro, ciência, cultura e produção por cidade.
- Fila de produção na cidade: um item por vez acumula a produção do turno e sai como unidade ou edifício quando o custo fecha, entre 24 edifícios e 20 unidades que vêm de `data/sim/`.
- Pesquisa com as 30 tecnologias do contrato: pré-requisito, custo por era e conclusão. A pesquisa é escolha do jogador, não automática: sem escolha, a ciência do turno não vai para nada e o cartão do canto pede a decisão na tecla `T`; o rival escolhe sozinho no fim do turno dele.
- Tela de tecnologia na tecla `T`: as 30 tecnologias em cinco eras, com custo, pré-requisito que falta, o que cada uma destrava, confirmação antes de zerar o acumulado e o botão que devolve a escolha para a simulação.
- HUD com turno, ouro, ciência por turno, cultura, cidades, cartão de pesquisa com progresso, avisos de evento, cartão da unidade com o botão de fundar, painel da cidade com a fila de produção na tecla `C` e tela de tecnologia na tecla `T`.
- Produção sem item morto na lista: o que a cidade não pode construir sai da lista e o rodapé diz quantos ficaram de fora e por quê (sem tecnologia, sem costa, sem moradia, já construído), em vez de uma parede de linhas apagadas. O que é de era antiga não espera pesquisa: monumento, celeiro, biblioteca, muralha, granja, mina, olaria e escola de escribas estão liberados no turno 0. A cidade também aceita nome novo pela tecla `F2`, com 24 caracteres, e o nome aparece na barra do topo e no painel.
- Combate: `scripts/sim/combate.gd` com a matemática pura do dano de ataque, da retaliação, da defesa, da vida e do tiro de cidade, tudo sem estado e sem arquivo.
- Barra de vida em 3D sobre cada unidade, desenhada com `SurfaceTool` e virada para a câmera, com a cor mudando por faixa de vida e o mesmo tamanho na tela em qualquer zoom.
- Prévia de ataque ao passar o mouse sobre um inimigo: dano no alvo, dano no atacante e se mata, com disco vermelho marcando o alvo; o clique confirma o ataque e a animação de golpe responde.
- Rival que joga sozinho, em `scripts/sim/ia_rival.gd`: a cada turno produz, funda cidade até o limite, marcha para o alvo, ataca quando a conta fecha e escolhe pesquisa, decidindo só pela visão que a partida monta, sem sorteio e sem relógio.
- Fim de partida: vitória por eliminação do rival, derrota por perda das cidades e limite de 300 turnos, com painel de fase, motivo e botão de nova partida.
- Três condições de vitória com o Legado como desempate: dominação, ciência e cultura, com o painel de fim mostrando o motivo na segunda pessoa e o Legado dos dois lados.
- Teto de unidade de 4 por cidade, fixado na fase 10: quando a produção de unidade fecha no teto, a cidade segura o progresso no custo, marca a fila como travada e escreve o motivo no painel, e a unidade sai sozinha no turno em que uma unidade morre. A espiral de 185 unidades da fase 9 virou 12 a 20, e 19 no pior caso da leva do padrão.
- Fim por ciência em 14 das 30 tecnologias, ciência por turno a 1,5 vez o base e partida sem cidade dos dois lados fechando na hora por Legado: os quatro números saíram de uma leva de 20 partidas por configuração, e cada um está comentado no código com a medição que o justifica.
- Ouro que cobra, da fase 11: duas unidades por cidade não custam nada e o que passa disso custa um de ouro por turno, edifício de custo acima de 100 custa mais um, e o que não cabe no rendimento do turno vira dívida. Em dívida a produção da cidade cai pela metade, as unidades não curam e a barra escreve quanto sobra (ou quanto falta) ao lado do número do ouro.
- Felicidade por cidade como modificador de produção, também da fase 11: base 2 mais o que os edifícios de felicidade dão, menos um a cada três de população, em três faixas (4 ou mais rende 25% a mais, de 1 a 3 fica neutra, zero ou menos rende 25% a menos). O painel da cidade escreve a faixa e a produção que o turno entrega ao lado da base.
- Defesa e manutenção como dado: a muralha vale 3 e o quartel 2 saíram do código para `data/sim/edificios.json`, sob o contrato `data/schema/v2.json`, que também guarda a manutenção de edifício e de unidade.- Diplomacia em `scripts/sim/diplomacia.gd` e `data/sim/lideres.json`: o rival é uma das oito personalidades, sorteada pela semente, com oito eixos de perfil, opinião de 0 a 100 explicada por motivo com turno, memória de 12 registros com meia-vida de 20 turnos, promessa com prazo verificada sozinha, tratado, tributo, denúncia e guerra, cada ação com custo em ouro e recusa por extenso.
- Tela de diplomacia na tecla `D`: nome e título do líder, opinião em número e faixa, os motivos da opinião com turno e delta, a promessa em curso, o tratado, a guerra e o segredo quando revelado, e seis botões com o motivo escrito ao lado, com o foco do teclado na primeira ação liberada.
- Tutorial de cinco passos na tecla `F1`, menu de partida na tecla `F10` com nova partida, continuar, carregar e tela cheia, salvar e carregar em `F5` e `F9`, e painel da casa na tecla `I`.
- Névoa de guerra em três estados: casa visível, casa explorada em tom escuro e casa
  desconhecida coberta, com raio de visão por unidade e por cidade (2, mais 1 para batedor
  e mais 1 para origem em relevo de nível 3 ou mais, teto 4), memória do que já foi visto
  guardada na partida, save na versão 4 com a chave `explorado` e o desenho em
  `scripts/nevoa3d.gd`, que guarda o estado de cada casa numa imagem de dois bytes e manda
  essa imagem para `shaders/terreno.gdshader`: a tinta é pintada no fragmento do próprio
  hexágono, uma cobertura chapada que apaga o relevo da casa desconhecida e uma multiplicação
  que só escurece a casa já vista; a regra pura fica em
  `scripts/sim/visao.gd`. Atacar só aceita alvo em visão, com o rival isento.
- Acessibilidade medida: contraste de cada par da paleta, tamanho mínimo de 12 px, alvos de 32 a 40 px, anel de foco e texto de motivo em toda tela nova, com a paleta conferida por `tools/teste_acessibilidade.gd`.
- Captura de tela automática para conferência visual (`--shot=arquivo.png`, com `--cidade` e `--combate` para abrir os painéis, e `--sem-textura` para o mesmo quadro com a textura do terreno desligada) e teste da simulação sem abrir janela. No `build/CivProto.exe` o caminho relativo do `--shot` cai dentro de `build/`, então capture com caminho absoluto.
- Textura do terreno gerada no shader, sem nenhum arquivo de imagem: cada bioma tem sua família de padrão e o ajuste mora nas constantes de `scripts/hex_grid.gd`. O terreno tem normal por face, sem a média entre tampo e parede que fazia cada hexágono parecer uma bolha, cada casa de terra tem bisel no tampo, que devolve à luz uma segunda normal por casa, e a exposição da rampa de luz fica em 0,45 para o valor do terreno caber na faixa de 25% a 55% que o documento de arte fixa. O contrato e a revisão estão em [25-contrato-fase-12.md](docs/estudio/25-contrato-fase-12.md).

## Estrutura

| Arquivo | Papel |
|---|---|
| `main.tscn` | cena raiz, só um nó com o script |
| `scripts/main.gd` | ambiente, peças 3D, entrada e tradução de clique em comando |
| `scripts/hud.gd` | barra de recursos, cartão de pesquisa, avisos, cartão da unidade e painel da cidade |
| `scripts/hex_grid.gd` | matemática hexagonal, geração do terreno e malha |
| `shaders/terreno.gdshader` | rampa de luz em três bandas sobre a cor do vértice e a tinta da névoa pintada no fragmento |
| `scripts/sim/mapa.gd` | mapa da simulação: terreno, altura, custo de movimento e vizinhos |
| `scripts/sim/jogo.gd` | estado da partida: jogadores, unidades, cidades, fila de produção, pesquisa, turnos |
| `scripts/sim/combate.gd` | matemática do combate: dano, retaliação, defesa, vida e tiro de cidade |
| `scripts/sim/ia_rival.gd` | decisão do rival para um turno, a partir da visão do estado |
| `scripts/sim/diplomacia.gd` | opinião, memória, promessa, tratado e segredo, sem estado e sem tela |
| `scripts/sim/visao.gd` | regra pura da visão: alcance, raio por origem, união e memória do mapa |
| `scripts/camera_rig.gd` | câmera de inclinação fixa com pan e zoom |
| `data/schema/v1.json` | contrato dos dados de jogo, versão 1 |
| `data/schema/v2.json` | contrato da versão 2: acrescenta defesa e manutenção ao edifício e manutenção à unidade |
| `data/sim/` | conteúdo: tecnologias, edifícios, unidades e os oito líderes |
| `tools/validar.gd` | validador de dados, roda sem abrir janela |
| `tools/teste_sim.gd` | teste da simulação, roda sem abrir janela |
| `tools/teste_combate.gd` | teste da matemática do combate, roda sem abrir janela |
| `tools/teste_ia.gd` | teste da decisão do rival, roda sem abrir janela |
| `tools/teste_partida.gd` | teste de uma partida inteira de 60 turnos, roda sem abrir janela |
| `tools/teste_diplomacia.gd` | teste da diplomacia, roda sem abrir janela |
| `tools/teste_visao.gd` | teste da visão e da memória do mapa, roda sem abrir janela |
| `tools/teste_textura.gd` | teste da textura procedural do terreno, da normal por face e do bisel do tampo, roda sem abrir janela |
| `tools/teste_construcao.gd` | teste da vista de cidade: catálogo contra arquétipo, orçamento de triângulo, praça, material único e assinatura, roda sem abrir janela |
| `scripts/construcao.gd` | vista da cidade: a malha dos prédios em código, sem arquivo de modelo |
| `scripts/nevoa3d.gd` | estado da névoa: uma imagem de dois bytes por casa e os nove valores que o shader do terreno lê |
| `validar.cmd` | atalho do validador na raiz |
| `capturas/` | imagens de conferência |

## Verificação automática

```
godot --headless --path . --quit-after 30
godot --headless --path . --script tools/teste_combate.gd
godot --headless --path . --script tools/teste_sim.gd
godot --headless --path . --script tools/teste_ia.gd
godot --headless --path . --script tools/teste_partida.gd
godot --headless --path . --script tools/teste_salvar.gd
godot --headless --path . --script tools/teste_vitoria.gd
godot --headless --path . --script tools/teste_tutorial.gd
godot --headless --path . --script tools/teste_diplomacia.gd
godot --headless --path . --script tools/teste_visao.gd
godot --headless --path . --script tools/teste_economia.gd
godot --headless --path . --script tools/teste_textura.gd
godot --headless --path . --script tools/teste_construcao.gd
godot --path . --autotest
godot --path . --so-textura
godot --path . --so-construcao
godot --path . --bench --resolution 1600x900
validar.cmd
```

O primeiro comando pega erro de script. Os seguintes rodam as baterias sem abrir janela, uma suíte por
comando: inspeção (5.779 provas), diplomacia (1.407), acessibilidade (988), simulação (901), cidade
(567), salvar e carregar (504), vitória e Legado (368), tela de título (330), escolha de nação e líder
(320), peças de modelo (316), decisão do rival (289), partida (248), pesquisa (224), ações (219),
recursos (215), atualizações (177), retrato (165), painel da cidade (158), visão e névoa (150),
exclusivas (146), construção (134), melhoria (118), tutorial (113), configuração (112), textura (109),
governo (105), combate (104), eventos (97), tecnologias (96), árvores (92),
território (87), dourada e pessoas (86), promoções (84), economia (82), música (82), partida inteira
até o painel de fim (80), melhorias (71), avisos salvos (64), grupo (63), políticas (61), grandes
pessoas (61), conteúdo integrado (61), fronteira (60), maravilhas (59), dourada (59), cidades em
estado (52), embarque (50), doutrinas (46), minimapa (35), som (35), bárbaros (30) e turno fatiado
(13): são cinquenta e duas suítes e **15.872 provas**, e a soma sai das linhas `provas:` da saída do
`rodar_testes.cmd`, porque soma escrita à mão envelhece a cada suíte nova. O validador da proposta de
conteúdo soma mais 25 provas de script. A partida inteira
inclui o rival fundando cidade e produzindo em 60 turnos, quarenta turnos do rival sem nenhuma ordem
recusada, e duas partidas com a mesma semente terminando com a mesma assinatura. Salvar e carregar
prova ida e volta do retrato, recusa de arquivo inválido e de versão diferente. Cidade e produção prova o
cancelamento da fila, a recusa em cidade do rival, o motivo de cidade travada, o rendimento dos
edifícios e a defesa de muralha e quartel vinda do dado. O `--autotest` roda 1.008 provas de cena,
incluindo as onze provas de textura do terreno, as cinco da vegetação (mínimo de quatro árvores por
casa de mata, teto de árvores por casa, casa cheia, árvore e pedra entregues e a contagem de
triângulos da vegetação), as trinta e duas das peças 3D (a unidade assenta
no tampo do hexágono, todo id do catálogo tem peça, os vinte e seis ids cabem em dezessete arquétipos, a
árvore cabe no teto de triângulo, o mapa abre com cenário espalhado, toda malha de cenário usa o
material único) e as dezesseis da cidade desenhada (a peça assenta no tampo do hexágono, a praça
hexagonal de dezoito triângulos, um material só para a cidade inteira, a cidade dentro do teto
de triângulo, a assinatura que refaz a peça quando muda o dono ou a população), o painel da casa
na tecla `I` com rendimento, dono e compra pelo botão, a malha da fronteira com seis vértices
por aresta que é refeita só quando a posse muda e as provas da névoa 3D, com a imagem de estado em
dois bytes por casa, as nove uniformes que o shader do terreno lê e a contagem de tinta por estado:
confere que o raio do clique
devolve a mesma casa que está desenhada no relevo das 275 casas visíveis, aceitando a casa da
frente quando ela tapa o pixel por ser mais alta, e que o relevo tapa menos de 5% delas, move a
unidade pela função que o botão direito chama, aciona as teclas N e B pelo mesmo
`_unhandled_input` do jogo, prova que o clique na cidade do jogador (achada pelo dono, não pelo
índice da lista) abre, fecha e reabre o painel, que escolher a produção põe o item na fila e que
o botão Cancelar limpa fila e progresso, que o aviso aparece fora da área do painel em vez de
sumir atrás dele, que C sem cidade em foco avisa, que a guarnição do rival não entra na seleção
do jogador, que o R só recomeça no segundo toque, que clique e tecla durante a animação avisam
em vez de calar, que clique fora do mapa avisa, que a partida encerrada responde N e B com o
motivo e continua aceitando R e Esc, que o botão Fundar apagado diz o motivo no cartão, que a
tecla T abre e fecha a tela de tecnologia com os 30 nós e o que cada um destrava, que clicar num
nó manda a pesquisa pela simulação, que trocar com acumulado pede confirmação e que o rodapé
devolve a escolha à simulação, e ainda funda cidade, vira doze turnos e mata um inimigo pela
cena; a tela de diplomacia entra na mesma varredura, abrindo com D, lendo o nome do líder e a
opinião, assinando tratado pelo clique com o ouro cobrado, liberando a denúncia, pagando
tributo, recusando sem ouro com o motivo escrito e respondendo à tecla com o turno em andamento
e com a partida encerrada. Termina com `AUTOTEST OK` e código de saída 0, ou `AUTOTEST FALHOU` e
código 1 quando alguma prova cai. O `--bench` mede quadro por segundo da cena parada, um número
por segundo. O `validar.cmd` confere o conteúdo de `data/sim/` contra o contrato e sai com
código 1 quando alguma regra quebra.

## Documentos do estúdio

O plano de produção fica em `docs/estudio/`. É o contrato de trabalho das faixas paralelas.

| Documento | Conteúdo |
|---|---|
| [Visão do produto](docs/estudio/00-estudio.md) | Missão, pilares, referências e escopo fechado da versão 1 |
| [Equipe e execução](docs/estudio/01-equipe.md) | Papéis, agentes, faixas paralelas, contratos e uso do motor gratuito |
| [Arte](docs/estudio/02-arte.md) | Decisão sobre cel shading, paleta, orçamento de modelo e consistência |
| [UX e interface](docs/estudio/03-ux.md) | Princípios, referências, telas, padrões e acessibilidade |
| [Wireframes](docs/estudio/03-ux-wireframes.md) | Seis telas em ASCII, com hierarquia e decisão de layout |
| [Sistemas](docs/estudio/04-sistemas.md) | Inventário do Civ V, o que herda e o que corta, e o modelo de agendas |
| [Backlog](docs/estudio/05-backlog.md) | Tarefas por sprint, dono, dependência e critério de pronto |
| [Tom de voz](docs/estudio/06-tom-de-voz.md) | Regras de texto, vocabulário oficial e exemplos de antes e depois |
| [Testes](docs/estudio/07-testes.md) | Verificação automática, plano de usabilidade e escala de severidade |
| [Componentes](docs/estudio/08-componentes.md) | Os 12 componentes de interface, com tokens, medida e teclado |
| [Contrato de combate e IA](docs/estudio/08-contrato-combate-ia.md) | Fórmulas, faixas e o que a cena espera da simulação |
| [Salvar e carregar](docs/estudio/10-salvar-carregar.md) | Formato do arquivo, versão, o que entra no retrato e como se prova |
| [Roteiro do jogador](docs/estudio/11-roteiro-jogador.md) | Os primeiros 15 minutos, passo a passo, com as lacunas numeradas |
| [Painel da cidade](docs/estudio/12-painel-cidade.md) | Medidas, estados, fila, produção travada e o que cada clique faz |
| [Auditoria de entrada](docs/estudio/13-auditoria-entrada.md) | Os 59 caminhos de teclado e mouse, com o que responde e o que ficou calado |
| [Fases e estimativa](docs/estudio/14-fases-e-estimativa.md) | As sete fases, o custo em dias de agente, o que estourou e o que ficou fora |
| [Painel de tecnologia](docs/estudio/15-painel-tecnologia.md) | Medidas, estados e o que cada nó da tela de tecnologia faz |
| [Conteúdo integrado](docs/estudio/16-conteudo-integrado.md) | Os 24 edifícios e as 20 unidades em uso, com o que a integração consertou |
| [Equipe e rotas](docs/estudio/17-equipe-e-rotas.md) | Quem faz o quê, em que motor, e o que nunca se delega |
| [Contrato da fase 5](docs/estudio/18-contrato-fase-5.md) | Tile, território, fronteira, painel da casa e save versão 2, com o registro de fechamento |
| [Contrato da fase 8](docs/estudio/19-contrato-fase-8.md) | Vitória, Legado, tutorial, menu e fim de partida, com o registro de fechamento |
| [Contrato da fase 9](docs/estudio/20-contrato-fase-9.md) | Acessibilidade, balanceamento de 20 partidas, entrega 1.0 e exportação |
| [Relatório de balance](docs/estudio/21-relatorio-balance.md) | As 20 partidas medidas, o gargalo por caminho e as propostas não aplicadas |
| [Contrato da fase 7](docs/estudio/22-contrato-fase-7.md) | Diplomacia, agendas, oito líderes, provas e as simplificações registradas |
| [Contrato da fase 10](docs/estudio/23-contrato-fase-10.md) | Teto de unidade, meta de ciência, ciência por turno, fim imediato por Legado e a matriz de 20 partidas por configuração |
| [Contrato da fase 11](docs/estudio/24-contrato-fase-11.md) | Manutenção de ouro, felicidade local, o que o painel passa a mostrar e o risco medido |
| [Contrato da fase 12](docs/estudio/25-contrato-fase-12.md) | Textura procedural do terreno: UV2 por bioma, dez uniformes, prova de quadro, o custo medido e a revisão de 2 de dezembro |
| [Terreno por referência](docs/estudio/31-terreno-referencias.md) | Pesquisa visual de árvore, montanha e mar que alimenta a frente de terreno da fase 18 |
| [Contrato da fase 18](docs/estudio/32-contrato-fase-18.md) | Povos reais, regras firmes, interface limpa e terreno legível: o que a fase entrega |
| [Declutter do HUD](docs/estudio/33-declutter-hud.md) | A fonte única de tokens, a barra do topo medida e o aviso que não empilha cópia |
| [Povos reais](docs/estudio/34-povos-reais.md) | Os oito povos com líderes históricos no lugar dos arquétipos fictícios |
| [Entrega do terreno](docs/estudio/35-terreno-entrega.md) | Floresta como massa, serra de cumes, degrau com faixa de rocha e mar de quatro faixas |

## Licença

Proprietária, todos os direitos reservados. O repositório é público para leitura: o código fica visível e continua sem licença de uso, então ler não é direito de copiar, modificar, distribuir nem usar comercialmente.
O texto está em `LICENSE`, os componentes de terceiros e suas licenças em `CREDITOS.md`, e a decisão registrada em [decisões/001](docs/estudio/decisoes/001-licenca-e-plataforma.md).

## Próximos passos

1. Tiles trabalhados: a textura procedural do terreno saiu na fase 12, então restam a altura por tile e os props.
2. Teto e manutenção de unidade por população, medindo antes com 2 e com 4 por ponto, para segurar a espiral que hoje chega a 168 unidades e domina o tempo de partida.
3. Alvo de ciência de 30 para 14, ou o dobro de rendimento por turno: nas 20 partidas medidas o jogador fecha com 7 a 13 tecnologias, então a vitória por ciência está fora de alcance.
4. Fim imediato por Legado quando os dois lados ficam sem cidade, em vez de esperar o turno 301, e compensação da segunda posição do rival, que perde 17 de 20.
5. Conteúdo que não tem contrato nem código: as 6 maravilhas e os 12 recursos.
6. Controles de câmera que faltam: a borda da tela como atalho. O arrasto com o esquerdo e com o botão do meio já anda sem inclinar nem girar.
7. Teste de usabilidade com uma pessoa de fora, adiado pelo autor: é o que responde se o jogo é desafiador, pergunta que nenhuma bateria automática responde.

A ordem, o esforço e o que fica de fora de cada etapa estão em [docs/estudio/14-fases-e-estimativa.md](docs/estudio/14-fases-e-estimativa.md).
