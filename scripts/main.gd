extends Node3D
# Protótipo: mapa hexagonal 3D com câmera fixa, unidades e ciclo de turno.
# A verdade do jogo mora em scripts/sim/jogo.gd; este arquivo só desenha e traduz cliques em comandos.
# Todo o código é próprio, sem addons.

const HexGridScript := preload("res://scripts/hex_grid.gd")
const CameraRigScript := preload("res://scripts/camera_rig.gd")
const JogoScript := preload("res://scripts/sim/jogo.gd")
const HudScript := preload("res://scripts/hud.gd")
const SalvarScript := preload("res://scripts/sim/salvar.gd")
const SalvamentosScript := preload("res://scripts/ui/salvamentos.gd")
const TecnologiasScript := preload("res://scripts/sim/tecnologias.gd")
# A trilha lê dois módulos do sim para decidir o clima: a vida que a cidade deveria ter (Combate) e
# a distância em casas (Visão). Nenhum dos dois tem class_name, então vêm por preload.
const CombateScript := preload("res://scripts/sim/combate.gd")
const VisaoScript := preload("res://scripts/sim/visao.gd")
const FronteiraScript := preload("res://scripts/fronteira3d.gd")
const TutorialScript := preload("res://scripts/sim/tutorial.gd")
const DiplomaciaScript := preload("res://scripts/sim/diplomacia.gd")
# O aviso de rival perto da vitória lê o mesmo progresso que o painel de fim usa; a regra mora
# no sim e não é repetida aqui (item 8 do doc 100).
const VitoriaScript := preload("res://scripts/sim/vitoria.gd")
const TerritorioScript := preload("res://scripts/sim/territorio.gd")
const ConstrucaoScript := preload("res://scripts/construcao.gd")
const ModelosScript := preload("res://scripts/modelos3d.gd")
const EventosScript := preload("res://scripts/sim/eventos.gd")
const NevoaScript := preload("res://scripts/nevoa3d.gd")
const TituloScript := preload("res://scripts/ui/titulo.gd")
const AtualizacoesScript := preload("res://scripts/atualizacoes.gd")
const TemaScript := preload("res://scripts/ui/tema.gd")
# Placa de nome da cidade sobre o mapa (scripts/placa_cidade.gd): camada de tela própria, abaixo
# do HUD, montada em _setup_placas e alimentada por _atualizar_dados_das_placas.
const PlacaScript := preload("res://scripts/placa_cidade.gd")
# Números dos turnos da rota (scripts/rotulos_rota.gd): camada de tela própria, logo abaixo das
# placas de cidade, montada em _setup_rotulos_da_rota e alimentada em _desenhar_rotulos_da_rota.
const RotulosRotaScript := preload("res://scripts/rotulos_rota.gd")
const ConfigScript := preload("res://scripts/ui/config.gd")
const InspecaoScript := preload("res://scripts/ui/inspecao.gd")
const ArvoresScript := preload("res://scripts/arvores.gd")
# Tela de carregamento (scripts/ui/carregamento.gd): a cortina entre o Começar da tela de
# partida nova e o mapa pronto. Camada de tela própria, acima de todas as outras, montada em
# _setup_hud. Sem ela o mundo nascia no mesmo quadro do clique e o jogador caía seco no mapa.
const CarregamentoScript := preload("res://scripts/ui/carregamento.gd")

# Uma cor por dono, até o teto de seis jogadores (MAX_JOGADORES em jogo.gd). Com duas cores, os
# donos 2 a 5 desenhavam todos o mesmo cinza de reserva e no mapa não se sabia de quem era a peça.
# A distância mínima entre dois destes seis, em CIE76, é 25,7 (azul contra roxo), acima do 20
# que já separa duas cores com folga; o par de fronteira equivalente mede 31,8.
const CORES_DONO := [
	Color(0.18, 0.45, 0.22),
	Color(0.55, 0.18, 0.18),
	Color(0.22, 0.40, 0.66),
	Color(0.62, 0.48, 0.16),
	Color(0.40, 0.26, 0.52),
	Color(0.16, 0.44, 0.44),
]

# Unidade e cenário: a peça vem de assets/modelos, assenta no tampo do hexágono e cresce com a
# mesma escala em qualquer zoom. A base sobe dois centímetros para não brigar com o bisel do hex.
# Escala medida na captura de 02/12/2026: em 0.92 a unidade lia como caroço de 20 px no hexágono
# de 120 px, então sobe para 1.28 (0,79 de altura vira 1,01, ainda abaixo da colina de nível 1).
const ESCALA_DA_UNIDADE := 1.28
const UNIDADE_BASE := 0.02
# Altura do anel de gasto sobre o tampo. Fica solta numa constante porque a peça aérea voa: o anel
# marca a casa, não a altura da peça, então ele desconta o voo antes de desenhar.
const ALTURA_DO_ANEL := 0.07
# Desvio lateral de cada peça quando duas unidades dividem a casa (militar e civil). É desenho,
# não regra: 0,34 cabe dentro do raio do hexágono de 1,0 e separa as peças em 34 px a 24 de
# distância de câmera, que é o zoom em que a partida é jogada.
const DESVIO_DO_PAR := 0.34
# Árvore, pedra, silhueta e raio do cenário moram em scripts/vegetacao3d.gd: a cena só monta o nó
# e entrega as duas perguntas que o módulo não pode responder sozinho (já explorado, já ocupado).
const Vegetacao3D := preload("res://scripts/vegetacao3d.gd")

# Dono do jogador humano, a mesma convenção que o resto da cena já usa. Só as peças
# deste dono recebem comando; as do adversário podem ser selecionadas apenas para leitura.
const DONO_HUMANO := 0
# A guerra do jogador é a relação com o rival principal, que mora no campo `relacao` do jogo. A
# pergunta vai para este dono e não para o humano: `em_guerra_com(0)` pergunta pela relação do
# jogador consigo mesmo, que é vazia e sempre responde não.
const DONO_RIVAL := 1

# Movimento emprestado às provas que medem desenho e não orçamento de turno: com dois de
# movimento, um terreno de custo 2 pararia a peça na primeira casa e a prova mediria o mapa.
const MOVIMENTO_DA_PROVA_DA_NEVOA := 8

# Barra de vida: geometria própria em código, sem sprite e sem textura, sempre virada
# para a câmera fixa. O teto da vida da unidade vem do contrato de combate.
const VIDA_MAX_UNIDADE := 100
const LARGURA_BARRA := 0.62
const ALTURA_BARRA := 0.09
const BORDA_BARRA := 0.05
const BARRA_ALTURA_LOCAL := 0.60
const BARRA_DISTANCIA_REFERENCIA := 24.0
const COR_VIDA_CHEIA := Color(0.36, 0.74, 0.32)
const COR_VIDA_MEDIA := Color(0.86, 0.68, 0.24)
const COR_VIDA_BAIXA := Color(0.80, 0.24, 0.18)
const COR_FUNDO_BARRA := Color(0.05, 0.06, 0.07, 0.9)
# A marca de cidade ociosa é da mesma família da barra: um quadrado de 10 px na tela em cima da
# cidade do jogador que está sem fila, pulsando para não virar poeira no mapa (item 1 do doc 100:
# o quadradinho de 6 px passava despercebido). Sem ela, quem fecha o painel só descobre a cidade
# parada clicando cidade por cidade (G19 do roteiro do jogador).
const LADO_DA_MARCA := 0.16
const BORDA_DA_MARCA := 0.05
# O pulso da marca: 14% para cada lado, duas vezes por segundo. O valor é pequeno de propósito:
# chama o olho sem piscar como alarme.
const PULSO_DA_MARCA := 0.14
const VELOCIDADE_DO_PULSO := 4.2
const COR_ALVO := Color(0.86, 0.26, 0.20, 0.38)
# Partida salva em user:// porque o build é só leitura e o jogador não tem pasta de dados.
const CAMINHO_SALVO := "user://partida.json"
# Autosave do fim do turno: arquivo separado de propósito, para o automático não passar por cima
# do save que o jogador gravou com F5. Fica na mesma pasta do save, então a lista de F9 mostra
# os dois lado a lado.
const CAMINHO_AUTOMATICO := "user://autosave.json"

# Cores dos avisos da cena: âmbar para espera, vermelho para recusa. As duas vêm do arquivo de
# tokens: antes eram literais aqui e a cor saía diferente da que o resto da tela já usava.
const T := preload("res://scripts/ui/tokens.gd")
const COR_ESPERA := T.AMBAR
const COR_RECUSA := T.VERMELHO

# Arrasto do mapa: quantos pixels o ponteiro tem de andar com o botão esquerdo apertado para
# o gesto deixar de ser clique. Seis é folgado para o tremor da mão e curto o bastante para
# ninguém precisar de dois cliques: abaixo disso o soltar continua chamando o mesmo
# _click_select de sempre, então selecionar, fundar e abrir cidade não mudam.
const LIMIAR_DE_ARRASTO := 6.0
# Teto de custo da rota desenhada. É o mesmo ALCANCE_DA_ROTA de scripts/sim/jogo.gd (1 << 30):
# a cópia local existe porque main.gd não tem contrato nenhum sobre a constante do modelo, e
# aqui ela só serve para a busca de rota da linha não parar num destino longe.
const ALCANCE_DA_LINHA := 1 << 30

var grid
var rig
var sun: DirectionalLight3D
var hud
# Placa de nome de cada cidade, no desenho do Civ V. Camada de tela, não peça 3D: o nome tem de
# sair nítido e do mesmo tamanho em qualquer zoom. Os dados vêm prontos da simulação.
var placas
var _dados_das_placas: Array = []
# Altura e centro do telhado mais alto de cada cidade, medidos uma vez quando a peça nasce. É de
# onde sai o ponto do mundo em que a placa flutua.
var topos_de_cidade := {}
# Tela de salvamentos (T13): lista os arquivos da pasta do usuário e devolve o escolhido para
# _carregar_da_lista. É uma CanvasLayer própria, acima da HUD, montada em _setup_hud.
var salvamentos
# Cartão de inspeção da casa no hover (estilo Civ 6). Camada própria, acima da HUD e abaixo da
# tela de título, montada em _setup_hud. Ele não decide nada: só desenha o que tile_info.gd
# classificou, e não pega o mouse.
var inspecao
# A cortina do Começar. Vive uma partida por vez: nasce em _setup_hud, morre em
# _desmontar_partida junto com o resto, e é recriada no próximo Começar.
var carregamento
# Qual objeto de jogo o minimapa já conhece. Trocou a partida, ele é configurado de novo.
var _jogo_do_minimapa = null
# De onde a lista foi aberta: o menu volta para o menu, o F9 volta para a partida. Sem isso o
# fechar da lista devolveria o jogador ao menu mesmo quando ele nunca esteve lá.
var _lista_veio_do_menu := false

# Som do jogo (decisão 002: gerado em código, sem arquivo de áudio). O nó mora aqui porque é o
# main que conhece os eventos que merecem som: ordem aceita, ordem recusada, turno, fundação.
var _som: Som
var _som_ligado := true
# Trilha do jogo (decisão 002 vale igual: gerada em código, sem arquivo). Nasce com a partida,
# calada, e o clima segue a era alcançada pelo jogador e a guerra em que ele está.
var _musica: Musica = null
# Quantas tecnologias o jogador tinha na última troca de clima: a era da trilha só é recalculada
# quando a pesquisa fecha uma tecnologia, e não a cada turno.
var _musica_tecnologias := -1
# Era de cada tecnologia, montada uma vez do arquivo: era -> lista de tecnologias.
var _era_por_tecnologia := {}
# Quantas eras o arquivo tem: são oito, e a trilha tem quatro climas, então o clima muda no meio
# da era e não a cada pesquisa.
var _eras_da_trilha := 1
# Configurações do jogador (som, tela, gráficos). O objeto nasce no _ready, antes do HUD, porque
# a tela de Configurações lê dele para desenhar, e é este objeto que sabe gravar em
# user://config.cfg. O main é o único que aplica: AudioServer, janela, viewport e sol.
var config = null

var hover_marker: MeshInstance3D
var select_marker: MeshInstance3D
var alvo_marker: MeshInstance3D
var hovered := Vector2i(-999, -999)
# Travamento do ponteiro só para as provas: em headless o mouse fica no canto da tela e
# _update_hover sobrescreveria a casa que a prova acabou de escolher.
var hover_travado := false
# Gesto do botão esquerdo: armado no aperto, vira arrasto quando o ponteiro passa do limiar.
# O clique do mapa só é executado no soltar, que é o que deixa o mesmo botão arrastar a câmera.
var _arrasto_armado := false
var _arrastando := false
var _arrasto_origem := Vector2.ZERO
var _arrasto_ultimo := Vector2.ZERO
# Gesto do botão do meio: pan puro. Não tem clique para preservar, então o mapa anda desde o
# primeiro pixel, e nada de seleção, fundação, ordem ou linha da rota entra no meio do gesto.
var _meio_armado := false
var _meio_ultimo := Vector2.ZERO
# Controlador da linha pontilhada do destino e a digital do que a última malha desenhou.
var _linha_rota
var _linha_chave := ""
# Selos com o número de cada parada da rota e a lista de paradas que a última digital desenhou.
var rotulos
var _paradas_da_rota: Array = []

var jogo
# Os dois caminhos de salvamento são campos e não constantes: a prova de cena monta a cena de
# verdade, com a partida viva, e grava num arquivo temporário. Sem isso o autosave de cada turno
# da prova cairia no user:// do jogador.
var caminho_salvo := CAMINHO_SALVO
var caminho_automatico := CAMINHO_AUTOMATICO
var fronteira
# Digital das posses da última malha de fronteira: só reconstrói quando muda.
var _fronteira_digital := ""
# Névoa de guerra: a camada de tinta e a digital da visão da última reconstrução.
var nevoa
var _nevoa_digital := ""
var _cenario_digital := ""
# Ligada só nas provas antigas de cena: com ela desligada o mapa inteiro fica visível, porque
# as provas de peça contam o que está na tela e a névoa esconderia metade delas.
var sem_nevoa := false
var unidades_view := {}
var cidades_view := {}
var cidades_assinatura := {}
var barras_vida := {}
# Anel de base da unidade que já gastou os movimentos do turno. Fica fora da peça? Não: mora
# dentro dela, na altura do chão, e só muda de visibilidade.
var aneis_gasto := {}
var marcas_de_cidade := {}
var construcao := ConstrucaoScript.new()
var modelos := ModelosScript.new()
var cenario_raiz: Node3D = null
# Nó da mata nova (scripts/arvores.gd), filho de cenario_raiz. A referência fica aqui porque é
# dele que sai a contagem de árvores por casa que o autoteste do cenário confere.
var arvores_da_mata: Node3D = null
var vegetacao = null
# Casas que hoje têm árvore ou pedra, lidas do módulo de vegetação a cada reconstrução: é com
# esta lista que a cena percebe uma unidade parada em cima do cenário.
var _tiles_do_cenario := {}
var vila_na_captura := false
var selecionada := -1
# Seleção múltipla (fatia 10): `selecionadas` é o grupo, em ordem de id, e `selecionada` continua
# sendo a peça do cartão, que é sempre a primeira do grupo. Grupo de uma peça é o caso de sempre,
# então quem clica sem Shift não vê diferença nenhuma.
var selecionadas: Array[int] = []
var _laco_armado := false
var _laco_ativo := false
var _laco_origem := Vector2.ZERO
var _laco_fim := Vector2.ZERO
var laco_caixa: Panel
var aneis_do_grupo: Array[MeshInstance3D] = []
# Anéis das casas que a unidade selecionada alcança com o ataque (item 6 do doc 100). Ficam
# no chão e são só desenho: quem decide o alcance de verdade continua sendo a simulação.
var aneis_de_alcance: Array[MeshInstance3D] = []
# Unidade que já pediu desbandar uma vez: o segundo clique na mesma unidade executa e qualquer
# outra ordem desarma. Vive aqui e não no HUD porque é estado da partida, não do desenho.
var _desbandar_armado := -1
var seed_value := 20261129
var busy := false
var eventos_vistos := 0
# Estado do tutorial: dicionario simples {indice, concluido}, dono e a cena.
var tutorial := {}
var partida_encerrada := false
# Configuração escolhida na tela de partida nova (T17): o tamanho do mapa e o adversário valem
# para a partida inteira, inclusive para o R e para o botão do painel de fim, que recomeçam
# com a mesma configuração sem passar pela tela outra vez.
var tamanho_mapa := Vector2i(34, 24)
var lider_escolhido := ""
# A escolha da tela virou duas etapas: nação e líder. O povo é a nação do jogador e a lista de
# oponentes são as nações contra quem ele quer jogar; vazio nos dois quer dizer sorteio pela
# semente, que é o comportamento de antes desta mudança.
var povo_escolhido := ""
var oponentes_escolhidos: Array = []
# Regras que a tela de partida nova manda (vitória por obras, e o ruleset quando existir).
# Vazio quer dizer a partida de código, com o padrão do motor, e é o que o recomeço relê.
var opcoes_da_partida: Dictionary = {}
# Estado da última partida encerrada: o painel do fim é refeito a partir dele quando o
# jogador volta do menu para uma partida que já acabou.
var _fim_estado := {}
# Avisos de vitória iminente já dados, por dono e tipo ("1:cultura"): o mesmo rival não repete
# o mesmo alerta a cada turno. Zera quando a partida recomeça ou é carregada, porque o tabuleiro
# novo pode chegar ao mesmo estado por outro caminho.
var _vitorias_iminentes_avisadas := {}

# Cache da última prévia entregue ao HUD, para não repintar a cada quadro.
var _previa_chave := ""
var _escala_barras := 0.0
# Quando o R foi armado pela primeira vez; zero quer dizer desarmado.
var _recomeco_armado_em := 0.0
# Quando o botão do turno foi armado por haver unidade que ainda pode agir; zero quer dizer
# desarmado.
var _turno_armado_em := 0.0
# Frente 12 (doc 100): A e D são comandos no toque e viram pan quando seguradas; W, S e as
# setas movem a câmera direto. `_letra_de_comando` guarda qual das duas está apertada (zero
# quer dizer nenhuma), `_letra_de_comando_desde` é o instante do aperto e `_pan_pela_letra`
# diz que ela já passou do limiar e virou pan, então soltar não dispara o comando.
const ESPERA_DO_PAN := 0.18
var _letra_de_comando := 0
var _letra_de_comando_desde := 0.0
var _pan_pela_letra := false
# Tecnologia que espera o segundo clique para trocar a pesquisa e zerar o acumulado.
var _tec_confirmacao := ""
# Ligada só no jogo normal: a tela de pesquisa abre sozinha quando não há pesquisa
# escolhida. Nas provas e nas capturas ela atrapalharia o quadro, então fica desligada.
var _abertura_automatica := false

# ------------------------------------------------------------------ tela de título (T46)
# A tela de título abre sem partida nenhuma atrás. O que a câmera mostra é o mundo de abertura,
# gerado com semente fixa, sem jogo, sem HUD e sem névoa; a partida nasce no meio da transição,
# quando a cortina está opaca. Semente fixa: a mesma imagem em toda abertura, e a captura de
# capturas/titulo.png é repetível.
const SEMENTE_DA_ABERTURA := 20261203
# Deriva da câmera na abertura: duas senoides de períodos primos entre si, para o movimento não
# repetir visivelmente. A amplitude é em unidades do mundo: 3,6 e 2,4, o que dá 0,306 unidade
# por segundo no pico (2*PI*3,6/74), cerca de 13 px por segundo a 30 unidades de distância.
const DERIVA_AMPLITUDE := Vector2(3.6, 2.4)
const DERIVA_PERIODO := Vector2(74.0, 101.4)
const DISTANCIA_DA_ABERTURA := 30.0

var tela_de_titulo
# A linha de atualização do pé da abertura. Ela é filha da tela de título e morre com a camada
# dela; o main só guarda a referência para ligar o download e o som do clique.
var _atualizacoes = null
# Verdadeiro do _ready até o meio da transição: enquanto ele vale, o _process não mexe no mapa
# porque não existe mapa, só o mundo de abertura.
var _no_titulo := false
var _mundo_de_abertura := false
var _deriva_ativa := false
var _deriva_t := 0.0
var _centro_da_deriva := Vector3.ZERO
# De onde a tela de partida nova veio: do titulo, que e a abertura, ou do painel de fim de uma
# partida que ja estava montada. O Voltar devolve cada um ao lugar de onde saiu, porque quem
# abriu a tela no titulo nunca viu o menu da partida (queixa de 07/12/2026, com o print na mao).
var _partida_nova_do_titulo := false

var shot_path := ""
var cidade_na_captura := false
# Só serve para a captura: acende a placa do centro de baixo com o primeiro dono da IA, para a
# imagem provar o indicador de quem está jogando (ressalva 4 do dono). Fora da captura a placa
# só acende durante a virada de turno, um quadro por dono, e nenhuma imagem alcança isso.
var vez_na_captura := false
# Só serve para a captura: a nação do jogador, em vez da que a semente sorteia.
var povo_na_captura := ""
# Só serve para a captura: abre a tela de tecnologia antes do quadro.
var tecnologia_na_captura := false
# Só serve para a captura: abre a mesma tela com uma pesquisa em andamento, que é o único
# estado em que o botão Cancelar aparece no rodapé do painel.
var pesquisa_na_captura := false
# Só serve para a captura: rola a lista de produção da cidade até os itens travados, para a
# imagem mostrar o motivo escrito na linha de cada um.
var lista_na_captura := false
# Só serve para a captura: deixa o Cancelar do painel da cidade no estado armado, que é o
# primeiro dos dois cliques.
var cancelar_na_captura := false
var turno_na_captura := false
# Só serve para a captura: funda a cidade do colono e mede a marca de cidade sem fila.
var ociosa_na_captura := false
# Só serve para a captura: abre a tela de diplomacia antes do quadro.
var diplomacia_na_captura := false
# Só serve para a captura: abre a diplomacia com a guerra já declarada, para o quadro mostrar o
# rosto de raiva na placa do líder em vez do rosto de opinião neutra.
var guerra_na_captura := false
# Só serve para a captura: abre a diplomacia com a opinião em faixa cordial, para o quadro mostrar
# o rosto de amigo na mesma placa em que a de guerra mostra raiva.
var cordial_na_captura := false
# Só serve para a captura: a guerra declarada pelo RIVAL, e não pelo jogador. É o estado em que a
# "Pedir paz" fica habilitada na tela, porque quem se defende não perde opinião (ressalva 11 do
# dono) e a mesa de negociação abre com a opinião que a partida começou.
var guerra_dela_na_captura := false
var combate_na_captura := false
# Só serve para a captura: a prévia do combate com o ponteiro fora do inimigo, para o quadro
# mostrar o cartão que agora fica aberto pelo alvo único do cartão da unidade.
var previa_longe_na_captura := false
# Só serve para a captura: primeiro contato marcado e um turno virado, para as fichas da fita
# saírem com o feito do outro povo escrito.
var fichas_na_captura := false
# Só serve para a captura: mostra o cartão de uma unidade do jogador com as ações da tabela.
# Vazio é captura sem cartão; o valor é o tipo da unidade ("guerreiro", "colono", "batedor").
var unidade_na_captura := ""
# Só serve para a captura: anda com a unidade e funda cidade para a névoa mostrar os três estados.
var nevoa_na_captura := false
# Só serve para a captura: abre o painel da casa sobre uma casa comprável.
var casa_na_captura := false
var gasto_na_captura := false
# So serve para a captura: abre o menu inicial antes do quadro.
var menu_na_captura := false
# Só serve para a captura: com o menu aberto, abre o cartão de opções dele, para o quadro
# provar que dá para mudar as opções sem sair da partida.
var menu_opcoes_na_captura := false
# Só serve para a captura: abre a tela de título sem partida atrás, com o motivo do
# "Continuar" desabilitado escrito, e fotografa. É a mesma tela que o jogador vê na abertura.
var titulo_na_captura := false
# Só serve para a captura: além do título, abre o painel de opções, para o quadro provar o
# encaixe do texto dentro do cartão sem depender de alguém clicar.
var opcoes_na_captura := false
var creditos_na_captura := false
# So serve para a captura: fecha a partida por cultura antes do quadro.
var fim_na_captura := false
# So serve para a captura: abre a tela de partida nova antes do quadro.
var partida_nova_na_captura := false
# Só serve para a captura: além de abrir a tela de partida nova, escolhe a nação e o segundo
# líder dela e marca três adversárias, porque o estado de repouso da tela não mostra os cartões
# de líder nem a lista de donos marcada.
var partida_escolhida_na_captura := false
# Só serve para a captura: abre a lista de salvamentos numa pasta de demonstração, com vários
# arquivos de datas e turnos diferentes, porque a pasta do jogador pode estar vazia.
var salvamentos_na_captura := false
# Só serve para a captura: sobe a cortina do Começar sobre a partida, no ponto em que ela
# costuma aparecer, para a imagem registrar a tela de carregamento de verdade.
var carregamento_na_captura := false
# Só serve para a captura: seleciona uma unidade e clica com o botão direito num destino
# explorado, para a imagem registrar a linha da rota agendada sem prévia de ponteiro.
var linha_na_captura := false
# Só serve para a captura: repete o mesmo aviso três vezes para a imagem registrar o contador.
var aviso_contado_na_captura := false
# Só serve para a captura: empilha dois avisos e remove o primeiro pelo clique direito.
var aviso_removido_na_captura := false
# Só serve para a captura: desliga a textura do terreno, para o par antes e depois do documento.
var textura_desligada_na_captura := false
# Só serve para a captura: não aplica o tema tipográfico, para o par antes e depois do
# documento de tipografia sair do mesmo binário, com a mesma semente e o mesmo quadro.
var sem_tema_na_captura := false
# Só serve para a captura: a janela abre nesta resolução, no formato "1920x1080". O arranjo da
# interface não depende dela, quem escala é o stretch do projeto.
var resolucao_pedida := Vector2i.ZERO
# Ligada pela ferramenta de medição (tools/medir_escala.gd): monta a partida e fica parada nela,
# em vez de abrir o menu inicial.
var medindo_escala := false
# Ligada pelo --autotest: a bateria roda na base de 1600x900, em vez de herdar a tela do dono.
# É membro e não local do _ready porque o _aplicar_tela() também precisa dela.
var no_autoteste := false
# Liga o turno fatiado na porta do jogador (tecla N e botão do turno): abre o turno, dá um quadro
# entre um rival e outro e fecha no fim, para a janela não congelar por até 113 ms, que é o pior
# quadro medido em 12/12/2026 com o turno de um passo só. Provas, portão 2, autoteste, captura e
# medidor de trava chamam o `_next_turn`, que continua de um passo só e é o que prova que as 20
# assinaturas de estado não mudaram. O --autotest desliga a fatia porque a bateria lê o turno na
# linha seguinte ao clique; a suíte tools/teste_turno_fatiado.gd é que prova o caminho fatiado.
var fatiar_turno := true
# Verdadeiro só durante a chamada que injeta um evento da prova: separa o mouse sintético do
# mouse de verdade, que o sistema entrega no meio do gesto e cai no `_input` sem passar por
# `_injetar_mouse`. A referência é a função, e não o número da linha, porque o número anda a cada
# linha inserida acima e o comentário passava a apontar para código que não tem nada a ver.
var _entrada_da_prova := false

# Quantas provas do --autotest falharam: qualquer uma derruba o código de saída.
var autotest_falhas := 0
# Quantas provas passaram: o rodapé do autoteste imprime este total.
var autotest_oks := 0
# Marca as execuções que não são a partida de um jogador: prova, medição de escala e captura.
# Elas não gravam save ao sair, porque a partida delas é sintética e passaria por cima do save
# de quem estava jogando de verdade.
var em_prova := false


func _ready() -> void:
	var autotest := false
	var bench := false
	var so_textura := false
	var so_construcao := false
	# A névoa desligada pela linha de comando é uma captura: o quadro sai com o mapa à vista sem
	# rodar o autoteste inteiro, que é o único caminho que liga sem_nevoa hoje.
	var sem_nevoa_na_captura := false
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg == "--cidade":
			# Só serve para a captura: abre o painel da cidade antes do quadro.
			cidade_na_captura = true
		elif arg == "--vez":
			# Só serve para a captura: acende a placa de quem está jogando, no centro de baixo.
			vez_na_captura = true
		elif arg == "--vila":
			# Só serve para a captura: funda uma cidade grande, sem painel, e fecha o zoom nela.
			vila_na_captura = true
		elif arg == "--combate":
			# Só serve para a captura: põe um inimigo ferido ao lado e mostra a prévia.
			combate_na_captura = true
		elif arg == "--previa-longe":
			# Só serve para a captura: a prévia do alvo único com o ponteiro longe do inimigo,
			# que é o caso em que o cartão sumia no meio da leitura.
			combate_na_captura = true
			previa_longe_na_captura = true
		elif arg == "--fichas":
			# Só serve para a captura: marca o primeiro contato e vira um turno pela porta do
			# jogador, para a fita sair com as duas fichas e com o feito do outro povo escrito.
			fichas_na_captura = true
		elif arg == "--unidade":
			# Só serve para a captura: o cartão do guerreiro, que é a unidade do jogador com
			# duas fileiras de ações, o caso mais denso da grade.
			unidade_na_captura = "guerreiro"
		elif arg.begins_with("--unidade="):
			# Só serve para a captura: o cartão do tipo pedido, para o par de imagens por tipo.
			unidade_na_captura = arg.substr(10)
		elif arg.begins_with("--povo="):
			# Só serve para a captura: joga com a nação pedida em vez de sortear pela semente,
			# para a imagem sair com o povo certo (o painel da cidade do Brasil, por exemplo).
			povo_na_captura = arg.substr(7)
		elif arg == "--casa":
			# Só serve para a captura: abre o painel da casa sobre uma casa comprável.
			casa_na_captura = true
		elif arg == "--gasto":
			# Só serve para a captura: uma unidade sem movimento ao lado de outra inteira, para
			# o anel de unidade gasta aparecer contra a peça que ainda pode andar.
			gasto_na_captura = true
		elif arg == "--tecnologia":
			# Só serve para a captura: abre a tela de tecnologia antes do quadro.
			tecnologia_na_captura = true
		elif arg == "--tecnologia-pesquisando":
			# Só serve para a captura: a mesma tela com uma pesquisa já escolhida, para a imagem
			# mostrar o botão Cancelar no rodapé, que só existe nesse estado.
			tecnologia_na_captura = true
			pesquisa_na_captura = true
		elif arg == "--lista":
			# Só serve para a captura: abre o painel da cidade e rola a lista de produção até os
			# itens que sobraram. O painel vem junto porque lista sem painel fotografa o mapa.
			lista_na_captura = true
			cidade_na_captura = true
		elif arg == "--cancelar-armado":
			# Só serve para a captura: abre o painel da cidade e arma o Cancelar, que é o estado
			# de confirmação do botão. Sem isso a imagem do botão armado só existe por clique.
			cancelar_na_captura = true
			cidade_na_captura = true
		elif arg == "--virar-armado":
			# Só serve para a captura: arma o botão do turno com unidade sem ordem, que é o
			# estado de confirmação do rodapé. A captura do rodapé limpo já existe em todas.
			turno_na_captura = true
		elif arg == "--diplomacia":
			# Só serve para a captura: abre a tela de diplomacia antes do quadro.
			diplomacia_na_captura = true
		elif arg == "--diplomacia-em-guerra":
			# Só serve para a captura: a mesma tela com a guerra declarada pela porta do botão.
			# É a única imagem que prova o retrato trocando de humor: opinião 20 é faixa
			# cautelosa, então quem põe o rosto de raiva é a guerra, não a faixa.
			diplomacia_na_captura = true
			guerra_na_captura = true
		elif arg == "--diplomacia-cordial":
			# Só serve para a captura: a mesma tela com a opinião subida pela porta do tributo,
			# que é a ação de verdade que move a faixa. Serve de par com a de guerra para provar
			# que a placa troca de rosto nos dois sentidos, e não só escurece.
			diplomacia_na_captura = true
			cordial_na_captura = true
		elif arg == "--diplomacia-guerra-dela":
			# Só serve para a captura: a guerra declarada pelo rival, pelo mesmo caminho que o
			# primeiro golpe dele usa. É o estado em que "Pedir paz" aparece habilitada, e é a
			# imagem que prova a ressalva 10 do dono ("não achei como pedir paz").
			diplomacia_na_captura = true
			guerra_dela_na_captura = true
		elif arg == "--autotest":
			autotest = true
			no_autoteste = true
			# A bateria do autoteste é síncrona: ela aperta a tecla N e lê o turno na linha
			# seguinte, então o turno fatiado (um quadro por rival) faria a leitura cair antes de
			# o turno fechar. O caminho fatiado tem suíte própria, tools/teste_turno_fatiado.gd,
			# que liga a fatia de propósito e compara o estado com o do turno de um passo só.
			fatiar_turno = false
		elif arg == "--fim":
			# So serve para a captura: fecha a partida por cultura antes do quadro.
			fim_na_captura = true
		elif arg == "--menu":
			# So serve para a captura: abre o menu inicial antes do quadro.
			menu_na_captura = true
		elif arg == "--menu-opcoes" or arg == "--config":
			# So serve para a captura: o menu da partida com a tela de Configuracoes aberta.
			# O nome antigo continua valendo: as capturas e a doc já citam --menu-opcoes.
			menu_na_captura = true
			menu_opcoes_na_captura = true
		elif arg == "--partida-nova":
			# So serve para a captura: abre a tela de partida nova antes do quadro.
			partida_nova_na_captura = true
		elif arg == "--partida-escolhida":
			# Só serve para a captura: a tela de partida nova já com uma nação, o segundo líder
			# dela e três adversárias marcadas, que é o estado que só existe depois de clicar.
			partida_nova_na_captura = true
			partida_escolhida_na_captura = true
		elif arg == "--carregamento":
			# Só serve para a captura: sobe a cortina do Começar sobre a partida montada.
			carregamento_na_captura = true
		elif arg == "--salvamentos":
			# Só serve para a captura: abre a lista de salvamentos com uma pasta de demonstração.
			salvamentos_na_captura = true
		elif arg == "--linha":
			# Só serve para a captura: deixa a linha da rota visível, com o destino escolhido.
			linha_na_captura = true
		elif arg == "--aviso-contado":
			# Só serve para a captura: repete o mesmo aviso três vezes para mostrar o contador.
			aviso_contado_na_captura = true
		elif arg == "--aviso-removido":
			# Só serve para a captura: remove o primeiro de dois avisos pelo clique direito.
			aviso_removido_na_captura = true
		elif arg == "--ociosa":
			# Só serve para a captura: funda a cidade do colono e fotografa a marca de cidade ociosa.
			ociosa_na_captura = true
		elif arg == "--so-construcao":
			# Roda só as provas de cena da cidade e sai: serve para quem mexe em construcao.gd.
			so_construcao = true
		elif arg == "--bench":
			bench = true
		elif arg == "--so-textura":
			# Roda só a prova de quadro da textura e sai: serve para ajustar a prova em segundos.
			so_textura = true
		elif arg == "--sem-textura":
			# Só serve para a captura: desliga a textura do terreno para o par antes e depois.
			textura_desligada_na_captura = true
		elif arg == "--sem-tema":
			# Só serve para a captura: não aplica a tipografia, para o par antes e depois.
			sem_tema_na_captura = true
		elif arg == "--nevoa":
			# Só serve para a captura: anda com o batedor e funda cidade para a névoa ter
			# os três estados na mesma imagem.
			nevoa_na_captura = true
		elif arg == "--sem-nevoa":
			# Só serve para a captura: abre a partida com a névoa desligada, igual ao modo de
			# teste, para o quadro sair com o mapa todo à vista sem rodar o autoteste inteiro.
			# A variável já vale antes de o HUD e o minimapa serem montados.
			sem_nevoa = true
			sem_nevoa_na_captura = true
		elif arg.begins_with("--res="):
			# Só serve para a captura: abre a janela nesta resolução, no formato 1920x1080.
			resolucao_pedida = _resolucao_do_texto(arg.substr(6))
		elif arg == "--medir-escala":
			# Só serve para a ferramenta de medição: sem menu inicial, para o quadro sair limpo.
			medindo_escala = true
		elif arg == "--titulo":
			# Só serve para a captura: abre a tela de título sem partida atrás e fotografa.
			titulo_na_captura = true
		elif arg == "--opcoes":
			# Só serve para a captura: o título com o painel de opções aberto.
			titulo_na_captura = true
			opcoes_na_captura = true
		elif arg == "--creditos":
			# Só serve para a captura: o título com o painel de créditos aberto.
			titulo_na_captura = true
			creditos_na_captura = true

	# Configurações antes de qualquer nó de tela, e depois da resolução pedida pela captura,
	# que é a única coisa que pode ganhar do arquivo.
	_carregar_configuracoes()

	em_prova = autotest or bench or so_textura or so_construcao or medindo_escala or shot_path != ""
	# O X da janela passa a pedir a gravação ao jogo em vez de sair sozinho. Sem isto, fechar a
	# janela descartava a partida inteira desde o último F5, sem aviso: no Windows o X é o jeito
	# normal de terminar a sessão, então era o caminho de perda mais comum de todos.
	if not em_prova:
		get_tree().auto_accept_quit = false

	if resolucao_pedida != Vector2i.ZERO:
		DisplayServer.window_set_size(resolucao_pedida)

	_setup_environment()
	# O jogo normal abre na tela de título, sem partida. As provas, a medição de escala e as
	# capturas antigas continuam abrindo a partida direto; o --menu também, porque ele
	# fotografa o menu da HUD sobre a partida, que agora é outro caminho.
	var abre_no_titulo := titulo_na_captura or (not bench and not autotest and not so_textura
			and not so_construcao and not medindo_escala and not menu_na_captura
			and not sem_nevoa_na_captura and shot_path == "")
	if abre_no_titulo:
		_montar_tela_de_titulo()
		if titulo_na_captura and shot_path != "":
			# A água do terreno anima com o TIME do shader, que anda com o relógio do motor. Com
			# o relógio parado, a foto sai no mesmo instante do shader em toda rodada, junto com
			# a deriva congelada em t = 0; fora da captura o relógio corre normal.
			Engine.time_scale = 0.0
			_frame_do_titulo()
		return

	_montar_partida()

	# Com a névoa desligada pela linha de comando, o minimapa recebe o estado já na montagem, em
	# vez de esperar o primeiro quadro do jogo.
	if sem_nevoa_na_captura:
		_aplicar_nevoa_no_minimapa()

	if bench:
		_bench()
	elif so_textura:
		_so_textura()
	elif so_construcao:
		_so_construcao()
	elif autotest:
		_autotest()
	elif shot_path != "":
		_frame_for_shot()


func _montar_partida(automatica := false) -> void:
	# Monta a partida de verdade: simulação, grade, peças, névoa e HUD. É o que o antigo _ready
	# fazia sempre; agora só roda aqui, depois do título, no meio da transição.
	if _mundo_de_abertura:
		_limpar_mundo_de_abertura()
	jogo = JogoScript.new()
	# A captura pode pedir a nação do jogador: sem isso a semente sorteia e a imagem do painel
	# da cidade sai com uma nação qualquer. Sem o pedido, a partida nasce como sempre nasceu.
	var config_inicial: Dictionary = {}
	if povo_na_captura != "":
		config_inicial["povo_jogador"] = povo_na_captura
	if not jogo.iniciar(seed_value, 34, 24, config_inicial):
		push_error("não consegui iniciar a simulação")
		return
	_setup_grid()
	_setup_markers()
	_setup_linha_rota()
	_setup_rotulos_da_rota()
	_setup_fronteira()
	_setup_nevoa()
	_setup_placas()
	_setup_hud()
	_setup_som()
	_setup_musica()
	_sincronizar_pecas()
	_centralizar_no_inicio()
	_abertura_automatica = automatica


func _montar_mundo_de_abertura() -> void:
	# Mundo de abertura: só terreno com a semente fixa, sem jogo, sem peça e sem névoa. É o que
	# a tela de título tem atrás da vinheta, e o que a câmera deriva devagar.
	_mundo_de_abertura = true
	_setup_grid(true)
	_centro_da_deriva = rig.target
	_deriva_t = 0.0
	_deriva_ativa = true


func _limpar_mundo_de_abertura() -> void:
	# O mundo de abertura não compartilha nada com a partida: grade e câmera saem antes de as
	# novas entrarem, senão o nó "Grade" da partida nasce como "Grade2" e as provas de cena
	# procuram o nome errado.
	if grid != null and is_instance_valid(grid):
		remove_child(grid)
		grid.queue_free()
	if rig != null and is_instance_valid(rig):
		remove_child(rig)
		rig.queue_free()
	grid = null
	rig = null
	_mundo_de_abertura = false
	_deriva_ativa = false


func _aplicar_tema() -> void:
	# Porta única da tipografia: as cinco chamadas (título, pausa, HUD, captura e captura do
	# título) passam por aqui. A aplicação é idempotente, então repetir não suja a cena
	# (TemaScript.aplicar em tema.gd). O --sem-tema existe só para a captura "antes" do
	# documento de tipografia: com ele o jogo desenha na fonte do motor, como antes.
	if sem_tema_na_captura:
		return
	TemaScript.aplicar(self)


func _montar_tela_de_titulo() -> void:
	_no_titulo = true
	_montar_mundo_de_abertura()
	tela_de_titulo = TituloScript.new()
	tela_de_titulo.modo = TituloScript.MODO_TITULO
	var camada := CanvasLayer.new()
	camada.name = "TituloUI"
	camada.layer = 6
	add_child(camada)
	camada.add_child(tela_de_titulo)
	# O objeto de configurações vai junto antes de montar: a tela de Opções do título é a mesma
	# tela de Configurações da partida, e ela lê os valores salvos ao nascer.
	tela_de_titulo.definir_config(config)
	tela_de_titulo.montar()
	if titulo_na_captura:
		# A captura não depende de haver save nesta máquina: ela mostra o motivo escrito.
		tela_de_titulo.mostrar_sem_salvamento(caminho_salvo)
	else:
		# O rótulo do Continuar fala do arquivo que ele vai abrir: o mais novo dos dois, que pode
		# ser o autosave do fim do turno e não o save do F5.
		tela_de_titulo.mostrar(_tem_jogo_salvo(), _caminho_mais_novo())
	if opcoes_na_captura:
		tela_de_titulo.mostrar_opcoes()
	if creditos_na_captura:
		tela_de_titulo.mostrar_creditos()
	# A trilha do título é a mesma música dos povos em versão de menu: metade das notas e sem
	# percussão. O nó é montado aqui também, porque o título existe sem partida e sem ele não
	# haveria som nenhum antes do Começar.
	_setup_musica()
	tela_de_titulo.pedido_nova.connect(_pedido_nova_partida)
	tela_de_titulo.pedido_continuar.connect(_pedido_continuar_partida)
	tela_de_titulo.pedido_sair.connect(_menu_sair)
	# Som e ajustes do título passam pelas mesmas portas da partida: uma definição de volume, de
	# tela e de gráfico no jogo inteiro, e um arquivo só (user://config.cfg).
	tela_de_titulo.pedido_configuracao.connect(_ao_mudar_configuracao)
	tela_de_titulo.pedido_som.connect(_som_pedido)
	# Atualizações: a abertura é a única tela que todo mundo vê antes de jogar, e o jogo sai por
	# release. A linha consulta um manifesto JSON e escreve o resultado ao lado do botão; ela é
	# filha da tela de título, então some junto com os painéis, com a transição e com a camada.
	# Botão e rótulo ficam fora da coluna dos cinco itens e fora da roda de foco deles: o menu
	# continua com os mesmos cinco itens, nas mesmas posições (scripts/atualizacoes.gd).
	_atualizacoes = AtualizacoesScript.new()
	tela_de_titulo.add_child(_atualizacoes)
	_atualizacoes.montar(tela_de_titulo)
	_atualizacoes.pedido_de_download.connect(_abrir_download)
	_atualizacoes.pedido_som.connect(_som_pedido)
	# Tipografia: a tela de título nasce inteira dentro de montar(), então este é o ponto em que
	# os rótulos dela existem para receber a família. Idempotente (TemaScript.aplicar em tema.gd).
	_aplicar_tema()


func _abrir_download(endereco: String) -> void:
	# Quem abre o navegador é o sistema operacional: o jogo não baixa nem instala nada sozinho,
	# e a release mora fora dele. Endereço vazio não abre nada, para um manifesto quebrado não
	# virar uma janela em branco na cara do jogador.
	if endereco.strip_edges() == "":
		return
	OS.shell_open(endereco.strip_edges())


func _pedido_nova_partida() -> void:
	# A tela que abre por aqui veio do titulo, e o Voltar dela tem de devolver a abertura.
	_partida_nova_do_titulo = true
	_transicao_para_a_partida(func() -> void: _abrir_partida_nova())


func _pedido_continuar_partida() -> void:
	# Continuar abre o mais novo dos dois arquivos: se o jogador fechou o jogo sem F5, o que vale
	# é o autosave do último turno; se ele gravou de propósito depois disso, vale o save dele.
	_transicao_para_a_partida(func() -> void: _carregar_da_lista(_caminho_mais_novo()))


func _transicao_para_a_partida(ao_montar: Callable) -> void:
	# 240 ms de cortina: alfa sobe até 1 na metade e volta a 0 no fim. A partida é montada no
	# meio, com a tela toda coberta, e é isso que faz o corte de cena não aparecer.
	if tela_de_titulo == null or not tela_de_titulo.em_exibicao():
		ao_montar.call()
		return
	tela_de_titulo.iniciar_transicao(
		func() -> void:
			_no_titulo = false
			_deriva_ativa = false
			_montar_partida(true)
			ao_montar.call(),
		func() -> void: _fechar_tela_de_titulo())


func _fechar_tela_de_titulo() -> void:
	_no_titulo = false
	_deriva_ativa = false
	if tela_de_titulo == null:
		return
	tela_de_titulo.fechar()
	var camada: Node = tela_de_titulo.get_parent()
	tela_de_titulo = null
	# A linha de atualização é filha da tela: sai com ela. A referência também cai, para não
	# sobrar nó descartado na mão do main.
	_atualizacoes = null
	if camada != null:
		camada.queue_free()


func _deriva_da_abertura(delta: float) -> void:
	if not _deriva_ativa or rig == null:
		return
	if titulo_na_captura:
		# Modo captura: a deriva fica parada em t = 0, no centro do mundo de abertura. A foto
		# tem que sair idêntica em toda rodada, e o seno do tempo fazia o enquadramento
		# depender do instante do clique: duas capturas seguidas diferiam em 10,9% dos pixels.
		# Fora da captura a deriva corre normal.
		return
	_deriva_t += delta
	var deslocamento := deriva_em(_deriva_t)
	rig.target = _centro_da_deriva + Vector3(deslocamento.x, 0.0, deslocamento.y)


# Posição da câmera de abertura no instante t, em unidades do mundo. Pura de propósito: a
# prova mede a curva chamando esta função, sem depender de quadro nem de tempo real. As duas
# componentes são senos, então a deriva começa exatamente no centro, sem salto no primeiro
# quadro, e cada eixo tem o seu período (74 s e 101,4 s) para o desenho não repetir.
static func deriva_em(t: float) -> Vector2:
	return Vector2(
		sin(t * TAU / DERIVA_PERIODO.x) * DERIVA_AMPLITUDE.x,
		sin(t * TAU / DERIVA_PERIODO.y) * DERIVA_AMPLITUDE.y)



func _resolucao_do_texto(texto: String) -> Vector2i:
	# "1920x1080" vira Vector2i(1920, 1080). Formato inválido devolve zero e a janela fica como
	# está: o --res é acessório da captura, não pode derrubar a cena.
	var partes := texto.to_lower().split("x", false)
	if partes.size() != 2:
		return Vector2i.ZERO
	if not partes[0].is_valid_int() or not partes[1].is_valid_int():
		return Vector2i.ZERO
	return Vector2i(int(partes[0]), int(partes[1]))


func _bench() -> void:
	# Mede quadro por segundo com a câmera parada, sem captura no meio.
	print("bench: resolucao ", DisplayServer.window_get_size(), " vsync ", DisplayServer.window_get_vsync_mode())
	for i in range(5):
		await get_tree().create_timer(1.0).timeout
		print("bench: segundo ", i + 1, " fps ", int(Engine.get_frames_per_second()))
	# Custo da textura do terreno: o mesmo enquadramento com a textura desligada e ligada. Com vsync
	# todo número bate no teto de 60, então esta parte desliga o vsync para medir o custo de verdade.
	var vsync_antes := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(0.5).timeout
	grid.ajustar_textura(0.0)
	await get_tree().create_timer(2.0).timeout
	var fps_sem := int(Engine.get_frames_per_second())
	grid.ajustar_textura(HexGridScript.TEXTURA_FORCA)
	await get_tree().create_timer(2.0).timeout
	var fps_com := int(Engine.get_frames_per_second())
	print("bench textura: sem=", fps_sem, " fps com=", fps_com, " fps, vsync desligado")
	DisplayServer.window_set_vsync_mode(vsync_antes)
	get_tree().quit()


func _setup_environment() -> void:
	# Idempotente: a tela de título chama este método antes de montar o mundo de abertura, e a
	# partida chama de novo no meio da transição. Um segundo sol e um segundo WorldEnvironment
	# escureceriam a cena sem ninguém entender por quê.
	if sun != null:
		return
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.30, 0.44, 0.62)
	sky_mat.sky_horizon_color = Color(0.72, 0.76, 0.78)
	sky_mat.ground_bottom_color = Color(0.20, 0.22, 0.20)
	sky_mat.ground_horizon_color = Color(0.55, 0.58, 0.55)

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.4

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -38.0, 0.0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	# A chave "Sombras" do arquivo vale desde o primeiro quadro, e não só depois de a partida
	# ser montada: a abertura também tem sol.
	_aplicar_sombras()


func _setup_grid(para_abertura := false) -> void:
	# A semente e a distância mudam entre o mundo de abertura e a partida. Na abertura a câmera
	# fica mais longe (30 em vez de 24) para o quadro mostrar paisagem, não uma casa de perto.
	grid = HexGridScript.new()
	grid.name = "Grade"
	add_child(grid)
	grid.generate(SEMENTE_DA_ABERTURA if para_abertura else seed_value, 34, 24)

	rig = CameraRigScript.new()
	rig.name = "CameraRig"
	add_child(rig)
	var bounds: Array = grid.map_bounds()
	rig.bounds_min = bounds[0]
	rig.bounds_max = bounds[1]
	var center: Vector3 = (bounds[0] + bounds[1]) * 0.5
	rig.target = center
	rig.global_position = center
	rig.set_distance(DISTANCIA_DA_ABERTURA if para_abertura else 24.0)


func _setup_fronteira() -> void:
	# Uma malha só para todo o mapa, refeita só quando alguma casa muda de dono.
	fronteira = FronteiraScript.new()
	fronteira.construir(grid, grid)
	_atualizar_fronteira(true)


func _atualizar_fronteira(forcar := false) -> void:
	# A reconstrução custa uma volta nas casas conhecidas e a montagem da malha, então
	# roda só quando a digital das posses muda, e não a cada quadro.
	if fronteira == null or grid == null or jogo == null:
		return
	var digital := _digital_das_posses()
	if not sem_nevoa:
		# Com névoa, a malha também depende do que já foi explorado: descobrir uma casa
		# pode revelar fronteira que estava coberta, sem nenhuma posse mudar.
		digital += "|" + _digital_do_explorado()
	if digital == _fronteira_digital and not forcar:
		return
	_fronteira_digital = digital
	fronteira.atualizar(jogo, grid, null if sem_nevoa else jogo.explorado_do_jogador)


func _digital_das_posses() -> String:
	# Barata de propósito: id, dono e quantidade de casas de cada cidade bastam para
	# saber que a fronteira mudou, sem varrer as casas a cada quadro.
	var partes := PackedStringArray()
	var cidades: Array = jogo.cidades
	for c in cidades:
		var cidade: Dictionary = c
		var casas: Array = cidade.get("tiles", [])
		# O somatório das coordenadas entra na digital: carregar uma partida pode manter
		# o mesmo número de casas com a fronteira em outro lugar.
		var soma := 0
		for casa_bruta in casas:
			if casa_bruta is Vector2i:
				var casa: Vector2i = casa_bruta
				soma += casa.x * 31 + casa.y * 7
		partes.append("%d:%d:%d:%d" % [int(cidade.get("id", -1)), int(cidade.get("dono", -1)),
			casas.size(), soma])
	return "|".join(partes)


func _setup_nevoa() -> void:
	# A névoa não é geometria: o estado de cada casa vira uma imagem do tamanho do mapa, e o shader do
	# terreno pinta a casa por cima do próprio terreno, com a casa que chega no UV do vértice.
	nevoa = NevoaScript.new()
	nevoa.construir(grid)
	_atualizar_nevoa(true)


func _atualizar_nevoa(forcar := false) -> void:
	# Como a fronteira, o estado só é reescrito quando a visão muda: uma volta nas casas por chamada
	# de sincronização, e não a cada quadro.
	if nevoa == null or grid == null or jogo == null:
		return
	var digital := "sem" if sem_nevoa else _digital_da_nevoa()
	if digital == _nevoa_digital and not forcar:
		return
	_nevoa_digital = digital
	if sem_nevoa:
		# Provas antigas de cena: tudo em visão, e a pintura desligada no material, para o terreno
		# sair idêntico ao de antes da névoa existir.
		var tudo := {}
		for y in range(jogo.mapa.altura):
			for x in range(jogo.mapa.largura):
				tudo[Vector2i(x, y)] = true
		nevoa.atualizar(grid, tudo, tudo)
		nevoa.desligar(_material_do_terreno())
		return
	nevoa.atualizar(grid, jogo.visivel_do_jogador, jogo.explorado_do_jogador)
	nevoa.ligar(_material_do_terreno())


func _material_do_terreno() -> Material:
	# O material que o shader do terreno usa é o do land_mesh de hex_grid.gd, e é nele que a névoa
	# escreve a imagem de estado e as tintas. Sem ele a névoa não tem onde pintar.
	if grid == null or grid.land_mesh == null:
		return null
	return grid.land_mesh.material_override



func _digital_da_nevoa() -> String:
	# Texto montado das casas em visão e das já exploradas, na ordem que o jogo devolve. Casa que
	# troca de estado com o total empatado muda a digital, então a camada não fica velha.
	var partes := PackedStringArray()
	for casa_bruta in jogo.tiles_visiveis(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		partes.append("v%d,%d" % [casa.x, casa.y])
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		partes.append("e%d,%d" % [casa.x, casa.y])
	return "|".join(partes)


func _atualizar_cenario() -> void:
	# Árvore e pedra só existem em casa já explorada: cenário em casa desconhecida apareceria
	# por cima da névoa, porque a tinta cobre o tampo e não a altura da peça.
	if jogo == null or grid == null:
		return
	var digital := "sem" if sem_nevoa else _digital_do_explorado()
	# Unidade que para numa casa com árvore: a vegetação nasceu antes de ela chegar e a peça
	# ficaria dentro da copa. O cenário é refeito e a casa dela sai limpa, porque _cenario_livre
	# consulta as unidades na hora de espalhar.
	if _alguma_unidade_no_cenario():
		_cenario_digital = digital
		_povoar_cenario()
		return
	if digital == _cenario_digital and cenario_raiz != null:
		return
	_cenario_digital = digital
	_povoar_cenario()


func _alguma_unidade_no_cenario() -> bool:
	if jogo == null or _tiles_do_cenario.is_empty():
		return false
	for u in jogo.unidades:
		if _tiles_do_cenario.has(u.tile):
			return true
	return false


func _digital_do_explorado() -> String:
	var partes := PackedStringArray()
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		partes.append("%d,%d" % [casa.x, casa.y])
	return "|".join(partes)


func _peca_visivel(dono: int, p: Vector2i) -> bool:
	# Peça do adversário fora de visão não aparece: é o que dá função ao batedor e o que faz a névoa
	# valer alguma coisa. A peça do jogador humano nunca some, e sem névoa tudo aparece.
	if sem_nevoa or dono == DONO_HUMANO:
		return true
	return jogo.visivel_para(DONO_HUMANO, p)


func _casa_mostravel(p: Vector2i) -> bool:
	# Cenário segue a memória, não a visão: floresta descoberta continua com árvore mesmo depois
	# de a unidade sair de perto, senão o mapa pisca a cada passo.
	if sem_nevoa:
		return true
	return jogo.explorado_por(DONO_HUMANO, p)


func _setup_markers() -> void:
	hover_marker = _make_marker(Color(1.0, 0.95, 0.84, 0.13))
	# A seleção é anel, não disco: o disco de 0,35 de alfa cobria o tampo inteiro da casa e, em cima
	# da serra, lia como placa clara boiando na pedra, que foi confundida com terreno até 09/12/2026.
	select_marker = _make_marker(Color(1.0, 0.86, 0.30, 0.62), _build_ring_mesh(0.94, 0.80))
	# Disco vermelho no alvo: aparece só quando a prévia da simulação diz que o ataque vale.
	alvo_marker = _make_marker(COR_ALVO)
	_setup_laco()


func _make_marker(color: Color, malha: ArrayMesh = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha if malha != null else _build_disc_mesh(0.92)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	mi.material_override = mat
	mi.visible = false
	add_child(mi)
	return mi


func _build_disc_mesh(scale_factor: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var a := Vector3(cos(deg_to_rad(60.0 * i - 30.0)), 0.0, sin(deg_to_rad(60.0 * i - 30.0))) * scale_factor
		var b := Vector3(cos(deg_to_rad(60.0 * (i + 1) - 30.0)), 0.0, sin(deg_to_rad(60.0 * (i + 1) - 30.0))) * scale_factor
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(a)
		st.add_vertex(b)
	st.generate_normals()
	return st.commit()


func _build_ring_mesh(raio_fora: float, raio_dentro: float) -> ArrayMesh:
	# Anel hexagonal no chão, do mesmo feitio do disco do ponteiro: seis trapézios, sem curva,
	# para o anel acompanhar a casa e não brigar com a borda reta do tabuleiro.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var a0 := deg_to_rad(60.0 * i - 30.0)
		var a1 := deg_to_rad(60.0 * (i + 1) - 30.0)
		var fora0 := Vector3(cos(a0), 0.0, sin(a0)) * raio_fora
		var fora1 := Vector3(cos(a1), 0.0, sin(a1)) * raio_fora
		var dentro0 := Vector3(cos(a0), 0.0, sin(a0)) * raio_dentro
		var dentro1 := Vector3(cos(a1), 0.0, sin(a1)) * raio_dentro
		st.add_vertex(dentro0)
		st.add_vertex(fora0)
		st.add_vertex(fora1)
		st.add_vertex(dentro0)
		st.add_vertex(fora1)
		st.add_vertex(dentro1)
	st.generate_normals()
	return st.commit()


# ------------------------------------------------------------------ peças 3D

func _sincronizar_pecas() -> void:
	var vivos := {}
	for u in jogo.unidades:
		var id := int(u.id)
		vivos[id] = true
		if not unidades_view.has(id):
			unidades_view[id] = _criar_unidade_view(u)
		else:
			unidades_view[id].position = _posicao_da_peca(u)
		# Peça do adversário fora de visão some da tela, com a barra de vida que é filha dela.
		unidades_view[id].visible = _peca_visivel(int(u.dono), u.tile)
		_atualizar_barra_vida(id, int(u.vida))
		_atualizar_anel_gasto(id, int(u.movimentos))
	for id in unidades_view.keys():
		if not vivos.has(id):
			unidades_view[id].queue_free()
			unidades_view.erase(id)
			barras_vida.erase(id)
			aneis_gasto.erase(id)

	var cidades_vivas := {}
	for c in jogo.cidades:
		var id := int(c.id)
		cidades_vivas[id] = true
		# A cidade cresce: mais população, mais edifício e a melhoria erguida numa casa dela mudam
		# o desenho, então a peça é refeita quando a assinatura muda. É barato, são poucas cidades.
		var assinatura := _assinatura_da_cidade(c)
		if not cidades_view.has(id) or cidades_assinatura.get(id, "") != assinatura:
			if cidades_view.has(id):
				cidades_view[id].queue_free()
				# A marca mora fora da peça: quando a cidade cresce, sai da cena aqui e nasce de
				# novo na altura da peça nova.
				_apagar_marca_de_cidade(id)
			cidades_view[id] = _criar_cidade_view(c)
			cidades_assinatura[id] = assinatura
			# A peça nova tem outro telhado: a altura guardada da anterior não vale mais.
			topos_de_cidade[id] = _topo_da_cidade(cidades_view[id])
		cidades_view[id].visible = _peca_visivel(int(c.dono), c.tile)
		_atualizar_marca_de_cidade(id, c)
	for id in cidades_view.keys():
		if not cidades_vivas.has(id):
			cidades_view[id].queue_free()
			cidades_view.erase(id)
			cidades_assinatura.erase(id)
			topos_de_cidade.erase(id)
			_apagar_marca_de_cidade(id)

	if selecionada >= 0 and jogo.unidade_por_id(selecionada).is_empty():
		selecionada = -1
	_atualizar_nevoa()
	_atualizar_cenario()
	_atualizar_marcador()
	_update_hud()
	_atualizar_dados_das_placas()


func _cor_do_dono(dono: int) -> Color:
	if dono >= 0 and dono < CORES_DONO.size():
		return CORES_DONO[dono]
	return Color(0.6, 0.6, 0.6)


func _direcao_do_sol() -> Vector3:
	# A luz caminha no sentido de menos z da propria base, e a sombra cai para onde ela caminha. Sem
	# sol montado, a vista devolve zero e o disco fica centrado, que e o desenho de antes.
	if sun == null:
		return Vector3.ZERO
	return -sun.global_transform.basis.z


func _criar_unidade_view(u: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cor := _cor_do_dono(int(u.dono))
	var tipo := String(u.tipo)
	var arquetipo: String = modelos.arquetipo_de(tipo)
	var voo: float = modelos.deslocamento(arquetipo)
	# Civil leva um tom de palha na tinta: colono e trabalhador não podem se confundir com militar
	# à distância, nem quando o dono é o mesmo.
	if arquetipo == "civil":
		cor = cor.lerp(Color(0.95, 0.88, 0.62), 0.45)
	if arquetipo != "" and modelos.triangulos(arquetipo, cor) > 0:
		mi.mesh = modelos.malha(arquetipo, cor)
		mi.material_override = modelos.material_unico()
		mi.scale = Vector3.ONE * ESCALA_DA_UNIDADE
		add_child(mi)
		mi.position = _posicao_da_peca(u)
		# A peça aérea não encosta no tampo, e o sol da cena não desenha sombra de unidade: o disco
		# escuro no chão é o que conta que ela está no ar. Ele fica na altura do chão, não na do voo,
		# e o filho é escalado pela peça, daí a divisão pela escala da unidade.
		if modelos.tem_sombra(arquetipo):
			var sombra := MeshInstance3D.new()
			sombra.mesh = modelos.malha_da_sombra()
			sombra.material_override = modelos.material_da_sombra()
			# O disco anda no sentido em que a luz caminha, e nao mais debaixo dos pes da peca: com
			# sombra centrada a peca no ar lia como peca pousada mais alta no tile.
			var sombra_deslocada: Vector3 = modelos.deslocamento_da_sombra(_direcao_do_sol())
			sombra.position = Vector3(sombra_deslocada.x, (0.04 - voo) / ESCALA_DA_UNIDADE, sombra_deslocada.z)
			mi.add_child(sombra)
		var barra := _criar_barra_vida()
		barra.raiz.position = Vector3(0.0, modelos.altura(arquetipo) * ESCALA_DA_UNIDADE + 0.10, 0.0)
		mi.add_child(barra.raiz)
		barras_vida[int(u.id)] = barra
		# Frente 5 do doc 100: todo mundo leva no chão o disco da cor do dono, seja do jogador
		# ou de outro povo. Antes a identidade de dono ficava só no alto de algumas peças e o
		# anel do chão significava outra coisa (movimento gasto), então unidade parada e
		# unidade inimiga ficavam iguais.
		var marca := _criar_marca_de_dono(int(u.dono))
		marca.position.y = ALTURA_DO_ANEL - voo / ESCALA_DA_UNIDADE
		mi.add_child(marca)
		# Só a peça do jogador ganha anel: anel em peça alheia contaria ao jogador que a unidade
		# do outro povo já andou, que é informação que a tela não dá.
		if int(u.dono) == DONO_HUMANO:
			var anel := _criar_anel_gasto(_cor_do_dono(int(u.dono)))
			# O anel marca a casa e não a altura da peça: na unidade aérea ele fica no chão, então
			# desconta o voo. O filho é escalado pela peça, daí a divisão pela escala da unidade.
			anel.position.y = ALTURA_DO_ANEL - voo / ESCALA_DA_UNIDADE
			mi.add_child(anel)
			aneis_gasto[int(u.id)] = anel
			_atualizar_anel_gasto(int(u.id), int(u.movimentos))
		return mi
	# Peça ausente: a cápsula antiga fica como rede de segurança. Unidade invisível seria pior que
	# unidade sem silhueta, e o aviso da peça faltando já saiu no log.
	var corpo := CapsuleMesh.new()
	corpo.radius = 0.22
	corpo.height = 0.68 if tipo == "guerreiro" else 0.78
	mi.mesh = corpo
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.65
	mi.material_override = mat
	add_child(mi)
	# A cápsula é centrada na origem, então sobe metade da altura para pousar no tampo.
	mi.position = _posicao_da_peca(u) + Vector3(0.0, corpo.height * 0.5, 0.0)
	var barra_capsula := _criar_barra_vida()
	mi.add_child(barra_capsula.raiz)
	barras_vida[int(u.id)] = barra_capsula
	var marca_capsula := _criar_marca_de_dono(int(u.dono))
	marca_capsula.position = Vector3(0.0, -corpo.height * 0.5 + ALTURA_DO_ANEL - voo, 0.0)
	mi.add_child(marca_capsula)
	if int(u.dono) == DONO_HUMANO:
		var anel_capsula := _criar_anel_gasto(_cor_do_dono(int(u.dono)))
		anel_capsula.position = Vector3(0.0, -corpo.height * 0.5 + ALTURA_DO_ANEL - voo, 0.0)
		mi.add_child(anel_capsula)
		aneis_gasto[int(u.id)] = anel_capsula
		_atualizar_anel_gasto(int(u.id), int(u.movimentos))
	return mi


# Disco do dono no chão: a marca que vale para toda unidade, do jogador ou de outro povo. O
# anel de gasto continua sendo a outra informação (esta unidade já andou) e fica por fora do
# disco, na cor do dono escurecida. O disco usa a cor do dono no valor cheio, com alfa para o
# terreno respirar por baixo: é o mesmo código de cor da fronteira e do capacete.
func _criar_marca_de_dono(dono: int) -> MeshInstance3D:
	var cor := _cor_do_dono(dono)
	var mi := MeshInstance3D.new()
	mi.name = "MarcaDeDono"
	mi.mesh = _build_disc_mesh(0.52)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(cor.r, cor.g, cor.b, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = Vector3(0.0, ALTURA_DO_ANEL, 0.0)
	mi.set_meta("dono", dono)
	mi.set_meta("cor", cor)
	return mi


func _marca_de_dono(id: int) -> MeshInstance3D:
	var peca: Node = unidades_view.get(id, null)
	if peca == null or not is_instance_valid(peca):
		return null
	return peca.get_node_or_null("MarcaDeDono") as MeshInstance3D


func _criar_anel_gasto(cor: Color) -> MeshInstance3D:
	# O anel diz "esta unidade já andou neste turno" sem escrever nada e sem cor nova: é a cor
	# do dono escurecida. A peça de quem ainda tem movimento fica sem anel, então a diferença
	# entre as duas aparece de longe, sem clicar em cada uma.
	var mi := MeshInstance3D.new()
	mi.mesh = _build_ring_mesh(0.66, 0.56)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Cor do dono escurecida, não cor nova: no valor cheio o anel verde sumia no capim verde e
	# no alfa de recuo ele não aparecia de jeito nenhum. Escuro e quase opaco, ele lê em capim,
	# areia e floresta e continua dizendo de quem é a peça.
	mat.albedo_color = Color(cor.r * 0.45, cor.g * 0.45, cor.b * 0.45, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = Vector3(0.0, ALTURA_DO_ANEL, 0.0)
	mi.visible = false
	return mi


func _atualizar_anel_gasto(id: int, movimentos: int) -> void:
	var anel = aneis_gasto.get(id)
	if anel == null:
		return
	var gasto: bool = movimentos <= 0
	# Peça fora de visão some inteira, e o anel vai junto: não existe anel solto no mapa.
	if anel.visible != gasto:
		anel.visible = gasto


func _povoar_cenario() -> void:
	# Árvore em floresta, pedra em colina e montanha. Quem espalha é o módulo de vegetação, que
	# monta três silhuetas de árvore e escolhe o lugar por hash da casa, sem rand: o mapa é sempre
	# o mesmo. Aqui fica só o dono do nó, porque o cenário é refeito quando muda o que já foi
	# explorado, e o material vem do mesmo `modelos` do resto do mapa.
	if cenario_raiz != null:
		cenario_raiz.queue_free()
	cenario_raiz = Node3D.new()
	cenario_raiz.name = "Cenario"
	add_child(cenario_raiz)
	# Módulo novo a cada reconstrução: o antigo ficaria apontando para um nó já liberado. A mata
	# de árvore saiu deste módulo (com_arvores falso) e passou para o módulo de árvores, que usa os
	# modelos do forma; aqui ele continua dono da pedra. Sem o falso a floresta desenharia duas
	# vezes, uma com a árvore antiga em código e outra com a peça nova.
	vegetacao = Vegetacao3D.new()
	# Material do cenario, e nao o das unidades: o grao das unidades em copa de arvore le como
	# sujeira na folhagem, medido em 09/12/2026.
	vegetacao.construir(cenario_raiz, grid, modelos.material_do_cenario(),
		Callable(self, "_casa_mostravel"), Callable(self, "_cenario_livre"), false)
	arvores_da_mata = ArvoresScript.montar(grid, cenario_raiz, modelos.material_do_cenario(),
		Callable(self, "_cenario_livre"), Callable(self, "_casa_mostravel"))
	# Lista das casas ocupadas pelo cenário: quem consulta é _alguma_unidade_no_cenario().
	_tiles_do_cenario.clear()
	for posto in vegetacao.postos():
		_tiles_do_cenario[posto["casa"]] = true
	if arvores_da_mata != null:
		for posto in arvores_da_mata.postos():
			_tiles_do_cenario[posto["casa"]] = true


func _cenario_livre(p: Vector2i) -> bool:
	# Cidade e unidade ocupam o hexágono: nada de árvore nascendo dentro da praça.
	for c in jogo.cidades:
		if c.tile == p:
			return false
	for u in jogo.unidades:
		if u.tile == p:
			return false
	return true


func _criar_cidade_view(c: Dictionary) -> Node3D:
	var tile: Vector2i = c.tile
	var cor_do_dono := _cor_do_dono(int(c.dono))
	var node := Node3D.new()
	node.position = grid.tile_to_world(tile.x, tile.y) + Vector3(0.0, grid.tile_top(tile), 0.0)
	# A cidade transborda a casa, como em Civ: de longe ela tem que se ler como cidade, não como
	# um detalhe em cima do hexágono.
	node.scale = Vector3(1.30, 1.30, 1.30)
	add_child(node)

	# Praça hexagonal elevada: assenta a vila no tampo sem flutuar e mostra o dono pelo piso.
	var praca := MeshInstance3D.new()
	praca.mesh = construcao.praca(cor_do_dono)
	praca.material_override = construcao.material_unico()
	node.add_child(praca)

	# Os prédios vêm da vista da cidade (scripts/construcao.gd), que só lê o estado:
	# população vira casa, cada edifício vira um arquétipo. Nada de regra nova aqui.
	var predios := Node3D.new()
	node.add_child(predios)
	construcao.montar(predios, c, cor_do_dono)

	# Peças das casas com melhoria erguida. O nó existe sempre, com obra ou sem, para a contagem
	# da vista não depender de a cidade ter melhoria.
	var melhorias := Node3D.new()
	melhorias.name = "Melhorias"
	node.add_child(melhorias)
	_montar_melhorias(melhorias, c)
	return node


func _montar_melhorias(pai: Node3D, c: Dictionary) -> void:
	# A peça da melhoria é do terreno, não da praça: fica no tampo da casa que tem a obra. Nasce
	# como filha da vista da cidade, então a reconstrução da cidade leva a peça junto e nunca
	# duplica, e é `top_level` para o ponto de apoio não passar pela escala de 1.30 da praça.
	for casa_bruta in c.get("tiles", []):
		var casa: Vector2i = casa_bruta
		var arquetipo: String = modelos.arquetipo_da_melhoria(String(jogo.melhoria_da_casa(casa)))
		if arquetipo.is_empty() or modelos.triangulos(arquetipo, Color.WHITE) <= 0:
			continue
		var peca: MeshInstance3D = modelos.montar(pai, arquetipo, _cor_do_dono(int(c.get("dono", -1))))
		peca.top_level = true
		peca.position = grid.tile_to_world(casa.x, casa.y) + Vector3(0.0, grid.tile_top(casa), 0.0)


func _melhorias_em_texto(c: Dictionary) -> String:
	# O que muda o desenho de uma casa com obra: a casa e a melhoria erguida nela. Casa sem
	# melhoria não entra, então cidade sem obra nenhuma fica com a assinatura de antes e não é
	# refeita à toa; melhoria concluída entra e a cidade é refeita para a peça nascer.
	var partes := PackedStringArray()
	for casa_bruta in c.get("tiles", []):
		var casa: Vector2i = casa_bruta
		var melhoria_id := String(jogo.melhoria_da_casa(casa))
		if melhoria_id.is_empty():
			continue
		partes.append("%d,%d:%s" % [casa.x, casa.y, melhoria_id])
	partes.sort()
	return "|".join(partes)

func _assinatura_da_cidade(c: Dictionary) -> String:
	# O que muda o desenho de uma cidade: quem é o dono (a cor da praça e do telhado sai dele),
	# a população (vira casa), a lista de edifícios (vira arquétipo) e as melhorias já erguidas nas
	# casas dela (viram peça no tampo). Sem o dono na assinatura a cidade tomada pelo adversário
	# continuava com a cor do dono anterior; sem as melhorias a obra concluída nunca aparecia.
	return "%d|%d|%s|%s" % [
		int(c.get("dono", 0)),
		int(c.get("populacao", 1)),
		str(c.get("edificios", [])),
		_melhorias_em_texto(c),
	]

func _caixa(tamanho: Vector3, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = tamanho
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.85
	mi.material_override = mat
	return mi


func _unit_position(tile: Vector2i) -> Vector3:
	# A peça autoral tem a base em y=0, então esta é a posição da sola no tampo do hexágono. A
	# cápsula de reserva é centrada e sobe metade da altura por conta própria (ver a rede em
	# _criar_unidade_view).
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	return world + Vector3(0.0, grid.tile_top(tile) + UNIDADE_BASE, 0.0)


func _posicao_da_peca(u: Dictionary) -> Vector3:
	# A peça aérea voa: o deslocamento é da vista, não da malha, então entra aqui e não no
	# `_unit_position`, que continua sendo o ponto do chão. A barra de vida é filha da peça e sobe
	# junto sem conta; o anel desconta o voo na hora de montar.
	var arquetipo: String = modelos.arquetipo_de(String(u.tipo))
	var base := _unit_position(u.tile) + Vector3(0.0, modelos.deslocamento(arquetipo), 0.0)
	# Militar e civil agora dividem a casa: desenhados no mesmo ponto, um some dentro do outro. A
	# de combate vai para a direita e a civil para a esquerda, na diagonal do hexágono, e o par lê
	# como duas peças lado a lado. O desvio é de vista, não de regra: a casa continua sendo uma.
	if _unidades_na_casa(u.tile) < 2:
		return base
	var sentido := 1.0 if int(u.get("forca", 0)) > 0 else -1.0
	return base + Vector3(DESVIO_DO_PAR * sentido, 0.0, DESVIO_DO_PAR * 0.35 * sentido)


func _unidades_na_casa(p: Vector2i) -> int:
	# Contagem de vista: a simulação tem a lista de verdade, mas aqui é só para decidir se a peça
	# precisa de desvio, e passar pela simulação a cada peça criada custaria mais do que contar.
	var quantas := 0
	for outra in jogo.unidades:
		if Vector2i(outra.tile) == p:
			quantas += 1
	return quantas


func _centralizar_no_inicio() -> void:
	if jogo.unidades.is_empty():
		return
	_center_on(jogo.unidades[0].tile)
	_select(int(jogo.unidades[0].id))


func _center_on(tile: Vector2i) -> void:
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	rig.target = world
	rig.global_position = world


# ------------------------------------------------------------------ vida na tela

func _criar_barra_vida() -> Dictionary:
	# Fundo escuro com borda e, por cima, o preenchimento que cresce da esquerda.
	# A raiz gira junto com a câmera fixa, então a barra fica sempre de frente para ela.
	var raiz := Node3D.new()
	raiz.name = "Vida"
	raiz.position = Vector3(0.0, BARRA_ALTURA_LOCAL, 0.0)
	raiz.rotation_degrees = Vector3(rig.pitch_deg, rig.yaw_deg, 0.0)
	var escala := _escala_barras
	if escala <= 0.0:
		escala = 1.0
	raiz.scale = Vector3(escala, escala, escala)

	var malha := _build_barra_mesh()
	var largura_fundo := LARGURA_BARRA + 2.0 * BORDA_BARRA
	var altura_fundo := ALTURA_BARRA + 2.0 * BORDA_BARRA

	var fundo := MeshInstance3D.new()
	fundo.mesh = malha
	fundo.material_override = _material_barra(COR_FUNDO_BARRA)
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fundo.scale = Vector3(largura_fundo, altura_fundo, 1.0)
	fundo.position = Vector3(-largura_fundo * 0.5, -altura_fundo * 0.5, 0.0)
	raiz.add_child(fundo)

	var cheio := MeshInstance3D.new()
	cheio.mesh = malha
	cheio.material_override = _material_barra(COR_VIDA_CHEIA)
	cheio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cheio.scale = Vector3(LARGURA_BARRA, ALTURA_BARRA, 1.0)
	# Deslocamento mínimo no eixo da câmera para o preenchimento não brigar com o fundo.
	cheio.position = Vector3(-LARGURA_BARRA * 0.5, -ALTURA_BARRA * 0.5, 0.01)
	raiz.add_child(cheio)

	return {"raiz": raiz, "cheio": cheio}


func _build_barra_mesh() -> ArrayMesh:
	# Quadrado de 1 x 1 com o canto inferior esquerdo na origem: escalar em x pela
	# fração de vida faz a barra encolher da direita para a esquerda.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.add_vertex(Vector3(0.0, 0.0, 0.0))
	st.add_vertex(Vector3(0.0, 1.0, 0.0))
	st.add_vertex(Vector3(1.0, 1.0, 0.0))
	st.add_vertex(Vector3(0.0, 0.0, 0.0))
	st.add_vertex(Vector3(1.0, 1.0, 0.0))
	st.add_vertex(Vector3(1.0, 0.0, 0.0))
	st.generate_normals()
	return st.commit()


func _material_barra(cor: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = cor
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


# ------------------------------------------------------------------ marca de cidade ociosa

func _criar_marca_de_cidade() -> Node3D:
	# Mesma receita da barra de vida: quadrado virado para a câmera fixa, fundo escuro de borda e
	# o âmbar de espera por cima. O âmbar é o mesmo token dos avisos (`COR_ESPERA`), então a marca
	# no mapa e o cartão de aviso falam a mesma língua. O tamanho cresceu e o pulso entra no
	# `_process` (item 1 do doc 100): a marca precisa chamar o olho sem o jogador procurá-la.
	var raiz := Node3D.new()
	raiz.name = "MarcaCidadeOciosa"
	raiz.rotation_degrees = Vector3(rig.pitch_deg, rig.yaw_deg, 0.0)
	var malha := _build_barra_mesh()
	var lado := LADO_DA_MARCA + 2.0 * BORDA_DA_MARCA

	var fundo := MeshInstance3D.new()
	fundo.mesh = malha
	fundo.material_override = _material_barra(COR_FUNDO_BARRA)
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fundo.scale = Vector3(lado, lado, 1.0)
	fundo.position = Vector3(-lado * 0.5, -lado * 0.5, 0.0)
	raiz.add_child(fundo)

	var cheio := MeshInstance3D.new()
	cheio.mesh = malha
	cheio.material_override = _material_barra(COR_ESPERA)
	cheio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cheio.scale = Vector3(LADO_DA_MARCA, LADO_DA_MARCA, 1.0)
	cheio.position = Vector3(-LADO_DA_MARCA * 0.5, -LADO_DA_MARCA * 0.5, 0.01)
	raiz.add_child(cheio)

	if _escala_barras > 0.0:
		raiz.scale = Vector3.ONE * _escala_da_marca()
	return raiz


# A escala da marca num instante: o tamanho que a distância da câmera pede vezes o pulso. O
# instante negativo usa o relógio; a prova passa um instante fixo para medir o pulso sem esperar.
func _escala_da_marca(instante := -1.0) -> float:
	var t := instante
	if t < 0.0:
		t = Time.get_ticks_msec() / 1000.0
	return _escala_barras * (1.0 + PULSO_DA_MARCA * sin(t * VELOCIDADE_DO_PULSO))


func _pulsar_marcas_de_cidade(instante := -1.0) -> void:
	if marcas_de_cidade.is_empty() or _escala_barras <= 0.0:
		return
	var escala := _escala_da_marca(instante)
	for id in marcas_de_cidade.keys():
		var marca: Node3D = marcas_de_cidade[id]
		if marca != null and is_instance_valid(marca):
			marca.scale = Vector3.ONE * escala


func _apagar_marca_de_cidade(id: int) -> void:
	var marca: Node3D = marcas_de_cidade.get(id, null)
	marcas_de_cidade.erase(id)
	if marca != null and is_instance_valid(marca):
		marca.queue_free()


func _apagar_marcas_de_cidade() -> void:
	for id in marcas_de_cidade.keys():
		var marca: Node3D = marcas_de_cidade[id]
		if marca != null and is_instance_valid(marca):
			marca.queue_free()
	marcas_de_cidade.clear()


func _malhas_da_peca(no: Node, xf: Transform3D) -> Array[AABB]:
	# Toda malha debaixo do nó, em caixas já no espaço pedido. A cidade cresce com população e
	# edifícios, então as caixas são medidas a cada sincronização em vez de virarem constante da
	# cidade inicial.
	var caixas: Array[AABB] = []
	for filho in no.get_children():
		if not (filho is Node3D):
			continue
		var aqui: Transform3D = xf * (filho as Node3D).transform
		if filho is MeshInstance3D and (filho as MeshInstance3D).mesh != null:
			caixas.append(aqui * (filho as MeshInstance3D).get_aabb())
		caixas.append_array(_malhas_da_peca(filho, aqui))
	return caixas


func _topo_da_cidade(no: Node) -> Dictionary:
	# O telhado mais alto e o centro dele, no espaço do nó da cidade: a marca fica em cima do
	# prédio mais alto. A média de todos os telhados não serve, porque a praça é grande e um
	# poste de canto puxa essa média para fora da construção, com a marca aparecendo ao lado.
	var melhor := AABB()
	var achou := false
	for caixa in _malhas_da_peca(no, Transform3D.IDENTITY):
		if not achou or caixa.end.y > melhor.end.y:
			melhor = caixa
			achou = true
	if not achou:
		return {"altura": 0.0, "centro": Vector3.ZERO}
	return {"altura": melhor.end.y,
		"centro": Vector3((melhor.position.x + melhor.end.x) * 0.5, 0.0,
			(melhor.position.z + melhor.end.z) * 0.5)}


func _medir_marca_da_cidade() -> Dictionary:
	# Medida em pixels da tela, pelo mesmo caminho da câmera que o jogador vê: é o número que
	# decide se a marca de 6 px lê no mapa ou vira poeira.
	for c in jogo.cidades:
		if int(c.get("dono", -1)) != DONO_HUMANO:
			continue
		var id := int(c.id)
		var marca: Node3D = marcas_de_cidade.get(id, null)
		if marca == null or not is_instance_valid(marca):
			return {"cidade": id, "existe": false, "visivel": false, "px": 0.0, "altura": 0.0}
		var meio := marca.global_position
		var eixo: Vector3 = marca.global_transform.basis.x.normalized()
		var meia := LADO_DA_MARCA * marca.global_transform.basis.x.length() * 0.5
		var px: float = rig.cam.unproject_position(meio - eixo * meia).distance_to(
			rig.cam.unproject_position(meio + eixo * meia))
		return {"cidade": id, "existe": true, "visivel": marca.visible, "px": px,
			"altura": marca.position.y}
	return {}


func _atualizar_marca_de_cidade(id: int, c: Dictionary) -> void:
	# Só a cidade do jogador sem fila ganha marca: cidade do rival com fila vazia é problema dele,
	# e marca em tudo é marca que ninguém olha. A marca mora na cena, fora do nó da cidade: a
	# peça da cidade continua sendo praça mais prédios, e a névoa que esconde a cidade esconde a
	# marca junto, pela mesma conta de visão que já decide a peça.
	var no: Node3D = cidades_view.get(id, null)
	if no == null or not is_instance_valid(no):
		return
	var visivel := int(c.get("dono", -1)) == DONO_HUMANO \
		and String(c.get("fila", "")) == "" and no.visible
	var marca: Node3D = marcas_de_cidade.get(id, null)
	if marca != null and not is_instance_valid(marca):
		marcas_de_cidade.erase(id)
		marca = null
	if marca == null:
		if not visivel:
			return
		marca = _criar_marca_de_cidade()
		var topo := _topo_da_cidade(no)
		var centro: Vector3 = topo.get("centro", Vector3.ZERO)
		marca.position = no.position + no.scale * Vector3(centro.x,
			float(topo.get("altura", 0.0)) + 0.20, centro.z)
		add_child(marca)
		marcas_de_cidade[id] = marca
	marca.visible = visivel



func _atualizar_barra_vida(id: int, vida: int) -> void:
	var dados: Dictionary = barras_vida.get(id, {})
	if dados.is_empty():
		return
	var cheio: MeshInstance3D = dados.cheio
	var fracao := clampf(float(vida) / float(VIDA_MAX_UNIDADE), 0.0, 1.0)
	cheio.scale = Vector3(LARGURA_BARRA * fracao, ALTURA_BARRA, 1.0)
	var mat := cheio.material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color = _cor_da_vida(fracao)


func _cor_da_vida(fracao: float) -> Color:
	if fracao > 0.6:
		return COR_VIDA_CHEIA
	if fracao > 0.3:
		return COR_VIDA_MEDIA
	return COR_VIDA_BAIXA


func _ajustar_barras() -> void:
	# A barra mantém o mesmo tamanho na tela em qualquer zoom: a escala acompanha a distância.
	if rig == null:
		return
	var fator := clampf(rig.distance / BARRA_DISTANCIA_REFERENCIA, 0.3, 2.4)
	if is_equal_approx(fator, _escala_barras):
		return
	_escala_barras = fator
	for id in barras_vida.keys():
		var dados: Dictionary = barras_vida[id]
		var raiz: Node3D = dados.raiz
		if raiz != null and is_instance_valid(raiz):
			raiz.scale = Vector3(fator, fator, fator)
	for id in marcas_de_cidade.keys():
		var marca: Node3D = marcas_de_cidade[id]
		if marca != null and is_instance_valid(marca):
			marca.scale = Vector3.ONE * _escala_da_marca()


# ------------------------------------------------------------------ ataque

func _tem_inimigo_em(tile: Vector2i) -> bool:
	# Isto só decide se vale perguntar à simulação; quem julga o ataque é previsao_ataque.
	# Unidade antes da cidade, na mesma ordem em que a simulação escolhe o alvo.
	if selecionada < 0:
		return false
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	if u.is_empty() or int(u.dono) != DONO_HUMANO:
		# Peça do adversário está na tela só como leitura: não ataca e não move por esta via.
		return false
	var no_tile: Dictionary = jogo.unidade_no_tile(tile)
	if no_tile.is_empty():
		no_tile = jogo.cidade_no_tile(tile)
	if no_tile.is_empty():
		return false
	return int(no_tile.dono) != int(u.dono)


func _previa_de_ataque(tile: Vector2i) -> Dictionary:
	if selecionada < 0:
		return {}
	return jogo.previsao_ataque(selecionada, tile)


func _atualizar_previa() -> void:
	# A prévia vem inteira da simulação: dano no alvo, dano no atacante, quem morre e o motivo.
	if hud == null:
		return
	var previa := {}
	var alvo := Vector2i(-999, -999)
	# Casa que o jogador ainda não explorou não vira alvo na tela, mesmo com peça do adversário dentro:
	# o disco vermelho e o cartão de prévia são desenho e denunciariam a posição. A peça também
	# precisa estar em visão, e não só na memória, porque o disco marca quem está à vista agora.
	# Quem manda atacar continua sendo previsao_ataque no clique: aqui só se decide o desenho.
	if not partida_encerrada and selecionada >= 0 and grid.has_tile(hovered) \
		and _casa_mostravel(hovered) and (sem_nevoa or jogo.visivel_para(DONO_HUMANO, hovered)) \
		and _tem_inimigo_em(hovered):
		previa = _previa_de_ataque(hovered)
		if bool(previa.get("ok", false)):
			alvo = hovered
	# Com o ponteiro longe do inimigo, a prévia do alvo único continua na tela: é o mesmo alvo
	# que o cartão já entrega à tecla A, lido dele, para a prévia não ter uma segunda regra de
	# escolha. O cartão some no meio da leitura se o jogador tira o mouse do inimigo, e é
	# justamente aí que ele quer comparar o dano antes de apertar.
	if previa.is_empty() and not partida_encerrada and selecionada >= 0 and hud != null:
		var solitario: Vector2i = hud.alvo_do_ataque()
		if grid.has_tile(solitario) and _casa_mostravel(solitario) and _tem_inimigo_em(solitario):
			var sozinho := _previa_de_ataque(solitario)
			if bool(sozinho.get("ok", false)):
				previa = sozinho
				alvo = solitario
	var chave := "%d,%d|%d|%s" % [hovered.x, hovered.y, selecionada, str(previa)]
	if chave == _previa_chave:
		return
	_previa_chave = chave
	_marcar_alvo(alvo)
	if previa.is_empty():
		hud.esconder_previsao()
	else:
		hud.mostrar_previsao(previa)


func _marcar_alvo(tile: Vector2i) -> void:
	if alvo_marker == null:
		return
	# Mesmo filtro do realce do ponteiro: o disco vermelho também é desenho por cima do terreno.
	if not grid.has_tile(tile) or not _casa_mostravel(tile):
		alvo_marker.visible = false
		return
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	alvo_marker.position = world + Vector3(0.0, grid.tile_top(tile) + 0.07, 0.0)
	alvo_marker.visible = true


func _atacar_selecionada(alvo: Vector2i) -> void:
	if busy:
		# Clique em inimigo no meio da animação voltava calado: o turno espera a cena parar.
		if hud != null:
			hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada or selecionada < 0:
		return
	var previa: Dictionary = _previa_de_ataque(alvo)
	if not bool(previa.get("ok", false)):
		var motivo := String(previa.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não permitiu"
		hud.avisar("Ataque recusado: " + _motivo_em_portugues(motivo), COR_RECUSA)
		_tocar("ordem_recusada")
		return
	var atacante := selecionada
	var res: Dictionary = jogo.executar({"tipo": "atacar", "unidade": atacante, "alvo": alvo})
	if not bool(res.get("ok", false)):
		var motivo := String(res.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não explicou"
		hud.avisar("Ataque recusado: " + _motivo_em_portugues(motivo), COR_RECUSA)
		_tocar("ordem_recusada")
		return
	_tocar("combate")
	busy = true
	hud.esconder_previsao()
	_previa_chave = ""
	await _animar_golpe(atacante, alvo)
	busy = false
	_publicar_avisos()
	_sincronizar_pecas()
	_verificar_fim()


func _atacar_pelo_cartao() -> void:
	# A tecla A faz o mesmo que o botão do cartão, com o mesmo alvo: quem escolheu foi a
	# simulação, no veredito que o cartão desenha. Sem alvo único, o botão está apagado e o
	# motivo escrito ao lado; a tecla não inventa alvo nem ataca no escuro.
	if hud == null or partida_encerrada:
		return
	var alvo: Vector2i = hud.alvo_do_ataque()
	if alvo.x < 0 or alvo.y < 0:
		# Sem alvo único o cartão está apagado e já escreve o motivo: a tecla não avisa de
		# novo nem escolhe alvo por conta própria.
		return
	_atacar_selecionada(alvo)


func _motivo_em_portugues(motivo: String) -> String:
	# A simulação grava o motivo em ASCII, sem acento. A tradução mora no HUD, que é o dono do
	# texto lido pelo jogador; sem HUD a frase fica como veio, em vez de virar vazio.
	if hud == null:
		return motivo
	return hud.traduzir_motivo(motivo)


func _animar_golpe(atacante: int, alvo: Vector2i) -> void:
	# Empurrão curto na direção do alvo e volta, só para o clique ter resposta na tela.
	var node: MeshInstance3D = unidades_view.get(atacante)
	if node == null or not is_instance_valid(node):
		return
	var origem: Vector3 = node.position
	var destino: Vector3 = _unit_position(alvo)
	var tween := create_tween()
	tween.tween_property(node, "position", origem.lerp(destino, 0.42), 0.10)
	tween.tween_property(node, "position", origem, 0.12)
	await tween.finished


# ------------------------------------------------------------------ fim de partida

func _verificar_fim() -> void:
	# A fase é da simulação; a view só abre o painel e para de aceitar comando.
	if hud == null or partida_encerrada:
		return
	var estado: Dictionary = jogo.estado_partida()
	var fase := String(estado.get("fase", "jogando"))
	if fase == "jogando":
		return
	partida_encerrada = true
	# Partida encerrada fica em silêncio de trilha: a música é do jogo que continua.
	_aplicar_musica()
	_fim_estado = estado
	_previa_chave = ""
	_marcar_alvo(Vector2i(-999, -999))
	hud.esconder_previsao()
	hud.esconder_unidade()
	hud.mostrar_fim(fase, String(estado.get("motivo", "")), estado)


func _mostrar_painel_fim() -> void:
	# O painel do fim some quando o jogador escolhe nova partida ou carrega; voltar para uma
	# partida encerrada precisa dele de novo, com o mesmo estado que fechou a partida.
	if hud == null or not partida_encerrada:
		return
	hud.mostrar_fim(String(_fim_estado.get("fase", "jogando")), String(_fim_estado.get("motivo", "")),
		_fim_estado)


func _esconder_painel_fim() -> void:
	# O HUD novo pode não ter este método: o painel também sabe se fechar no próprio botão.
	if hud != null and hud.has_method("esconder_fim"):
		hud.esconder_fim()


# ------------------------------------------------------------------ interface

func _setup_placas() -> void:
	# A placa é a primeira camada da partida e fica abaixo do HUD: ela é do mapa, não do painel,
	# e um cartão do HUD tem de poder cobrir o nome de uma cidade. Numa partida nova a camada da
	# partida anterior ainda pode estar viva, e por isso ela sai aqui antes de nascer a outra.
	if placas != null and is_instance_valid(placas):
		placas.apagar()
		remove_child(placas)
		placas.queue_free()
	placas = null
	_dados_das_placas.clear()
	topos_de_cidade.clear()
	if jogo == null:
		return
	placas = PlacaScript.new()
	placas.name = "PlacasDeCidade"
	add_child(placas)
	placas.montar()
	# O nome da cidade é clicável (ressalva 13): a placa só avisa qual cidade foi tocada, e quem
	# decide o que abrir é o funil do painel, que é o mesmo do clique no hexágono.
	if placas.has_signal("pedido_cidade"):
		placas.pedido_cidade.connect(_ao_clicar_placa_de_cidade)


func _atualizar_dados_das_placas() -> void:
	# O que a placa escreve vem inteiro da simulação: nome, população, defesa e se a cidade se
	# defende. A lista só é refeita quando a partida muda de estado (fim de ação, virada de
	# turno); a cada quadro o trabalho é só projetar o ponto do mundo na tela.
	_dados_das_placas.clear()
	if placas == null or jogo == null:
		return
	for c in jogo.cidades:
		var id := int(c.id)
		var no: Node3D = cidades_view.get(id, null)
		if no == null or not is_instance_valid(no):
			continue
		var topo: Dictionary = topos_de_cidade.get(id, {})
		if topo.is_empty():
			topo = _topo_da_cidade(no)
			topos_de_cidade[id] = topo
		# O topo do telhado mais alto, e mais nada: o afastamento da placa é medido em pixel de
		# tela dentro de placa_cidade.gd. Somar altura em unidade de mundo aqui faria a placa
		# descolar da cidade no zoom de perto, que é onde ela mais aparece.
		var mundo: Vector3 = no.position + no.scale * Vector3(float(topo.centro.x),
			float(topo.altura), float(topo.centro.z))
		# A placa escreve quatro números da simulação e nada mais. Antes os quatro vinham do
		# cidade_detalhe, que monta fila, opções de construção, rendimento e felicidade da cidade:
		# 52,0 ms por sincronização no turno 61 (medido em 12/12/2026). São os mesmos valores, tirados
		# direto da cidade e da simulação, então a tela não muda: só o custo da conta some.
		_dados_das_placas.append({
			"id": id,
			"nome": String(c.nome),
			"pop": int(c.populacao),
			"defesa": jogo.defesa_da_cidade(id),
			"se_defende": jogo.cidade_se_defende(id),
			"cor": _cor_do_dono(int(c.dono)),
			"mundo": mundo,
			"visivel": bool(no.visible)})


func _desenhar_placas() -> void:
	if placas == null or rig == null or not is_instance_valid(rig) or rig.cam == null:
		return
	placas.atualizar(_dados_das_placas, rig.cam, get_viewport().get_visible_rect().size)


func ficha_das_placas() -> Array:
	# O que a suíte de provas lê: nome, população, defesa e retângulo na tela de cada placa.
	# A conta de onde a placa deveria estar fica no main; a placa só é medida por dentro.
	if placas == null:
		return []
	return placas.ficha()


func _autotest_placas() -> void:
	# A placa é vista, não regra: as provas leem o retângulo que o jogador vê e os números que a
	# simulação mandou desenhar. A câmera vai para cima da capital porque placa de cidade fora da
	# tela fica escondida, e no fim volta para onde estava, senão as provas seguintes medem outra
	# tela.
	var c: Dictionary = _cidade_do_jogador()
	_ok_print(not c.is_empty(), "há cidade do jogador para a prova da placa")
	if c.is_empty():
		return
	var id := int(c.id)
	var alvo_antes: Vector3 = rig.target
	var camera_antes: Vector3 = rig.global_position
	_center_on(c.tile)
	await get_tree().process_frame
	await get_tree().process_frame
	var ficha := {}
	for bruta in ficha_das_placas():
		var f: Dictionary = bruta
		if int(f.get("id", -1)) == id:
			ficha = f
	_ok_print(not ficha.is_empty(), "a cidade do jogador tem placa na camada da tela")
	if not ficha.is_empty():
		_ok_print(bool(ficha.get("visivel", false)), "a placa aparece com a câmera em cima da capital")
		_ok_print(String(ficha.nome) == String(c.nome).to_upper(),
			"a placa mostra o nome da cidade em caixa alta")
		_ok_print(int(ficha.pop) == int(c.populacao), "a placa mostra a população da cidade")
		_ok_print(int(ficha.defesa) == int(jogo.defesa_da_cidade(id)),
			"a placa mostra a defesa que a simulação calcula")
		_ok_print(bool(ficha.se_defende) == bool(jogo.cidade_se_defende(id)),
			"a placa marca se a cidade se defende pela regra da simulação")
		var retangulo: Rect2 = ficha.retangulo
		_ok_print(is_equal_approx(retangulo.size.y, PlacaScript.ALTURA)
			and retangulo.size.x >= PlacaScript.LARGURA_MINIMA - 0.001,
			"a placa tem a altura do contrato e não encolhe abaixo da largura mínima")
		var tela: Vector2 = get_viewport().get_visible_rect().size
		_ok_print(retangulo.position.x >= 0.0 and retangulo.position.y >= 0.0
			and retangulo.end.x <= tela.x and retangulo.end.y <= tela.y,
			"a placa fica inteira dentro da tela")
		_ok_print(retangulo.position.y >= PlacaScript.TOPO_RESERVADO - 0.5,
			"a placa não passa por baixo da barra do topo")
		_ok_print(bool(ficha.get("clicavel", false)),
			"a placa recebe clique, senão o nome da cidade é só desenho")
		# Ressalva 13: o clique no nome abre a cidade, mesmo com unidade em cima do hexágono. A
		# prova emite o mesmo evento que o motor entrega ao nó e mede o painel aberto, porque o
		# que importa é a cidade aparecer, não a intenção do código.
		var no_da_cidade: Control = _no_da_placa(id)
		_ok_print(no_da_cidade != null, "a placa da capital é um nó que recebe evento")
		hud.esconder_cidade()
		if no_da_cidade != null:
			var clique := InputEventMouseButton.new()
			clique.button_index = MOUSE_BUTTON_LEFT
			clique.pressed = true
			no_da_cidade.gui_input.emit(clique)
			_ok_print(hud.cidade_em_exibicao() == id,
				"clicar no nome da cidade abre o painel dela")
			hud.esconder_cidade()
		var ancora := Vector2(-1.0, -1.0)
		for d in _dados_das_placas:
			if int(d.get("id", -1)) == id:
				ancora = rig.cam.unproject_position(d.mundo)
		_ok_print(ancora.y > 0.0 and retangulo.end.y <= ancora.y,
			"a placa fica acima do topo da cidade, e não em cima do telhado")
	rig.target = alvo_antes
	rig.global_position = camera_antes
	await get_tree().process_frame


func _no_da_placa(id: int) -> Control:
	# O nó do nome de uma cidade, para a prova do clique chegar ao mesmo retângulo que o motor
	# entrega ao jogador. Fica no main porque a camada das placas só expõe o desenho e os números.
	if placas == null:
		return null
	return placas.no_da_placa(id)


func _autotest_revezo() -> void:
	# A pilha da casa: a lei deixa militar e civil juntos e proíbe duas da mesma família. O
	# clique na mesma casa tem de alcançar as duas peças.
	var c: Dictionary = _cidade_do_jogador()
	if c.is_empty():
		_ok_print(false, "há cidade do jogador para a prova da pilha")
		return
	var casa: Vector2i = _terra_livre_perto(Vector2i(c.tile))
	_ok_print(casa != Vector2i(c.tile), "há casa livre perto da capital para a prova da pilha")
	var guerreiro: int = jogo._criar_unidade(0, "guerreiro", casa, 2)
	var colono: int = jogo._criar_unidade(0, "colono", casa, 2)
	_ok_print(guerreiro > 0 and colono > 0
			and Vector2i(jogo.unidade_por_id(colono).tile) == casa,
		"o militar e o civil dividem a mesma casa")
	_ok_print(not jogo.cabe_na_casa({"tipo": "guerreiro", "dono": 0}, casa),
		"duas peças da mesma família não cabem na mesma casa")
	_select(-1)
	var primeira := _unidade_do_clique(casa)
	_select(primeira)
	var segunda := _unidade_do_clique(casa)
	_select(segunda)
	var terceira := _unidade_do_clique(casa)
	_ok_print(primeira == guerreiro and segunda == colono,
		"o segundo clique na mesma casa troca do militar para o civil")
	_ok_print(terceira == primeira, "o terceiro clique volta para o militar")
	for id in [guerreiro, colono]:
		var u: Dictionary = jogo.unidade_por_id(int(id))
		if not u.is_empty():
			jogo.unidades.erase(u)
	_select(-1)
	_sincronizar_pecas()


func _setup_hud() -> void:
	hud = HudScript.new()
	# O objeto de configurações vai junto antes de montar: a tela de Configurações nasce dentro
	# de montar() e precisa dele para escrever o valor de cada ajuste.
	hud.config = config
	add_child(hud)
	hud.montar()
	# A lista de salvamentos é uma camada própria, acima da HUD: a cortina dela barra o clique
	# no mapa enquanto está aberta, e a tela não conhece o HUD nem a partida.
	salvamentos = SalvamentosScript.new()
	add_child(salvamentos)
	salvamentos.montar()
	# O cartão de inspeção é a última camada da HUD: ele pousa sobre o mapa, some quando um painel
	# de verdade abre por cima e não pega o ponteiro, então clicar e arrastar seguem passando.
	# A cortina do Começar é a última camada montada: ela cobre o mapa, o HUD e as placas
	# enquanto o mundo é montado, e a camada 7 do próprio script a põe acima de todas.
	carregamento = CarregamentoScript.new()
	add_child(carregamento)
	inspecao = InspecaoScript.new()
	add_child(inspecao)
	salvamentos.pedido_carregar.connect(_carregar_da_lista)
	salvamentos.pedido_fechar.connect(_fechar_lista_de_salvamentos)
	hud.pedido_turno.connect(_virar_turno_do_botao)
	hud.pedido_fundar.connect(_found_city)
	hud.pedido_produzir.connect(_produzir)
	# O sinal é do HUD novo; a checagem só evita quebrar a cena enquanto ele é escrito.
	if hud.has_signal("pedido_nova_partida"):
		hud.pedido_nova_partida.connect(_nova_partida)
	# Menu inicial: continuar, carregar, tela cheia e sair. O item "Nova partida" da coluna
	# antiga virou a tela de partida nova, que é o único caminho para gerar um mapa.
	if hud.has_signal("pedido_menu_continuar"):
		hud.pedido_menu_continuar.connect(_menu_continuar)
	if hud.has_signal("pedido_menu_carregar"):
		hud.pedido_menu_carregar.connect(_menu_carregar)
	if hud.has_signal("pedido_menu_sair"):
		hud.pedido_menu_sair.connect(_menu_sair)
	# A tela de Configurações avisa a chave que mudou e o main aplica e grava. Uma porta só:
	# se cada ajuste tivesse o seu sinal, o restaurar padrões precisaria de dez.
	if hud.has_signal("pedido_configuracao"):
		hud.pedido_configuracao.connect(_ao_mudar_configuracao)
	# As duas ordens novas do menu: gravar sem sair da partida e voltar para a abertura.
	if hud.has_signal("pedido_menu_salvar"):
		hud.pedido_menu_salvar.connect(_menu_salvar)
	if hud.has_signal("pedido_menu_principal"):
		hud.pedido_menu_principal.connect(_menu_principal)
	# Tela de partida nova: o Começar traz a configuração escolhida e o Voltar só pede o menu.
	if hud.has_signal("pedido_partida_nova"):
		hud.pedido_partida_nova.connect(_comecar_partida_nova)
	if hud.has_signal("pedido_partida_nova_voltar"):
		hud.pedido_partida_nova_voltar.connect(_voltar_da_partida_nova)
	if hud.has_signal("pedido_cancelar"):
		hud.pedido_cancelar.connect(_cancelar)
	if hud.has_signal("pedido_pesquisar"):
		hud.pedido_pesquisar.connect(_pedir_pesquisa)
	hud.pedido_cancelar_pesquisa.connect(_cancelar_pesquisa)
	# A escolha da pesquisa é do jogador: o cartão e a tecla T abrem a tela de escolha.
	if hud.has_signal("pedido_abrir_tecnologia"):
		hud.pedido_abrir_tecnologia.connect(_abrir_tecnologia)
	if hud.has_signal("pedido_renomear"):
		hud.pedido_renomear.connect(_renomear)
	if hud.has_signal("pedido_parar"):
		hud.pedido_parar.connect(_parar_unidade)
	# O Atacar do cartão carrega o alvo que a simulação já aceitou e entra no mesmo caminho do
	# clique no mapa: uma regra só, duas portas.
	if hud.has_signal("pedido_atacar"):
		hud.pedido_atacar.connect(_atacar_selecionada)
	# Ordens de postura do cartão (fortificar, dormir, explorar, desbandar): um sinal só, com o
	# id da tabela de ações, e a simulação julga cada uma.
	if hud.has_signal("pedido_acao"):
		hud.pedido_acao.connect(_acao_da_unidade)
	# Promoção tem escolha: o botão abre a lista no HUD e a opção clicada chega aqui com nome.
	if hud.has_signal("pedido_promocao"):
		hud.pedido_promocao.connect(_promover_unidade)
	if hud.has_signal("pedido_comprar_tile"):
		hud.pedido_comprar_tile.connect(_comprar_casa)
	if hud.has_signal("pedido_diplomacia"):
		hud.pedido_diplomacia.connect(_pedir_diplomacia)
	# O clique no aviso pede a câmera sobre a casa que originou a notificação: o mesmo caminho do
	# clique no minimapa, porque centralizar o mapa é uma conta só e ela já mora aqui.
	if hud.has_signal("pedido_centro"):
		hud.pedido_centro.connect(_ao_pedir_centro)
	# Governo: a tela de escolhas é uma só, com dois modos. A política adotada e a doutrina
	# escolhida chegam pelo mesmo sinal, porque as duas são "escolha do império" para o jogador.
	if hud.has_signal("pedido_escolha"):
		hud.pedido_escolha.connect(_escolher_do_governo)
	# Som: os botões das fábricas do HUD pedem o carimbo de clique. Quem toca é o nó de som
	# daqui; o volume, o mudo e os dois canais vêm das configurações.
	if hud.has_signal("pedido_som"):
		hud.pedido_som.connect(_som_pedido)
	_update_hud()
	# A porta do boot passa pela mesma régua do turno: era por aqui que todo evento entrava na
	# pilha sem filtro nenhum, e um deles era o boletim do adversário.
	for e in jogo.eventos:
		if EventosScript.interessa(e, DONO_HUMANO):
			_avisar_do_evento(e)
	eventos_vistos = jogo.eventos.size()
	# Tipografia: uma chamada cobre tudo o que montou() e montar() criaram na HUD e na lista de
	# salvamentos. É idempotente, então pode repetir a cada partida e antes de cada captura
	# (TemaScript.aplicar em tema.gd).
	_aplicar_tema()


# ------------------------------------------------------------------ configurações

func _carregar_configuracoes() -> void:
	# Roda antes de o primeiro nó de tela existir: a janela, o viewport e a escala saem do
	# arquivo já no primeiro quadro. Sem isso o jogo abriria em 1280x720, aplicaria a leitura
	# depois e o jogador veria a janela pular na frente dele.
	config = ConfigScript.new()
	config.carregar()
	_som_ligado = not config.obter_booleano("som_mudo")
	_aplicar_configuracao("")


func _ao_mudar_configuracao(chave: String, _valor: Variant) -> void:
	# Uma porta só: a tela avisa a chave que mudou (ou "" no restaurar padrões), o main aplica
	# e grava. Sem a gravação o ajuste valeria até fechar o jogo.
	_aplicar_configuracao(chave)
	if config != null:
		config.salvar()


func _aplicar_configuracao(chave: String) -> void:
	if config == null:
		return
	var tudo := chave == ""
	if tudo or chave.begins_with("som_"):
		_aplicar_som()
	if tudo or chave.begins_with("tela_") or chave == "graficos_escala":
		_aplicar_tela()
	if tudo or chave == "graficos_msaa":
		_aplicar_msaa()
	if tudo or chave == "graficos_sombras":
		_aplicar_sombras()


func _aplicar_som() -> void:
	if config == null:
		return
	var volume: int = int(config.obter_numero("som_volume"))
	var mudo: bool = config.obter_booleano("som_mudo")
	_som_ligado = not mudo
	var indice := AudioServer.get_bus_index("Master")
	if indice >= 0:
		# O ajuste é linear de 0 a 100: 80 vira -1,9 dB, e não 80 dB, que estouraria o ouvido.
		# linear_to_db já devolve -inf em zero, que é o silêncio de verdade.
		AudioServer.set_bus_volume_db(indice, linear_to_db(clampf(float(volume) / 100.0, 0.0, 1.0)))
	if _som != null:
		_som.definir_mudo(mudo)
		_som.definir_canais(
			config.obter_booleano("som_interface"), config.obter_booleano("som_jogo"))
	_aplicar_musica()


func _aplicar_tela() -> void:
	if config == null:
		return
	# A escala da interface vale até no headless: é propriedade da janela, não do servidor de
	# vídeo, e é ela que a prova automática mede.
	get_window().content_scale_factor = float(config.obter_numero("graficos_escala")) / 100.0
	if DisplayServer.get_name() == "headless":
		return
	var modo := String(config.obter("tela_modo"))
	if no_autoteste:
		# A bateria mede geometria na base de 1600x900, e prova de retângulo fixo compara número
		# com número. Em tela cheia na janela do dono (3440x1440) o canvas vira 2150x900 e a
		# cortina, que cobre o quadro inteiro de verdade, era acusada de não cobrir: log 586 de
		# 07/12/2026. A bateria não é o jogo do jogador, então ela roda na base e com escala 100.
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_size(Vector2i(1600, 900))
		get_window().content_scale_factor = 1.0
		return
	match modo:
		"cheia":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"sem_borda":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	# Resolução só faz sentido em janela: em tela cheia o sistema escolhe o tamanho, e pedir
	# 1600x900 ali deixaria duas barras pretas.
	if modo != "cheia":
		DisplayServer.window_set_size(config.obter_tamanho())
	var vsync: bool = config.obter_booleano("tela_vsync")
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


func _aplicar_msaa() -> void:
	if config == null:
		return
	var nivel := Viewport.MSAA_DISABLED
	match String(config.obter("graficos_msaa")):
		"2x":
			nivel = Viewport.MSAA_2X
		"4x":
			nivel = Viewport.MSAA_4X
	get_viewport().msaa_3d = nivel


func _aplicar_sombras() -> void:
	# A chave "Sombras" desliga a sombra do sol, que é a única luz que projeta sombra na cena.
	if config == null or sun == null:
		return
	sun.shadow_enabled = config.obter_booleano("graficos_sombras")


# ------------------------------------------------------------------ som

func _setup_som() -> void:
	# O nó nasce depois do HUD porque o pré-aquecimento monta as nove ondas antes do primeiro
	# clique: gerar 200 ms de PCM no meio de uma ordem de turno apareceria como engasgo.
	_som = Som.new()
	_som.name = "Som"
	add_child(_som)
	_som.preaquecer()
	# Volume, mudo e canais vêm do arquivo lido no _ready, e não de um padrão escrito aqui.
	_aplicar_som()


func _tocar(nome: String, volume_db := 0.0) -> void:
	if _som != null:
		_som.tocar(nome, volume_db)


func _som_pedido(nome: String) -> void:
	# Clique de interface sai mais baixo que o som de jogo: ele se repete muito e não pode
	# competir com o combinado de fim de turno.
	_tocar(nome, -7.0)


func _alternar_som() -> void:
	# Continua existindo como atalho de código (a prova do autoteste usa), mas o estado agora
	# mora no ajuste "som_mudo": alternar por aqui grava igual a mexer na tela.
	if config == null:
		return
	var mudo: bool = config.obter_booleano("som_mudo")
	config.definir("som_mudo", not mudo)
	_ao_mudar_configuracao("som_mudo", not mudo)
	if not config.obter_booleano("som_mudo"):
		_tocar("clique", -7.0)


func som_ligado() -> bool:
	return _som_ligado


func _setup_musica() -> void:
	# A trilha nasce calada, como o som: quem liga é o fim da montagem da partida, quando já existe
	# jogo para dizer a era do jogador. A semente vem do mapa, então o mesmo mapa toca a mesma
	# música e um mapa novo toca outra. O nó é reaproveitado entre título e partida: recriar o
	# tocador a cada partida cortaria o som na troca de tela, e um tocador por partida deixaria
	# duas trilhas tocando juntas.
	if _musica == null or not is_instance_valid(_musica):
		_musica = Musica.new()
		_musica.name = "Musica"
		add_child(_musica)
	_musica_tecnologias = -1
	_era_por_tecnologia.clear()
	if jogo != null:
		_musica.semente_da_partida = int(jogo.semente)
		_musica.definir_povo(jogo.povo_do_dono(DONO_HUMANO))
	_musica.definir_cena(Musica.CENA_MENU if _no_titulo else Musica.CENA_PARTIDA)
	_musica.definir_epoca(0)
	_musica.definir_tensao(0.0)
	_atualizar_musica()
	_aplicar_musica()


func _sincronizar_trilha_com_o_jogo() -> void:
	# Mapa novo é música nova: semente e povo saem do jogo que acabou de nascer, a era volta ao
	# começo e o clima é o do turno 1. Vale para a partida nova (que reinicia depois da config), para
	# o R do teclado e para a partida carregada, que pode ter outro povo e outro mapa.
	if _musica == null or jogo == null:
		return
	_musica.semente_da_partida = int(jogo.semente)
	_musica.definir_povo(jogo.povo_do_dono(DONO_HUMANO))
	_musica_tecnologias = -1
	_era_por_tecnologia.clear()
	_musica.definir_epoca(0)
	_atualizar_musica()
	_aplicar_musica()


func _aplicar_musica() -> void:
	# O Silêncio do som vale para a trilha também: um ajuste só para os dois canais. A bateria roda
	# sem trilha, senão o áudio entraria na conta do quadro que ela mede. A tela de título também
	# toca: é o único lugar em que a trilha existe sem partida montada, e é de propósito.
	if _musica == null:
		return
	_musica.definir_cena(Musica.CENA_MENU if _no_titulo else Musica.CENA_PARTIDA)
	if _som_ligado and not no_autoteste and (_no_titulo or (jogo != null and not partida_encerrada)):
		_musica.ligar()
	else:
		_musica.desligar()


func _atualizar_musica() -> void:
	# Três números mandam no clima: a era mais alta que o jogador alcançou (quatro densidades, uma por
	# faixa de era), o povo dele (o modo) e o degrau de tensão, que sobe com a guerra e com o perigo
	# perto. A era só é recalculada quando fecha uma tecnologia: o resto é leitura e vale a cada turno.
	if _musica == null or jogo == null:
		return
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	var bruto_concluidas = estado.get("concluidas", [])
	var concluidas: Array = bruto_concluidas if bruto_concluidas is Array else []
	if concluidas.size() != _musica_tecnologias:
		_musica_tecnologias = concluidas.size()
		_musica.definir_epoca(_epoca_da_trilha(concluidas))
	_musica.definir_clima(_clima_da_trilha())


func _clima_da_trilha() -> int:
	# Degrau de tensão: calma em paz e sem ninguém à vista, atento com inimigo perto ou cidade
	# ferida, guerra quando a guerra está declarada, e cerco quando a guerra chega na porta.
	if jogo == null:
		return Musica.CLIMA_CALMA
	var perigo := _cidade_ferida() or _inimigo_perto()
	if _em_guerra_agora():
		return Musica.CLIMA_CERCO if perigo else Musica.CLIMA_GUERRA
	return Musica.CLIMA_ATENTO if perigo else Musica.CLIMA_CALMA


func _em_guerra_agora() -> bool:
	# A pergunta é feita ao dono certo: `em_guerra_com(0)` pergunta pela relação do próprio jogador
	# consigo mesmo, que é vazia e sempre respondeu não. A relação com o rival principal mora em
	# `relacao`, e as declarações dos outros povos moram em `relacoes`, então as duas são lidas.
	if jogo == null:
		return false
	if bool(jogo.relacao_com(DONO_RIVAL).get("guerra", false)):
		return true
	for chave in jogo.relacoes.keys():
		var outra = jogo.relacoes[chave]
		if outra is Dictionary and bool(outra.get("guerra", false)):
			return true
	return false


func _cidade_ferida() -> bool:
	# Cidade do jogador com a vida abaixo do que a população dela deveria dar. A conta é a mesma do
	# combate, para a trilha não discordar da barra de vida na tela.
	if jogo == null:
		return false
	for bruto in jogo.cidades:
		var cidade: Dictionary = bruto if bruto is Dictionary else {}
		if int(cidade.get("dono", DONO_RIVAL)) != DONO_HUMANO:
			continue
		var vida_cheia := CombateScript.vida_de_cidade(int(cidade.get("populacao", 1)))
		if int(cidade.get("vida", vida_cheia)) < vida_cheia:
			return true
	return false


func _inimigo_perto() -> bool:
	# Inimigo à vista da fronteira: qualquer unidade de outro dono a até três casas de uma cidade do
	# jogador. O bárbaro conta, porque é ele que encosta primeiro.
	const RAIO_DO_ALERTA := 3
	if jogo == null:
		return false
	var cidades: Array = []
	for bruto in jogo.cidades:
		if bruto is Dictionary and int(bruto.get("dono", DONO_RIVAL)) == DONO_HUMANO:
			cidades.append(bruto)
	if cidades.is_empty():
		return false
	for unidade in jogo.unidades:
		if unidade == null or int(unidade.dono) == DONO_HUMANO:
			continue
		var casa: Vector2i = unidade.tile
		for bruto in cidades:
			var cidade: Dictionary = bruto
			if VisaoScript.distancia(casa, cidade.get("tile", Vector2i.ZERO)) <= RAIO_DO_ALERTA:
				return true
	return false


func _epoca_da_trilha(concluidas: Array) -> int:
	# A era da trilha é a maior era com pelo menos uma tecnologia concluída pelo jogador. O mapa
	# era -> tecnologias é montado do arquivo uma vez e não muda durante a partida.
	if jogo == null:
		return 0
	if _era_por_tecnologia.is_empty():
		var tecno: Dictionary = jogo.tecnologias
		var arvore: Dictionary = TecnologiasScript.arvore(tecno)
		var eras: Array = TecnologiasScript.eras(tecno)
		_eras_da_trilha = maxi(eras.size(), 1)
		for posicao in range(eras.size()):
			var bruto_ids = arvore.get(String(eras[posicao]), [])
			var ids: Array = bruto_ids if bruto_ids is Array else []
			for bruto_id in ids:
				_era_por_tecnologia[String(bruto_id)] = posicao
	var maior := 0
	for bruto_id in concluidas:
		maior = maxi(maior, int(_era_por_tecnologia.get(String(bruto_id), 0)))
	# O arquivo tem oito eras e a trilha tem quatro climas: 0 e 1 na segunda, 2 e 3 na terceira, e
	# assim por diante, para a música não trocar de cara a cada pesquisa concluída.
	return mini(3, int(float(maior) * 4.0 / float(_eras_da_trilha)))


# ------------------------------------------------------------------ menu inicial

func _tem_jogo_salvo() -> bool:
	# Ter jogo salvo é ter qualquer um dos dois: o autosave do fim do turno já é partida inteira,
	# e recusar o Continuar por não haver F5 seria esconder a partida que o jogo gravou sozinho.
	return FileAccess.file_exists(caminho_salvo) or FileAccess.file_exists(caminho_automatico)


func _caminho_mais_novo() -> String:
	# O mais novo entre o save do jogador e o automático. Sem nenhum dos dois devolve o save do
	# jogador, que é o caminho que a mensagem de recusa cita.
	return SalvarScript.mais_novo_entre(caminho_salvo, caminho_automatico)


func _abrir_menu() -> void:
	if hud == null:
		return
	hud.esconder_cidade()
	hud.esconder_casa()
	hud.esconder_tecnologia()
	hud.esconder_diplomacia()
	hud.esconder_progresso()
	hud.mostrar_menu(_tem_jogo_salvo())


func _menu_continuar() -> void:
	# Continuar não recria nada: a partida já está montada atrás do menu. O tutorial
	# retoma do passo em que estava, sem reiniciar a contagem.
	if hud != null:
		hud.esconder_menu()
	if partida_encerrada:
		# Partida já encerrada: o painel do fim pode ter sido fechado pelo Voltar da tela de
		# partida nova, e Continuar devolve a leitura em vez de uma partida muda.
		_mostrar_painel_fim()
		return
	_atualizar_tutorial()
	# Continuar com a pesquisa em aberto devolve a escolha ao jogador em vez de deixar o
	# turno passar sem acumular nada.
	_talvez_abrir_pesquisa()


func _abrir_partida_nova() -> void:
	# A tela cobre a tela inteira: fecha o que estiver aberto para não voltar com dois
	# painéis abertos depois do Começar.
	if hud == null or not hud.has_method("mostrar_partida_nova"):
		return
	hud.esconder_cidade()
	hud.esconder_casa()
	hud.esconder_tecnologia()
	hud.esconder_diplomacia()
	hud.esconder_unidade()
	hud.esconder_previsao()
	hud.esconder_progresso()
	# O menu também sai: aberto, ele fica por cima da tela de escolha e o clique do jogador
	# cai num item do menu em vez de numa coluna.
	hud.esconder_menu()
	# A semente já vem sorteada: o jogador pode trocar o número ou deixar como veio.
	hud.mostrar_partida_nova(jogo.lideres_para_escolha(), randi() % 1000000)


func _comecar_partida_nova(semente: int, largura: int, altura: int, povo: String, lider: String, oponentes: Array, opcoes := {}) -> void:
	# O que a tela de partida nova devolve passa a valer para esta partida e fica guardado para
	# o R e para o botão do painel de fim, que recomeçam a mesma configuração sem reabrir a tela.
	seed_value = semente
	tamanho_mapa = Vector2i(maxi(12, largura), maxi(10, altura))
	povo_escolhido = povo
	lider_escolhido = lider
	# Copia a lista: o que a tela guarda continua dela, e o recomeço não pode depender de um array
	# que a tela pode reaproveitar por baixo.
	oponentes_escolhidos = oponentes.duplicate()
	# As regras da partida viajam no dicionário porque a próxima (ruleset) entra ali sem mexer
	# no sinal de novo. O recomeço pelo R relê este mesmo dicionário.
	opcoes_da_partida = opcoes.duplicate()
	# A tela sai no mesmo quadro em que a cortina sobe já opaca (ver carregamento.gd): o mapa
	# antigo não chega a aparecer entre o clique e a tela de carregamento.
	if hud != null:
		hud.esconder_partida_nova()
	# O painel do fim já se fechou no próprio botão, mas o caminho do R não passa por ele.
	_esconder_painel_fim()
	# _carregar_o_mundo já chama _reiniciar_partida, que monta o mundo e atualiza o tutorial.
	# Repetir o reset aqui só acrescentaria um segundo congelamento enquanto a cortina sai.
	await _carregar_o_mundo()


# A cortina se libera sozinha depois de sair, e aí o membro aponta para um objeto morto: a
# checagem de validade vem antes de perguntar qualquer coisa a ele.
func _cortina_visivel() -> bool:
	return is_instance_valid(carregamento) and carregamento.esta_visivel()


func _garantir_carregamento():
	# A tela se libera sozinha depois de sair, então quem precisa dela de novo cria outra. O
	# retorno existe para o caminho da captura, que mostra a cortina sem começar partida.
	if carregamento == null or not is_instance_valid(carregamento):
		carregamento = CarregamentoScript.new()
		add_child(carregamento)
	return carregamento


func _nacao_do_jogador() -> String:
	# Nome da civilização que o jogador está jogando, para a cortina e para a captura. Sai da
	# simulação, e não da tela: com o sorteio ligado o povo escolhido é vazio.
	if jogo != null:
		var nome := String(jogo.nome_do_povo(String(jogo.povo_do_dono(DONO_HUMANO))))
		if nome != "":
			return nome
	return String(_nomes_dos_povos().get(povo_escolhido, povo_escolhido))


func _carregar_o_mundo() -> void:
	# A queixa de 10/12/2026 foi que começar já no mapa soa abrupto: o clique no Começar
	# montava o mundo no mesmo quadro, sem nenhum intervalo. A cortina sobe antes, o mundo é
	# montado atrás dela, e ela sai quando o quadro está de pé.
	var cortina = _garantir_carregamento()
	cortina.mostrar(String(_nomes_dos_povos().get(povo_escolhido, povo_escolhido)))
	cortina.marcar(0.35)
	# Enquanto a cortina cobre a tela a trilha muda de cena: no carregamento ela fica só no baixo e na
	# melodia, sem percussão. A troca é misturada pelo próprio Musica, então não há corte no som.
	if _musica != null:
		_musica.definir_cena(Musica.CENA_CARREGAMENTO)
	# Um quadro antes do trabalho pesado: _reiniciar_partida chama jogo.iniciar e
	# grid.generate de uma vez, e sem esta pausa a cortina existiria sem nunca ser desenhada.
	await get_tree().process_frame
	cortina.marcar(0.6)
	await get_tree().process_frame
	_reiniciar_partida()
	# A nação só existe depois de a simulação nascer: quando o jogador deixa o sorteio
	# escolher, é aqui que o nome dela entra, e mostrar de novo com a tela já montada só troca
	# o texto, sem reiniciar a barra nem o relógio do tempo mínimo.
	cortina.mostrar(_nacao_do_jogador())
	cortina.marcar(1.0)
	# O mínimo de 0,6 s é para a cortina não piscar num mapa pequeno; a saída espera ele vencer.
	while not cortina.pronto_para_sair():
		await get_tree().process_frame
	cortina.esconder()
	# A cortina saiu: a trilha volta para a cena de partida, com percussão e tensão do turno.
	if _musica != null:
		_musica.definir_cena(Musica.CENA_PARTIDA)
		_atualizar_musica()
		_aplicar_musica()
func _voltar_da_partida_nova() -> void:
	# Queixa de 07/12/2026, com o print na mao: no caminho do titulo o Voltar caia no menu da
	# partida, com Continuar e Salvar de um jogo que o jogador nao escolheu comecar e que ele
	# nunca viu. Cada origem volta para o seu lugar: do titulo, a abertura sobe e a partida
	# desce, como o Menu principal; do painel de fim, a partida continua no turno em que estava.
	if hud != null:
		hud.esconder_partida_nova()
	if _partida_nova_do_titulo:
		_menu_principal()
		return
	_abrir_menu()


func _menu_carregar() -> void:
	# O botão do menu não carrega mais direto: abre a lista, para o jogador escolher o arquivo
	# e ver data, turno e civilização antes de decidir. O carregamento acontece no Enter da
	# linha escolhida, ou no botão Carregar.
	if hud != null:
		hud.esconder_menu()
	_abrir_lista_de_salvamentos(true)


func _partida_em_andamento() -> bool:
	# A lista de salvamentos troca a partida de agora pela do arquivo. Fora do título e com a
	# partida viva há o que perder, então a linha de baixo do título avisa antes da escolha.
	return jogo != null and not _no_titulo and not partida_encerrada


func _nomes_dos_povos() -> Dictionary:
	# A lista de salvamentos escreve o nome da civilização, não o id do arquivo. Quem tem o
	# catálogo é a simulação, então ela empresta o dicionário pronto em vez de a tela carregar
	# o json por conta própria.
	var nomes := {}
	if jogo == null:
		return nomes
	for id_bruto in jogo.povos.keys():
		var p: Dictionary = jogo.povos[id_bruto]
		nomes[String(id_bruto)] = String(p.get("nome", String(id_bruto)))
	return nomes


func _abrir_lista_de_salvamentos(do_menu: bool, pasta: String = "") -> void:
	if salvamentos == null:
		return
	# A lista cobre a tela inteira: fecha os cartões de leitura antes, para o jogador não
	# voltar para um painel esquecido atrás da cortina quando ela fechar.
	if hud != null:
		hud.esconder_cidade()
		hud.esconder_casa()
		hud.esconder_tecnologia()
		hud.esconder_diplomacia()
		hud.esconder_progresso()
		hud.esconder_unidade()
		hud.esconder_previsao()
	_lista_veio_do_menu = do_menu
	var alvo := caminho_salvo.get_base_dir() if pasta == "" else pasta
	salvamentos.abrir(alvo, _partida_em_andamento(), _nomes_dos_povos())


func _fechar_lista_de_salvamentos() -> void:
	# A lista fechou sem carregar nada: o jogador volta para onde estava, o menu ou a partida.
	if _lista_veio_do_menu:
		_abrir_menu()


func _carregar_da_lista(caminho: String) -> void:
	# A escolha da lista cai no mesmo carregamento do F9 antigo, com o caminho que o jogador
	# apontou. Se o arquivo não abriu, nada muda: nem a partida em andamento, nem o tutorial, nem
	# a pesquisa em aberto, porque quem recusou foi a conferência, antes de qualquer troca.
	if not _carregar_partida(caminho):
		return
	tutorial = TutorialScript.inicial()
	_atualizar_tutorial()
	# O save pode ter voltado sem pesquisa escolhida, então a tela abre aqui também.
	_talvez_abrir_pesquisa()


func _menu_sair() -> void:
	# Fecha pelo caminho normal do jogo: quem chamar quit espera o quadro terminar. A partida
	# viva é gravada antes, senão sair pelo menu custava ao jogador tudo desde o último F5.
	_salvar_ao_sair()
	get_tree().quit()


func _notification(what: int) -> void:
	# Fechar a janela pelo X é a única saída que não passa pelo menu, e é a mais comum no
	# Windows. Grava primeiro e só então fecha, com a gravação atômica do Salvar.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_salvar_ao_sair()
		get_tree().quit()


func _salvar_ao_sair() -> void:
	# Gravação de saída, sem aviso: a janela já está indo embora e o aviso nasceria atrás dela.
	if not _deve_gravar_ao_sair():
		return
	var envelope: Dictionary = SalvarScript.montar(jogo.retrato_para_arquivo())
	SalvarScript.gravar(caminho_salvo, envelope)


func _salvar_automatico() -> void:
	# Autosave do fim do turno, no arquivo separado: o automático nunca passa por cima do save
	# que o jogador gravou com F5. Mesma regra da gravação de saída, sem aviso nenhum, porque um
	# cartão por turno viraria ruído em cima do mapa. Falha de gravação fica calada: no meio do
	# turno não há o que o jogador fazer, e o F5 continua no lugar dele. A gravação é a mesma
	# atômica do Salvar, então um desligamento no meio não deixa o autosave pela metade.
	if not _deve_gravar_ao_sair():
		return
	if caminho_automatico.strip_edges().is_empty():
		return
	var envelope: Dictionary = SalvarScript.montar(jogo.retrato_para_arquivo())
	SalvarScript.gravar(caminho_automatico, envelope)


func _deve_gravar_ao_sair() -> bool:
	# A regra da gravação de saída em um lugar só, para o autoteste poder perguntar por ela sem
	# fechar a janela: partida viva, não encerrada e que não seja de prova.
	return not em_prova and jogo != null and not _no_titulo and not partida_encerrada


func _menu_salvar() -> void:
	# Salvar pelo menu: a cortina fecha primeiro, senão o aviso do resultado nasce atrás dela
	# e o jogador não sabe se gravou. O trabalho é o mesmo do F5.
	if hud != null:
		hud.esconder_menu()
	if partida_encerrada:
		if hud != null:
			hud.avisar("Partida encerrada não é gravada: R recomeça antes.", COR_RECUSA)
		return
	_salvar_partida()


func _menu_principal() -> void:
	# Voltar ao menu principal: a partida inteira desce e a abertura volta a subir. Nada é
	# gravado por aqui de propósito, para o jogador não achar que a partida foi salva sozinha.
	if hud != null:
		hud.esconder_menu()
	_desmontar_partida()
	_montar_tela_de_titulo()


func _desmontar_partida() -> void:
	# Sair da partida é apagar o que a partida montou: sem isto o mundo de abertura nasceria
	# ao lado do mapa antigo, com HUD, peças e câmera duplicados. O ambiente e o sol ficam,
	# porque são da cena e não da partida.
	if jogo == null and grid == null:
		return
	_destruir_pecas()
	for no in get_children():
		if no == sun or no is WorldEnvironment:
			continue
		remove_child(no)
		no.queue_free()
	grid = null
	rig = null
	hud = null
	salvamentos = null
	carregamento = null
	hud = null
	salvamentos = null
	placas = null
	_dados_das_placas.clear()
	topos_de_cidade.clear()
	fronteira = null
	nevoa = null
	_linha_rota = null
	rotulos = null
	_paradas_da_rota.clear()
	cenario_raiz = null
	vegetacao = null
	jogo = null
	construcao = ConstrucaoScript.new()
	selecionada = -1
	busy = false
	partida_encerrada = false
	# A trilha era filha deste nó e foi junto com o resto: o ponteiro não pode continuar aqui, e a
	# próxima partida monta o tocador novo em _setup_musica.
	_musica = null
	_musica_tecnologias = -1
	_era_por_tecnologia.clear()
	eventos_vistos = 0
	tutorial = {}
	_fim_estado = {}
	_escala_barras = 0.0
	_previa_chave = ""
	_linha_chave = ""
	_fronteira_digital = ""
	_nevoa_digital = ""
	_cenario_digital = ""
	_recomeco_armado_em = 0.0
	_letra_de_comando = 0
	_letra_de_comando_desde = 0.0
	_pan_pela_letra = false
	_lista_veio_do_menu = false
	_partida_nova_do_titulo = false


func _update_hud() -> void:
	if hud == null:
		return
	var sel := {}
	if selecionada >= 0:
		sel = jogo.unidade_por_id(selecionada)
	hud.atualizar(jogo, sel)
	# O botão do turno é o único controle que gasta o turno inteiro: ele diz de antemão
	# quantas unidades do jogador ainda esperam ordem, senão a unidade parada só aparece
	# depois do clique e custa uma rodada inteira.
	hud.mostrar_pendentes(_unidades_sem_ordem())
	_atualizar_tutorial()
	# O cartão da unidade sai do hud.atualizar, numa chamada só: a cena não repete
	# mostrar_unidade depois, senão a segunda chamada apagaria o veredito que a primeira
	# calculou (era assim que o Parar e o motivo do Fundar ficavam dependendo de quem chegou
	# por último).
	_atualizar_painel_cidade()
	_atualizar_painel_casa()
	_atualizar_tela_tecnologia()
	_atualizar_tela_diplomacia()
	# A tela de escolhas mostra saldo de cultura e a era do dono: o turno muda os dois, e com
	# ela aberta o número tem de acompanhar em vez de ficar no valor do clique que a abriu.
	_atualizar_tela_escolhas()
	_atualizar_fronteira()
	_previa_chave = ""


# ------------------------------------------------------------------ tutorial e vitória

# O tutorial não pede evento à mão em cada caminho do jogo morto: ele lê o estado que a
# partida já mostra (unidade selecionada, cidade fundada, painel aberto, fila escolhida,
# turno virando) e conta o passo quando a ação do passo aconteceu de verdade.
func _evento_do_tutorial() -> String:
	if tutorial.is_empty():
		return ""
	var chave: String = TutorialScript.chave_atual(tutorial)
	if chave == "":
		return ""
	match chave:
		TutorialScript.SELECIONAR_COLONO:
			if selecionada >= 0:
				return chave
		TutorialScript.FUNDAR:
			if _contar_dono(jogo.cidades, DONO_HUMANO) > 0:
				return chave
		TutorialScript.ABRIR_CIDADE:
			if hud != null and hud.cidade_em_exibicao() >= 0:
				return chave
		TutorialScript.ESCOLHER_PRODUCAO:
			for c in jogo.cidades:
				if int(c.get("dono", -1)) == DONO_HUMANO and String(c.get("fila", "")) != "":
					return chave
		TutorialScript.VIRAR_TURNO:
			if int(jogo.turno) > 1:
				return chave
	return ""


func _contar_dono(lista: Array, dono: int) -> int:
	var total := 0
	for bruta in lista:
		if not (bruta is Dictionary):
			continue
		if int(bruta.get("dono", -1)) == dono:
			total += 1
	return total


func _atualizar_tutorial() -> void:
	if hud == null:
		return
	if tutorial.is_empty():
		tutorial = TutorialScript.inicial()
	var evento := _evento_do_tutorial()
	if evento != "":
		tutorial = TutorialScript.avancar(tutorial, evento)
	if TutorialScript.concluido(tutorial):
		# Tutorial cumprido: o mesmo cartão passa a mostrar o caminho da vitória.
		hud.mostrar_meta(jogo.resumo_de_vitoria())
	else:
		hud.mostrar_tutorial({
			"titulo": TutorialScript.titulo(tutorial),
			"texto": TutorialScript.texto(tutorial),
			"progresso": TutorialScript.progresso(tutorial),
		})


func _publicar_avisos() -> void:
	if hud == null:
		return
	while eventos_vistos < jogo.eventos.size():
		var e: Dictionary = jogo.eventos[eventos_vistos]
		# 05/12/2026: o dono não quer saber do crescimento da cidade do outro nem do clique que
		# caiu fora. A régua mora em scripts/sim/eventos.gd, uma função pura com prova própria;
		# aqui só se pergunta se o fato é do império dele ou do mundo. A regra antiga, que só
		# barrava o tipo "rival", deixava passar tudo o mais.
		if EventosScript.interessa(e, DONO_HUMANO):
			_avisar_do_evento(e)
		eventos_vistos += 1


func _avisar_do_evento(e: Dictionary) -> void:
	# O aviso herda a casa do evento quando a simulação a mandou junto: é ela que faz o cartão
	# levar a câmera ao lugar quando o jogador clica nele (ressalva 7 do dono). Evento sem casa
	# continua sendo aviso de leitura, como era antes, e o clique esquerdo segue sem fazer nada.
	var casa := _casa_do_evento(e)
	if casa.x >= 0 and casa.y >= 0:
		hud.avisar_em(String(e.texto), casa)
		return
	hud.avisar(String(e.texto))


func _casa_do_evento(e: Dictionary) -> Vector2i:
	# A casa viaja em duas chaves inteiras porque o evento é gravado junto do estado. Combate,
	# cidade fundada, obra, colheita e fronteira sabem onde aconteceram; pesquisa e política não
	# têm lugar no mapa.
	if not e.has("casa_x") or not e.has("casa_y"):
		return Vector2i(-1, -1)
	return Vector2i(int(e.casa_x), int(e.casa_y))


# ------------------------------------------------------------------ painel da cidade

func _cidade_em_foco() -> int:
	# Manda a cidade do tile da unidade selecionada; sem ela, vale a cidade sob o cursor.
	if selecionada >= 0:
		var u: Dictionary = jogo.unidade_por_id(selecionada)
		if not u.is_empty():
			var na_unidade: Dictionary = jogo.cidade_no_tile(u.tile)
			if not na_unidade.is_empty():
				return int(na_unidade.id)
	if grid != null and grid.has_tile(hovered):
		var no_cursor: Dictionary = jogo.cidade_no_tile(hovered)
		if not no_cursor.is_empty():
			return int(no_cursor.id)
	return -1


func _alternar_cidade() -> void:
	if hud == null:
		return
	var aberto: int = hud.cidade_em_exibicao()
	var id := _cidade_em_foco()
	if aberto >= 0:
		# C com outra cidade em foco troca o painel em vez de fechar; com a mesma
		# cidade em foco, fecha como antes.
		if id >= 0 and id != aberto:
			var trocado: Dictionary = jogo.cidade_detalhe(id)
			if not trocado.is_empty():
				hud.mostrar_cidade(trocado)
				return
		hud.esconder_cidade()
		return
	if id < 0:
		# C sem cidade em foco respondia calado, e a dica da barra diz que C abre a cidade.
		hud.avisar("Nenhuma cidade em foco: clique na cidade para abrir o painel.", COR_ESPERA)
		return
	var detalhe: Dictionary = jogo.cidade_detalhe(id)
	if detalhe.is_empty():
		# Cidade em foco que não entrega detalhe deixava o C calado: o painel não abre
		# e o jogador não sabe se a tecla falhou ou se a cidade sumiu.
		hud.avisar("A cidade não abriu o painel: clique nela de novo.", COR_RECUSA)
		return
	hud.mostrar_cidade(detalhe)


func _atualizar_painel_cidade() -> void:
	# Repinta só quando o painel está aberto, para não consultar a simulação à toa.
	if hud == null:
		return
	var id: int = hud.cidade_em_exibicao()
	if id < 0:
		return
	# Com o renomeio aberto o painel não é redesenhado: redesenhar fecharia o campo e
	# apagaria o nome que o jogador está digitando.
	if hud.has_method("renomeando") and hud.renomeando():
		return
	var detalhe: Dictionary = jogo.cidade_detalhe(id)
	if detalhe.is_empty():
		hud.esconder_cidade()
		return
	hud.mostrar_cidade(detalhe)


# ------------------------------------------------------------------ painel da casa

func _alternar_casa() -> void:
	# I abre e fecha o painel da casa sob o ponteiro, no mesmo padrão dos outros painéis.
	if hud == null:
		return
	if not grid.has_tile(hovered):
		if hud.casa_em_exibicao().x >= 0:
			hud.esconder_casa()
		else:
			hud.avisar("O painel da casa abre com o ponteiro sobre uma casa do mapa.",
				COR_ESPERA)
		return
	if hud.casa_em_exibicao() == hovered:
		hud.esconder_casa()
		return
	if not _casa_mostravel(hovered):
		# Casa que o jogador nunca viu não entrega terreno, rendimento nem dono: o painel
		# existe para ler o que já se descobriu, não para espiar o mapa coberto.
		hud.esconder_casa()
		hud.avisar("Essa casa ainda não foi explorada.", COR_ESPERA)
		return
	hud.mostrar_casa(jogo.dados_da_casa(hovered, DONO_HUMANO))


func _comprar_casa(cidade_id: int, alvo: Vector2i) -> void:
	# O botão do painel manda o comando pela simulação, como todo o resto da interface.
	var r: Dictionary = jogo.executar({"tipo": "comprar_tile", "cidade": cidade_id,
		"alvo": alvo, "jogador": DONO_HUMANO})
	if not bool(r.get("ok", false)):
		hud.avisar("Compra recusada: " + String(r.get("motivo", "")), COR_RECUSA)
		_tocar("ordem_recusada")
		hud.mostrar_casa(jogo.dados_da_casa(alvo, DONO_HUMANO))
		return
	_tocar("producao")
	_publicar_avisos()
	_update_hud()
	hud.mostrar_casa(jogo.dados_da_casa(alvo, DONO_HUMANO))


func _atualizar_painel_casa() -> void:
	# Repinta só com o painel aberto, e fecha se a casa saiu do mapa.
	if hud == null:
		return
	var casa: Vector2i = hud.casa_em_exibicao()
	if casa.x < 0:
		return
	hud.mostrar_casa(jogo.dados_da_casa(casa, DONO_HUMANO))


# ------------------------------------------------------------------ tela de tecnologia

func _alternar_tecnologia() -> void:
	# T é a única porta da tela: abre e fecha, e nunca deixa duas sobreposições
	# abertas, porque o HUD fecha a cidade ao abrir a tecnologia.
	if hud == null:
		return
	if hud.tecnologia_em_exibicao():
		_fechar_tecnologia()
		return
	_tec_confirmacao = ""
	hud.mostrar_tecnologia(_dados_da_tecnologia())


func _fechar_tecnologia() -> void:
	# Fechar apaga a confirmação pendente: o próximo clique começa a conversa do zero.
	_tec_confirmacao = ""
	if hud != null:
		hud.esconder_tecnologia()


func _abrir_tecnologia() -> void:
	# Porta única da tela: o botão do cartão de pesquisa e a tecla T fazem a mesma coisa.
	if hud == null or hud.tecnologia_em_exibicao():
		return
	_tec_confirmacao = ""
	hud.mostrar_tecnologia(_dados_da_tecnologia())


func _talvez_abrir_pesquisa() -> void:
	# Sem pesquisa escolhida o turno passa acumulando zero. A tela abre sozinha nesse caso,
	# no começo da partida e quando uma pesquisa termina sem próxima escolha.
	if hud == null or not _abertura_automatica:
		return
	if partida_encerrada:
		return
	if hud.tecnologia_em_exibicao() or hud.menu_em_exibicao() or hud.partida_nova_em_exibicao():
		return
	if hud.cidade_em_exibicao() >= 0 or hud.diplomacia_em_exibicao() or hud.casa_em_exibicao().x >= 0:
		return
	if String(jogo.estado_pesquisa(DONO_HUMANO).get("atual", "")) != "":
		return
	# Sem nenhuma tecnologia disponível não existe escolha a fazer: a tela não abriria com
	# nada clicável e o aviso seria mentira.
	if jogo.tecnologias_disponiveis(DONO_HUMANO).is_empty():
		return
	_tec_confirmacao = ""
	hud.mostrar_tecnologia(_dados_da_tecnologia())
	# A tela aberta é o recado. Até 05/12/2026 ela vinha com um cartão atrás dizendo "escolha
	# o que pesquisar: a escolha é sua", que é o que a própria tela já pede em letra grande no
	# meio do quadro. O cartão só servia para o turno 1 abrir com aviso empilhado.


func _atualizar_tela_tecnologia() -> void:
	# Repinta só com a tela aberta: fechada, nem consulta a simulação à toa.
	if hud == null:
		return
	if not hud.tecnologia_em_exibicao():
		_tec_confirmacao = ""
		return
	hud.mostrar_tecnologia(_dados_da_tecnologia())


func _dados_da_tecnologia() -> Dictionary:
	# Monta o que a tela desenha: eras na ordem do arquivo, um nó por tecnologia com o
	# estado e o motivo, e o cabeçalho com a pesquisa em andamento e os turnos que faltam.
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	var atual := String(estado.get("atual", ""))
	var acumulado := int(estado.get("acumulado", 0))
	var bruto_concluidas = estado.get("concluidas", [])
	var concluidas: Array = bruto_concluidas if bruto_concluidas is Array else []
	var tecno: Dictionary = jogo.tecnologias
	var eras: Array = TecnologiasScript.eras(tecno)
	var arvore: Dictionary = TecnologiasScript.arvore(tecno)
	var indice_alcance: int = eras.find(_era_de_alcance(eras, arvore, tecno, atual))

	var custo := 0
	var turnos := 0
	# O rendimento do turno serve para o cabeçalho e para cada nó: o nó escreve "Custo 22 ·
	# 5 turnos" com a mesma conta da prévia de produção.
	var ciencia := int(jogo.rendimento(DONO_HUMANO).get("ciencia", 0))
	if atual != "":
		custo = jogo.custo_pesquisa(atual)
		# Mesma conta da prévia de produção na simulação: falta dividida pelo
		# rendimento do turno, arredondada para cima e com piso de um turno.
		turnos = int(ceil(float(maxi(custo - acumulado, 0)) / float(maxi(ciencia, 1))))

	var lista: Array = []
	for posicao in range(eras.size()):
		var era := String(eras[posicao])
		var bruto_ids = arvore.get(era, [])
		var ids: Array = bruto_ids if bruto_ids is Array else []
		var nos: Array = []
		for bruto_id in ids:
			nos.append(_no_da_arvore(String(bruto_id), tecno, concluidas, atual,
				posicao <= indice_alcance))
		lista.append({"nome": TecnologiasScript.nome_da_era(era), "tecnologias": nos})

	return {
		"atual": {
			"id": atual,
			"nome": _nome_da_tecnologia(atual),
			"acumulado": acumulado,
			"custo": custo,
			"turnos": turnos,
		},
		"eras": lista,
		# Ciência por turno: o nó escreve o custo e o tempo que ele leva nesse ritmo.
		"ciencia": ciencia,
		# A lista do que o jogador pode escolher agora vem da simulação. A tela não recalcula
		# pré-requisito: ela só acende os nós que estão nesta lista.
		"disponiveis": jogo.tecnologias_disponiveis(DONO_HUMANO),
	}


func _nome_de_conteudo(id: String) -> String:
	# O nome bonito mora no arquivo de dados, com acento e preposição: "Estação
	# Ferroviária", "Escola de Escribas". O id é só o plano B, para id que ainda não
	# tem entrada em data/sim/.
	var bruto_ed: Variant = jogo.catalogo_edificios.get(id, {})
	if bruto_ed is Dictionary:
		var edif: Dictionary = bruto_ed
		if edif.has("nome"):
			return String(edif["nome"])
	var bruto_un: Variant = jogo.catalogo_unidades.get(id, {})
	if bruto_un is Dictionary:
		var unid: Dictionary = bruto_un
		if unid.has("nome"):
			return String(unid["nome"])
	var limpo := id.replace("_", " ")
	return limpo.substr(0, 1).to_upper() + limpo.substr(1)


func _lista_em_portugues(itens: Array) -> String:
	# Ids do arquivo de dados viram texto de tela, com o nome do arquivo quando existe,
	# porque o jogador lê "Celeiro, Colono" e não "celeiro, colono".
	var partes: Array = []
	for bruto in itens:
		var id := String(bruto).strip_edges()
		if id == "":
			continue
		partes.append(_nome_de_conteudo(id))
	return ", ".join(partes)


func _era_de_alcance(eras: Array, arvore: Dictionary, tecno: Dictionary, atual: String) -> String:
	# A era do alcance é a da pesquisa em andamento, e as colunas seguintes ficam
	# apagadas. Sem pesquisa, vale a primeira era que ainda tem tecnologia disponível,
	# para o jogador nunca abrir a tela sem nenhum nó aceso.
	if atual != "":
		var bruto_no = tecno.get(atual, {})
		if bruto_no is Dictionary:
			var era_do_no := String(bruto_no.get("era", ""))
			if era_do_no != "":
				return era_do_no
	var disponiveis: Array = jogo.disponiveis(DONO_HUMANO)
	for bruta_era in eras:
		var era := String(bruta_era)
		var bruto_ids = arvore.get(era, [])
		var ids: Array = bruto_ids if bruto_ids is Array else []
		for bruto_id in ids:
			if disponiveis.has(String(bruto_id)):
				return era
	if eras.is_empty():
		return ""
	return String(eras[eras.size() - 1])


func _no_da_arvore(tec_id: String, tecno: Dictionary, concluidas: Array, atual: String,
		dentro_do_alcance: bool) -> Dictionary:
	# Um estado por nó, na ordem de leitura: concluída, em pesquisa, disponível,
	# bloqueada (com o que falta) e fora do alcance da era.
	var bruto_no = tecno.get(tec_id, {})
	var no: Dictionary = bruto_no if bruto_no is Dictionary else {}
	var estado := "disponivel"
	var detalhe := "Clique para pesquisar"
	if concluidas.has(tec_id):
		estado = "concluida"
		detalhe = "Concluída"
	elif tec_id == atual:
		estado = "em_pesquisa"
		detalhe = "Em pesquisa"
	elif TecnologiasScript.disponivel(tecno, tec_id, concluidas):
		if tec_id == _tec_confirmacao:
			estado = "confirmar"
			detalhe = "Clique de novo para confirmar"
	else:
		var faltando: Array = TecnologiasScript.requisitos_faltando(tecno, tec_id, concluidas)
		var nomes := _nomes_das_tecnologias(faltando)
		if dentro_do_alcance and nomes != "":
			estado = "bloqueada"
			detalhe = "Falta " + nomes
		else:
			estado = "fora_de_alcance"
			# Rótulo curto de propósito: no começo da partida 24 dos 30 nós estão fora da era,
			# e a frase inteira repetida em cada um virava parede de texto no painel.
			detalhe = "Outra era"
	var libera := ""
	var bruto_libera: Array = TecnologiasScript.destrava(tecno, tec_id)
	if not bruto_libera.is_empty():
		libera = "Libera: " + _lista_em_portugues(bruto_libera)
	return {
		"id": tec_id,
		"nome": String(no.get("nome", tec_id)),
		"custo": TecnologiasScript.custo_com_desconto(tecno, tec_id, concluidas),
		"estado": estado,
		"detalhe": detalhe,
		"libera": libera,
	}


func _nome_da_tecnologia(tec_id: String) -> String:
	if tec_id == "":
		return ""
	var bruto_no = jogo.tecnologias.get(tec_id, {})
	var no: Dictionary = bruto_no if bruto_no is Dictionary else {}
	return String(no.get("nome", tec_id))


func _nomes_das_tecnologias(ids: Array) -> String:
	var partes := PackedStringArray()
	for bruto_id in ids:
		var nome := _nome_da_tecnologia(String(bruto_id))
		if nome != "":
			partes.append(nome)
	return ", ".join(partes)


func _pedir_pesquisa(tec_id: String) -> void:
	# O clique é só um pedido: quem decide se a troca vale é a simulação. A cena
	# pergunta antes de zerar um acumulado que já rendeu.
	if hud == null:
		return
	if busy:
		# Clique no meio da animação não pode voltar calado.
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: a pesquisa não muda mais.", COR_RECUSA)
		return
	if tec_id == "" or not jogo.tecnologias.has(tec_id):
		hud.avisar("Essa tecnologia não existe na árvore do jogo.", COR_RECUSA)
		return
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	var atual := String(estado.get("atual", ""))
	var acumulado := int(estado.get("acumulado", 0))
	var bruto_concluidas = estado.get("concluidas", [])
	var concluidas: Array = bruto_concluidas if bruto_concluidas is Array else []
	var nome := _nome_da_tecnologia(tec_id)
	if concluidas.has(tec_id):
		_tec_confirmacao = ""
		_atualizar_tela_tecnologia()
		hud.avisar("%s já foi concluída." % nome, COR_ESPERA)
		return
	if tec_id == atual:
		_tec_confirmacao = ""
		_atualizar_tela_tecnologia()
		hud.avisar("%s já está em pesquisa." % nome, COR_ESPERA)
		return
	var faltando: Array = TecnologiasScript.requisitos_faltando(jogo.tecnologias, tec_id, concluidas)
	if not faltando.is_empty():
		_tec_confirmacao = ""
		_atualizar_tela_tecnologia()
		hud.avisar("Falta concluir %s para pesquisar %s." % [
			_nomes_das_tecnologias(faltando), nome], COR_RECUSA)
		return
	if acumulado > 0 and _tec_confirmacao != tec_id:
		# Primeiro clique com acumulado só pergunta; o segundo no mesmo nó troca. Trocar não
		# perde mais nada: o acumulado fica guardado no nó que sai e volta quando ele for
		# escolhido de novo. A pergunta continua porque a pesquisa do turno muda de lugar.
		_tec_confirmacao = tec_id
		_atualizar_tela_tecnologia()
		hud.avisar("Trocar para %s guarda os %d acumulados em %s: clique de novo para confirmar." % [
			nome, acumulado, _nome_da_tecnologia(atual)], COR_ESPERA)
		return
	_tec_confirmacao = ""
	# O que já estava guardado neste nó é o que a troca retoma; a mensagem diz o número para o
	# jogador ver que a ciência gasta antes não sumiu.
	var retomado: int = int(jogo.progresso_pesquisa(tec_id, DONO_HUMANO))
	var resposta: Dictionary = jogo.executar({
		"tipo": "pesquisar", "tecnologia": tec_id, "jogador": DONO_HUMANO})
	if not bool(resposta.get("ok", false)):
		var motivo := String(resposta.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não permitiu"
		_atualizar_tela_tecnologia()
		hud.avisar("Pesquisa recusada: " + motivo, COR_RECUSA)
		_tocar("ordem_recusada")
		return
	_tocar("pesquisa")
	_sincronizar_pecas()
	if retomado > 0:
		hud.avisar("Pesquisa agora é %s, retomando %d acumulados." % [nome, retomado])
	else:
		hud.avisar("Pesquisa agora é %s." % nome)
	# A escolha feita fecha a tela: o cartão de pesquisa passa a mostrar o que foi
	# escolhido, e o próximo turno acumula nessa tecnologia.
	_update_hud()
	_fechar_tecnologia()


# Cancelar para de investir sem perder o que já rendeu: a ciência acumulada fica guardada no nó,
# e a próxima escolha daquela tecnologia retoma de onde parou. A tela não fecha, porque o jogador
# normalmente cancela para escolher outra na mesma visita.
func _cancelar_pesquisa() -> void:
	if hud == null:
		return
	if busy:
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: a pesquisa não muda mais.", COR_RECUSA)
		return
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	var atual := String(estado.get("atual", ""))
	if atual == "":
		hud.avisar("Nenhuma pesquisa em andamento para cancelar.", COR_ESPERA)
		return
	var guardado := int(estado.get("acumulado", 0))
	var resposta: Dictionary = jogo.executar({
		"tipo": "cancelar_pesquisa", "jogador": DONO_HUMANO})
	if not bool(resposta.get("ok", false)):
		var motivo := String(resposta.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não permitiu"
		_atualizar_tela_tecnologia()
		hud.avisar("Cancelamento recusado: " + motivo, COR_RECUSA)
		_tocar("ordem_recusada")
		return
	_tec_confirmacao = ""
	_tocar("ordem_recusada")
	_sincronizar_pecas()
	# O número é o que foi guardado: é ele que volta quando o jogador escolher o nó de novo.
	if guardado > 0:
		hud.avisar("Pesquisa cancelada. Os %d acumulados ficam guardados em %s." % [
			guardado, _nome_da_tecnologia(atual)])
	else:
		hud.avisar("Pesquisa cancelada. Nada estava acumulado em %s ainda." % [
			_nome_da_tecnologia(atual)])
	_update_hud()
	_atualizar_tela_tecnologia()


func _abrir_renomeio() -> void:
	# Porta de teclado do mesmo campo que o botão do painel abre. Sem cidade em painel, abre
	# o painel da cidade em foco em vez de responder nada.
	if hud == null:
		return
	if hud.cidade_em_exibicao() < 0:
		var id := _cidade_em_foco()
		if id < 0:
			hud.avisar("Clique numa cidade e abra o painel para renomear.", COR_ESPERA)
			return
		var detalhe: Dictionary = jogo.cidade_detalhe(id)
		if detalhe.is_empty():
			hud.avisar("A cidade não abriu o painel: clique nela de novo.", COR_RECUSA)
			return
		hud.mostrar_cidade(detalhe)
	var cidade_id: int = hud.cidade_em_exibicao()
	var cidade: Dictionary = jogo.cidade_por_id(cidade_id)
	if cidade.is_empty():
		return
	hud.abrir_renomeio(String(cidade.get("nome", "")))


func _renomear(cidade_id: int, nome: String) -> void:
	# O HUD manda o texto cru; quem diz se o nome vale é a simulação, com as mesmas regras
	# de qualquer outra ordem.
	if hud == null:
		return
	if partida_encerrada:
		hud.recusar_renomeio("A partida acabou: o nome não muda mais.")
		return
	var r: Dictionary = jogo.executar({"tipo": "renomear", "jogador": DONO_HUMANO,
		"cidade": cidade_id, "nome": nome})
	if not bool(r.get("ok", false)):
		var motivo := String(r.get("motivo", "")).strip_edges()
		if motivo == "":
			motivo = "a simulação não aceitou o nome"
		# A recusa fica na linha do painel e o campo continua aberto com o que foi digitado.
		hud.recusar_renomeio("Nome recusado: " + motivo)
		return
	var cidade: Dictionary = jogo.cidade_por_id(cidade_id)
	if not cidade.is_empty():
		# O nome que fica na tela é o que a simulação guardou (ela apara os espaços das
		# pontas): ler de volta evita mostrar um nome diferente do salvo.
		var guardado := String(cidade.get("nome", ""))
		hud.fechar_renomeio()
		hud.mostrar_cidade(jogo.cidade_detalhe(cidade_id))
		hud.avisar("A cidade agora se chama %s." % guardado)
	_publicar_avisos()
	_update_hud()


func _parar_unidade(unidade_id: int) -> void:
	# Parar a rota é uma ordem como as outras: o HUD pede, a simulação decide.
	if hud == null:
		return
	if busy:
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: a rota não muda mais.", COR_RECUSA)
		return
	var r: Dictionary = jogo.executar({"tipo": "parar", "unidade": unidade_id})
	if not bool(r.get("ok", false)):
		var motivo := String(r.get("motivo", "")).strip_edges()
		if motivo == "":
			motivo = "a simulação não parou a rota"
		hud.avisar("Parar recusado: " + motivo, COR_RECUSA)
		return
	_limpar_linha_rota()
	_publicar_avisos()
	_update_hud()
	hud.avisar("Rota cancelada: a unidade fica onde está.")


func _acao_da_unidade(id: String) -> void:
	# Ordens do cartão: construir, fortificar, dormir, despertar, explorar e desbandar. A
	# simulação julga o resto; aqui só se recusa cedo quando a partida já acabou ou o turno
	# está rodando, e se avisa o motivo devolvido em vez de não acontecer nada.
	if hud == null or jogo == null:
		return
	if busy:
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: a unidade não recebe mais ordens.", COR_RECUSA)
		return
	var unidade_id: int = int(hud.unidade_do_cartao())
	if unidade_id < 0:
		return
	# Desbandar apaga a peça e não tem desfazer: o primeiro clique arma, o segundo executa, e
	# trocar de unidade desarma. O aviso é a única confirmação porque a peça está na tela.
	if id == "desbandar":
		if _desbandar_armado != unidade_id:
			_desbandar_armado = unidade_id
			hud.avisar("Remover de novo para tirar a unidade do mapa.", COR_ESPERA)
			return
		_desbandar_armado = -1
	else:
		_desbandar_armado = -1
	var comando := {"tipo": id, "unidade": unidade_id, "jogador": DONO_HUMANO}
	# Construir leva o id da melhoria que o cartão julgou possível: a cena não escolhe a obra
	# por conta própria, senão a tela e a simulação teriam duas opiniões sobre a mesma casa.
	if id == "melhorar":
		var melhoria: String = hud.melhoria_do_cartao()
		if melhoria == "":
			hud.avisar("Nenhuma melhoria cabe na casa deste trabalhador.", COR_RECUSA)
			return
		comando["melhoria"] = melhoria
	var r: Dictionary = jogo.executar(comando)
	if not bool(r.get("ok", false)):
		var motivo := String(r.get("motivo", "")).strip_edges()
		if motivo == "":
			motivo = "a simulação não aceitou a ordem"
		hud.avisar("Ordem recusada: " + _motivo_em_portugues(motivo), COR_RECUSA)
		_tocar("ordem_recusada")
		return
	_tocar("clique")
	# Desbandar tira a peça do mapa: o cartão que a mostrava não pode continuar aberto.
	if id == "desbandar":
		selecionada = -1
		_limpar_linha_rota()
	# Construir apaga a rota da unidade na simulação: a linha desenhada não pode ficar para trás
	# prometendo um caminho que a obra já cancelou.
	elif id == "melhorar":
		_limpar_linha_rota()
	_publicar_avisos()
	_sincronizar_pecas()
	_update_hud()
	_verificar_fim()


func _ordem_do_cartao(id: String) -> void:
	# Atalho de teclado das ordens de postura: a letra faz o mesmo caminho do botão.
	_acao_da_unidade(id)


func _promover_unidade(unidade_id: int, promocao: String) -> void:
	# A promoção escolhida na lista do cartão. A simulação volta a julgar o XP e o preço: a
	# lista já nasceu filtrada, mas quem manda no gasto é a regra, não a tela.
	if hud == null or jogo == null or promocao == "":
		return
	if busy:
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: a unidade não recebe mais ordens.", COR_RECUSA)
		return
	var r: Dictionary = jogo.executar({
		"tipo": "promover", "unidade": unidade_id, "promocao": promocao, "jogador": DONO_HUMANO,
	})
	if not bool(r.get("ok", false)):
		var motivo := String(r.get("motivo", "")).strip_edges()
		if motivo == "":
			motivo = "a simulação não aceitou a ordem"
		hud.avisar("Promoção recusada: " + _motivo_em_portugues(motivo), COR_RECUSA)
		_tocar("ordem_recusada")
		return
	_tocar("clique")
	_publicar_avisos()
	_sincronizar_pecas()
	_update_hud()
	_verificar_fim()


func _alternar_grade_de_leitura() -> void:
	# G liga e desliga a malha de linhas do hex_grid. O estado mora no próprio grid, então
	# recomeçar a partida não deixa a tecla fora de sincronia: a grade nova nasce desligada
	# e a primeira G liga. O aviso diz em que estado ficou, porque a diferença na tela é
	# discreta e a tecla não tem botão.
	if grid == null:
		return
	var ligada: bool = not bool(grid.mostrar_linhas)
	grid.definir_linhas(ligada)
	if hud != null:
		hud.avisar("Grade ligada" if ligada else "Grade desligada", COR_ESPERA)


func _parar_selecionada() -> void:
	# P e o botão do cartão pedem a mesma coisa: parar a rota da unidade selecionada.
	if hud == null:
		return
	if selecionada < 0:
		hud.avisar("Selecione a unidade que deve parar.", COR_ESPERA)
		return
	if jogo.rota_da_unidade(selecionada).is_empty():
		hud.avisar("A unidade selecionada não tem rota marcada.", COR_ESPERA)
		return
	_parar_unidade(selecionada)


# ------------------------------------------------------------------ tela de diplomacia

func _alternar_diplomacia() -> void:
	# D é a única porta da tela. Com a partida encerrada ela ainda abre, porque ler a
	# relação final faz sentido, mas cada ação avisa que o jogo acabou.
	if hud == null:
		return
	if hud.diplomacia_em_exibicao():
		_fechar_diplomacia()
		return
	# Sem encontro não há com quem negociar: a tela fica fechada e o aviso não entrega nome
	# nem título de quem o jogador ainda não viu.
	if not jogo.conhece(jogo.DONO_RIVAL):
		hud.avisar("O outro povo ainda não apareceu: explore o mapa.", COR_RECUSA)
		return
	hud.mostrar_diplomacia(_dados_da_diplomacia())


func _fechar_diplomacia() -> void:
	if hud != null:
		hud.esconder_diplomacia()


func _atualizar_tela_diplomacia() -> void:
	# Repinta só com a tela aberta: fechada, nem consulta a simulação à toa.
	if hud == null:
		return
	if not hud.diplomacia_em_exibicao():
		return
	hud.mostrar_diplomacia(_dados_da_diplomacia())


func _dados_da_diplomacia() -> Dictionary:
	# A simulação já entrega a tela pronta: nome, título, opinião com faixa, motivos
	# com turno e frase, promessa, tratado e a permissão de cada uma das seis ações.
	var visao: Dictionary = jogo.visao_diplomacia()
	# A placa do líder é a única coisa da tela que não vem da visão da relação: a identidade
	# do outro povo (cor, adorno, silhueta, emblema e o retrato) mora no contrato de líderes e
	# viaja junto para a HUD desenhar quem fala, do mesmo jeito que a escolha de partida faz.
	visao["lider"] = _identidade_do_lider(jogo.lider())
	# O espelho do dossiê: a placa do seu lado leva a mesma ficha filtrada, tirada do líder do
	# jogador e não do outro povo. A tela passa a mostrar as duas caras da conversa, e o segredo
	# do rival continua fora das duas porque as duas passam pelo mesmo filtro.
	visao["lider_jogador"] = _identidade_do_lider(jogo.lider_do_jogador())
	if not bool(visao.get("ok", false)):
		return {
			"nome": "Rival", "titulo": "", "opiniao": 50, "faixa": "neutro",
			"motivos": [], "promessa": {}, "promessa_proposta": "", "segredo": "",
			"segredo_revelado": false, "tratado_ativo": false, "tratado_desde": 0,
			"trava_ate": 0, "guerra": false, "turno": int(jogo.turno), "acoes": {},
			"lider": visao["lider"], "lider_jogador": visao["lider_jogador"],
		}
	return visao


func _identidade_do_lider(lider: Dictionary) -> Dictionary:
	# Só os sete campos que o retrato e o texto do dossiê usam. Copiar o líder inteiro levaria
	# eixos, promessa e segredo para dentro da HUD, e o segredo do outro povo não pode chegar
	# na tela antes de ser revelado. `genero` entra porque o dossiê fala do líder em terceira
	# pessoa e a Rainha Hatshepsut não é "ele".
	return {
		"id": String(lider.get("id", "")),
		"nome": String(lider.get("nome", "")),
		"genero": String(lider.get("genero", "m")),
		"cor": String(lider.get("cor", "")),
		"emblema": String(lider.get("emblema", "")),
		"adorno": String(lider.get("adorno", "")),
		"silhueta": String(lider.get("silhueta", "")),
	}


# ------------------------------------------------------------------ tela de escolhas do governo

# Política e doutrina usam a mesma placa do HUD, em dois modos. A placa é do HUD porque é ele o
# dono do texto e do desenho; aqui ficam a tecla, o pedido à simulação e o repintar depois.

func _alternar_politicas() -> void:
	if hud == null:
		return
	if hud.escolhas_abertas() and hud.modo_das_escolhas() == "politicas":
		_fechar_escolhas()
		return
	# A placa cobre a tela inteira, então os painéis de baixo saem antes: deixar o da cidade
	# aberto atrás dela faria o jogador fechar duas coisas com um Esc.
	if hud.cidade_em_exibicao() >= 0:
		hud.esconder_cidade()
	if hud.casa_em_exibicao().x >= 0:
		hud.esconder_casa()
	hud.abrir_escolhas("politicas", jogo.catalogo_de_politicas(DONO_HUMANO))


func _alternar_doutrinas() -> void:
	if hud == null:
		return
	if hud.escolhas_abertas() and hud.modo_das_escolhas() == "doutrinas":
		_fechar_escolhas()
		return
	if hud.cidade_em_exibicao() >= 0:
		hud.esconder_cidade()
	if hud.casa_em_exibicao().x >= 0:
		hud.esconder_casa()
	hud.abrir_escolhas("doutrinas", jogo.catalogo_de_doutrinas(DONO_HUMANO))


func _fechar_escolhas() -> void:
	if hud != null:
		hud.fechar_escolhas()


func _alternar_pessoas() -> void:
	# A terceira lista da mesma placa: as grandes pessoas na mão. Ela não tem custo e a recusa
	# vem da simulação, então o caminho é o mesmo das outras duas, do aviso ao repintar.
	if hud == null:
		return
	if hud.escolhas_abertas() and hud.modo_das_escolhas() == "pessoas":
		_fechar_escolhas()
		return
	if hud.cidade_em_exibicao() >= 0:
		hud.esconder_cidade()
	if hud.casa_em_exibicao().x >= 0:
		hud.esconder_casa()
	hud.abrir_escolhas("pessoas", jogo.catalogo_de_pessoas(DONO_HUMANO))


func _atualizar_tela_escolhas() -> void:
	# Repinta só com a tela aberta, como as outras: fechada, nem consulta a simulação à toa.
	if hud == null or not hud.escolhas_abertas():
		return
	match hud.modo_das_escolhas():
		"doutrinas":
			hud.atualizar_escolhas(jogo.catalogo_de_doutrinas(DONO_HUMANO))
		"pessoas":
			hud.atualizar_escolhas(jogo.catalogo_de_pessoas(DONO_HUMANO))
		_:
			hud.atualizar_escolhas(jogo.catalogo_de_politicas(DONO_HUMANO))


func _escolher_do_governo(id: String) -> void:
	# A placa manda só o id escolhido; o modo aberto diz se ele é política, doutrina ou grande
	# pessoa. O id vazio é o botão Fechar da própria placa.
	if hud == null:
		return
	if id == "":
		_fechar_escolhas()
		return
	if busy:
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: o governo não recebe mais escolhas.", COR_RECUSA)
		return
	var pedido := {"jogador": DONO_HUMANO}
	match hud.modo_das_escolhas():
		"doutrinas":
			pedido["tipo"] = "escolher_doutrina"
			pedido["doutrina"] = id
		"pessoas":
			pedido["tipo"] = "usar_grande_pessoa"
			pedido["pessoa"] = id
		_:
			pedido["tipo"] = "adotar_politica"
			pedido["politica"] = id
	var r: Dictionary = jogo.executar(pedido)
	if not bool(r.get("ok", false)):
		# O motivo do módulo é texto de máquina; `motivo_jogador` é a mesma recusa em português
		# acentuado, escrita do lado da simulação junto da tabela de motivos.
		var motivo := String(r.get("motivo_jogador", r.get("motivo", ""))).strip_edges()
		if motivo == "":
			motivo = "a simulação não aceitou a escolha"
		hud.avisar("Escolha recusada: " + motivo, COR_RECUSA)
		_tocar("ordem_recusada")
		# A lista repinta mesmo na recusa: o motivo aparece e o saldo pode ter mudado por fora.
		_atualizar_tela_escolhas()
		return
	_tocar("clique")
	_publicar_avisos()
	_update_hud()
	_verificar_fim()
	_atualizar_tela_escolhas()


func _pedir_diplomacia(acao: String) -> void:
	if hud == null:
		return
	if acao == "":
		# O botão Fechar da tela entra por aqui, com ação vazia.
		_fechar_diplomacia()
		return
	if busy:
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		hud.avisar("A partida acabou: a diplomacia não muda mais nada.", COR_RECUSA)
		return
	var res: Dictionary = jogo.executar_diplomacia(acao)
	if not bool(res.get("ok", false)):
		var motivo := String(res.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não disse o motivo"
		hud.avisar("Diplomacia recusada: " + motivo, COR_RECUSA)
		_atualizar_tela_diplomacia()
		return
	# Ouro, tratado, guerra e a memória mudam o cabeçalho e a própria tela: repinta os dois.
	_publicar_avisos()
	_update_hud()


func _produzir(cidade_id: int, item: String) -> void:
	var res: Dictionary = jogo.executar({"tipo": "produzir", "cidade": cidade_id, "item": item})
	if not bool(res.get("ok", false)):
		var motivo := String(res.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não disse o motivo"
		hud.avisar("Produção recusada: " + motivo, COR_RECUSA)
		_tocar("ordem_recusada")
	else:
		_tocar("producao")
	_publicar_avisos()
	_update_hud()


func _cancelar(cidade_id: int) -> void:
	# Desistir da fila pelo botão do painel. O aviso de perda do acumulado está no
	# rodapé do painel antes do clique.
	var res: Dictionary = jogo.executar({"tipo": "cancelar", "cidade": cidade_id})
	if not bool(res.get("ok", false)):
		var motivo := String(res.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não disse o motivo"
		hud.avisar("Cancelamento recusado: " + motivo, COR_RECUSA)
	else:
		hud.avisar("Produção cancelada, o acumulado foi perdido.", COR_ESPERA)
	_publicar_avisos()
	_update_hud()


# ------------------------------------------------------------------ entrada

func _process(delta: float) -> void:
	if _no_titulo:
		# Tela de título: não existe partida para atualizar, só a câmera derivando devagar.
		_deriva_da_abertura(delta)
		return
	if salvamentos != null and salvamentos.aberto():
		# Lista de salvamentos aberta: o mapa fica parado. Sem esta saída, as setas que
		# escolhem a linha também andariam a câmera atrás da cortina.
		return
	_update_hover()
	_atualizar_linha_rota()
	_atualizar_previa()
	_ajustar_barras()
	_desenhar_placas()
	_desenhar_rotulos_da_rota()
	_atualizar_letra_de_comando()
	_handle_camera(delta)
	_atualizar_minimapa()
	_pulsar_marcas_de_cidade()
	_desarmar_turno_vencido()
	# A câmera e o desarme do turno são chamados uma vez por quadro. O commit que trouxe o
	# minimapa repetiu as duas chamadas aqui embaixo; com as duas, a seta andava o dobro do
	# que a fórmula pede e o desarme do botão do turno rodava duas vezes no mesmo quadro.
	# Frente 12 do doc 100: o pan por WASD e setas entrou junto com esta limpeza.


func _apertar_letra_de_comando(codigo: Key) -> void:
	# A e D fazem duas coisas: no toque são comando (A ataca, D abre a diplomacia), e
	# seguidas viram pan do mapa. O comando só dispara no soltar, para o mesmo aperto não
	# atacar e sair andando. W, S e as setas não têm essa dúvida e andam direto.
	_letra_de_comando = codigo
	_letra_de_comando_desde = Time.get_ticks_msec() / 1000.0
	_pan_pela_letra = false


func _soltar_letra_de_comando() -> void:
	# Soltar antes do limiar é toque: executa o comando. Depois do limiar a letra já era pan,
	# e soltar não dispara nada. Zera o estado antes de agir, para o comando que abre painel
	# não deixar a letra presa.
	# Se um campo de texto está com o foco (renomear cidade, busca, nome de save), a letra
	# é digitação e o toque não vira comando. Painel aberto sem campo ativo não bloqueia:
	# D continua trocando de tela, como antes da frente 12.
	var letra: int = _letra_de_comando
	var era_pan: bool = _pan_pela_letra
	_letra_de_comando = 0
	_letra_de_comando_desde = 0.0
	_pan_pela_letra = false
	if letra == 0 or era_pan:
		return
	if _campo_de_texto_tem_foco():
		return
	if letra == KEY_A:
		_atacar_pelo_cartao()
	elif letra == KEY_D:
		_alternar_diplomacia()


func _atualizar_letra_de_comando() -> void:
	# Duas saídas além do soltar normal: se um painel consumir o evento de soltar, o estado
	# do teclado ainda diz que a tecla subiu e o toque é resolvido aqui; se um campo de texto
	# ganhar o foco com a letra ainda apertada, o estado é cancelado para não virar pan nem
	# comando. Painel sem campo de texto não cancela: o D continua abrindo a diplomacia.
	if _letra_de_comando == 0:
		return
	if not Input.is_key_pressed(_letra_de_comando):
		_soltar_letra_de_comando()
		return
	if _campo_de_texto_tem_foco():
		_letra_de_comando = 0
		_letra_de_comando_desde = 0.0
		_pan_pela_letra = false
		return
	if _pan_pela_letra:
		return
	if Time.get_ticks_msec() / 1000.0 - _letra_de_comando_desde >= ESPERA_DO_PAN:
		_pan_pela_letra = true


func _handle_camera(delta: float) -> void:
	if rig == null:
		return
	var speed: float = 0.018 * rig.distance * delta * 60.0
	var move := Vector3.ZERO
	# O mapa anda pelas setas, pelo WASD e pelo arrasto do meio. Na frente 12 o dono pediu o
	# WASD de volta: W e S andam direto; A e D andam quando seguradas além de ESPERA_DO_PAN e
	# no toque continuam sendo Atacar e Diplomacia. Ver `_apertar_letra_de_comando`.
	# As setas têm dois donos: dentro de um painel elas escolhem item, linha ou nó, e fora dele
	# andam o mapa. Sem esta guarda, apertar Direita no grafo de pesquisa movia o cursor e a
	# câmera juntos, e o mapa andava atrás do painel. O painel aberto é a regra, e não o foco do
	# teclado, porque o foco some sozinho quando a linha é recriada e a câmera voltaria a andar
	# por baixo do que o jogador está lendo. O WASD segue a mesma guarda.
	if not _painel_usa_as_setas():
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
			move.z -= 1.0
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
			move.z += 1.0
		if Input.is_key_pressed(KEY_LEFT):
			move.x -= 1.0
		if Input.is_key_pressed(KEY_RIGHT):
			move.x += 1.0
		if _pan_pela_letra and _letra_de_comando == KEY_A:
			move.x -= 1.0
		if _pan_pela_letra and _letra_de_comando == KEY_D:
			move.x += 1.0
	if move != Vector3.ZERO:
		rig.target += move.normalized() * speed * 60.0 * delta
		rig.clamp_target()


func _atualizar_minimapa() -> void:
	# O minimapa é do HUD, mas quem sabe qual é a partida e o que a câmera enxerga é este
	# arquivo. A ligação é refeita quando a partida troca: R, painel do fim e carregar save
	# criam outro objeto de jogo, e o minimapa guardava o antigo.
	if hud == null or hud.minimapa == null or jogo == null:
		return
	var mapa_pequeno = hud.minimapa
	if not mapa_pequeno.esta_pronto() or _jogo_do_minimapa != jogo:
		mapa_pequeno.configurar(jogo)
		_jogo_do_minimapa = jogo
		if not mapa_pequeno.pedido_de_centro.is_connected(_ao_pedir_centro):
			mapa_pequeno.pedido_de_centro.connect(_ao_pedir_centro)
	# Depois de a partida estar configurada, o minimapa recebe o interruptor da névoa: é o caso da
	# partida nova que nasce com o modo de teste ligado.
	_aplicar_nevoa_no_minimapa()
	mapa_pequeno.atualizar()
	_atualizar_vista_do_minimapa(mapa_pequeno)


func _aplicar_nevoa_no_minimapa() -> void:
	# O minimapa desenha a névoa dele por conta própria e não sabe do modo de teste que desliga a
	# camada no mapa 3D: quem guarda esse estado é este arquivo. A chamada sai daqui, de um lugar
	# só, para nenhum ponto que mexa em sem_nevoa ficar sem avisar o minimapa.
	# A API do minimapa pode não existir ainda (ela vem de outro arquivo): sem os métodos, a
	# captura e o autoteste seguem como antes, sem erro nenhum.
	if hud == null or hud.minimapa == null:
		return
	var mapa_pequeno = hud.minimapa
	if mapa_pequeno.has_method("definir_sem_nevoa"):
		mapa_pequeno.definir_sem_nevoa(sem_nevoa)


func _atualizar_vista_do_minimapa(mapa_pequeno) -> void:
	# O retângulo da vista sai dos quatro cantos da tela projetados no chão, pela mesma
	# receita do clique: sem isso o minimapa seria um desenho parado sem dizer onde o jogador
	# está, que é metade da utilidade dele.
	if rig == null or grid == null:
		return
	var area: Vector2 = get_viewport().get_visible_rect().size
	var plano := Plane(Vector3.UP, 0.0)
	var menor := Vector2(INF, INF)
	var maior := Vector2(-INF, -INF)
	var achou := false
	for canto in [Vector2.ZERO, Vector2(area.x, 0.0), Vector2(0.0, area.y), area]:
		var raio: Array = rig.ray_from_screen(canto)
		var acerto = plano.intersects_ray(raio[0], raio[1])
		if acerto == null:
			continue
		var casa: Vector2i = grid.world_to_tile(acerto)
		var ponto := Vector2(casa)
		menor = Vector2(minf(menor.x, ponto.x), minf(menor.y, ponto.y))
		maior = Vector2(maxf(maior.x, ponto.x), maxf(maior.y, ponto.y))
		achou = true
	if not achou:
		return
	var centro := (menor + maior) * 0.5
	mapa_pequeno.definir_vista(centro, maior.x - menor.x, maior.y - menor.y)


func _ao_pedir_centro(posicao: Vector2) -> void:
	# Clique no minimapa leva a câmera para a casa, sem mexer em distância nem em ângulo: o
	# minimapa é um mapa de navegação, não um controle de zoom.
	if rig == null or grid == null:
		return
	var casa := Vector2i(floori(posicao.x), floori(posicao.y))
	var mundo: Vector3 = grid.tile_to_world(casa.x, casa.y)
	rig.target.x = mundo.x
	rig.target.z = mundo.z
	rig.clamp_target()
	_atualizar_minimapa()


func _campo_de_texto_tem_foco() -> bool:
	# A/D são comandos do mapa, não digitação: só o campo de texto com foco (renomear
	# cidade, busca dos atalhos, nome de save) tem direito de receber as letras. Painel
	# aberto sem campo ativo continua aceitando D para trocar de tela, como antes da
	# frente 12; as setas e o WASD continuam guardados por `_painel_usa_as_setas`.
	var foco := get_viewport().gui_get_focus_owner()
	return foco is LineEdit or foco is TextEdit


func _painel_usa_as_setas() -> bool:
	# Quem consome seta hoje: o grafo da tecnologia, a lista da cidade (com o campo de renomear),
	# a lista de salvamentos, a partida nova, a diplomacia e as configurações.
	if hud == null:
		return false
	if salvamentos != null and salvamentos.aberto():
		return true
	if hud.tecnologia_em_exibicao() or hud.diplomacia_em_exibicao():
		return true
	if hud.configuracoes_abertas() or hud.partida_nova_em_exibicao():
		return true
	return hud.cidade_em_exibicao() != -1


func _update_hover() -> void:
	if hover_travado:
		# Prova do painel da casa: a casa vem da prova, não do mouse.
		return
	if combate_na_captura:
		# Na captura do combate o alvo é escolhido a dedo, o mouse não manda.
		return
	# A tela de título tem relevo na tela e nenhuma partida: o realce da casa nasce com a partida,
	# então no título não há onde acender. Sem esta saída o quadro do título escrevia erro de
	# atribuição em nulo a cada atualização de ponteiro.
	if jogo == null or hover_marker == null or rig == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var ray: Array = rig.ray_from_screen(mouse)
	# A casa vem do próprio relevo, e não do plano do chão: com degraus de até 1,90 a mira no chão
	# acertava a casa de trás.
	var tile: Vector2i = grid.tile_at_ray(ray[0], ray[1])
	_realce_do_ponteiro(tile)


func _realce_do_ponteiro(tile: Vector2i) -> void:
	# A casa em hovered e o realce que o jogador vê saem daqui. O realce é malha desenhada por
	# cima do terreno, então não passa pelo shader que pinta a névoa: casa ainda coberta não
	# acende, senão a tinta não esconde nada. A casa continua em hovered porque o clique e a
	# linha da rota já filtram por conta própria, e o realce é só a resposta visual.
	if not grid.has_tile(tile):
		hovered = Vector2i(-999, -999)
		hover_marker.visible = false
		if inspecao != null:
			inspecao.esconder()
		return
	hovered = tile
	var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
	hover_marker.position = world + Vector3(0.0, grid.tile_top(tile) + 0.05, 0.0)
	hover_marker.visible = _casa_mostravel(tile)
	_inspecionar(tile)


func _inspecionar(tile: Vector2i) -> void:
	# O cartão só fala do que o jogador pode ver: casa ainda coberta, ou ponteiro em cima de um
	# painel, não mostra nada. A unidade é a única parte que exige visão, e não só memória: casa
	# explorada e fora de vista mostra dono e melhoria, nunca a peça que passou por lá.
	if inspecao == null:
		return
	if not _casa_mostravel(tile) or get_viewport().gui_get_hovered_control() != null:
		inspecao.esconder()
		return
	# Tela inteira por cima do mapa cala o cartão: ele é a leitura da casa, e a camada dele é mais
	# alta que a do HUD, então com o dossiê aberto o cartão da casa aparecia desenhado em cima do
	# papel do dossiê. A correção é não abrir, não desenhar por baixo.
	if _tela_por_cima():
		inspecao.esconder()
		return
	var dono: int = jogo.dono_do_tile(tile)
	var nome_do_dono := ""
	if dono >= 0:
		nome_do_dono = String(jogo.jogador(dono).get("nome", ""))
	var unidade := {}
	if sem_nevoa or jogo.visivel_para(DONO_HUMANO, tile):
		var no_tile: Dictionary = jogo.unidade_no_tile(tile)
		if not no_tile.is_empty():
			var tipo := String(no_tile.get("tipo", ""))
			unidade = jogo.catalogo_unidades.get(tipo, {})
			if unidade.is_empty():
				unidade = {"nome": tipo.capitalize()}
	var obra: String = jogo.melhoria_da_casa(tile)
	var nome_da_obra := ""
	if not obra.is_empty():
		nome_da_obra = String(jogo.catalogo_melhorias.get(obra, {}).get("nome", obra))
	inspecao.mostrar(grid.tile_at(tile), {
		"passavel": grid.is_passable(tile),
		"dono": nome_do_dono,
		"unidade": String(unidade.get("nome", "")),
		"melhoria": nome_da_obra,
		# Recurso do mapa: o nome e a renda vêm de mapa.gd, e a casa coberta pelo nevoeiro não
		# chega aqui, porque _casa_mostravel já barrou. Recurso é do mapa e não da casa, então
		# ele não passa por jogo.melhoria_da_casa.
		"recurso": jogo.mapa.nome_do_recurso(tile),
		"recurso_renda": jogo.mapa.rendimento_do_recurso(tile),
	})


func _tela_por_cima() -> bool:
	# Uma sobreposição de tela inteira por vez, e todas moram no HUD: qualquer uma delas aberta
	# basta para o cartão da casa sair de cena.
	if hud == null:
		return false
	return (hud.diplomacia_em_exibicao() or hud.cidade_em_exibicao() >= 0
		or hud.tecnologia_em_exibicao() or hud.menu_em_exibicao()
		or hud.partida_nova_em_exibicao() or hud.painel_fim_em_exibicao())


# ---------------------------------------------- arrasto da câmera e linha da rota (fase 17)

func _input(event: InputEvent) -> void:
	# O movimento do mouse do arrasto entra por aqui, e não pelo _unhandled_input: depois do
	# aperto no mapa, um painel do HUD que apareça no caminho não pode roubar o meio do gesto.
	# O aperto continua no _unhandled_input, que é onde o painel tem a vez primeiro.
	#
	# No --autotest o mouse de verdade fica de fora: o sistema manda um movimento sozinho
	# quando a janela troca de foco, com button_mask zerado e o cursor onde ele estiver, e esse
	# evento chega entre o aperto e o soltar da prova sintética. Ele cancela o arrasto armado
	# (o arrasto armado, que `_cancelar_arrasto()` desfaz) e tira o ponteiro de cima do botão
	# apertado, então o soltar não emite
	# `pressed` e a prova reprova sem que nada do jogo esteja errado. Quem alimenta o jogo
	# durante a bateria é só o evento que a prova injeta, marcado em `_injetar_mouse`.
	if no_autoteste and not _entrada_da_prova and event is InputEventMouse:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		# O meio tem prioridade: se os dois botões estiverem apertados, o pan simples manda, e
		# o arrasto de esquerda (que carrega clique e linha da rota) fica parado até soltar.
		if _meio_armado:
			_arrastar_com_o_meio(event as InputEventMouseMotion)
		elif _arrasto_armado:
			_arrastar(event as InputEventMouseMotion)


func _apertar_botao_esquerdo(pos: Vector2) -> void:
	# O clique do mapa passou a ser decidido no soltar: só assim o mesmo botão arrasta. Aqui
	# fica guardado só o ponto do aperto, que é a origem do arrasto e da conta do limiar.
	_arrasto_armado = true
	_arrastando = false
	_arrasto_origem = pos
	_arrasto_ultimo = pos
	# Com Shift o esquerdo vira laço em vez de pan: sem Shift o gesto continua andando com o mapa,
	# que é o que o jogador já sabe fazer, e Shift é o mesmo modificador do clique que soma peça.
	_laco_armado = Input.is_key_pressed(KEY_SHIFT)
	_laco_ativo = false
	_laco_origem = pos
	_laco_fim = pos


func _soltar_botao_esquerdo(pos: Vector2) -> void:
	var arrastou := _arrastando
	var armado := _arrasto_armado
	var era_laco := _laco_armado
	_arrasto_armado = false
	_arrastando = false
	_arrasto_ultimo = pos
	if era_laco:
		# O laço responde primeiro: com caixa, ele seleciona e o clique morre; sem caixa, o gesto
		# foi um clique com Shift e segue o caminho normal, que alterna a peça no grupo.
		if _fechar_laco():
			return
		armado = true
		arrastou = false
	if arrastou:
		# Arrasto acima do limiar não é clique: nada de selecionar, fundar, abrir cidade nem
		# dar ordem. O gesto só devolve o cursor ao normal.
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return
	if armado:
		# Abaixo do limiar é o clique de sempre, pela mesma função que o mouse chamava antes.
		# A casa já vem do _update_hover, que lê o mouse de verdade a cada quadro.
		_click_select()


func _arrastar(evento: InputEventMouseMotion) -> void:
	if hud != null and (hud.menu_em_exibicao() or hud.partida_nova_em_exibicao()):
		_cancelar_arrasto()
		return
	if not (evento.button_mask & MOUSE_BUTTON_MASK_LEFT):
		# Sem o botão apertado não existe arrasto: o soltar pode ter sido consumido por um
		# painel, e o gesto guardado não pode continuar valendo no quadro seguinte.
		_cancelar_arrasto()
		return
	var pos := evento.position
	if _laco_armado:
		if pos.distance_to(_arrasto_origem) < LIMIAR_DE_ARRASTO:
			# Abaixo do limiar ainda é clique com Shift: o laço nem abre.
			return
		_arrastar_laco(pos)
		Input.set_default_cursor_shape(Input.CURSOR_CROSS)
		return
	if not _arrastando:
		if pos.distance_to(_arrasto_origem) < LIMIAR_DE_ARRASTO:
			# Abaixo do limiar ainda é clique: a câmera não se mexe e o soltar escolhe.
			return
		_arrastando = true
		# Arrastar não escolhe alvo: a seleção pendente do clique morre aqui, e a linha do
		# destino some enquanto o mapa anda debaixo do ponteiro.
		_limpar_linha_rota()
		Input.set_default_cursor_shape(Input.CURSOR_DRAG)
		_pan_pelo_arrasto(_arrasto_origem, pos)
		_arrasto_ultimo = pos
		return
	_pan_pelo_arrasto(_arrasto_ultimo, pos)
	_arrasto_ultimo = pos


func _cancelar_arrasto() -> void:
	if laco_caixa != null:
		laco_caixa.visible = false
	_laco_armado = false
	_laco_ativo = false
	if not _arrasto_armado and not _arrastando:
		return
	_arrasto_armado = false
	_arrastando = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# ----------------------------------------- arrasto com o botão do meio (rodada 19)

func _apertar_o_meio(pos: Vector2) -> void:
	# O botão do meio não arma clique: ele é pan e só pan. Selecionar, fundar, abrir cidade e
	# dar ordem continuam no esquerdo e no direito, e o gesto do meio não toca em nenhum deles.
	_meio_armado = true
	_meio_ultimo = pos
	Input.set_default_cursor_shape(Input.CURSOR_DRAG)


func _soltar_o_meio(pos: Vector2) -> void:
	if not _meio_armado:
		return
	_meio_armado = false
	_meio_ultimo = pos
	# Com o esquerdo ainda arrastando, o cursor continua mão: quem devolve a seta é o gesto
	# que termina por último.
	if not _arrastando:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _arrastar_com_o_meio(evento: InputEventMouseMotion) -> void:
	if hud != null and (hud.menu_em_exibicao() or hud.partida_nova_em_exibicao()):
		# Painel de tela cheia apareceu no meio do gesto: o mapa para de andar.
		_soltar_o_meio(evento.position)
		return
	if not (evento.button_mask & MOUSE_BUTTON_MASK_MIDDLE):
		# Mesmo motivo do arrasto de esquerda: um soltar que um painel consumiu não pode
		# deixar o gesto armado para o quadro seguinte.
		_soltar_o_meio(evento.position)
		return
	var pos := evento.position
	# Sem limiar. O meio não disputa com clique nenhum, então o mapa acompanha o cursor desde
	# o primeiro pixel, e a linha da rota não some porque a seleção não é mexida.
	_pan_pelo_arrasto(_meio_ultimo, pos)
	_meio_ultimo = pos


func _cancelar_gestos_da_camera() -> void:
	# Os dois arrastos morrem juntos quando o mapa é trocado debaixo do ponteiro (reiniciar,
	# carregar partida): nenhum deles pode continuar armado para o mapa novo.
	_cancelar_arrasto()
	if not _meio_armado:
		return
	_meio_armado = false
	if not _arrastando:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _pan_pelo_arrasto(de: Vector2, para: Vector2) -> void:
	if rig == null or grid == null:
		return
	var antes = _ponto_no_chao(de)
	var agora = _ponto_no_chao(para)
	if antes == null or agora == null:
		# Ponteiro acima do horizonte: o raio não alcança o chão, então o gesto fica parado em
		# vez de jogar a câmera para um ponto que não existe.
		return
	var deslocamento := Vector3(antes.x - agora.x, 0.0, antes.z - agora.z)
	if not is_finite(deslocamento.x) or not is_finite(deslocamento.z):
		return
	rig.target += deslocamento
	# Mesmo limite do teclado e do zoom: arrasto comprido não joga a câmera fora do mapa.
	rig.clamp_target()


func _ponto_no_chao(tela: Vector2):
	# Ponto do plano do chão sob um pixel. É ele que dá o um para um do contrato: o mapa anda
	# junto com o cursor no plano do chão, e não na proporção do zoom.
	var raio: Array = rig.ray_from_screen(tela)
	return Plane(Vector3.UP, 0.0).intersects_ray(raio[0], raio[1])


func _setup_linha_rota() -> void:
	# Mesma receita do fronteira3d e do nevoa3d: um controlador dono de uma malha só, criado
	# uma vez e reconstruído inteiro quando o destino muda. A classe mora no fim deste arquivo
	# porque scripts/main.gd é o único arquivo desta frente.
	_linha_rota = LinhaRota.new()
	_linha_rota.construir(self, grid)


func _setup_rotulos_da_rota() -> void:
	# Os números da rota são uma camada de tela, como a placa de cidade. Nasce antes das placas
	# para ficar por baixo delas e abaixo do HUD, e é atravessável: o selo não rouba clique.
	if rotulos != null and is_instance_valid(rotulos):
		rotulos.apagar()
	rotulos = RotulosRotaScript.new()
	rotulos.name = "RotulosDaRota"
	add_child(rotulos)
	rotulos.montar()


func _limpar_linha_rota() -> void:
	# Some com o pontilhado na hora, sem esperar o quadro seguinte: é o que o arrasto e as
	# provas leem logo depois. Os números da rota vão junto, pela mesma razão.
	_linha_chave = ""
	_paradas_da_rota.clear()
	if _linha_rota != null:
		_linha_rota.limpar()
	if rotulos != null:
		rotulos.limpar()


func _deslocamento_do_selo(casa: Vector2i) -> float:
	# Casa vazia: o selo fica praticamente no centro do tile. Casa com unidade ou cidade: ele
	# sobe para não tapar a peça. É a única exceção ao centro, e vale só para a casa ocupada.
	if jogo == null:
		return RotulosRotaScript.DESLOCAMENTO_Y
	if not jogo.unidade_no_tile(casa).is_empty() or not jogo.cidade_no_tile(casa).is_empty():
		return RotulosRotaScript.DESLOCAMENTO_Y + RotulosRotaScript.DESLOCAMENTO_COM_PECA
	return RotulosRotaScript.DESLOCAMENTO_Y


func _desenhar_rotulos_da_rota() -> void:
	# Projeta cada parada da rota na tela. A lista de paradas só é recalculada quando a digital
	# da linha muda; aqui só se mede a câmera, uma vez por quadro, como a placa de cidade.
	if rotulos == null:
		return
	if rig == null or not is_instance_valid(rig) or rig.cam == null or grid == null:
		rotulos.atualizar([], null, Vector2.ZERO)
		return
	var itens := []
	for parada_bruta in _paradas_da_rota:
		var parada: Dictionary = parada_bruta
		var casa: Vector2i = parada.casa
		itens.append({"numero": int(parada.numero), "indice": int(parada.indice),
			"mundo": _ponto_da_casa(casa), "deslocamento": _deslocamento_do_selo(casa)})
	rotulos.atualizar(itens, rig.cam, get_viewport().get_visible_rect().size)


func _atualizar_linha_rota() -> void:
	# A linha do destino é refeita só quando a digital muda: outra unidade selecionada, outra
	# rota agendada, outro movimento no turno ou outro turno. Uma busca de rota por mudança de
	# estado é o que o contrato aceita; uma por quadro, não.
	if _linha_rota == null or jogo == null or grid == null:
		return
	var u: Dictionary = {} if selecionada < 0 else jogo.unidade_por_id(selecionada)
	var pode_desenhar := not u.is_empty() and int(u.get("dono", -1)) == DONO_HUMANO \
		and not _arrastando
	# Rota agendada da própria unidade: é o único desenho que esta linha mostra. O ponteiro
	# não cria prévia: ele só escolhe a casa do clique direito, que é quem agenda a rota. É
	# leitura pura do modelo, a mesma que a interface usa para saber quanto falta.
	var pendente: Array[Vector2i] = []
	if pode_desenhar:
		pendente = jogo.rota_da_unidade(selecionada)
	var casas: Array[Vector2i] = []
	var chave := "sem"
	if pode_desenhar and pendente.size() >= 2:
		chave = "rota|%d|%d|%d|%d" % [selecionada, jogo.turno, pendente.hash(),
			int(u.get("movimentos", 0))]
		casas.append(pendente[0])
		for i in range(1, pendente.size()):
			# A linha só cobre o que o jogador já viu: no primeiro ponto cego ela para, em vez
			# de entregar o desenho do mapa inteiro que a rota guardada ainda tem.
			if not jogo.explorado_por(DONO_HUMANO, pendente[i]):
				break
			casas.append(pendente[i])
	if chave == _linha_chave:
		return
	_linha_chave = chave
	if chave == "sem" or casas.size() < 2:
		_linha_rota.limpar()
		_paradas_da_rota.clear()
		if rotulos != null:
			rotulos.limpar()
		return
	var pontos: Array[Vector3] = []
	for casa in casas:
		# O ponto de cada casa fica sobre o cume do próprio relevo. O pontilhado em si é montado
		# pela LinhaRota, que entre duas casas insere a emenda no alto da encosta: é isso que
		# faz o traço subir a colina em vez de sumir dentro dela.
		pontos.append(_ponto_da_casa(casa))
	# Onde acaba o movimento deste turno: o trecho até a primeira casa que passa do orçamento
	# sai em âmbar claro e o resto sai mais apagado. O custo é o mesmo da regra de movimento, e
	# vale igual para a rota agendada: o que o turno paga hoje, o resto fica para depois.
	var orcamento := int(u.get("movimentos", 0))
	var gasto := 0
	var divisao := -1
	for i in range(1, casas.size()):
		gasto += int(jogo.custo_do_passo(u, casas[i]))
		if gasto > orcamento:
			divisao = i
			break
	_linha_rota.atualizar(pontos, divisao, casas)
	# As paradas vêm da mesma regra que a caminhada: o turno em curso gasta o movimento que
	# sobrou e os seguintes começam cheios. Só entram as casas que a linha já mostra; parada
	# além do primeiro ponto cego não vira número em cima do mapa que o jogador não viu.
	_paradas_da_rota.clear()
	for parada_bruta in jogo.paradas_da_rota(selecionada):
		var parada: Dictionary = parada_bruta
		var indice := int(parada.get("indice", -1))
		if indice < 0 or indice >= casas.size():
			continue
		_paradas_da_rota.append({"numero": int(parada.get("turno", 0)), "indice": indice,
			"casa": casas[indice]})
	_desenhar_rotulos_da_rota()


func _unhandled_input(event: InputEvent) -> void:
	if _no_titulo:
		# Tela de título: a cena não tem partida, então nada de tecla de jogo chega aqui. Quem
		# responde é a própria tela, pelo _unhandled_input dela.
		return
	if salvamentos != null and salvamentos.aberto():
		# A lista de salvamentos responde sozinha a setas, Enter e Esc. Enquanto ela está
		# aberta o mapa não recebe nada; F9 e F10 apenas fecham, para não empilhar telas.
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_F9 or event.keycode == KEY_F10:
				salvamentos.fechar()
		return
	if hud != null and hud.has_method("partida_nova_em_exibicao") and hud.partida_nova_em_exibicao():
		# Tela de partida nova aberta: o mapa não recebe nada. Tab e Enter são do foco do
		# próprio Godot; aqui só o Esc tem trabalho, que é voltar ao menu sem começar nada.
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_voltar_da_partida_nova()
		return
	if hud != null and hud.menu_em_exibicao():
		# Menu aberto: o mapa nao recebe nada. Enter continua, Esc fecha, F10 reabre. A tela
		# de Configurações responde antes: Esc devolve a coluna em vez de sair da partida.
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE and hud.configuracoes_abertas():
				hud.fechar_configuracoes()
				return
			match event.keycode:
				KEY_ENTER, KEY_KP_ENTER:
					_menu_continuar()
				KEY_ESCAPE:
					_menu_continuar()
				KEY_F10:
					_menu_continuar()
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_TAB and not partida_encerrada \
			and not _tela_por_cima() and get_viewport().gui_get_focus_owner() == null:
		# Com o mapa livre e sem foco anterior, o Tab entra pelo primeiro controle do HUD.
		# O Godot só procura vizinho de foco quando já existe um; sem isso a aba Vitória
		# ficava fora do alcance do teclado mesmo visível. Painel aberto continua mandando
		# no próprio Tab e não passa por aqui.
		if hud != null and hud.has_method("focar_controle_inicial") \
				and bool(hud.focar_controle_inicial()):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and not event.pressed and not event.echo:
		# O soltar de A ou D é o que dispara o comando do toque: segurar a letra vira pan,
		# e o aperto não pode atacar ou abrir tela antes de saber qual dos dois é. O evento
		# de soltar chega aqui antes dos ramos de partida encerrada e do cartão de atalhos
		# porque o toque pode ter começado em qualquer um deles; um soltar que não seja
		# dessas duas letras não tem dono aqui e segue o caminho de sempre.
		if _letra_de_comando != 0 and event.keycode == _letra_de_comando:
			_soltar_letra_de_comando()
		return
	if partida_encerrada:
		# Partida encerrada: o mapa para de aceitar comando e quem responde é o painel do
		# HUD. R continua valendo porque a dica do painel e a da barra prometem R recomeça;
		# as outras teclas de jogo avisam por que não respondem mais, em vez de ficarem mudas.
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_R:
					_pedir_recomeco()
				KEY_T:
					# A tela de tecnologia também é leitura: abrir e fechar continua
					# valendo, mas ela já avisa que a partida acabou em cada clique.
					_alternar_tecnologia()
				KEY_D:
					# Mesma regra: ler a relação final continua valendo, agir não. D é
					# toque ou pan como no jogo normal; o comando dispara no soltar.
					_apertar_letra_de_comando(event.keycode)
				KEY_ESCAPE:
					# Esc continua fechando painel, como na partida em andamento.
					if hud != null and hud.renomeando():
						hud.fechar_renomeio()
					elif hud != null and hud.escolhas_abertas():
						_fechar_escolhas()
					elif hud != null and hud.diplomacia_em_exibicao():
						_fechar_diplomacia()
					elif hud != null and hud.tecnologia_em_exibicao():
						_fechar_tecnologia()
					elif hud != null and hud.cidade_em_exibicao() >= 0:
						hud.esconder_cidade()
					elif hud != null:
						hud.esconder_casa()
				KEY_I:
					# O painel da casa é leitura: fecha, mas não abre mais compra com a
					# partida encerrada.
					if hud != null and hud.casa_em_exibicao().x >= 0:
						hud.esconder_casa()
					elif hud != null:
						hud.avisar("A partida acabou: R recomeça ou o painel abre outra partida.",
							COR_ESPERA)
				KEY_G:
					# A grade de leitura é do olho, não da partida: continua valendo depois
					# do fim, como a tela de tecnologia e a leitura da diplomacia.
					_alternar_grade_de_leitura()
				KEY_N, KEY_B, KEY_C, KEY_F5, KEY_F9:
					if hud != null:
						hud.avisar("A partida acabou: R recomeça ou o painel abre outra partida.",
							COR_ESPERA)
		return
	# Fatia 5 do doc 96: com o cartão dos atalhos aberto, tecla de jogo não dispara atrás dele.
	# Antes o T abria a tecnologia escondida sob a cortina e o F1 fechava revelando uma tela que
	# o jogador não pediu. F1 e Esc continuam fechando, o F10 segue abrindo o menu, e as letras
	# são do campo de busca, que as recebe antes de chegarem aqui.
	if hud != null and hud.atalhos_em_exibicao() and event is InputEventKey \
			and event.pressed and not event.echo:
		if event.keycode != KEY_F1 and event.keycode != KEY_ESCAPE \
				and event.keycode != KEY_F10:
			return
	if event is InputEventMouseButton:
		if event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_zoom(-1.0, event.position)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_zoom(1.0, event.position)
			elif event.button_index == MOUSE_BUTTON_LEFT:
				# O clique esquerdo é só armado aqui: quem decide se ele vale é o soltar, que
				# é o que deixa o mesmo botão arrastar o mapa.
				_apertar_botao_esquerdo(event.position)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				_click_move()
			elif event.button_index == MOUSE_BUTTON_MIDDLE:
				# O meio é pan puro, e é o único gesto que anda pelo mapa sem mexer na
				# seleção nem armar clique nenhum.
				_apertar_o_meio(event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_soltar_botao_esquerdo(event.position)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_soltar_o_meio(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_N:
				_virar_turno_do_jogador()
			KEY_B:
				_found_city()
			KEY_C:
				_alternar_cidade()
			KEY_T:
				_alternar_tecnologia()
			KEY_D:
				# D é toque ou pan (frente 12): o toque abre a diplomacia no soltar; segurar
				# passa do limiar e anda o mapa, sem abrir a tela no fim.
				_apertar_letra_de_comando(event.keycode)
			KEY_O:
				# O abre as políticas sociais e L abre as doutrinas. As duas letras estavam
				# livres e ficam longe do A, que ataca, e do D, que abre a diplomacia; quem
				# move a câmera é o WASD, não estas duas.
				_alternar_politicas()
			KEY_L:
				_alternar_doutrinas()
			KEY_K:
				# K abre a tela das grandes pessoas: a mão do império e o ponto de cada tipo. O
				# general sai só como ficha porque ele não se usa, ele fica no mapa.
				_alternar_pessoas()
			KEY_I:
				_alternar_casa()
			KEY_G:
				# G alterna a grade de leitura do mapa: é a única porta de definir_linhas.
				_alternar_grade_de_leitura()
			KEY_P:
				# P para a unidade selecionada: é a mesma ordem do botão do cartão.
				_parar_selecionada()
			KEY_E:
				_ordem_do_cartao("explorar")
			KEY_F:
				_ordem_do_cartao("fortificar")
			KEY_Z:
				_ordem_do_cartao("dormir")
			KEY_V:
				# V abre a lista de promoção da unidade selecionada, a mesma placa do botão.
				if hud != null:
					hud.abrir_promocao()
			KEY_M:
				# M ergue a melhoria que o cartão do trabalhador está oferecendo: a mesma
				# ordem do botão Construir, com a obra escolhida pela regra do painel.
				_ordem_do_cartao("melhorar")
			KEY_X:
				_ordem_do_cartao("desbandar")
			KEY_A:
				# A ataca o alvo que o cartão já aceitou, igual ao botão do primeiro slot. Na
				# frente 12 o WASD voltou para a câmera sem tirar o ataque: o toque de A ataca
				# no soltar e só segurar a letra além do limiar vira pan do mapa.
				_apertar_letra_de_comando(event.keycode)
			KEY_F2:
				# F2 abre o campo de nome da cidade no painel, sem esconder o painel.
				_abrir_renomeio()
			KEY_R:
				_pedir_recomeco()
			KEY_F5:
				_salvar_partida()
			KEY_F9:
				# F9 abre a lista de salvamentos em vez de carregar direto: o jogador escolhe
				# qual arquivo abrir, e o antigo carregamento imediato virou o Enter da lista.
				_abrir_lista_de_salvamentos(false)
			KEY_F10:
				# F10 reabre o menu inicial a qualquer momento.
				_abrir_menu()
			KEY_F1:
				# F1 é o "mostrar dica" da barra: liga e desliga o cartão dos atalhos, que
				# desde a ressalva 1 é um cartão de leitura no meio da tela em vez das duas
				# linhas espremidas na fita. O cartão do tutorial é a outra dica e obedece à
				# mesma tecla. O caminho da vitória não entra mais: ele tem a aba própria acima
				# do cartão (item 8 do doc 100), e F1 não abre nem fecha essa aba.
				if hud != null:
					var legenda: bool = hud.alternar_legenda()
					hud.alternar_progresso()
					hud.avisar("Atalhos visiveis" if legenda
							else "Atalhos escondidos", COR_ESPERA)
			KEY_ESCAPE:
				# Esc fecha a tela de diplomacia primeiro, depois a de tecnologia, depois
				# o painel da cidade e o da casa. Com o renomeio aberto, Esc cancela só o
				# campo e o painel continua aberto. Com peça selecionada, Esc solta a peça,
				# como sempre fez: abrir menu aqui trocaria um hábito antigo por uma porta
				# de saída que a dica já anuncia. Sem seleção e sem painel, abre o menu.
				if hud != null and hud.renomeando():
					hud.fechar_renomeio()
				elif hud != null and hud.atalhos_em_exibicao():
					# Os atalhos do F1 ficam por cima de tudo, então o Esc deles vem primeiro:
					# fechar o que está atrás sem o jogador ver seria adivinhação.
					hud.alternar_legenda()
				elif hud != null and hud.escolhas_abertas():
					# A tela de escolhas é a última a abrir e fica por cima de todas: o Esc
					# dela vem antes de diplomacia e tecnologia para não fechar o que está
					# atrás sem o jogador ver.
					_fechar_escolhas()
				elif hud != null and hud.diplomacia_em_exibicao():
					_fechar_diplomacia()
				elif hud != null and hud.tecnologia_em_exibicao():
					_fechar_tecnologia()
				elif hud != null and hud.cidade_em_exibicao() >= 0:
					hud.esconder_cidade()
				elif hud != null and hud.casa_em_exibicao().x >= 0:
					hud.esconder_casa()
				elif selecionada >= 0:
					# Mesma condição que o resto da cena usa para saber se há peça na mão;
					# _select(-1) já limpa o marcador e o cartão da unidade.
					_select(-1)
				else:
					_abrir_menu()


func _zoom(direction: float, screen_pos: Vector2) -> void:
	var ray: Array = rig.ray_from_screen(screen_pos)
	# Mesma leitura do clique, pelo tampo: no plano do chão o zoom puxava a câmera para a casa de trás.
	var tile: Vector2i = grid.tile_at_ray(ray[0], ray[1])
	if grid.has_tile(tile):
		var world: Vector3 = grid.tile_to_world(tile.x, tile.y)
		rig.target = rig.target.lerp(world, 0.18)
		rig.clamp_target()
	rig.set_distance(rig.distance * (0.9 if direction < 0.0 else 1.1))


# ------------------------------------------------------------------ comandos

func _unidade_do_clique(tile: Vector2i) -> int:
	# Casa com mais de uma unidade do jogador: clicar de novo na mesma casa reveza a seleção
	# pela ordem dos ids, que é estável. Devolve -1 quando não há peça do jogador na casa.
	var minhas := []
	for bruta in jogo.unidades_no_tile(tile):
		var un: Dictionary = bruta
		if int(un.get("dono", -1)) == DONO_HUMANO:
			minhas.append(int(un.id))
	if minhas.is_empty():
		return -1
	if minhas.size() == 1:
		return int(minhas[0])
	var atual: int = minhas.find(selecionada)
	if atual < 0:
		return int(minhas[0])
	return int(minhas[(atual + 1) % minhas.size()])


func _click_select() -> void:
	if not grid.has_tile(hovered):
		# Clique fora do mapa fecha o painel, como o clique no chão; antes ele voltava
		# calado e deixava o painel preso com a partida seguindo atrás.
		if hud != null and hud.cidade_em_exibicao() >= 0:
			# Fechar o painel já é resposta visível: avisar aqui seria dizer que o
			# clique errou quando ele acertou o alvo que o jogador queria.
			hud.esconder_cidade()
		# Sem painel aberto o clique no vazio não avisa nada (05/12/2026): o dono não quer
		# saber que errou o alvo, e o aviso repetia a cada clique perdido, até virar pilha.
		_select(-1)
		return
	# Casa ainda coberta não responde como peça: clicar no escuro não pode abrir painel de
	# cidade do adversário nem avisar que existe unidade dele ali. Para o jogador é chão vazio.
	if not _casa_mostravel(hovered):
		_select(-1)
		if hud != null and hud.cidade_em_exibicao() >= 0:
			hud.esconder_cidade()
		return
	# Sobre inimigo com prévia válida, o clique esquerdo ataca em vez de trocar a seleção.
	# Quem diz se o ataque vale é previsao_ataque, nunca esta função.
	if selecionada >= 0 and _tem_inimigo_em(hovered) and bool(_previa_de_ataque(hovered).get("ok", false)):
		_atacar_selecionada(hovered)
		return
	var u: Dictionary = jogo.unidade_no_tile(hovered)
	# Cidade na casa vem antes da unidade: com guarnição em cima, clicar na cidade
	# abriria nada se a unidade tivesse prioridade. Cidade do adversário também responde,
	# com o painel só de leitura, em vez de silêncio.
	var cidade: Dictionary = jogo.cidade_no_tile(hovered)
	if not cidade.is_empty():
		# Guarnição do adversário não entra na seleção: o cartão é do jogador e daria a
		# impressão de que a unidade inimiga é dele.
		_select(_unidade_do_clique(hovered))
		_tocar("clique", -4.0)
		_alternar_cidade_do_tile(int(cidade.id))
		return
	if not u.is_empty():
		var minha := _unidade_do_clique(hovered)
		if minha < 0:
			# Unidade do adversário não entra na seleção: o cartão e a prévia de ataque são
			# do jogador e dariam a impressão de que ela é dele.
			var nome_rival := String(jogo.jogador(1).get("nome", "Rival"))
			hud.avisar("Unidade de %s. Selecione a sua para atacar." % nome_rival, COR_ESPERA)
			return
		# Shift soma ou tira a peça do grupo; sem Shift o clique continua trocando a seleção.
		if Input.is_key_pressed(KEY_SHIFT) and selecionadas.size() >= 1:
			_alternar_no_grupo(minha)
			_tocar("clique", -4.0)
			return
		# A casa pode ter duas peças do jogador: a de combate e a civil. O clique reveza entre
		# elas, senão a de baixo (o colono sob o guerreiro) nunca ficaria selecionável.
		_select(minha)
		_tocar("clique", -4.0)
		return
	_select(-1)
	if hud != null and hud.cidade_em_exibicao() >= 0:
		hud.esconder_cidade()


func _alternar_cidade_do_tile(id: int) -> void:
	# Mesma regra para o painel aberto pela cidade e pelo C: o segundo toque fecha. O painel da
	# cidade é do jogador: ele mostra população, felicidade, fila e a lista inteira do que dá para
	# produzir, com custo e turnos. Nada disso é informação pública, então cidade de outro dono
	# não abre esse painel (ressalva 3 do dono). O clique na cidade alheia leva à conversa com
	# quem a governa, que é onde esse assunto existe.
	if hud == null or id < 0:
		return
	var detalhe: Dictionary = jogo.cidade_detalhe(id)
	if detalhe.is_empty():
		return
	if int(detalhe.dono) != jogo.DONO_DA_VEZ:
		_abrir_diplomacia_da_cidade(detalhe)
		return
	if hud.cidade_em_exibicao() == id:
		hud.esconder_cidade()
		return
	hud.mostrar_cidade(detalhe)


func _abrir_diplomacia_da_cidade(detalhe: Dictionary) -> void:
	# O que o jogador já vê no mapa de uma cidade alheia é nome, povo e defesa. Clicar nela pede o
	# dono, e o único dono com tela de relação é o rival. Cidade-estado e bárbaro não têm
	# diplomacia no jogo, e aí o aviso diz a verdade em vez de abrir uma tela vazia.
	var dono := int(detalhe.get("dono", -1))
	var nome := String(detalhe.get("dono_nome", "outro povo"))
	if dono < jogo.DONO_RIVAL:
		hud.avisar("De %s você só vê o que está no mapa: não há relação com esse povo." % nome,
			COR_ESPERA)
		return
	if not jogo.conhece(jogo.DONO_RIVAL):
		hud.avisar("Essa cidade é de um povo que você ainda não encontrou: explore o mapa.",
			COR_ESPERA)
		return
	if hud.diplomacia_em_exibicao():
		return
	hud.mostrar_diplomacia(_dados_da_diplomacia())


func _ao_clicar_placa_de_cidade(id: int) -> void:
	# Clique no nome da cidade sobre o mapa (ressalva 13 do dono). A placa fica acima do telhado,
	# então ela resolve a disputa entre o hexágono e o nome quando há unidade em cima da cidade:
	# o retângulo do nome abre a cidade, o resto da casa continua escolhendo a peça.
	_tocar("clique", -4.0)
	_alternar_cidade_do_tile(id)


func _select(id: int) -> void:
	selecionada = id
	selecionadas.clear()
	if id >= 0:
		selecionadas.append(id)
	_atualizar_marcador()
	_update_hud()


# ----------------------------------------- seleção múltipla (fatia 10)

# O grupo inteiro de uma vez: usado pelo laço e pelas provas do autoteste. A peça do cartão passa a
# ser a de menor id, que é a mesma que o plano do grupo trata primeiro.
func _selecionar_varias(ids: Array) -> void:
	var ordem: Array[int] = []
	for bruto in ids:
		var id := int(bruto)
		if id >= 0 and not ordem.has(id):
			ordem.append(id)
	ordem.sort()
	selecionadas = ordem
	selecionada = -1 if ordem.is_empty() else int(ordem[0])
	_atualizar_marcador()
	_update_hud()


# Shift no clique soma ou tira a peça do grupo, sem perder o que já estava selecionado.
func _alternar_no_grupo(id: int) -> void:
	if id < 0:
		return
	if selecionadas.has(id):
		selecionadas.erase(id)
	else:
		selecionadas.append(id)
	selecionadas.sort()
	selecionada = -1 if selecionadas.is_empty() else int(selecionadas[0])
	_atualizar_marcador()
	_update_hud()
	if selecionadas.size() > 1:
		hud.avisar("%d unidades selecionadas. Botão direito leva todas ao mesmo destino."
			% selecionadas.size(), COR_ESPERA)


func _atualizar_marcador() -> void:
	var u: Dictionary = {} if selecionada < 0 else jogo.unidade_por_id(selecionada)
	if u.is_empty():
		select_marker.visible = false
	else:
		var world: Vector3 = grid.tile_to_world(u.tile.x, u.tile.y)
		select_marker.position = world + Vector3(0.0, grid.tile_top(u.tile) + 0.06, 0.0)
		# Hoje a peça do jogador sempre está em casa visível, então este filtro nunca apaga nada em
		# partida normal. Ele fica porque o desenho não pode depender disso para sempre: a regra é a
		# mesma do realce do ponteiro e do disco de alvo, e vale para qualquer peça selecionável.
		select_marker.visible = _casa_mostravel(u.tile)
	_desenhar_aneis_do_grupo()
	_desenhar_alcance_de_ataque()


# Anel em cada peça do grupo além da do cartão: sem isso não há como ver o que o laço pegou, e o
# jogador não sabe se o próximo clique direito vai mover uma peça ou cinco.
func _desenhar_aneis_do_grupo() -> void:
	var usados := 0
	for bruto in selecionadas:
		var id := int(bruto)
		if id == selecionada:
			continue
		var u: Dictionary = jogo.unidade_por_id(id)
		if u.is_empty() or not _casa_mostravel(u.tile):
			continue
		var anel := _anel_do_grupo(usados)
		usados += 1
		var world: Vector3 = grid.tile_to_world(u.tile.x, u.tile.y)
		anel.position = world + Vector3(0.0, grid.tile_top(u.tile) + 0.06, 0.0)
		anel.visible = true
	for i in range(usados, aneis_do_grupo.size()):
		aneis_do_grupo[i].visible = false


func _anel_do_grupo(indice: int) -> MeshInstance3D:
	while aneis_do_grupo.size() <= indice:
		aneis_do_grupo.append(_make_marker(Color(1.0, 0.86, 0.30, 0.34), _build_ring_mesh(0.90, 0.76)))
	return aneis_do_grupo[indice]


# Alcance de ataque da unidade selecionada (item 6 do doc 100): anéis vermelhos nas casas que
# ela alcança, inclusive as vazias, porque a pergunta do jogador é "até onde eu bato". O disco
# de alvo continua sendo a resposta do ponteiro ("este alvo vale"); os dois usam o mesmo tom.
func _unidade_mostra_alcance(u: Dictionary) -> bool:
	if u.is_empty() or int(u.get("dono", -1)) != DONO_HUMANO:
		return false
	if int(u.get("forca", 0)) <= 0 or int(u.get("movimentos", 0)) <= 0:
		return false
	var alcance := int(u.get("alcance", 1))
	if alcance < 1:
		return false
	# Mesma exceção do `_motivo_do_ataque`: peça a distância embarcada não ataca. Só o
	# arqueiro em água precisa desse desvio; a peça naval atira normalmente de cima da água.
	var tipo := String(u.get("tipo", ""))
	var classe := String(jogo.catalogo_unidades.get(tipo, {}).get("classe", ""))
	var casa: Vector2i = u.get("tile", Vector2i(-9999, -9999))
	if alcance >= 2 and classe != "naval" and String(jogo.mapa.tipo(casa)) == "água":
		return false
	return true


func _desenhar_alcance_de_ataque() -> void:
	var usados := 0
	var u: Dictionary = {} if selecionada < 0 else jogo.unidade_por_id(selecionada)
	if _unidade_mostra_alcance(u):
		var alcance := int(u.get("alcance", 1))
		for bruta in TerritorioScript.tiles_validos(jogo.mapa, u.tile, alcance):
			var casa: Vector2i = bruta
			if casa == u.tile or not grid.has_tile(casa) or not _casa_mostravel(casa):
				continue
			var anel := _anel_de_alcance(usados)
			usados += 1
			var world: Vector3 = grid.tile_to_world(casa.x, casa.y)
			anel.position = world + Vector3(0.0, grid.tile_top(casa) + 0.065, 0.0)
			anel.visible = true
	for i in range(usados, aneis_de_alcance.size()):
		aneis_de_alcance[i].visible = false


func _anel_de_alcance(indice: int) -> MeshInstance3D:
	while aneis_de_alcance.size() <= indice:
		aneis_de_alcance.append(_make_marker(Color(0.95, 0.30, 0.22, 0.52), _build_ring_mesh(0.86, 0.70)))
	return aneis_de_alcance[indice]


# A caixa do laço: um painel com borda e fundo translúcido, criado uma vez e só reposicionado.
func _setup_laco() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 4
	add_child(camada)
	laco_caixa = Panel.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(1.0, 0.95, 0.84, 0.10)
	estilo.border_color = Color(1.0, 0.90, 0.50, 0.85)
	estilo.set_border_width_all(2)
	laco_caixa.add_theme_stylebox_override("panel", estilo)
	laco_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	laco_caixa.visible = false
	camada.add_child(laco_caixa)


func _arrastar_laco(pos: Vector2) -> void:
	_laco_fim = pos
	_laco_ativo = true
	if laco_caixa == null:
		return
	var caixa := Rect2(_laco_origem, pos - _laco_origem).abs()
	laco_caixa.position = caixa.position
	laco_caixa.size = caixa.size
	laco_caixa.visible = true


# Fecha o laço e, se ele passou do limiar, seleciona o que ficou dentro. Laço curto demais não é
# laço: cai no clique com Shift, que alterna a peça da casa, e a caixa some do mesmo jeito.
func _fechar_laco() -> bool:
	var pegou := _laco_ativo
	var origem := _laco_origem
	var fim := _laco_fim
	_laco_ativo = false
	_laco_armado = false
	if laco_caixa != null:
		laco_caixa.visible = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if not pegou:
		return false
	var caixa := Rect2(origem, fim - origem).abs()
	if caixa.size.x < 4.0 or caixa.size.y < 4.0:
		return false
	var ids := _unidades_no_retangulo(caixa)
	if ids.is_empty():
		hud.avisar("O laço não pegou nenhuma unidade.", COR_ESPERA)
		return true
	_selecionar_varias(ids)
	hud.avisar("%d unidades no laço. Botão direito leva todas ao mesmo destino." % ids.size(), COR_ESPERA)
	return true


func _unidades_no_retangulo(caixa: Rect2) -> Array:
	var ids := []
	for bruta in jogo.unidades:
		if int(bruta.dono) != DONO_HUMANO:
			continue
		if not _casa_mostravel(bruta.tile):
			continue
		var mundo: Vector3 = grid.tile_to_world(bruta.tile.x, bruta.tile.y)
		mundo.y += grid.tile_top(bruta.tile)
		if caixa.has_point(rig.cam.unproject_position(mundo)):
			ids.append(int(bruta.id))
	ids.sort()
	return ids


func _click_move() -> void:
	if busy:
		# Clique direito no meio da animação do turno voltava calado: a ordem não entra
		# e o jogador não sabe se o clique errou a casa.
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return
	if partida_encerrada:
		return
	if selecionada < 0:
		# Tecla ou botão sem alvo respondia nada: o jogador apertava e a tela ficava muda.
		hud.avisar("Selecione uma unidade antes de dar ordem de movimento.", COR_ESPERA)
		return
	if not grid.has_tile(hovered):
		# Fora do mapa ou sobre o HUD não existe casa para receber a ordem, e o dono pediu para
		# não avisar clique perdido (05/12/2026): a ordem simplesmente não acontece.
		return
	if _tem_inimigo_em(hovered):
		# Sobre inimigo o botão direito vira ataque; sem prévia válida, avisa o motivo
		# em vez de pedir um movimento que a simulação recusaria de qualquer jeito.
		var previa: Dictionary = _previa_de_ataque(hovered)
		if bool(previa.get("ok", false)):
			_atacar_selecionada(hovered)
			return
		var motivo := String(previa.get("motivo", ""))
		if motivo == "":
			motivo = "a simulação não explicou"
		hud.avisar("Ataque indisponível: " + motivo, COR_RECUSA)
		return
	# Grupo de duas ou mais peças: o mesmo destino para todas, e quem separa as casas é a
	# simulação, porque ela é quem conhece casa ocupada e família de peça.
	if selecionadas.size() > 1:
		_ordenar_grupo(hovered)
		return
	_mover_selecionada(hovered)


# Ordem do grupo: a simulação planeja e executa, a cena só desenha o resultado. Nada aqui escolhe
# casa nem decide quem anda: se a cena decidisse, a mesma seleção poderia dar ordens diferentes.
func _ordenar_grupo(destino: Vector2i) -> void:
	var ids: Array = []
	for bruto in selecionadas:
		ids.append(int(bruto))
	var conta: Dictionary = jogo.mover_em_grupo(ids, destino)
	var feitos: Array = conta.feitos
	if feitos.is_empty():
		var motivo := ""
		var recusados: Array = conta.recusados
		if not recusados.is_empty():
			motivo = String(recusados[0].get("motivo", ""))
		if motivo == "":
			motivo = "nenhuma peça do grupo aceitou a ordem"
		_tocar("ordem_recusada")
		hud.avisar("Ordem de grupo recusada: " + motivo, COR_RECUSA)
		return
	_tocar("mover")
	_sincronizar_pecas()
	_atualizar_marcador()
	_update_hud()
	var aviso := "%d de %d unidades receberam a ordem." % [feitos.size(), ids.size()]
	if not conta.recusados.is_empty():
		aviso += " Recusadas: %d." % conta.recusados.size()
	hud.avisar(aviso, COR_ESPERA)


func _mover_selecionada(destino: Vector2i) -> void:
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	if u.is_empty():
		# Unidade que morreu ou não existe mais: antes o botão direito voltava calado e
		# parecia que o clique tinha errado a casa.
		hud.avisar("A unidade selecionada não existe mais: escolha outra unidade.", COR_RECUSA)
		return
	# Quem decide se o movimento vale é a simulação: ela conhece casa ocupada, domínio da unidade
	# (navio só em água) e destino fora do alcance, e devolve o motivo exato da recusa. Falta de
	# movimento no turno não recusa mais: a rota fica guardada e a unidade anda nos próximos.
	var origem: Vector2i = u.tile
	# A rota vem da prévia, que é a mesma conta que a simulação faz por dentro: é a rota inteira, a
	# que pode custar mais do que o turno paga, e ela já respeita a névoa. Destino que o jogador
	# ainda não viu volta parcial, com o plano parando na borda do conhecido, e é essa rota que a
	# animação segue; antes a cena pedia o caminho ao mapa inteiro e desenhava passo que o jogador
	# não tinha como saber (fatia 12).
	var previa: Dictionary = jogo.previsao_de_movimento(selecionada, destino)
	var rota_inteira: Array = previa.get("rota", [])
	var res: Dictionary = jogo.executar({"tipo": "mover", "unidade": selecionada, "destino": destino})
	if not bool(res.ok):
		_tocar("ordem_recusada")
		hud.avisar("Movimento recusado: " + String(res.motivo), COR_RECUSA)
		return
	_tocar("mover")
	if bool(res.get("parcial", false)):
		hud.avisar("Destino na névoa: a unidade vai até a borda do que você conhece.", COR_ESPERA)
	busy = true
	# A simulação guarda a rota que falta e anda só o que o turno paga, então a peça não pode
	# mais ir até o destino clicado: ela anda os passos que a unidade andou de verdade e para na
	# casa em que a unidade parou. O que ficou para os próximos turnos é desenho da linha.
	var casa_final := Vector2i(u.tile)
	var por_andar: Array = _passos_deste_turno(origem, rota_inteira, casa_final)
	# A visão já é a da casa de destino, porque quem moveu foi a simulação: a névoa abre no mesmo
	# quadro da ordem, junto com a peça do adversário que a nova visão revela. Sem esta linha a peça
	# andava e a névoa só abria na sincronização seguinte, que em partida normal é o turno
	# seguinte: é o defeito que o autor apontou em 04/12/2026.
	_atualizar_nevoa()
	var node = unidades_view.get(selecionada)
	if node != null:
		for i in range(1, por_andar.size()):
			var tw := create_tween()
			tw.tween_property(node, "position", _unit_position(por_andar[i]), 0.12)
			await tw.finished
		# Rede de segurança: mesmo que a conta do turno divirja, a peça e a simulação terminam na
		# mesma casa. Peça longe da casa da unidade é o defeito que esta ordem não pode repetir.
		node.position = _unit_position(casa_final)
	busy = false
	# Sincroniza a cena inteira e não só o marcador: a peça do adversário que a nova visão revelou
	# entra na tela neste ponto, e não no turno seguinte. A névoa desta ordem já foi pintada
	# antes da animação, então aqui a digital não muda e a pintura não é refeita.
	_sincronizar_pecas()


func _passos_deste_turno(origem: Vector2i, rota_inteira: Array,
		casa_final: Vector2i) -> Array[Vector2i]:
	# Passos que a unidade andou nesta ordem: a frente da rota inteira que a simulação não guardou
	# mais como pendente. Se a conta não fechar, refaz a rota só até a casa final, que é o que a
	# peça precisa desenhar.
	var saida: Array[Vector2i] = [origem]
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	var restante: Array = jogo.rota_da_unidade(selecionada)
	var faltam: int = maxi(restante.size() - 1, 0)
	if not rota_inteira.is_empty() and faltam <= rota_inteira.size():
		for i in range(rota_inteira.size() - faltam):
			saida.append(Vector2i(rota_inteira[i]))
		if saida.size() >= 2 and saida[saida.size() - 1] == casa_final:
			return saida
	saida.clear()
	saida.append(origem)
	var ate_ali: Array = jogo.caminho(origem, casa_final, ALCANCE_DA_LINHA, u)
	for passo_bruto in ate_ali:
		saida.append(Vector2i(passo_bruto))
	if saida.size() == 1 and casa_final != origem:
		saida.append(casa_final)
	return saida


func _found_city() -> void:
	if partida_encerrada:
		return
	if selecionada < 0:
		hud.avisar("Selecione um colono para fundar cidade.", COR_ESPERA)
		return
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	if u.is_empty():
		# A unidade selecionada morreu ou saiu do mapa desde a seleção: o B voltava calado
		# e a tecla parecia quebrada em vez de apontar para um alvo que não existe mais.
		hud.avisar("A unidade selecionada não existe mais: escolha outra unidade.", COR_RECUSA)
		return
	var res: Dictionary = jogo.executar({"tipo": "fundar", "unidade": selecionada})
	if not bool(res.ok):
		hud.avisar("Não foi possível fundar: " + String(res.motivo), COR_RECUSA)
		_tocar("ordem_recusada")
		return
	_tocar("fundar")
	_sincronizar_pecas()
	_publicar_avisos()
	_select(-1)


func _next_turn() -> void:
	if not _pode_virar_turno():
		return
	# Turno de um passo só: é o que as provas, o portão 2, o autoteste e o medidor de trava
	# chamam, e eles precisam do turno inteiro quando a chamada volta. A porta do jogador, que dá
	# o mesmo turno em pedaços para a janela não congelar, é a `_virar_turno_do_jogador`.
	jogo.executar({"tipo": "turno"})
	_depois_do_turno()


# A guarda dos dois caminhos, para o aviso da espera não existir em duas versões: enquanto a cena
# não está parada o turno não começa, e a tecla explica a espera em vez de sumir.
func _pode_virar_turno() -> bool:
	if busy:
		hud.avisar("O turno está em andamento: aguarde a animação terminar.", COR_ESPERA)
		return false
	return not partida_encerrada and jogo != null


# A porta do jogador: tecla N e clique no botão do turno. Fatia o turno em pedaços, um dono da IA
# por quadro, para a janela desenhar entre um rival e outro em vez de ficar parada o turno
# inteiro. A ordem dos pedaços é a do `avancar_turno`, então a regra decide exatamente o mesmo que
# decidiria num quadro só; o que muda é onde o quadro termina.
func _virar_turno_do_jogador() -> void:
	if not _pode_virar_turno():
		return
	if not fatiar_turno:
		_next_turn()
		return
	await _virar_turno_fatiado()


# O turno em pedaços, um pedaço por quadro. Cada `await` é o que devolve o quadro ao sistema: sem
# ele, os cinco donos da IA mais a abertura e o fechamento caem todos no mesmo quadro de 50 a 130
# ms. A ordem é a mesma do `avancar_turno` de um passo só, então o resultado é idêntico: o que muda
# é onde o quadro termina, não o que a regra decide. `busy` fica ligado do começo ao fim, e é ele
# que impede um segundo turno de entrar no meio.
func _virar_turno_fatiado() -> void:
	busy = true
	var abertura: Dictionary = jogo.abrir_turno()
	var donos := int(jogo.numero_de_donos())
	for dono in range(JogoScript.DONO_RIVAL, donos):
		# A placa da vez acende antes do `await` para o quadro que vem desenhar já com o nome
		# do dono que vai agir: é o que responde "de quem é a vez" durante a espera (ressalva 4
		# do dono). Ela some no fim do turno, quando a vez volta para o jogador.
		_mostrar_vez(dono, dono - JogoScript.DONO_RIVAL + 1, maxi(donos - JogoScript.DONO_RIVAL, 1))
		await get_tree().process_frame
		# A partida pode ser desmontada (menu, fim de jogo) no meio da fatia: quem desmonta já
		# limpou o `busy` e o `jogo`, e continuar aqui escreveria em nulo.
		if jogo == null:
			if hud != null:
				hud.esconder_vez()
			return
		jogo.jogar_rival_de(dono)
	jogo.fechar_turno(abertura["avisos"], abertura["ataques"])
	hud.esconder_vez()
	_depois_do_turno()
	busy = false


# Escreve na placa do centro de baixo o povo que está jogando agora, com a posição dele na fila
# dos donos da IA ("2 de 5"). O main é quem sabe a cor e o nome: a HUD só desenha o que recebe.
func _mostrar_vez(dono: int, indice: int, total: int) -> void:
	if jogo == null or hud == null:
		return
	var texto := "Vez de %s" % jogo.rotulo_do_dono(int(dono))
	if total > 1:
		texto += "  ·  %d de %d" % [indice, total]
	hud.mostrar_vez(texto, _cor_do_dono(int(dono)))


# O que a cena faz depois que a simulação fechou o turno, igual nos dois caminhos: um passo só ou
# fatiado. Fica aqui para os dois não divergirem com o tempo.
func _depois_do_turno() -> void:
	_tocar("turno")
	_publicar_avisos()
	# O adversário move, ataca e pode matar unidade do jogador: a cena inteira volta a sincronizar,
	# inclusive posição e barra de vida de quem sobreviveu.
	_sincronizar_pecas()
	_verificar_fim()
	# Cidade do jogador que ficou sem fila é dinheiro parado: o aviso entra na mesma pilha dos
	# eventos do turno (item 1 do doc 100). Fica depois do fim de partida para não avisar
	# cidade ociosa na tela de vitória ou derrota.
	_avisar_cidades_ociosas()
	# O rival a um passo de vencer é mais grave que a cidade ociosa e entra depois dela, para
	# ficar no topo da pilha de avisos. A guarda de partida encerrada mora na própria função.
	_verificar_vitoria_iminente()
	# A pesquisa que terminou neste turno não escolhe a próxima sozinha: a tela abre para o
	# jogador decidir o que vem depois.
	_talvez_abrir_pesquisa()
	# Clima da trilha: era nova quando a pesquisa fechou tecnologia, e guerra viva apertando o baixo.
	# Custa leitura de dicionário por turno, então fica antes da gravação, que é o passo caro.
	_atualizar_musica()
	# O turno inteiro já está no jogo: o autosave grava aqui, no último passo, para o arquivo
	# automático ter sempre o turno que a HUD está mostrando. Fica no arquivo separado, então o
	# save do F5 continua sendo o que o jogador gravou, byte por byte.
	# A gravação custa 20,6 ms no turno 61 (medido em 12/12/2026) e foi tentada fora do quadro do
	# clique, com call_deferred. Voltou para cá porque cinco provas do autoteste leem o arquivo no
	# mesmo passo do turno, e adiar a gravação um quadro mudaria o que elas provam sem ganho que
	# pague o risco: o turno só pode ser dado por terminado quando o autosave dele existe.
	_salvar_automatico()


# O botão do turno é o clique mais repetido da tela e o único que gasta o turno inteiro: com
# unidade do jogador ainda com movimento ele arma e espera o segundo clique, como o Cancelar da
# fila. A tecla N continua virando direto, porque apertar a tecla é decisão e clique perdido no
# rodapé não é. Nada aqui toca na simulação: desistir do clique não custa nada.
func _virar_turno_do_botao() -> void:
	if busy or partida_encerrada:
		_virar_turno_do_jogador()
		return
	var sem_ordem := _unidades_sem_ordem()
	var agora := Time.get_ticks_msec() / 1000.0
	if _turno_armado_em > 0.0 and agora - _turno_armado_em <= 4.0:
		_turno_armado_em = 0.0
		hud.desarmar_turno()
		_virar_turno_do_jogador()
		return
	if sem_ordem <= 0:
		hud.desarmar_turno()
		_virar_turno_do_jogador()
		return
	_turno_armado_em = agora
	hud.armar_turno(sem_ordem)
	hud.avisar("%s: clique de novo para virar." % _texto_das_sem_ordem(sem_ordem), COR_ESPERA)


# Quantas unidades do jogador podem agir agora. Quem fortificou ou dormiu fica com zero de
# movimento na simulação, então não entra na conta: sem isso o aviso apareceria todo turno para
# uma guarnição parada, e aviso que aparece sempre é aviso que se aprende a ignorar.
# Frente 4 do doc 100: quem tem rota longa também não entra. A rota para quando o próximo passo
# custa mais que o movimento restante e deixa `movimentos > 0`, então a unidade já tinha ordem e
# aparecia na conta como "sem ordem"; era essa a unidade que o amigo procurava na tela e não
# achava. A rota que parou no meio do turno continua sendo ordem dada, e o turno seguinte a
# retoma. Só fica na conta quem tem movimento e não tem rota: essa pode agir e ainda não disse
# o que vai fazer.
func _unidades_sem_ordem() -> int:
	if jogo == null:
		return 0
	var quantas := 0
	for u in jogo.unidades:
		if int(u.get("dono", -1)) != DONO_HUMANO:
			continue
		if int(u.get("movimentos", 0)) <= 0:
			continue
		var rota: Variant = u.get("rota", [])
		if rota is Array and not (rota as Array).is_empty():
			continue
		quantas += 1
	return quantas


func _texto_das_sem_ordem(quantas: int) -> String:
	if quantas == 1:
		return "1 unidade sua ainda pode agir"
	return "%d unidades suas ainda podem agir" % quantas


# Cidades do jogador que terminaram o turno sem fila de produção. A marca âmbar no mapa já
# mostra quais são; esta conta existe para o aviso escrito no fechamento do turno (item 1 do
# doc 100), que é o que alcança quem não está olhando o mapa naquele instante.
func _cidades_sem_producao() -> Array:
	var ociosas: Array = []
	if jogo == null:
		return ociosas
	for c in jogo.cidades:
		if int(c.get("dono", -1)) != DONO_HUMANO:
			continue
		if String(c.get("fila", "")) != "":
			continue
		ociosas.append(c)
	return ociosas


func _texto_das_cidades_ociosas(quantas: int) -> String:
	if quantas == 1:
		return "1 cidade sua está sem produção"
	return "%d cidades suas estão sem produção" % quantas


# O aviso de cidade ociosa entra na pilha normal da HUD, com a cor de espera: é um lembrete do
# que o jogador pode fazer agora, não uma recusa. A cidade continua clicável no mapa pela marca.
func _avisar_cidades_ociosas() -> void:
	if hud == null or jogo == null or partida_encerrada:
		return
	var ociosas := _cidades_sem_producao()
	if ociosas.is_empty():
		return
	hud.avisar(_texto_das_cidades_ociosas(ociosas.size()), COR_ESPERA)


# ------------------------------------------------------------------ aviso de vitória iminente

# Um adversário está "perto" quando falta pouco para fechar qualquer uma das três condições.
# O critério do item 8 do doc 100 é curto de propósito: ciência por obras pede a última obra;
# ciência por tecnologias pede até duas; dominação pede até duas peças E que o rival tenha mais
# peças no mapa do que todos os adversários somados (sem isso, a partida de dois acende no turno
# 2, quando os dois lados têm as duas peças iniciais e ninguém está sendo cercado); cultura de
# 900 pede 80% da meta; cultura de influência pede o último rival dominado ou a Utopia erguida
# e, quando os rivais já estão todos dominados, pede a Utopia em produção (dominar sem ter
# começado a obra ainda está longe de vencer: a obra custa 600 de produção). Na partida de dois
# "falta 1 rival" é o estado normal do começo ao fim, então sozinho não acende; com três ou mais
# povos, dominar todos menos um já é perto. Cada candidato traz a urgência (menor vem primeiro),
# o que a mensagem precisa dizer e o tipo, que é metade da chave de deduplicação.
static func _candidatos_de_vitoria_iminente(estado: Dictionary, dono_humano: int) -> Array:
	var candidatos := []
	var donos := []
	for bruto in estado.get("jogadores", []):
		if not (bruto is Dictionary):
			continue
		var dono := int((bruto as Dictionary).get("id", -1))
		if dono >= 0 and dono != dono_humano and not donos.has(dono):
			donos.append(dono)
	donos.sort()
	for bruto in donos:
		var dono: int = int(bruto)
		var progresso: Dictionary = VitoriaScript.progresso(estado, dono)

		# Dominação: cada peça restante é uma peça adversária a eliminar; duas já é perto do fim.
		# O rival precisa ter mais peças do que todos os adversários somados para o "falta pouco"
		# não ser só o placar inicial de uma partida de dois.
		var dominacao: Dictionary = progresso.get(VitoriaScript.DOMINACAO, {})
		var falta_dom := int(dominacao.get("falta", 99))
		var pecas_do_rival := 0
		for bruto_cidade in estado.get("cidades", []):
			if bruto_cidade is Dictionary \
					and int((bruto_cidade as Dictionary).get("dono", -1)) == dono:
				pecas_do_rival += 1
		for bruto_unidade in estado.get("unidades", []):
			if bruto_unidade is Dictionary \
					and int((bruto_unidade as Dictionary).get("dono", -1)) == dono:
				pecas_do_rival += 1
		if falta_dom >= 1 and falta_dom <= 2 and pecas_do_rival > falta_dom:
			candidatos.append({
				"dono": dono, "tipo": VitoriaScript.DOMINACAO, "urgencia": float(falta_dom) / 2.0,
				"falta": falta_dom,
			})

		# Ciência: no modo construção só a última obra acende o alerta; no modo antigo, até duas
		# tecnologias. Ciência fechada não entra: _verificar_fim() já teria encerrado a partida.
		var ciencia: Dictionary = progresso.get(VitoriaScript.CIENCIA, {})
		var falta_ciencia := int(ciencia.get("falta", 99))
		var ciencia_construcao := bool(ciencia.get("construcao", false))
		var urgencia_ciencia := -1.0
		if ciencia_construcao:
			if falta_ciencia == 1 and int(ciencia.get("obras", 0)) > 0:
				urgencia_ciencia = 1.0
		elif falta_ciencia >= 1 and falta_ciencia <= 2:
			urgencia_ciencia = float(falta_ciencia) / 2.0
		if urgencia_ciencia >= 0.0:
			candidatos.append({
				"dono": dono, "tipo": VitoriaScript.CIENCIA, "urgencia": urgencia_ciencia,
				"falta": falta_ciencia, "construcao": ciencia_construcao,
			})

		# Cultura: dois modelos. O de 900 acende aos 80% da meta; o de influência pede o último
		# rival, a Utopia erguida ou a Utopia em produção, como explicado no topo.
		var cultura: Dictionary = progresso.get(VitoriaScript.CULTURA, {})
		var falta_cultura := int(cultura.get("falta", 99))
		var tem_cultura := int(cultura.get("tem", 0))
		if String(cultura.get("modelo", "")) == VitoriaScript.MODELO_INFLUENCIA:
			var utopia: Dictionary = cultura.get("utopia", {})
			var utopia_pronta := bool(utopia.get("concluida", false))
			var utopia_em_producao := bool(utopia.get("em_producao", false))
			var perto := false
			if falta_cultura == 0:
				perto = not utopia_pronta and utopia_em_producao
			elif falta_cultura == 1:
				perto = utopia_pronta or tem_cultura >= 1
			if perto:
				var urgencia_cultura := float(falta_cultura) / 2.0
				if not utopia_pronta:
					urgencia_cultura += 0.25
				var nome_utopia := String(utopia.get("nome", "")).strip_edges()
				if nome_utopia == "":
					nome_utopia = "Utopia"
				candidatos.append({
					"dono": dono, "tipo": VitoriaScript.CULTURA, "urgencia": urgencia_cultura,
					"falta": falta_cultura, "influencia": true,
					"utopia": utopia_pronta, "utopia_nome": nome_utopia,
				})
		else:
			var meta_cultura := tem_cultura + falta_cultura
			if falta_cultura >= 1 and meta_cultura > 0 and tem_cultura * 5 >= meta_cultura * 4:
				var urgencia_cultura := (float(falta_cultura) / float(meta_cultura)) / 0.2
				candidatos.append({
					"dono": dono, "tipo": VitoriaScript.CULTURA, "urgencia": urgencia_cultura,
					"falta": falta_cultura, "influencia": false,
					"tem": tem_cultura, "total": meta_cultura,
				})
	return candidatos


# Escolhe no máximo um alerta por turno: o mais urgente; no empate, o menor id de dono (os donos
# entram ordenados) e, no mesmo dono, a ordem em que os tipos foram montados acima. Um alerta já
# dado para o mesmo dono e tipo não volta até a partida recomeçar ou ser carregada.
static func _melhor_vitoria_iminente(estado: Dictionary, dono_humano: int, avisadas: Dictionary) -> Dictionary:
	var melhor := {}
	for bruto in _candidatos_de_vitoria_iminente(estado, dono_humano):
		var candidato: Dictionary = bruto
		var chave := "%d:%s" % [int(candidato.get("dono", -1)), String(candidato.get("tipo", ""))]
		if avisadas.has(chave):
			continue
		if melhor.is_empty() or float(candidato.get("urgencia", 0.0)) < float(melhor.get("urgencia", 0.0)):
			melhor = candidato.duplicate()
			melhor["chave"] = chave
	return melhor


# A frase é curta porque a pilha de avisos é lida de relance; sempre diz o que falta e aponta a
# aba, que é a nova porta de entrada do cartão da vitória.
static func _texto_de_vitoria_iminente(estado: Dictionary, candidato: Dictionary) -> String:
	var nome := VitoriaScript.nome_do_dono(estado, int(candidato.get("dono", -1)))
	var tipo := String(candidato.get("tipo", ""))
	var falta := int(candidato.get("falta", 0))
	var pedaco := ""
	if tipo == VitoriaScript.DOMINACAO:
		pedaco = "resta 1 peça no mapa" if falta == 1 else "restam %d peças no mapa" % falta
	elif tipo == VitoriaScript.CIENCIA:
		if bool(candidato.get("construcao", false)):
			pedaco = "falta 1 obra da corrida" if falta == 1 else "faltam %d obras da corrida" % falta
		else:
			pedaco = "falta 1 tecnologia para a meta de ciência" if falta == 1 \
				else "faltam %d tecnologias para a meta de ciência" % falta
	elif tipo == VitoriaScript.CULTURA:
		if bool(candidato.get("influencia", false)):
			var utopia_pronta := bool(candidato.get("utopia", false))
			var nome_da_utopia := String(candidato.get("utopia_nome", "Utopia"))
			if falta > 0 and not utopia_pronta:
				var alvo := "1 rival" if falta == 1 else "%d rivais" % falta
				pedaco = "falta dominar %s e erguer a %s" % [alvo, nome_da_utopia]
			elif falta > 0:
				pedaco = "falta dominar 1 rival" if falta == 1 else "faltam dominar %d rivais" % falta
			elif not utopia_pronta:
				pedaco = "falta erguer a %s" % nome_da_utopia
		else:
			pedaco = "cultura em %d de %d" % [int(candidato.get("tem", 0)), int(candidato.get("total", 0))]
	if pedaco == "":
		return ""
	return "%s está perto de vencer: %s. Abra a aba Vitória." % [nome, pedaco]


# O alerta entra na pilha normal de avisos, na cor de espera, como o de cidade ociosa: é um aviso
# do que o adversário está prestes a fazer, não uma recusa. Só um por turno, e nenhum na tela de
# fim, porque _verificar_fim() roda antes e marca partida_encerrada. Devolve se avisou, para a
# prova não precisar adivinhar.
func _verificar_vitoria_iminente() -> bool:
	if hud == null or jogo == null or partida_encerrada:
		return false
	var estado: Dictionary = jogo.estado_para_vitoria()
	var melhor := _melhor_vitoria_iminente(estado, DONO_HUMANO, _vitorias_iminentes_avisadas)
	if melhor.is_empty():
		return false
	var texto := _texto_de_vitoria_iminente(estado, melhor)
	if texto == "":
		return false
	_vitorias_iminentes_avisadas[String(melhor.get("chave", ""))] = true
	hud.avisar(texto, COR_ESPERA)
	return true


# O aviso do rodapé vale para o clique que o abriu: passados quatro segundos sem o segundo
# clique, o botão volta a ser "Próximo turno", para o jogador não achar que está travado.
func _desarmar_turno_vencido() -> void:
	if _turno_armado_em <= 0.0:
		return
	if Time.get_ticks_msec() / 1000.0 - _turno_armado_em <= 4.0:
		return
	_turno_armado_em = 0.0
	if hud != null:
		hud.desarmar_turno()


func _nova_partida() -> void:
	# Pedido do painel de fim: também passa pela tela de partida nova, que é o único caminho
	# para começar um mapa do zero. O painel já se fechou no próprio botão. Aqui a partida ja
	# esta montada, entao o Voltar da tela devolve o menu com ela de pe.
	_partida_nova_do_titulo = false
	_abrir_partida_nova()


func _regenerate() -> void:
	# R sorteia semente nova e recomeça na mesma configuração escolhida na tela T17 (mapa e
	# adversário): a tecla continua sendo o atalho que não passa pela tela.
	seed_value = int(Time.get_unix_time_from_system()) % 100000
	if no_autoteste:
		# A bateria não pode depender do relógio. O R trocava a semente a cada rodada e daí
		# para frente o mapa inteiro mudava, então toda prova que lê o terreno valia um
		# sorteio: em 08/12/2026 a prova do anel de gasto reprovou porque a unidade do
		# jogador nasceu cercada de casa que custa mais do que o movimento do turno. No
		# --autotest a semente do R é fixa, como o tamanho da janela.
		seed_value = 20261208
	_reiniciar_partida()
	if hud != null:
		hud.avisar("Partida nova, semente %d." % seed_value)


func _pedir_recomeco() -> void:
	# R apaga a partida e antes não pedia nada. O primeiro toque arma, o segundo
	# dentro de quatro segundos recomeça de fato.
	var agora := Time.get_ticks_msec() / 1000.0
	if _recomeco_armado_em > 0.0 and agora - _recomeco_armado_em <= 4.0:
		_recomeco_armado_em = 0.0
		_regenerate()
		return
	_recomeco_armado_em = agora
	if hud != null:
		hud.avisar("R de novo em até 4 segundos recomeça a partida e perde o progresso.",
			COR_RECUSA)


func _reiniciar_partida() -> void:
	# Um caminho só para o R do teclado e para o botão do painel de fim.
	busy = false
	partida_encerrada = false
	_previa_chave = ""
	_recomeco_armado_em = 0.0
	_esconder_painel_fim()
	_vitorias_iminentes_avisadas.clear()
	if hud != null:
		hud.esconder_cidade()
		hud.esconder_tecnologia()
		hud.esconder_diplomacia()
		hud.esconder_previsao()
		hud.esconder_unidade()
	_destruir_pecas()
	selecionada = -1
	# Mapa, nação, líder e oponentes saem da configuração da partida, que vem da tela de partida
	# nova no começo do jogo e continua a mesma no R e no botão do painel de fim. Os três campos
	# novos entram sempre, e o motor trata texto vazio e lista vazia como "sorteia pela semente",
	# então o caminho de quem nunca abriu a tela nova dá a mesma partida de antes.
	# As regras da tela entram depois das chaves fixas: assim o dicionário nunca é o culpado de
	# faltar povo ou oponentes, e a partida sem regra nenhuma fica com o padrão do motor.
	var config_da_partida := {
		"povo_jogador": povo_escolhido,
		"lider": lider_escolhido,
		"oponentes": oponentes_escolhidos,
	}
	for chave in opcoes_da_partida.keys():
		config_da_partida[chave] = opcoes_da_partida[chave]
	jogo.iniciar(seed_value, tamanho_mapa.x, tamanho_mapa.y, config_da_partida)
	grid.generate(seed_value, tamanho_mapa.x, tamanho_mapa.y)
	var bounds: Array = grid.map_bounds()
	rig.bounds_min = bounds[0]
	rig.bounds_max = bounds[1]
	_sincronizar_pecas()
	# Publicar só o último evento da partida nova, que é a abertura. O piso em zero existe desde
	# que a abertura deixou de publicar aviso: sem evento nenhum, `size() - 1` virava -1 e a
	# varredura de `_publicar_avisos` lia a lista pelo índice negativo.
	eventos_vistos = maxi(jogo.eventos.size() - 1, 0)
	_publicar_avisos()
	_centralizar_no_inicio()
	_sincronizar_trilha_com_o_jogo()
	tutorial = TutorialScript.inicial()
	_atualizar_tutorial()
	# Partida nova começa no mapa, de propósito: a tela de tecnologia não é a primeira coisa
	# que aparece. Ela abre no T do jogador ou no primeiro turno seguinte, que é quando a
	# pesquisa em aberto passa a custar.


func _destruir_pecas() -> void:
	# Some com tudo que é desenho. Serve para reiniciar e para carregar: a partida
	# carregada pode ter outro mapa, outras peças e outro turno.
	_cancelar_gestos_da_camera()
	_limpar_linha_rota()
	for id in unidades_view.keys():
		unidades_view[id].queue_free()
	unidades_view.clear()
	barras_vida.clear()
	for id in cidades_view.keys():
		cidades_view[id].queue_free()
	cidades_view.clear()
	_apagar_marcas_de_cidade()
	select_marker.visible = false
	_marcar_alvo(Vector2i(-999, -999))


# ------------------------------------------------------------------ salvar e carregar

func _salvar_partida() -> void:
	var envelope: Dictionary = SalvarScript.montar(jogo.retrato_para_arquivo())
	var res: Dictionary = SalvarScript.gravar(caminho_salvo, envelope)
	if bool(res.get("ok", false)):
		hud.avisar("Partida salva no turno %d. F9 abre a lista de salvamentos." % jogo.turno)
		return
	hud.avisar("Não deu para salvar: " + String(res.get("motivo", "")), COR_RECUSA)


# Carrega e diz se a partida trocou. Quem chama usa o resultado para não reiniciar tutorial nem
# abrir a pesquisa quando o arquivo foi recusado.
func _carregar_partida(caminho: String = "") -> bool:
	# Carregar não pode custar a partida que está na tela. Antes o retrato era aplicado no `jogo`
	# vivo: um arquivo torto que passasse da leitura deixava a simulação pela metade e a cena
	# desenhando outra coisa. Agora a partida nova nasce num Jogo separado e só toma o lugar do
	# vivo depois de voltar inteira; enquanto isso, nada da cena foi tocado e a partida em
	# andamento continua exatamente como estava.
	var alvo: String = caminho
	if alvo.strip_edges().is_empty():
		alvo = caminho_salvo
	var res: Dictionary = SalvarScript.ler(alvo)
	if not bool(res.get("ok", false)):
		if hud != null:
			hud.avisar("Não deu para carregar: " + String(res.get("motivo", "")), COR_RECUSA)
		return false
	var estado: Dictionary = res.get("estado", {})
	# A conferência vem antes de qualquer Jogo ver o estado: é ela que recusa jogadores, semente,
	# mapa, unidades e cidades, com o motivo escrito, e é o mesmo critério que a lista de F9 usa
	# para marcar o arquivo inválido. A versão de origem é a do arquivo, para o estado antigo sem
	# largura e altura continuar sendo o formato que sabia um tamanho de mapa só.
	var versao_origem: int = int(res.get("versao_origem", SalvarScript.versao()))
	var conferido: Dictionary = SalvarScript.conferir(estado, versao_origem)
	if not bool(conferido.get("ok", false)):
		if hud != null:
			hud.avisar("O arquivo não serve: " + String(conferido.get("motivo", "")), COR_RECUSA)
		return false
	var candidato = JogoScript.new()
	if not candidato.carregar_retrato(estado):
		if hud != null:
			hud.avisar("O arquivo abriu, mas a partida não voltou.", COR_RECUSA)
		return false
	# Daqui para baixo o arquivo já voltou inteiro dentro do candidato: a troca é só apontar o
	# campo e reconstruir a cena em cima dele.
	jogo = candidato
	busy = false
	partida_encerrada = false
	_previa_chave = ""
	_esconder_painel_fim()
	if hud != null:
		hud.esconder_cidade()
		hud.esconder_tecnologia()
		hud.esconder_diplomacia()
		hud.esconder_previsao()
		hud.esconder_unidade()
	selecionada = -1
	_destruir_pecas()
	# O mapa da cena vem da semente salva, igual ao mapa da simulação.
	var semente_salva: int = jogo.semente
	var largura_salva: int = jogo.mapa.largura
	var altura_salva: int = jogo.mapa.altura
	seed_value = semente_salva
	# A partida carregada pode ter outro mapa e outro adversário: o R e o painel de fim passam a
	# recomeçar o que veio do arquivo, não a configuração da partida anterior.
	tamanho_mapa = Vector2i(largura_salva, altura_salva)
	# O que veio do arquivo passa a ser o que o R recomeça: nação e líder em campos separados, para
	# o recomeço não gravar uma nação num campo de líder e cair no líder padrão dela. Os oponentes
	# vêm do próprio retrato, na ordem em que o arquivo os guardou.
	povo_escolhido = String(jogo.povo_jogador)
	lider_escolhido = String(jogo.lider_jogador)
	oponentes_escolhidos = jogo.oponentes.duplicate()
	# A regra da partida também volta do arquivo: sem isto, o R de uma partida de vitória por
	# obras recomeçaria com a meta de tecnologias. A lista de obras só entra quando o arquivo
	# trouxe uma, porque vazia é a corrida padrão.
	opcoes_da_partida = {"vitoria_construcao": bool(jogo.vitoria_por_construcao)}
	if not jogo.obras_da_vitoria.is_empty():
		opcoes_da_partida["obras_da_vitoria"] = jogo.obras_da_vitoria.duplicate()
	# O modelo da cultura volta do arquivo pelo mesmo motivo: o R de uma partida de 900 não pode
	# recomeçar medindo influência e vice-versa. O carregamento já descarta modelo desconhecido,
	# então aqui basta não mandar campo vazio.
	var modelo_salvo := String(jogo.modelo_de_vitoria)
	if modelo_salvo != "":
		opcoes_da_partida["modelo_vitoria"] = modelo_salvo
	# O nível do rival volta pelo mesmo motivo: o R de uma partida na dura não pode recomeçar no
	# normal, senão o recomeço muda a regra que o jogador escolheu na tela de partida nova.
	var dificuldade_salva := String(jogo.dificuldade_do_rival)
	if dificuldade_salva != "":
		opcoes_da_partida["dificuldade"] = dificuldade_salva
	grid.generate(semente_salva, largura_salva, altura_salva)
	var bounds: Array = grid.map_bounds()
	rig.bounds_min = bounds[0]
	rig.bounds_max = bounds[1]
	_sincronizar_pecas()
	eventos_vistos = jogo.eventos.size()
	_centralizar_no_inicio()
	if hud != null:
		hud.avisar("Partida carregada: turno %d." % jogo.turno)
	_sincronizar_trilha_com_o_jogo()
	# A partida carregada pode já ter um rival perto da vitória; o alerta é novo para o jogador
	# que acabou de carregar, então o histórico de avisos da partida anterior não vale aqui.
	_vitorias_iminentes_avisadas.clear()
	_verificar_fim()
	return true


# ------------------------------------------------------------------ testes

func _preparar_partida_escolhida_para_captura() -> void:
	# O estado de repouso da tela de partida nova não tem cartão de líder nenhum, porque a nação
	# ainda é o sorteio. A captura clica o que o jogador clicaria: a segunda nação da lista (a
	# primeira linha é o sorteio), o segundo líder dela e três adversárias. Os cliques passam
	# pelos mesmos botões da tela, então a imagem é o resultado da tela e não um arranjo à mão.
	if hud == null or not hud.has_method("partida_nova_em_exibicao"):
		return
	if not hud.partida_nova_em_exibicao():
		return
	var linha: Button = hud.botao_da_nacao(2)
	if linha != null:
		linha.pressed.emit()
	var cartao: Button = hud.botao_de_lider(1)
	if cartao != null:
		cartao.pressed.emit()
	var marcadas := 0
	for i in 8:
		var alvo: Button = hud.botao_da_adversaria(i)
		if alvo == null or alvo.disabled:
			continue
		alvo.pressed.emit()
		marcadas += 1
		if marcadas >= 3:
			break

func _preparar_salvamentos_para_captura() -> void:
	# A pasta do jogador pode estar vazia, e a captura precisa da lista com o que a tela faz:
	# grava retratos reais da partida em andamento, com turnos e datas diferentes, numa pasta
	# só da captura. Nome, turno e civilização saem do retrato, como num salvamento de verdade.
	var pasta := "user://captura_salvamentos"
	DirAccess.make_dir_recursive_absolute(pasta)
	var turnos := [24, 21, 19, 15, 12, 9, 6, 4, 2]
	var datas := [
		"2026-12-04T18:00:00Z", "2026-12-03T21:10:00Z", "2026-12-03T12:40:00Z",
		"2026-12-02T19:05:00Z", "2026-12-02T11:30:00Z", "2026-12-01T22:15:00Z",
		"2026-12-01T09:45:00Z", "2026-11-30T20:20:00Z", "2026-11-30T10:00:00Z",
	]
	# Um povo diferente por arquivo: a captura precisa mostrar que a coluna diz de que nação é
	# cada partida, e nove linhas do mesmo povo escondem isso.
	var lideres := [
		"rainha_do_rio", "general_de_ferro", "patrono_das_artes", "mestre_dos_astros",
		"arauto_do_templo", "guardia_do_bosque", "senhora_das_estradas", "forjador_do_vale",
		"general_de_ferro",
	]
	for i in range(turnos.size()):
		var estado: Dictionary = jogo.retrato_para_arquivo()
		estado["turno"] = int(turnos[i])
		estado["lider"] = String(lideres[i])
		# A nação anda junto com o líder: a coluna da lista escreve o povo, e sem trocar o
		# `povo_jogador` as nove linhas saíam com a mesma nação da partida em andamento.
		var nacao_da_linha: String = String(jogo.povo_do_lider(String(lideres[i])))
		if nacao_da_linha != "":
			estado["povo_jogador"] = nacao_da_linha
		var envelope := {
			"versao": SalvarScript.versao(),
			"gravado_em": String(datas[i]),
			"estado": estado,
		}
		SalvarScript.gravar("%s/partida_%02d.json" % [pasta, int(turnos[i])], envelope)
	_abrir_lista_de_salvamentos(false, pasta)


# Apaga a pasta de demonstração da captura, arquivo por arquivo, e a própria pasta no fim. A
# captura não deixa lixo na pasta do jogador.
func _apagar_pasta_da_captura(caminho: String) -> void:
	var pasta := DirAccess.open(caminho)
	if pasta == null:
		return
	var nomes: Array = []
	pasta.list_dir_begin()
	var nome := pasta.get_next()
	while nome != "":
		if nome != "." and nome != "..":
			nomes.append(nome)
		nome = pasta.get_next()
	pasta.list_dir_end()
	for n in nomes:
		var completo := caminho + "/" + String(n)
		if DirAccess.dir_exists_absolute(completo):
			_apagar_pasta_da_captura(completo)
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(completo))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))


func _perparar_cidade_para_captura() -> void:
	# Monta o estado da ficha T04 para a captura: funda a primeira cidade, põe a fila
	# andando e abre o painel. Sem cidade não há o que capturar.
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			jogo.executar({"tipo": "fundar", "unidade": int(u.id)})
			break
	var id := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			id = int(c.id)
			break
	if id < 0:
		return
	jogo.executar({"tipo": "produzir", "cidade": id, "item": "monumento"})
	for i in 2:
		jogo.avancar_turno()
	_sincronizar_pecas()
	var detalhe: Dictionary = jogo.cidade_detalhe(id)
	if detalhe.is_empty():
		return
	selecionada = -1
	hovered = detalhe.tile
	hud.mostrar_cidade(detalhe)


func _perparar_vila_para_captura() -> void:
	# Captura da arte: funda a cidade, cresce a população e dá três edifícios, sem abrir painel
	# nenhum, para a vila ocupar o quadro. Só a vista é montada aqui; a simulação é a de sempre.
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			jogo.executar({"tipo": "fundar", "unidade": int(u.id)})
			break
	var vila: Dictionary = {}
	for cand in jogo.cidades:
		if int(cand.dono) == 0:
			vila = cand
			break
	if vila.is_empty():
		return
	vila["populacao"] = 3
	vila["edificios"] = ["monumento", "biblioteca", "mercado"]
	_sincronizar_pecas()
	_center_on(vila["tile"])
	rig.set_distance(7.5)


func _perparar_nevoa_para_captura() -> void:
	# A captura da névoa quer os três estados na mesma imagem: o núcleo em visão, o anel já
	# explorado e a borda desconhecida. Funda a cidade e anda com o guerreiro para o anel
	# existir, depois fecha o zoom no limite entre o explorado e o desconhecido.
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			jogo.executar({"tipo": "fundar", "unidade": int(u.id)})
			break
	var centro := Vector2i(-1, -1)
	for c in jogo.cidades:
		if int(c.dono) == 0:
			centro = c.tile
			break
	if centro.x < 0:
		return
	for volta in 4:
		# Três passos por turno, que é o movimento do guerreiro: uma trilha de doze casas deixa
		# um anel explorado de verdade, e não só a beirada de um passo.
		for passo in 3:
			if not await _andar_para_longe_do_centro(centro):
				break
		jogo.avancar_turno()
	_sincronizar_pecas()
	# Enquadramento no limite: a casa explorada mais longe da cidade que tenha vizinha
	# desconhecida, com o zoom fechado o bastante para os três estados caberem no quadro.
	var borda := centro
	var mais_longe := -1
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		var tem_desconhecida := false
		for vizinha_bruta in jogo.mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if jogo.mapa.existe(vizinha) and not jogo.explorado_por(DONO_HUMANO, vizinha):
				tem_desconhecida = true
				break
		if not tem_desconhecida:
			continue
		var d: int = jogo._distancia_hex(casa, centro)
		if d > mais_longe:
			mais_longe = d
			borda = casa
	# Meio caminho entre a cidade e a borda da névoa: o quadro pega o núcleo visível,
	# o anel explorado e o começo do desconhecido, que é o que a captura precisa mostrar.
	_center_on(Vector2i((centro.x + borda.x) / 2, (centro.y + borda.y) / 2))
	rig.set_distance(15.0)
	# A captura também é registro: sem os números, a imagem não prova qual estado é qual.
	var tinta: Dictionary = nevoa.contar_por_tinta()
	print("nevoa na captura: visiveis=%d exploradas=%d desconhecidas=%d" % [
		int(tinta.get("visivel", 0)), int(tinta.get("explorada", 0)),
		int(tinta.get("desconhecida", 0))])


# Anda uma casa com a primeira unidade do jogador que não seja colono, sempre para longe do
# centro. Devolve true quando andou. Só serve para montar o quadro da captura.
func _andar_para_longe_do_centro(centro: Vector2i) -> bool:
	for u in jogo.unidades:
		if int(u.dono) != DONO_HUMANO or String(u.tipo) == "colono":
			continue
		var escolhida := Vector2i(-1, -1)
		var longe := -1
		for vizinha_bruta in jogo.mapa.vizinhos(u.tile):
			var vizinha: Vector2i = vizinha_bruta
			if not jogo.mapa.passavel(vizinha):
				continue
			if not jogo.unidade_no_tile(vizinha).is_empty() or not jogo.cidade_no_tile(vizinha).is_empty():
				continue
			if jogo.mapa.custo_movimento(vizinha) > int(u.movimentos):
				continue
			var d: int = jogo._distancia_hex(vizinha, centro)
			if d > longe:
				longe = d
				escolhida = vizinha
		if escolhida.x < 0:
			continue
		# Ordem pelo mesmo caminho do mouse. Antes esta função chamava a simulação direto e depois
		# pedia a sincronização da cena, então a captura passava por fora do código que o jogador
		# usa: a névoa da captura abria e a do jogo só abria no turno seguinte. O quadro só vale
		# como prova se ele vier do caminho de verdade.
		_select(int(u.id))
		hovered = escolhida
		await _mover_selecionada(escolhida)
		if Vector2i(jogo.unidade_por_id(int(u.id)).tile) == escolhida:
			return true
	return false


func _perparar_casa_para_captura() -> void:
	# Monta o estado da ficha do painel da casa: cidade fundada, ouro para a compra e o
	# ponteiro sobre uma casa livre encostada nela.
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "colono":
			jogo.executar({"tipo": "fundar", "unidade": int(u.id)})
			break
	var id := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			id = int(c.id)
			break
	if id < 0:
		return
	jogo.jogador(0).ouro = 400
	var alvo := Vector2i(-999, -999)
	for casa_bruta in jogo.tiles_da_cidade(id):
		var casa: Vector2i = casa_bruta
		for vizinha_bruta in jogo.mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if jogo.cidade_do_tile(vizinha) >= 0:
				continue
			var dados: Dictionary = jogo.dados_da_casa(vizinha, DONO_HUMANO)
			if bool(dados.get("pode_comprar", false)):
				alvo = vizinha
				break
		if alvo.x >= 0:
			break
	_sincronizar_pecas()
	if alvo.x < 0:
		return
	_center_on(alvo)
	hovered = alvo
	_atualizar_fronteira(true)
	hud.mostrar_casa(jogo.dados_da_casa(alvo, DONO_HUMANO))


func _perparar_gasto_para_captura() -> void:
	# Captura do anel: a unidade gasta anda até zerar os movimentos pela mesma ordem do mouse,
	# e a vizinha fica com movimento para a diferença caber num quadro só. Nenhum estado é
	# inventado: o anel lê o campo que a ordem acabou de mexer.
	_cancelar_arrasto()
	var par: Array = _par_para_a_captura_do_gasto()
	if par.is_empty():
		print("gasto na captura: nenhum par de unidades do jogador")
		return
	var gasta: int = int(par[0])
	var inteira: int = int(par[1])
	for _ordem in range(3):
		var u: Dictionary = jogo.unidade_por_id(gasta)
		if u.is_empty() or int(u.movimentos) <= 0:
			break
		var destino := _vizinho_livre_para_ordem(u)
		if destino.x < 0:
			break
		_select(gasta)
		hovered = destino
		await _mover_selecionada(destino)
	if jogo.unidade_no_tile(Vector2i(jogo.unidade_por_id(gasta).tile)).is_empty():
		return
	var casa_gasta := Vector2i(jogo.unidade_por_id(gasta).tile)
	# A segunda unidade dá um passo para encostar na primeira, e só aceita destino que deixe
	# pelo menos 1 de movimento: sem isso o quadro sairia com dois anéis e não com um.
	if jogo._distancia_hex(Vector2i(jogo.unidade_por_id(inteira).tile), casa_gasta) > 1:
		var b: Dictionary = jogo.unidade_por_id(inteira)
		var casa_b := Vector2i(b.tile)
		var passo := Vector2i(-1, -1)
		for vizinha_bruta in jogo.mapa.vizinhos(casa_gasta):
			var vizinha: Vector2i = vizinha_bruta
			if not jogo.mapa.passavel(vizinha):
				continue
			if not jogo.unidade_no_tile(vizinha).is_empty() or not jogo.cidade_no_tile(vizinha).is_empty():
				continue
			# Uma casa só: o destino tem de encostar também na unidade inteira, senão a ordem
			# vira rota de dois passos e gasta os dois movimentos dela.
			if jogo._distancia_hex(vizinha, casa_b) > 1:
				continue
			if jogo.mapa.custo_movimento(vizinha) >= int(b.movimentos):
				continue
			passo = vizinha
			break
		if passo.x >= 0:
			_select(inteira)
			hovered = passo
			await _mover_selecionada(passo)
	_select(-1)
	_sincronizar_pecas()
	_center_on(casa_gasta)
	_atualizar_fronteira(true)
	print("gasto na captura: gasta=%d movimentos=%d anel=%s | inteira=%d movimentos=%d anel=%s" % [
		gasta, int(jogo.unidade_por_id(gasta).get("movimentos", -1)),
		str(_anel_visivel(gasta)), inteira,
		int(jogo.unidade_por_id(inteira).get("movimentos", -1)), str(_anel_visivel(inteira))])


func _par_para_a_captura_do_gasto() -> Array:
	# Duas unidades do jogador a até duas casas uma da outra: perto o bastante para o passo de
	# encosto caber numa ordem só e para as duas aparecerem no mesmo quadro.
	var candidatas: Array[int] = []
	for u in jogo.unidades:
		if int(u.dono) != DONO_HUMANO:
			continue
		candidatas.append(int(u.id))
	for i in range(candidatas.size()):
		for j in range(i + 1, candidatas.size()):
			var a := Vector2i(jogo.unidade_por_id(candidatas[i]).tile)
			var b := Vector2i(jogo.unidade_por_id(candidatas[j]).tile)
			if jogo._distancia_hex(a, b) > 2:
				continue
			# O colono fica como a unidade inteira: quem ganha o anel é a peça de guerra, que é
			# onde o movimento acaba no jogo de verdade.
			if String(jogo.unidade_por_id(candidatas[i]).tipo) == "colono":
				return [candidatas[j], candidatas[i]]
			return [candidatas[i], candidatas[j]]
	if candidatas.size() >= 2:
		print("gasto na captura: o par mais perto está a %d casas" % jogo._distancia_hex(
			Vector2i(jogo.unidade_por_id(candidatas[0]).tile),
			Vector2i(jogo.unidade_por_id(candidatas[1]).tile)))
	else:
		print("gasto na captura: só %d unidade do jogador na partida" % candidatas.size())
	return []


func _vizinho_livre_para_ordem(u: Dictionary) -> Vector2i:
	for vizinha_bruta in jogo.mapa.vizinhos(u.tile):
		var vizinha: Vector2i = vizinha_bruta
		if not jogo.mapa.passavel(vizinha):
			continue
		if not jogo.unidade_no_tile(vizinha).is_empty() or not jogo.cidade_no_tile(vizinha).is_empty():
			continue
		if jogo.mapa.custo_movimento(vizinha) > int(u.movimentos):
			continue
		return vizinha
	return Vector2i(-1, -1)


func _anel_visivel(id: int) -> bool:
	var anel = aneis_gasto.get(id)
	if anel == null:
		return false
	return bool(anel.visible)


func _perparar_linha_para_captura() -> void:
	# Captura da linha da rota: unidade do jogador selecionada, câmera nela e clique direito
	# num destino explorado que custa mais do que o turno paga, para a rota ficar agendada.
	_cancelar_arrasto()
	var unidade := -1
	for u in jogo.unidades:
		if int(u.dono) != DONO_HUMANO or String(u.tipo) == "colono":
			continue
		unidade = int(u.id)
		break
	if unidade < 0:
		return
	var mim: Dictionary = jogo.unidade_por_id(unidade)
	if mim.is_empty():
		return
	_center_on(mim.tile)
	# Seleção de verdade e ponteiro travado: sem isso o _update_hover desfaria a casa clicada
	# antes do quadro, e a captura sairia sem linha.
	_select(unidade)
	hover_travado = true
	var melhor := Vector2i(-999, -999)
	var melhor_custo := 0
	var movimentos := int(mim.get("movimentos", 0))
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		if casa == Vector2i(mim.tile) or not jogo.mapa.passavel(casa):
			continue
		if not jogo.unidade_no_tile(casa).is_empty() or not jogo.cidade_no_tile(casa).is_empty():
			continue
		var passos: Array = jogo.caminho(mim.tile, casa, ALCANCE_DA_LINHA)
		# De três a seis casas: perto o bastante para caber no quadro, longe o bastante para a
		# linha passar do movimento do turno e mostrar o trecho apagado.
		if passos.size() < 3 or passos.size() > 6:
			continue
		var custo := 0
		var caminho_limpo := true
		for passo_bruto in passos:
			var passo: Vector2i = passo_bruto
			custo += int(jogo.mapa.custo_movimento(passo))
			# A linha para na primeira casa não explorada, de propósito. Se o caminho até o
			# destino atravessa o escuro, o quadro fotografa um toco de um traço só: a captura
			# escolhe destino cujo caminho inteiro está à vista.
			if not jogo.explorado_por(DONO_HUMANO, passo):
				caminho_limpo = false
		if not caminho_limpo:
			continue
		if custo <= movimentos:
			continue
		if custo > melhor_custo:
			melhor_custo = custo
			melhor = casa
	if melhor.x < 0:
		return
	hovered = melhor
	# O mesmo caminho do botão direito: a simulação agenda a rota e a linha nasce dela, não
	# do ponteiro. Assim o quadro fotografa o estado que o jogador vê depois do clique.
	_click_move()
	# A captura também é registro: sem os números, a imagem não prova qual trecho é qual.
	print("linha na captura: unidade=%d destino=%d,%d custo=%d movimentos=%d rota=%d" % [
		unidade, melhor.x, melhor.y, melhor_custo, movimentos,
		jogo.rota_da_unidade(unidade).size()])
	var desenhados: Array[Vector3] = _linha_rota.pontos()
	var extensao := 0.0
	for i in range(1, desenhados.size()):
		extensao += Vector2(desenhados[i].x - desenhados[i - 1].x,
			desenhados[i].z - desenhados[i - 1].z).length()
	print("traco na captura: pontos=%d tracos=%d+%d divisao=%d extensao=%.2f" % [
		desenhados.size(), _linha_rota.tracos_do_turno(), _linha_rota.tracos_futuros(),
		_linha_rota.divisao(), extensao])


func _perparar_combate_para_captura(ponteiro_longe := false) -> void:
	# Monta uma cena de combate só para o quadro: inimigo ferido ao lado do guerreiro do jogador.

	var guerreiro := -1
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "guerreiro":
			guerreiro = int(u.id)
			break
	if guerreiro < 0:
		return
	var mim: Dictionary = jogo.unidade_por_id(guerreiro)
	if mim.is_empty():
		return
	var casa := Vector2i(-999, -999)
	for n in jogo.mapa.vizinhos(mim.tile):
		var p: Vector2i = n
		if not jogo.mapa.passavel(p):
			continue
		if not jogo.unidade_no_tile(p).is_empty() or not jogo.cidade_no_tile(p).is_empty():
			continue
		casa = p
		break
	if casa == Vector2i(-999, -999):
		return
	var rival: int = jogo._criar_unidade(1, "guerreiro", casa, 0)
	var alvo: Dictionary = jogo.unidade_por_id(rival)
	if alvo.is_empty():
		return
	alvo.vida = 55
	mim.movimentos = 2
	_sincronizar_pecas()
	_center_on(mim.tile)
	_select(guerreiro)
	# Ponteiro longe é o caso novo da captura: o cartão tem de ficar aberto pelo alvo único.
	hovered = Vector2i(-999, -999) if ponteiro_longe else casa
	_previa_chave = ""
	_atualizar_previa()
	print("previa na captura: ponteiro=%s cartao=%s custo='%s'" % [
		"longe" if ponteiro_longe else str(hovered),
		str(hud._cartao_previa.visible), String(hud._lbl_prev_custo.text)])


func _perparar_unidade_para_captura(tipo: String) -> void:
	# Mesma porta do jogador: seleciona a unidade no mapa e o cartão abre com a grade de ações
	# que a tabela manda para o tipo. Sem nada inventado para a foto.
	var escolhida := -1
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == tipo:
			escolhida = int(u.id)
			break
	if escolhida < 0:
		# A partida começa com colono e guerreiro. O tipo que não está no mapa entra só para a
		# foto, numa casa livre ao lado, porque o batedor é a única unidade que enche as cinco
		# ações da grade e ela precisa aparecer no cartão.
		var casa := Vector2i(-999, -999)
		for u in jogo.unidades:
			if int(u.dono) != 0:
				continue
			for n in jogo.mapa.vizinhos(u.tile):
				var p: Vector2i = n
				if not jogo.mapa.passavel(p):
					continue
				if not jogo.unidade_no_tile(p).is_empty() or not jogo.cidade_no_tile(p).is_empty():
					continue
				casa = p
				break
			if casa != Vector2i(-999, -999):
				break
		if casa == Vector2i(-999, -999):
			push_warning("captura sem casa livre para " + tipo)
			return
		escolhida = jogo._criar_unidade(0, tipo, casa, 3)
		_sincronizar_pecas()
	var unidade: Dictionary = jogo.unidade_por_id(escolhida)
	if unidade.is_empty():
		return
	_center_on(unidade["tile"])
	_select(escolhida)


func _frame_for_shot() -> void:
	# A captura nao quer dica de ponteiro pendurada no meio da imagem: o texto do Libera ja
	# aparece na linha do proprio no, entao o HUD desliga a dica enquanto fotografia.
	hud.captura = true
	if aviso_contado_na_captura:
		# Mesmo aviso três vezes: o cartão do topo passa a escrever o contador.
		for i in 3:
			hud.avisar("Produção concluída: Monumento")
	if aviso_removido_na_captura:
		# Dois cartões distintos e o clique direito no primeiro: o segundo continua na pilha.
		hud.avisar("Aviso antigo: a estrada foi interditada")
		hud.avisar("O aviso antigo saiu com o clique direito")
		var primeiro: PanelContainer = null
		for filho in hud._pilha_avisos.get_children():
			for neto in filho.find_children("*", "Label", true, false):
				if (neto as Label).text == "Aviso antigo: a estrada foi interditada":
					primeiro = filho as PanelContainer
					break
			if primeiro != null:
				break
		if primeiro != null:
			var clique_direito := InputEventMouseButton.new()
			clique_direito.button_index = MOUSE_BUTTON_RIGHT
			clique_direito.pressed = true
			primeiro.gui_input.emit(clique_direito)
		print("avisos na captura: %d" % hud._pilha_avisos.get_child_count())
	if cidade_na_captura:
		_perparar_cidade_para_captura()
	if vila_na_captura:
		_perparar_vila_para_captura()
	if nevoa_na_captura:
		await _perparar_nevoa_para_captura()
	if tecnologia_na_captura:
		if pesquisa_na_captura:
			# Escolhe a pesquisa pela mesma porta do jogador: o botão Cancelar só é montado para
			# quem tem pesquisa em andamento, e a captura precisa dele visível.
			for raiz in ["agricultura", "mineracao", "pastoreio"]:
				var escolha: Dictionary = jogo.executar({
					"tipo": "pesquisar", "tecnologia": raiz, "jogador": DONO_HUMANO})
				if bool(escolha.get("ok", false)):
					print("pesquisa na captura: %s" % raiz)
					await get_tree().process_frame
					break
		# Mesma porta do jogador (T) e o mesmo estado que a tela recebe em partida.
		_tecla_do_teste(KEY_T)
		await get_tree().process_frame
		# O ponteiro parado num nó disponível: a captura mostra a borda acesa, que o clique por
		# tecla não acende. O estado entra pelo mesmo caminho do mouse_entered do botão do nó.
		var fluxo_tec: Control = hud._fluxo_tec
		if fluxo_tec != null:
			for tec_id in fluxo_tec._por_id.keys():
				if str(fluxo_tec._estados.get(tec_id, "")) == "disponivel":
					fluxo_tec._ao_entrar(tec_id)
					break
			await get_tree().process_frame
			var no_aceso := str(fluxo_tec._sob_o_ponteiro)
			if no_aceso != "":
				var estado_aceso := str(fluxo_tec._estados.get(no_aceso, ""))
				var aceso: StyleBoxFlat = fluxo_tec._caixa(estado_aceso, true)
				var repouso: StyleBoxFlat = fluxo_tec._caixa(estado_aceso, false)
				print("ponteiro na tecnologia: no=%s estado=%s repouso=%s %dpx aceso=%s %dpx" % [
					no_aceso, estado_aceso, repouso.border_color.to_html(false),
					repouso.border_width_top, aceso.border_color.to_html(false),
					aceso.border_width_top])
	if diplomacia_na_captura:
		# Mesma porta do jogador (D). A captura mostra o retrato de abertura: opinião
		# neutra, sem memória, com a proposta de promessa e as ações que já cabem. O encontro
		# entra marcado porque a captura é da tela aberta, não do aviso de povo desconhecido.
		jogo.marcar_contato(jogo.DONO_RIVAL)
		var visao_da_guerra: Dictionary = {}
		if guerra_na_captura:
			# A guerra entra pela mesma função do botão, não por um campo escrito à mão: o que a
			# imagem mostrar é o que a declaração de guerra deixa na relação.
			var guerra: Dictionary = jogo.executar_diplomacia(DiplomaciaScript.GUERRA)
			visao_da_guerra = _dados_da_diplomacia()
			print("guerra na captura: ok=%s opiniao=%d faixa=%s guerra=%s" % [
				str(guerra.get("ok", false)), int(visao_da_guerra.get("opiniao", 0)),
				str(visao_da_guerra.get("faixa", "")), str(visao_da_guerra.get("guerra", false))])
		if cordial_na_captura:
			# O tributo é a ação de verdade que sobe a opinião; a captura não escreve faixa à mão.
			var tributo: Dictionary = jogo.executar_diplomacia(DiplomaciaScript.TRIBUTO)
			visao_da_guerra = _dados_da_diplomacia()
			print("cordial na captura: ok=%s opiniao=%d faixa=%s" % [
				str(tributo.get("ok", false)), int(visao_da_guerra.get("opiniao", 0)),
				str(visao_da_guerra.get("faixa", ""))])
		if guerra_dela_na_captura:
			# A declaração vem do rival, pela mesma função que o primeiro golpe dele usa: é o
			# caminho que não cobra opinião do jogador (ressalva 11) e por isso deixa a "Pedir
			# paz" habilitada. Nada aqui inventa relação: a mesa lê o que a partida guardou.
			jogo._registrar_guerra_do_ataque(jogo.DONO_RIVAL, jogo.DONO_DA_VEZ)
			visao_da_guerra = _dados_da_diplomacia()
			var acoes: Dictionary = visao_da_guerra.get("acoes", {})
			var da_paz: Dictionary = acoes.get(DiplomaciaScript.PAZ, {})
			print("guerra dela na captura: opiniao=%d faixa=%s guerra=%s paz=%s motivo=%s" % [
				int(visao_da_guerra.get("opiniao", 0)), str(visao_da_guerra.get("faixa", "")),
				str(visao_da_guerra.get("guerra", false)), str(da_paz.get("ok", false)),
				str(da_paz.get("motivo", ""))])
		_tecla_do_teste(KEY_D)
		if guerra_na_captura or cordial_na_captura:
			await get_tree().process_frame
			# O humor é lido da placa que a HUD desenhou, não de uma conta repetida aqui: a prova
			# é que a tela escolheu a chapa de raiva a partir da relação que ela recebeu.
			var placa: Dictionary = hud.placa_do_lider()
			print("placa na captura: humor=%s chapa_do_humor=%s tem_png=%s" % [
				str(placa.get("humor", "")), str(placa.get("chapa_do_humor", false)),
				str(placa.get("tem_png", false))])
	if combate_na_captura:
		_perparar_combate_para_captura(previa_longe_na_captura)
	if fichas_na_captura:
		# Primeiro contato (senão a ficha do outro povo não existe) e um turno virado pela porta
		# do jogador, que é o que enche a linha do feito. Duas chamadas, nenhum estado inventado.
		jogo.marcar_contato(jogo.DONO_RIVAL)
		hud.atualizar(jogo, {})
		_next_turn()
		var nomes: Array[String] = []
		for f in hud.fichas_do_turno():
			if f["visivel"]:
				nomes.append("%s (%s)" % [f["nome"], f["feito"]])
		print("fichas na captura: %s" % " | ".join(nomes))
	if unidade_na_captura != "":
		_perparar_unidade_para_captura(unidade_na_captura)
	if casa_na_captura:
		_perparar_casa_para_captura()
	if gasto_na_captura:
		await _perparar_gasto_para_captura()
	if ociosa_na_captura:
		# A marca só nasce quando existe cidade do jogador: a captura funda a cidade do colono
		# selecionado e mede a marca na tela, com o painel fechado, como o jogador a vê.
		_found_city()
		await get_tree().process_frame
		var medida := _medir_marca_da_cidade()
		if medida.is_empty():
			print("marca na captura: nenhuma cidade do jogador")
		else:
			print("marca na captura: cidade=%d existe=%s visivel=%s px=%.1f altura=%.2f" % [
				int(medida["cidade"]), str(medida["existe"]), str(medida["visivel"]),
				float(medida["px"]), float(medida["altura"])])
	if linha_na_captura:
		_perparar_linha_para_captura()
	if menu_na_captura:
		_abrir_menu()
		if menu_opcoes_na_captura:
			# Mesma porta do item "Configurações" do menu: a tela abre por cima da coluna.
			hud.abrir_configuracoes()
	if partida_nova_na_captura or partida_escolhida_na_captura:
		# Mesma porta do menu: a tela abre com o sorteio da semente, como para o jogador.
		_abrir_partida_nova()
		if partida_escolhida_na_captura:
			_preparar_partida_escolhida_para_captura()
	if salvamentos_na_captura:
		# Mesma porta do menu, com uma pasta de demonstração: a lista abre como o jogador vê.
		_preparar_salvamentos_para_captura()
	if fim_na_captura:
		_forcar_vitoria_por_cultura()
		_verificar_fim()
	if textura_desligada_na_captura:
		# Par de comparação do documento de arte: o mesmo quadro sem a textura procedural.
		grid.ajustar_textura(0.0)
	# Tipografia: as telas de captura (tecnologia, diplomacia, menu, partida nova, salvamentos)
	# nascem nas chamadas acima, depois do _setup_hud. Aplicar de novo aqui garante que o quadro
	# fotografado é o quadro com o tema, e a chamada é um no-op quando nada nasceu depois.
	if carregamento_na_captura:
		# A captura fotografa a cortina no ponto em que o jogador a vê ao Começar: barra
		# subindo, nação escrita e a dica da vez. O quadro sai em 1,5 s, antes do teto de
		# 2,4 s que a própria tela usa para não prender ninguém.
		var cortina = _garantir_carregamento()
		var nacao := _nacao_do_jogador()
		cortina.mostrar(nacao)
		cortina.marcar(0.62)
		await get_tree().process_frame
		print("carregamento na captura: visivel=%s fracao=%.2f nacao=%s dica=%s cabe=%s" % [
			str(cortina.esta_visivel()), cortina.fracao_atual(), nacao, cortina.dica_atual(),
			str(cortina.dica_atual().length() <= 96)])
	_aplicar_tema()
	await get_tree().create_timer(1.4).timeout
	if cidade_na_captura and lista_na_captura and hud._rolo_cidade != null:
		# A lista vem em blocos (unidades primeiro, edifícios depois) e os itens travados ficam
		# no resumo do fim: a captura rola até lá depois do quadro assentado, senão o
		# ScrollContainer ainda não sabe o teto.
		var rolo: ScrollContainer = hud._rolo_cidade
		rolo.scroll_vertical = 100000
		await get_tree().process_frame
		# Um espaçador do tamanho exato da sobra, posto antes do resumo, faz o fim da lista
		# coincidir com o começo de uma linha. Sem ele a primeira linha visível sai cortada ao
		# meio e a imagem parece defeito de layout em vez de rolagem.
		var altura := float(hud.CIDADE_LINHA)
		var conteudo: float = hud._lista_cidade.get_combined_minimum_size().y
		var sobra := fmod(maxf(0.0, conteudo - rolo.size.y), altura)
		if sobra > 0.5:
			var espacador := Control.new()
			espacador.custom_minimum_size = Vector2(0.0, altura - sobra)
			espacador.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hud._lista_cidade.add_child(espacador)
			hud._lista_cidade.move_child(espacador, hud._lista_cidade.get_child_count() - 2)
			await get_tree().process_frame
			rolo.scroll_vertical = 100000
			await get_tree().process_frame
	if turno_na_captura and hud != null:
		# O primeiro dos dois cliques do botão do turno, pela função que o botão chama. A
		# unidade com movimento é forçada porque a captura também roda perto do fim do turno.
		for unid_captura in jogo.unidades:
			if int(unid_captura.get("dono", -1)) == DONO_HUMANO:
				unid_captura["movimentos"] = int(unid_captura.get("movimentos_max", 2))
				break
		_virar_turno_do_botao()
		await get_tree().process_frame
		print("turno na captura: armado=%s texto=%s largura=%.0f unidades=%d" % [
			str(hud.turno_armado()), hud.texto_do_turno(),
			hud._btn_turno.size.x, _unidades_sem_ordem()])
	if cancelar_na_captura:
		# O primeiro dos dois cliques, pela mesma função que o botão chama. Depois do quadro
		# assentado, porque o botão só ganha a largura armada quando o painel já foi medido.
		hud._pedir_cancelar()
		await get_tree().process_frame
		print("cancelar na captura: armado=%s texto=%s cor=%s largura=%.0f" % [
			str(hud.cancelar_armado()), hud.texto_do_cancelar(),
			str(hud.cor_do_cancelar()), hud._btn_cancelar_fila.size.x])
		var dica: Label = hud._lbl_cid_dica_fila
		var fonte_dica: Font = dica.get_theme_font("font")
		var px_dica: int = dica.get_theme_font_size("font_size")
		print("dica na captura: caixa=%.0f,%.0f tamanho=%.0fx%.0f fonte=%d, texto=%.0f px, cabe=%s" % [
			dica.position.x, dica.position.y, dica.size.x, dica.size.y, px_dica,
			fonte_dica.get_string_size(String(dica.text), HORIZONTAL_ALIGNMENT_LEFT, -1, px_dica).x,
			str(fonte_dica.get_string_size(String(dica.text), HORIZONTAL_ALIGNMENT_LEFT, -1,
				px_dica).x <= dica.size.x)])
		print("coluna da dica: fim da caixa=%.0f, fim do trilho=%.0f, cartao=%.0f,%.0f mais %.0fx%.0f" % [
			dica.global_position.x + dica.size.x,
			hud._trilho_cidade.global_position.x + hud._trilho_cidade.size.x,
			hud._painel_cidade.global_position.x, hud._painel_cidade.global_position.y,
			hud._painel_cidade.size.x, hud._painel_cidade.size.y])
	if vez_na_captura:
		# Acende a placa do centro de baixo pela mesma função da virada de turno, com o primeiro
		# dono da IA e a posição dele na fila. A imagem passa a provar o indicador de quem está
		# jogando, que fora da captura só existe por um quadro no meio da espera.
		# O contato entra marcado porque a placa escreve o nome do povo: sem contato ela
		# escreveria "Povo desconhecido", que é o certo na partida cega e inútil na imagem.
		jogo.marcar_contato(jogo.DONO_RIVAL)
		_mostrar_vez(DONO_RIVAL, 1, maxi(int(jogo.numero_de_donos()) - JogoScript.DONO_RIVAL, 1))
		await get_tree().process_frame
		var caixa: Control = hud._caixa_da_vez
		print("vez na captura: texto=%s caixa=%.0fx%.0f em %.0f,%.0f" % [
			hud.vez_em_exibicao(), caixa.size.x, caixa.size.y, caixa.global_position.x,
			caixa.global_position.y])
	await RenderingServer.frame_post_draw
	print("medida da captura: janela=%s visivel=%s escala=%.2f cartao=%s" % [
		str(get_window().size), str(get_viewport().get_visible_rect().size),
		get_window().content_scale_factor, str(hud._cartao_unidade.get_global_rect())])
	if _linha_rota != null:
		# O que a imagem realmente tem: lido depois de assentar o quadro, e não no clique, quando
		# a malha da rota ainda não tinha sido reconstruída.
		var desenhados: Array[Vector3] = _linha_rota.pontos()
		var extensao := 0.0
		for i in range(1, desenhados.size()):
			extensao += Vector2(desenhados[i].x - desenhados[i - 1].x,
				desenhados[i].z - desenhados[i - 1].z).length()
		print("traco no quadro: visivel=%s pontos=%d tracos=%d+%d divisao=%d extensao=%.2f" % [
			str(_linha_rota.visivel()), desenhados.size(), _linha_rota.tracos_do_turno(),
			_linha_rota.tracos_futuros(), _linha_rota.divisao(), extensao])
		if selecionada >= 0:
			var da_vez: Dictionary = jogo.unidade_por_id(selecionada)
			if not da_vez.is_empty():
				# Movimento que sobrou na unidade no instante do quadro: é ele que decide quantos
				# traços saem no tom do turno e quantos saem no tom dos próximos turnos.
				print("traco e movimento: unidade=%d movimentos=%d passos=%d" % [
					selecionada, int(da_vez.get("movimentos", 0)), desenhados.size() - 1])
		if desenhados.size() >= 2 and rig != null and rig.cam != null:
			# Onde os pontos caem na imagem: é o que decide se o traço comprido do modelo cabe
			# no quadro, e compara o desenho com a casa que ele deveria ligar.
			var tela_ini: Vector2 = rig.cam.unproject_position(desenhados[0])
			var tela_fim: Vector2 = rig.cam.unproject_position(desenhados[desenhados.size() - 1])
			print("traco na tela: inicio=%.0f,%.0f fim=%.0f,%.0f" % [
				tela_ini.x, tela_ini.y, tela_fim.x, tela_fim.y])
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(shot_path)
	print("captura: ", shot_path, " erro=", err)
	if salvamentos_na_captura:
		# A pasta de demonstração existiu só para o quadro: não fica na pasta do jogador.
		_apagar_pasta_da_captura("user://captura_salvamentos")
	get_tree().quit()


func _frame_do_titulo() -> void:
	# Captura da tela de título: sem HUD e sem partida para preparar, só a espera do quadro
	# assentar (a fonte e o desenho do _draw) e a fotografia. O tamanho sai do viewport, não de
	# uma constante: em 1600x900 a imagem é 1600x900, e numa janela maior ela cresce junto.
	# O relógio do motor está parado no modo captura (TIME do shader em zero), então esta espera
	# ignora o time_scale de propósito: são 1,2 s de relógio de parede para a fonte e o desenho
	# assentarem, não 1,2 s de jogo.
	_aplicar_tema()
	await get_tree().create_timer(1.2, true, false, true).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(shot_path)
	print("captura: ", shot_path, " erro=", err, " tamanho=", img.get_width(), "x", img.get_height())
	get_tree().quit()


func _autotest() -> void:
	await get_tree().create_timer(0.4).timeout
	# A névoa fica desligada nas provas antigas: elas contam peça visível na tela, medem a faixa
	# do terreno e comparam quadro com quadro, e com metade do mapa coberto as contagens e as
	# medidas deixariam de valer. A prova da névoa liga e desliga a camada por conta própria.
	sem_nevoa = true
	_aplicar_nevoa_no_minimapa()
	_sincronizar_pecas()
	print("unidades no início: ", jogo.unidades.size(), " cidades: ", jogo.cidades.size())
	print("assinatura inicial: ", jogo.assinatura().hash())
	# A prova de quadro da textura vem antes de todas: ela fotografa o enquadramento de abertura, e as
	# provas seguintes mexem em seleção, câmera e painéis. Rodada no meio, a faixa medida já não é a
	# mesma e o par de capturas não compara o que se quer comparar.
	await _autotest_textura()
	await _autotest_ponteiro()

	var u: Dictionary = jogo.unidade_por_id(selecionada)
	_ok_print(not u.is_empty(), "há unidade selecionada")
	var alvo := _terra_livre_perto(u.tile)
	var caminho: Array = jogo.caminho(u.tile, alvo, int(u.movimentos))
	print("teste caminho: ", caminho)
	if not caminho.is_empty():
		await _mover_selecionada(alvo)
		print("após mover: tile=", jogo.unidade_por_id(selecionada).tile)

	var colono_id := -1
	for uni in jogo.unidades:
		if String(uni.tipo) == "colono" and int(uni.dono) == 0:
			colono_id = int(uni.id)
			break
	_ok_print(colono_id >= 0, "o jogador tem colono")
	if colono_id >= 0:
		_select(colono_id)
		var cidades_antes: int = jogo.cidades.size()
		# A tecla passa pelo _unhandled_input de verdade, não por chamada direta.
		var tecla_b := InputEventKey.new()
		tecla_b.keycode = KEY_B
		tecla_b.pressed = true
		Input.parse_input_event(tecla_b)
		await get_tree().process_frame
		_ok_print(jogo.cidades.size() == cidades_antes + 1, "tecla B funda cidade pelo caminho do teclado")
	print("após fundar: cidades=", jogo.cidades.size(), " unidades=", jogo.unidades.size())
	# O jogador clica na cidade que acabou de nascer. Se o clique não abrir o painel,
	# não há como escolher produção sem descobrir a tecla C.
	if not _cidade_do_jogador().is_empty():
		var cidade: Dictionary = _cidade_do_jogador()
		var casa_cidade: Vector2i = cidade.tile
		hovered = casa_cidade
		_click_select()
		_ok_print(hud.cidade_em_exibicao() == int(cidade.id), "clique na cidade abre o painel")
		_click_select()
		_ok_print(hud.cidade_em_exibicao() == -1, "segundo clique na cidade fecha o painel")
		_click_select()
		_ok_print(hud.cidade_em_exibicao() == int(cidade.id), "terceiro clique abre de novo")
		var opcoes: Array = jogo.cidade_detalhe(int(cidade.id)).get("opcoes", [])
		_ok_print(not opcoes.is_empty(), "o painel da cidade tem opção de produção para escolher")
		if not opcoes.is_empty():
			var escolha: Dictionary = opcoes[0]
			_produzir(int(cidade.id), String(escolha.id))
			var fila := String(jogo.cidade_detalhe(int(cidade.id)).get("fila", ""))
			_ok_print(fila == String(escolha.id), "escolher a produção pela cidade entra na fila")
			# Cancelar é clique no botão do painel, e o clique passa pelo sinal do HUD
			# em vez de chamar a simulação por fora. São dois cliques: o primeiro arma e
			# não toca na simulação, o segundo cancela.
			hud._pedir_cancelar()
			var armado: Dictionary = jogo.cidade_detalhe(int(cidade.id))
			_ok_print(hud.cancelar_armado()
				and String(armado.get("fila", "")) == String(escolha.id),
				"o primeiro clique arma o Cancelar e a fila continua de pé")
			_ok_print(hud.texto_do_cancelar().begins_with("Cancela"),
				"o botão armado escreve o que se perde: " + hud.texto_do_cancelar())
			hud._pedir_cancelar()
			var cancelado: Dictionary = jogo.cidade_detalhe(int(cidade.id))
			_ok_print(String(cancelado.get("fila", "")) == ""
				and int(cancelado.get("progresso", 0)) == 0,
				"o segundo clique limpa a fila e o progresso")
			# Cidade sem casa livre para a unidade pronta fica travada: o painel tem de
			# dizer isso, não prometer "Neste turno" para sempre.
			var c_ref: Dictionary = jogo.cidade_por_id(int(cidade.id))
			c_ref.fila = "guerreiro"
			c_ref.progresso = 999
			c_ref.travada = true
			var det_travada: Dictionary = jogo.cidade_detalhe(int(cidade.id))
			_ok_print(bool(det_travada.get("travada", false))
				and String(det_travada.get("motivo_travada", "")) != "",
				"a cidade travada entrega o motivo para o painel")
			hud.mostrar_cidade(det_travada)
			_ok_print(hud._lbl_cid_fila_turnos.text == "Travada",
				"o painel escreve Travada no lugar dos turnos restantes")
			c_ref.fila = ""
			c_ref.progresso = 0
			c_ref.travada = false
			hud.mostrar_cidade(jogo.cidade_detalhe(int(cidade.id)))
	# Arrasto da câmera e linha da rota da fase 17: as provas ficam aqui porque precisam de uma
	# cidade do jogador no mapa, e é aqui que a primeira cidade acabou de nascer.
	await _autotest_linha_e_arrasto()
	hovered = Vector2i(-1, -1)
	# Fechar o jogo e voltar: grava a partida, muda o estado, carrega e compara a
	# assinatura da simulação antes e depois. Sem isso o jogador perde tudo ao sair.
	var caminho_teste := "user://autotest_partida.json"
	var escreveu: Dictionary = SalvarScript.gravar(caminho_teste,
		SalvarScript.montar(jogo.retrato_para_arquivo()))
	_ok_print(bool(escreveu.get("ok", false)), "F5 grava a partida em arquivo")
	var assinatura_salva: String = jogo.assinatura()
	var hash_salvo: int = assinatura_salva.hash()
	var turno_salvo: int = jogo.turno
	var cidades_salvas: int = jogo.cidades.size()
	_next_turn()
	_next_turn()
	_ok_print(jogo.assinatura().hash() != hash_salvo, "virar turno muda a partida em memória")
	var leu: Dictionary = SalvarScript.ler(caminho_teste)
	_ok_print(bool(leu.get("ok", false)), "F9 lê o arquivo salvo")
	var voltou := bool(jogo.carregar_retrato(Dictionary(leu.get("estado", {}))))
	_ok_print(voltou, "a partida volta para a simulação")
	# A prova abaixo é a que mais custa descobrir quando reprova, então ela diz qual linha da
	# assinatura divergiu em vez de só acusar: em 13/12/2026 o general voltava com a casa sentinela
	# e o log não contava isso.
	var assinatura_voltou: String = jogo.assinatura()
	if assinatura_voltou != assinatura_salva:
		var linhas_antes: PackedStringArray = assinatura_salva.split("\n")
		var linhas_depois: PackedStringArray = assinatura_voltou.split("\n")
		var mostradas := 0
		for indice in range(mini(linhas_antes.size(), linhas_depois.size())):
			if linhas_antes[indice] == linhas_depois[indice] or mostradas >= 6:
				continue
			print("diverge salvo: %s" % linhas_antes[indice])
			print("diverge lido : %s" % linhas_depois[indice])
			mostradas += 1
		if linhas_antes.size() != linhas_depois.size():
			print("diverge quantidade de linhas: salvo %d, lido %d" % [
				linhas_antes.size(), linhas_depois.size()])
	_ok_print(assinatura_voltou == assinatura_salva, "a assinatura da simulação é a mesma da salva")
	_ok_print(jogo.turno == turno_salvo, "o turno volta ao valor salvo")
	_ok_print(jogo.cidades.size() == cidades_salvas, "as cidades voltam na mesma quantidade")
	_ok_print(typeof(jogo.unidades[0].tile) == TYPE_VECTOR2I, "a casa da unidade volta como Vector2i")
	_sincronizar_pecas()
	_ok_print(unidades_view.size() == jogo.unidades.size(), "a cena redesenha as unidades carregadas")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_teste))
	# Edifício comprado tem de mudar alguma coisa: antes Monumento, Biblioteca e Mercado
	# não mexiam na barra de cima e Muralha e Quartel não defendiam nada.
	var cid_jogador := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			cid_jogador = int(c.id)
			break
	_ok_print(cid_jogador >= 0, "há cidade do jogador para as provas de edifício")
	if cid_jogador >= 0:
		var rend_antes: Dictionary = jogo.rendimento(0)
		var c_obj: Dictionary = jogo.cidade_por_id(cid_jogador)
		var eds: Array = c_obj.get("edificios", [])
		eds.append("monumento")
		c_obj.edificios = eds
		var rend_depois: Dictionary = jogo.rendimento(0)
		_ok_print(int(rend_depois.cultura) == int(rend_antes.cultura) + 2,
			"o Monumento soma 2 de cultura no rendimento do turno")
		var def_antes: int = jogo.defesa_da_cidade(cid_jogador)
		var eds_muro: Array = c_obj.get("edificios", [])
		eds_muro.append("muralha")
		c_obj.edificios = eds_muro
		_ok_print(jogo.defesa_da_cidade(cid_jogador) == def_antes + 3,
			"a Muralha soma 3 de defesa na cidade")
	for i in range(12):
		_next_turn()
	print("turno final: ", jogo.turno, " | ouro=", jogo.jogador(0).ouro,
		" | pesquisa=", jogo.estado_pesquisa(0).atual,
		" | concluídas=", jogo.estado_pesquisa(0).concluidas.size())
	await _autotest_combate()
	await _autotest_grupo()
	print("assinatura final: ", jogo.assinatura().hash())
	await get_tree().create_timer(0.4).timeout
	if shot_path != "":
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(shot_path)
		print("captura do teste: ", shot_path)
	# Avisos com o painel da cidade aberto: antes a pilha desaparecia atrás dele, e é
	# ali que nascem as recusas de produção e o aviso de cancelamento.
	var cidade_para_aviso: int = -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			cidade_para_aviso = int(c.id)
			break
	if cidade_para_aviso >= 0 and hud._pilha_avisos != null:
		hud.mostrar_cidade(jogo.cidade_detalhe(cidade_para_aviso))
		hud.avisar("prova de aviso com o painel aberto")
		_ok_print(hud._pilha_avisos.visible
			and hud._pilha_avisos.position.x + hud._pilha_avisos.size.x <= 1204.0
			and _ultimo_aviso(hud._pilha_avisos).contains("painel aberto"),
			"o aviso aparece fora da área do painel da cidade em vez de sumir")
		hud.esconder_cidade()
	# C sem cidade em foco precisa responder, não voltar calado.
	if hud._pilha_avisos != null:
		_select(-1)
		hovered = Vector2i(-1, -1)
		_alternar_cidade()
		_ok_print(_ultimo_aviso(hud._pilha_avisos).contains("Nenhuma cidade em foco"),
			"C sem cidade em foco mostra um aviso na tela")
	# O botão do turno com unidade que ainda pode agir: o clique mais repetido da tela não pode
	# gastar o turno inteiro por engano. A prova chama a função do botão, que é onde a guarda
	# mora; a tecla N continua no caminho direto de _next_turn, porque tecla apertada é decisão.
	var unidade_da_guarda: Dictionary = {}
	for unid_guarda in jogo.unidades:
		if int(unid_guarda.get("dono", -1)) == DONO_HUMANO:
			unidade_da_guarda = unid_guarda
			break
	if not unidade_da_guarda.is_empty():
		unidade_da_guarda["movimentos"] = int(unidade_da_guarda.get("movimentos_max", 2))
		var turno_da_guarda := int(jogo.turno)
		_virar_turno_do_botao()
		_ok_print(int(jogo.turno) == turno_da_guarda and hud.turno_armado()
			and hud.texto_do_turno().begins_with("Virar mesmo?"),
			"o primeiro clique no botão do turno arma e escreve quantas unidades esperam ordem: "
			+ hud.texto_do_turno())
		_ok_print(_ultimo_aviso(hud._pilha_avisos).contains("clique de novo"),
			"o botão armado explica o segundo clique no aviso")
		_virar_turno_do_botao()
		# O turno novo devolve o movimento, então o rótulo de repouso volta já com o aviso de
		# quantas unidades esperam ordem (ou só a ação, quando nenhuma tem movimento).
		var pendentes_novos := _unidades_sem_ordem()
		var repouso_esperado := "Próximo turno  N"
		if pendentes_novos > 0:
			repouso_esperado = "%d podem agir  ·  Próximo turno  N" % pendentes_novos
		_ok_print(int(jogo.turno) == turno_da_guarda + 1 and not hud.turno_armado()
			and hud.texto_do_turno() == repouso_esperado,
			"o segundo clique vira o turno e devolve o rótulo de repouso: " + hud.texto_do_turno())
		# Frente 4 do doc 100: a unidade com rota longa já tem ordem e não pode entrar na conta
		# de quem ainda pode agir. A rota longa para no meio do turno com `movimentos > 0`; sem
		# esta exceção o botão dizia "sem ordem" e o amigo procurava na tela uma unidade que já
		# tinha ordem. A prova põe uma rota na unidade e confere a conta e o rótulo.
		var unidade_da_rota: Dictionary = {}
		for unid_rota in jogo.unidades:
			if int(unid_rota.get("dono", -1)) == DONO_HUMANO \
					and int(unid_rota.get("movimentos", 0)) > 0 \
					and (unid_rota.get("rota", []) as Array).is_empty():
				unidade_da_rota = unid_rota
				break
		if not unidade_da_rota.is_empty():
			var conta_antes := _unidades_sem_ordem()
			unidade_da_rota["rota"] = [unidade_da_rota.tile]
			var conta_com_rota := _unidades_sem_ordem()
			hud.mostrar_pendentes(conta_com_rota)
			# Com zero pendentes o rótulo de repouso é só "Próximo turno  N"; o plural só
			# aparece quando sobra ao menos uma unidade sem ordem.
			var texto_esperado := "Próximo turno  N"
			if conta_com_rota > 0:
				texto_esperado = "%d podem agir  ·  Próximo turno  N" % conta_com_rota
			_ok_print(conta_com_rota == conta_antes - 1 and hud.texto_do_turno() == texto_esperado,
				"unidade com rota longa sai da conta de quem pode agir: de %d para %d, botão '%s'"
					% [conta_antes, conta_com_rota, hud.texto_do_turno()])
			unidade_da_rota["rota"] = []
			hud.mostrar_pendentes(conta_antes)
		else:
			_ok_print(false, "há unidade do jogador com movimento e sem rota para a prova da rota longa")
	else:
		_ok_print(false, "há unidade do jogador para a prova do botão do turno")
	# Sem unidade com movimento, um clique basta: a guarda não pode virar pedágio.
	for unid_parada in jogo.unidades:
		if int(unid_parada.get("dono", -1)) == DONO_HUMANO:
			unid_parada["movimentos"] = 0
	var turno_direto := int(jogo.turno)
	_virar_turno_do_botao()
	_ok_print(int(jogo.turno) == turno_direto + 1 and not hud.turno_armado(),
		"com todas as unidades sem movimento o botão vira o turno num clique só")
	# Marca de cidade ociosa: quem fecha o painel precisa ver no mapa qual cidade parou de
	# produzir (G19 do roteiro do jogador). A marca é só da cidade do jogador, só sem fila.
	var cidade_da_marca: Dictionary = {}
	for cid_marca in jogo.cidades:
		if int(cid_marca.get("dono", -1)) == DONO_HUMANO:
			cidade_da_marca = cid_marca
			break
	if not cidade_da_marca.is_empty():
		cidade_da_marca["fila"] = ""
		cidade_da_marca["progresso"] = 0
		_sincronizar_pecas()
		# O pulso é medido em três fases fixas: no meio (escala base), no topo e no vale. Sem
		# fixar o instante, a prova leria um tamanho aleatório do relógio.
		_pulsar_marcas_de_cidade(0.0)
		var medida_ociosa := _medir_marca_da_cidade()
		var px_ociosa := float(medida_ociosa.get("px", 0.0))
		_ok_print(bool(medida_ociosa.get("existe", false))
			and bool(medida_ociosa.get("visivel", false)) and px_ociosa >= 8.0,
			"a cidade do jogador sem fila ganha marca no mapa: %.1f px de lado" % px_ociosa)
		_ok_print(float(medida_ociosa.get("altura", 0.0)) > 0.2,
			"a marca flutua acima do telhado, em y=%.2f acima do chão"
			% float(medida_ociosa.get("altura", 0.0)))
		_pulsar_marcas_de_cidade(0.374)
		var px_no_topo := float(_medir_marca_da_cidade().get("px", 0.0))
		_pulsar_marcas_de_cidade(1.122)
		var px_no_vale := float(_medir_marca_da_cidade().get("px", 0.0))
		_ok_print(px_no_topo > px_ociosa * 1.10 and px_no_vale < px_ociosa * 0.90
			and px_no_vale >= 7.0,
			"a marca pulsa entre %.1f e %.1f px (base %.1f) para chamar o olho"
			% [px_no_vale, px_no_topo, px_ociosa])
		_pulsar_marcas_de_cidade(0.0)
		var item_da_marca := ""
		for opcao in jogo.opcoes_producao(DONO_HUMANO):
			if String(opcao.get("bloqueio", "")) == "":
				item_da_marca = String(opcao.get("id", ""))
				break
		var escolha_da_marca: Dictionary = jogo.executar({"tipo": "produzir",
			"cidade": int(cidade_da_marca.id), "item": item_da_marca})
		_sincronizar_pecas()
		_ok_print(String(cidade_da_marca.get("fila", "")) == item_da_marca
			and bool(_medir_marca_da_cidade().get("visivel", true)) == false,
			"com fila escolhida a marca some do mapa (%s em %s)"
			% [item_da_marca, String(escolha_da_marca.get("motivo", "aceito"))])
		# Item 1 do doc 100: além da marca no mapa, o fechamento do turno avisa em texto a
		# cidade sem fila. A prova limpa a pilha e chama o mesmo aviso que `_depois_do_turno`
		# chama, com a cidade ociosa de verdade: o texto tem de bater com a conta.
		cidade_da_marca["fila"] = ""
		_sincronizar_pecas()
		hud.limpar_avisos()
		_avisar_cidades_ociosas()
		var ociosas_na_prova := _cidades_sem_producao()
		var texto_ocioso := _ultimo_aviso(hud._pilha_avisos)
		_ok_print(ociosas_na_prova.size() == 1 and hud.avisos_na_tela() == 1
			and texto_ocioso == "1 cidade sua está sem produção",
			"o fim do turno avisa a cidade sem produção: '%s'" % texto_ocioso)
		_ok_print(_texto_das_cidades_ociosas(2) == "2 cidades suas estão sem produção",
			"o aviso concorda no plural com duas cidades ociosas: '%s'"
			% _texto_das_cidades_ociosas(2))
		cidade_da_marca["fila"] = item_da_marca
		_sincronizar_pecas()
		hud.limpar_avisos()
		_avisar_cidades_ociosas()
		_ok_print(_cidades_sem_producao().is_empty() and hud.avisos_na_tela() == 0,
			"cidade com fila escolhida volta a calar o aviso de produção")
		# Cidade do rival sem fila não ganha marca: a conta é do jogador, e marca em tudo é
		# marca que ninguém olha.
		var cidade_rival_marca: Dictionary = {}
		for cid_rival_marca in jogo.cidades:
			if int(cid_rival_marca.get("dono", -1)) != DONO_HUMANO:
				cidade_rival_marca = cid_rival_marca
				break
		if not cidade_rival_marca.is_empty():
			cidade_rival_marca["fila"] = ""
			_sincronizar_pecas()
			_ok_print(not marcas_de_cidade.has(int(cidade_rival_marca.id)),
				"cidade do rival sem fila não ganha marca no mapa")
		else:
			_ok_print(false, "há cidade do rival para a prova da marca")
	else:
		_ok_print(false, "há cidade do jogador para a prova da marca ociosa")
	# Guarnição do adversário não pode virar seleção do jogador.
	var cidade_rival := Vector2i(-1, -1)
	for c in jogo.cidades:
		if int(c.dono) != 0:
			cidade_rival = c.tile
			break
	if cidade_rival != Vector2i(-1, -1):
		var unidade_rival: Dictionary = {}
		for unid_rival in jogo.unidades:
			if int(unid_rival.get("dono", 0)) != 0:
				unidade_rival = unid_rival
				break
		if unidade_rival.is_empty():
			_ok_print(false, "há unidade do rival para a prova de guarnição")
		else:
			var casa_original: Vector2i = unidade_rival.tile
			unidade_rival.tile = cidade_rival
			hovered = cidade_rival
			# Ressalva 3 do dono: cidade de outro dono não abre o painel do jogador, que é a
			# lista de produção do império dele. O clique pede o dono: cidade do rival abre a
			# conversa com quem a governa, e cidade-estado ou bárbaro respondem com aviso,
			# porque não têm tela de relação no jogo.
			var dona := int(jogo.cidade_no_tile(cidade_rival).get("dono", -1))
			var podia_abrir := bool(dona == jogo.DONO_RIVAL and jogo.conhece(jogo.DONO_RIVAL))
			hud.esconder_diplomacia()
			_click_select()
			_ok_print(selecionada < 0 and hud.cidade_em_exibicao() < 0
				and hud.diplomacia_em_exibicao() == podia_abrir,
				"clique na guarnição do rival não seleciona a unidade dele nem abre painel alheio")
			hud.esconder_diplomacia()
			unidade_rival.tile = casa_original
			hud.esconder_cidade()
	else:
		_ok_print(false, "há cidade do rival para a prova de guarnição")
	# Caminhos de entrada que antes voltavam calados: cada um tem de deixar aviso na tela.
	await _autotest_entrada()
	# Tela de tecnologia: teclas, exclusão mútua com a cidade, os cinco estados dos nós e o
	# comando que passa pela simulação.
	await _autotest_tecnologia()
	# Lista de produção com a linha bloqueada e o motivo escrito nela, o campo de renomear
	# cidade e o controle que para a unidade com rota agendada.
	await _autotest_construcoes_da_cidade()
	await _autotest_renomear_cidade()
	await _autotest_parar_rota()
	# Encaixe da dica da barra do topo e a tecla G da grade de leitura: as duas são medidas
	# na geometria do HUD e na malha do grid, não no olho.
	await _autotest_dica_da_barra()
	# Fatia 5: o cartão do F1 com busca quando a lista passa de 30 atalhos, com a tecla de
	# verdade no teclado (F1, letras, Esc) e a modalidade que impede tela de abrir atrás dele.
	await _autotest_atalhos_com_busca()
	await _autotest_grade_de_leitura()
	# Escolha da pesquisa: a tela lista só o que a simulação oferece, o cartão mostra a
	# escolha e a tela volta sozinha quando a pesquisa termina sem próxima escolha.
	await _autotest_escolha_da_pesquisa()
	# Tela de diplomacia: a tecla D, o líder com nome e título, a opinião com a palavra da
	# faixa, os motivos com turno, as seis ações com motivo de recusa e o comando que passa
	# pela simulação sem cobrar quando ela recusa.
	await _autotest_diplomacia()
	# Painel da casa na tecla I, o rendimento que ele mostra, a compra passando pela
	# simulação e a exclusão mútua com o painel da cidade.
	await _autotest_casa()
	# Economia da fase 11 na tela: felicidade da cidade, conta da produção e ouro líquido.
	await _autotest_economia()
	# Cidade desenhada: a peça da cena nasce do modelo, senta no tampo do hexágono, cabe no
	# orçamento de triângulo e é refeita quando muda o que ela desenha.
	await _autotest_cidade()
	# A placa de nome da cidade: o retângulo que o jogador vê, o nome em caixa alta e os números
	# iguais aos da simulação, com a câmera em cima da capital e devolvida ao lugar depois.
	await _autotest_placas()
	# A casa com duas peças: militar e civil dividem a casa e o clique reveza entre elas, senão a
	# peça de baixo nunca seria alcançável pelo ponteiro.
	await _autotest_revezo()
	# Unidade e cenário desenhados: a peça autoral virou malha com o material único, assentou no
	# tampo do hexágono, cabe no teto medido e o cenário só nasce onde o tipo de terreno deixa.
	await _autotest_modelos()
	# Fronteira desenhada no mapa: malha por aresta, reconstrução só quando muda e
	# malha vazia quando não há território.
	await _autotest_fronteira()
	# Névoa de guerra: os três estados na contagem, a tinta que multiplica sem sombra, o
	# hexágono com sobra e a peça do adversário que só aparece dentro da visão.
	await _autotest_nevoa()
	# Som: o nó dentro da cena, o clique do jogador que toca de verdade, o interruptor do cartão
	# de opções que cala tudo e o rótulo que diz em que estado o jogo está.
	await _autotest_som()
	# Opções do título: o item que era um cartão de um botão abre a mesma tela de Configurações
	# da partida, aplica o ajuste e grava no arquivo. É a queixa de 06/12/2026, provada.
	await _autotest_opcoes_do_titulo()
	# Tutorial e vitória: o cartão do canto conta os cinco passos e depois passa a mostrar
	# o caminho da vitória; o painel de fim traz motivo, Legado e as três condições.
	await _autotest_vitoria()
	# Menu inicial: abrir, continuar, carregar desabilitado sem arquivo, Esc e F10 e a
	# nova partida que zera a contagem do tutorial.
	await _autotest_menu()
	# Tela T17 (partida nova): tamanho, semente e adversário escolhidos com clique de verdade, o
	# Começar que chega na simulação, o Voltar que não mexe na partida e as teclas da tela.
	await _autotest_partida_nova()
	# Abertura automática da pesquisa: a partida nasce sem pesquisa escolhida e a tela
	# aparece sozinha. Fica aqui porque reinicia a partida, e o R abaixo reinicia de novo.
	await _autotest_abertura_da_pesquisa()
	# R apaga a partida: o primeiro toque arma e não muda nada, o segundo em até
	# quatro segundos recomeça. Fica por último porque zera o estado do teste. A partida
	# que o R recomeça é a que a T17 configurou, e o R não passa pela tela: o mapa e a nação
	# e o líder do jogador continuam valendo. A lista de oponentes não entra na conta: sem
	# oponente escolhido na tela, ele sai da semente nova que o R sorteia.
	var largura_do_r: int = int(jogo.mapa.largura)
	var altura_do_r: int = int(jogo.mapa.altura)
	var povo_do_r: String = String(jogo.povo_jogador)
	var lider_do_r: String = String(jogo.lider_jogador)
	var turno_antes_do_r: int = jogo.turno
	_pedir_recomeco()
	_ok_print(jogo.turno == turno_antes_do_r, "o primeiro R não recomeça a partida")
	_pedir_recomeco()
	_ok_print(jogo.turno == 1 and unidades_view.size() == jogo.unidades.size(),
		"o segundo R recomeça a partida e a cena redesenha as unidades")
	_ok_print(int(jogo.mapa.largura) == largura_do_r and int(jogo.mapa.altura) == altura_do_r
		and String(jogo.povo_jogador) == povo_do_r and String(jogo.lider_jogador) == lider_do_r,
		"e o R recomeça no mapa e com a nação e o líder da T17, sem abrir a tela (%dx%d, %s, %s)"
			% [largura_do_r, altura_do_r, povo_do_r, lider_do_r])
	# O alcance de ataque na seleção (item 6 do doc 100) e o anel da unidade gasta ficam por
	# último: o segundo anda uma unidade e vira o turno; o primeiro só cria e desmonta peças.
	await _autotest_alcance_de_ataque()
	await _autotest_anel_de_gasto()
	print("log provas_ok=", autotest_oks, " falhas=", autotest_falhas)
	if autotest_falhas > 0:
		print("AUTOTEST FALHOU: ", autotest_falhas, " prova(s)")
		get_tree().quit(1)
		return
	print("AUTOTEST OK")
	get_tree().quit()


func _autotest_som() -> void:
	# Som gerado em código (decisão 002): não há arquivo para conferir, então o que se prova é o
	# caminho de verdade, do clique do jogador até o barramento de áudio, e o interruptor do
	# cartão de opções. Fora da árvore só se prova contrato; aqui a cena está montada.
	_ok_print(_som != null and is_instance_valid(_som) and _som.is_inside_tree(),
		"o nó de som existe dentro da cena")
	if _som == null:
		return
	_ok_print(_som.quantas_vozes() == 4, "o nó de som montou quatro vozes, montou %d"
		% _som.quantas_vozes())
	_ok_print(_som.tem_cache("turno") and _som.tem_cache("clique"),
		"o pré-aquecimento deixou as ondas prontas antes do primeiro pedido")
	# O clique do jogador numa unidade dele é o caminho real: _click_select escolhe a peça e o
	# som sai por _tocar, sem o teste chamar o nó de som diretamente.
	var antes: int = _som.toques()
	var unidade_do_clique := -1
	for unidade in jogo.unidades:
		if int(unidade.get("dono", 0)) == DONO_HUMANO:
			unidade_do_clique = int(unidade.id)
			break
	_ok_print(unidade_do_clique >= 0, "há unidade do jogador para a prova do clique")
	if unidade_do_clique >= 0:
		var casa_da_unidade: Vector2i = jogo.unidade_por_id(unidade_do_clique).tile
		hovered = casa_da_unidade
		_select(-1)
		_click_select()
		_ok_print(selecionada == unidade_do_clique or selecionada >= 0,
			"o clique na unidade do jogador seleciona a peça")
		_ok_print(_som.toques() > antes, "e esse clique toca, toques %d para %d"
			% [antes, _som.toques()])
	# A tecla de turno é o som mais audível do jogo: o pedido tem de sair pelo mesmo caminho.
	_ok_print(_som.pico("turno") > 0.0, "a onda de turno tem amostra não nula")
	# A tela de Configurações é a porta do jogador: o botão de verdade chama o main pela conexão
	# de sinal, e não por uma chamada direta do teste.
	var tela = hud.tela_de_configuracoes()
	_ok_print(tela != null, "o menu tem a tela de Configurações")
	if tela != null:
		_ok_print(tela.linhas_construidas() == ConfigScript.chaves().size(),
			"a tela desenha os %d ajustes, desenhou %d"
				% [ConfigScript.chaves().size(), tela.linhas_construidas()])
		hud.abrir_configuracoes()
		_ok_print(hud.configuracoes_abertas(), "o item Configurações abre a tela")
		var botao: Button = tela.botao_do_valor("som_mudo")
		_ok_print(botao != null and botao.text == "Desligado",
			"a linha Silêncio começa desligada, escreveu %s" % tela.texto_de("som_mudo"))
		if botao != null:
			botao.pressed.emit()
			_ok_print(not som_ligado() and _som.esta_mudo(),
				"o valor da tela desliga o som e cala o barramento")
			_ok_print(AudioServer.is_bus_mute(AudioServer.get_bus_index(Som.CANAL_MESTRE)),
				"o barramento Master fica mudo de verdade")
			_ok_print(tela.texto_de("som_mudo") == "Ligado",
				"a tela passa a escrever Ligado, escreveu %s" % tela.texto_de("som_mudo"))
			var mudos: int = _som.toques()
			_tocar("turno")
			_ok_print(_som.toques() == mudos, "com o som desligado o pedido de turno não toca")
			botao.pressed.emit()
			_ok_print(som_ligado() and not _som.esta_mudo(), "o mesmo valor religa o som")
			_ok_print(not AudioServer.is_bus_mute(AudioServer.get_bus_index(Som.CANAL_MESTRE)),
				"e o barramento Master volta a soar")
			var religados: int = _som.toques()
			_tocar("turno")
			_ok_print(_som.toques() > religados, "religado, o mesmo pedido volta a tocar")
		hud.fechar_configuracoes()
		_ok_print(not hud.configuracoes_abertas(), "fechar a tela devolve o menu")
	# Volume em dB: 50% linear não é 50 dB, é -6,02 dB. A prova mede o barramento de verdade e
	# devolve o ajuste ao valor do arquivo no fim, sem gravar nada.
	var volume_antes: int = int(config.obter_numero("som_volume"))
	config.definir("som_volume", 50)
	_aplicar_configuracao("som_volume")
	var medido := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Som.CANAL_MESTRE))
	_ok_print(absf(medido - linear_to_db(0.5)) < 0.01,
		"50%% no ajuste vira %.2f dB no barramento" % medido)
	# Os dois canais: com o som do jogo desligado o turno cala e o clique de interface continua;
	# é o que separa "silenciei o jogo" de "silenciei a interface".
	config.definir("som_jogo", false)
	config.definir("som_interface", true)
	_aplicar_configuracao("som_jogo")
	var antes_do_jogo: int = _som.toques()
	_tocar("turno")
	_ok_print(_som.toques() == antes_do_jogo, "com o som do jogo desligado o turno não toca")
	var antes_da_interface: int = _som.toques()
	_tocar("clique")
	_ok_print(_som.toques() > antes_da_interface, "e o clique de interface continua soando")
	config.definir("som_jogo", true)
	config.definir("som_volume", volume_antes)
	_aplicar_configuracao("")


func _autotest_opcoes_do_titulo() -> void:
	# A queixa de 06/12/2026, com o print na mão: "Opções" do menu principal abria um cartão com
	# um botão de tela cheia e um parágrafo listando o que faltava. O jogador via a lista do que
	# não existia e nenhum volume para ajustar. Agora o item monta a mesma tela de Configurações
	# da partida, com a tabela de dez ajustes, e o ajuste feito ali é aplicado e vai para o
	# arquivo. Aqui o título é montado como o jogo monta, num CanvasLayer da raiz, e o clique é o
	# mesmo alvo que o jogador aperta.
	var camada := CanvasLayer.new()
	camada.name = "TituloDaProvaDeOpcoes"
	camada.layer = 6
	add_child(camada)
	var tela = TituloScript.new()
	tela.modo = TituloScript.MODO_TITULO
	camada.add_child(tela)
	tela.definir_config(config)
	tela.montar()
	# Os sinais são os do jogo: o título não aplica nada por conta própria, ele pede ao main.
	tela.pedido_configuracao.connect(_ao_mudar_configuracao)
	tela.pedido_som.connect(_som_pedido)
	tela.mostrar_opcoes()
	_ok_print(tela.opcoes_em_exibicao(), "Opções do título abre a tela de Configurações")
	var opcoes = tela.tela_de_configuracoes()
	_ok_print(opcoes != null and opcoes.linhas_construidas() == ConfigScript.chaves().size(),
		"a tela do título desenha os %d ajustes, desenhou %d"
			% [ConfigScript.chaves().size(), 0 if opcoes == null else opcoes.linhas_construidas()])
	if opcoes == null:
		camada.queue_free()
		return
	# O arquivo do jogador é backup e volta como estava no fim: a prova grava de verdade, para
	# provar que grava, sem deixar o volume dele mexido.
	var tinha_arquivo := FileAccess.file_exists(ConfigScript.CAMINHO)
	var arquivo_antes := ""
	if tinha_arquivo:
		var original := FileAccess.open(ConfigScript.CAMINHO, FileAccess.READ)
		if original != null:
			arquivo_antes = original.get_as_text()
			original.close()
	var volume_antes: int = int(config.obter_numero("som_volume"))
	var direcao := -1 if volume_antes > 0 else 1
	var alvo: Button = opcoes.botao_de("som_volume", direcao)
	_ok_print(alvo != null, "a linha do volume tem alvo de clique")
	if alvo != null:
		alvo.pressed.emit()
		_ok_print(int(config.obter_numero("som_volume")) != volume_antes,
			"o clique no título muda o ajuste de verdade (%d para %d)"
				% [volume_antes, int(config.obter_numero("som_volume"))])
		var relido := ConfigFile.new()
		var leu := relido.load(ConfigScript.CAMINHO) == OK
		var gravado: int = int(relido.get_value("som", "som_volume", -1))
		_ok_print(leu and gravado == int(config.obter_numero("som_volume")),
			"e o ajuste feito no título fica gravado em user://config.cfg (arquivo diz %d)" % gravado)
	# Devolve o estado e o arquivo do jogador.
	config.definir("som_volume", volume_antes)
	_aplicar_configuracao("som_volume")
	if tinha_arquivo:
		var volta := FileAccess.open(ConfigScript.CAMINHO, FileAccess.WRITE)
		if volta != null:
			volta.store_string(arquivo_antes)
			volta.close()
	elif FileAccess.file_exists(ConfigScript.CAMINHO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ConfigScript.CAMINHO))
	_ok_print(int(config.obter_numero("som_volume")) == volume_antes,
		"o ajuste volta ao valor do jogador no fim da prova")
	tela.fechar_opcoes()
	_ok_print(not tela.opcoes_em_exibicao(), "fechar a tela devolve o menu do título")
	_ok_print(tela.botao_do_menu_com_foco() == "Opções", "e o foco volta ao item Opções")
	camada.queue_free()


func _autotest_cidade() -> void:
	# A cidade desenhada é vista, não regra: as provas conferem que a peça da cena nasce do
	# modelo, assenta no tampo do hexágono, gasta o que o contrato permite e é refeita quando
	# muda o que ela desenha. Nenhuma delas lê tabela chumbada: o número sai da malha montada.
	var c: Dictionary = _cidade_do_jogador()
	_ok_print(not c.is_empty(), "há cidade do jogador para a prova da vista")
	if c.is_empty():
		return
	var id := int(c.id)
	var tile: Vector2i = c.tile
	_ok_print(cidades_view.has(id), "a cidade do jogador tem peça na cena")
	if not cidades_view.has(id):
		return
	var node: Node3D = cidades_view[id]
	var esperado: Vector3 = grid.tile_to_world(tile.x, tile.y) + Vector3(0.0, grid.tile_top(tile), 0.0)
	_ok_print(node.position.distance_to(esperado) < 0.001,
		"a peça da cidade assenta no tampo do hexágono, sem flutuar")
	_ok_print(is_equal_approx(node.scale.x, 1.30) and is_equal_approx(node.scale.y, node.scale.z),
		"a cidade é desenhada maior que a casa, com escala uniforme")
	_ok_print(node.get_child_count() == 3, "a peça da cidade tem a praça, o nó dos prédios e o nó das melhorias")
	if node.get_child_count() < 3:
		return
	var praca := node.get_child(0) as MeshInstance3D
	_ok_print(praca != null and praca.mesh != null, "a cidade tem a praça hexagonal no chão")
	if praca != null and praca.mesh != null:
		var faces_da_praca: int = (praca.mesh as ArrayMesh).get_faces().size() / 3
		_ok_print(faces_da_praca == 18, "a praça hexagonal custa dezoito triângulos")
		_ok_print(praca.material_override == construcao.material_unico(),
			"a praça usa o mesmo material único da cidade")
	var predios := node.get_child(1) as Node3D
	var quantos: int = construcao.predios(c).size()
	_ok_print(predios != null and predios.get_child_count() == quantos,
		"a cidade desenha um prédio para cada item da vista")
	if predios == null:
		return
	var um_material := true
	var acima_da_praca := true
	var soma := 0
	for filho in predios.get_children():
		var mi := filho as MeshInstance3D
		if mi == null or mi.mesh == null:
			um_material = false
			continue
		if mi.material_override != construcao.material_unico():
			um_material = false
		if mi.position.y < ConstrucaoScript.PRACA_ALTURA - 0.001:
			acima_da_praca = false
		soma += (mi.mesh as ArrayMesh).get_faces().size() / 3
	_ok_print(um_material, "toda a cidade sai com um material só, a cor viaja no vértice")
	_ok_print(acima_da_praca, "nenhum prédio afunda abaixo do piso da praça")
	_ok_print(soma <= ConstrucaoScript.TETO_TRIANGULOS,
		"a cidade inteira cabe no teto de triângulo da vista")
	_ok_print(soma == construcao.triangulos(c, _cor_do_dono(int(c.dono))),
		"o triângulo contado na cena é o mesmo que a vista promete")
	# A assinatura é o que decide refazer a peça: dono e população têm de mexer nela, senão a
	# cidade tomada pelo adversário continua na cor antiga e a que cresceu continua pequena.
	var outro_dono: Dictionary = c.duplicate()
	outro_dono["dono"] = 1 - int(c.get("dono", 0))
	_ok_print(_assinatura_da_cidade(outro_dono) != _assinatura_da_cidade(c),
		"a assinatura da cidade muda quando muda o dono")
	var maior: Dictionary = c.duplicate()
	maior["populacao"] = int(c.get("populacao", 1)) + 1
	_ok_print(_assinatura_da_cidade(maior) != _assinatura_da_cidade(c),
		"a assinatura da cidade muda quando a população cresce")
	# A melhoria erguida numa casa da cidade é a mesma história da população: se ela não mexer na
	# assinatura, a obra concluída nunca aparece no mapa. E a vista tem de montar uma peça por casa
	# melhorada, no tampo da própria casa e não no da praça.
	var sem_melhoria := _assinatura_da_cidade(c)
	var casa_da_obra := Vector2i(-1, -1)
	for casa_bruta in c.get("tiles", []):
		var casa: Vector2i = casa_bruta
		if casa != tile and String(jogo.melhoria_da_casa(casa)).is_empty():
			casa_da_obra = casa
			break
	_ok_print(casa_da_obra != Vector2i(-1, -1), "há casa livre no território para a prova da melhoria")
	if casa_da_obra != Vector2i(-1, -1):
		jogo.melhorias_das_casas[casa_da_obra] = "fazenda"
		_ok_print(_assinatura_da_cidade(c) != sem_melhoria,
			"a assinatura da cidade muda quando uma melhoria é erguida")
		var com_obra := _criar_cidade_view(c)
		var nos: Node3D = com_obra.get_child(2) as Node3D
		_ok_print(nos != null and nos.get_child_count() == 1,
			"a cidade desenha uma peça para a casa melhorada")
		if nos != null and nos.get_child_count() > 0:
			var peca := nos.get_child(0) as MeshInstance3D
			var topo_da_casa: Vector3 = grid.tile_to_world(casa_da_obra.x, casa_da_obra.y)
			topo_da_casa += Vector3(0.0, grid.tile_top(casa_da_obra), 0.0)
			_ok_print(peca != null and peca.top_level and peca.position.distance_to(topo_da_casa) < 0.001,
				"a peça da melhoria assenta no tampo da casa, fora da escala da praça")
			var da_peca := 0
			if peca != null and peca.mesh != null:
				da_peca = peca.mesh.get_faces().size() / 3
			_ok_print(da_peca > 0 and da_peca <= ModelosScript.TETO_CENARIO,
				"a peça da melhoria sai do módulo dentro do teto de cenário (medido %d)" % da_peca)
		com_obra.free()
		jogo.melhorias_das_casas.erase(casa_da_obra)
	# A vista de outra cidade nasce com o mesmo contrato, sem depender da peça que já está na cena.
	var extra := _criar_cidade_view(maior)
	_ok_print(extra.get_child(1).get_child_count() == construcao.predios(maior).size(),
		"a vista de uma cidade maior segue a mesma regra de contagem")
	extra.free()


func _autotest_modelos() -> void:
	# Peça autoral na cena: a unidade desenhada nasce da malha do conversor, com o material único
	# do mapa, base assentada no tampo do hexágono e custo dentro do teto medido. O cenário só
	# nasce onde o tipo de terreno deixa e sempre pousado no tampo do próprio tile.
	var vistas := 0
	for u in jogo.unidades:
		var view: MeshInstance3D = unidades_view.get(int(u.id), null)
		if view == null:
			continue
		vistas += 1
		var tipo := String(u.tipo)
		var arquetipo: String = modelos.arquetipo_de(tipo)
		var tri := 0
		if view.mesh != null and view.mesh.get_surface_count() > 0:
			tri = view.mesh.get_faces().size() / 3
		_ok_print(tri >= 6 and tri <= ModelosScript.TETO_POR_UNIDADE,
			"unidade %s desenha entre 6 e %d triângulos (medido %d)" % [tipo, ModelosScript.TETO_POR_UNIDADE, tri])
		_ok_print(arquetipo != "" and modelos.altura(arquetipo) > 0.2,
			"unidade %s tem arquétipo com altura medível (%s, %.2f)" % [tipo, arquetipo, modelos.altura(arquetipo)])
		_ok_print(view.material_override == modelos.material_unico(),
			"unidade %s usa o material único do mapa" % tipo)
		var tampo: float = grid.tile_top(u.tile) + UNIDADE_BASE
		_ok_print(absf(view.position.y - tampo) < 0.02,
			"unidade %s assenta no tampo do hexágono (%.3f contra %.3f)" % [tipo, view.position.y, tampo])
		var barra = barras_vida.get(int(u.id), null)
		if barra != null:
			_ok_print(barra.raiz.position.y >= modelos.altura(arquetipo) * ESCALA_DA_UNIDADE,
				"a barra de vida de %s fica acima do topo da peça" % tipo)
	_ok_print(vistas >= 2, "a cena abre com as duas unidades do jogador desenhadas (contadas %d)" % vistas)
	_ok_print(modelos.material_do_cenario() != modelos.material_unico()
			and modelos.material_do_cenario().albedo_texture == null,
		"o cenário fica no material chapado, sem o grão das unidades")

	# Cobertura do catálogo: os vinte e seis ids de data/sim/unidades.json mais os oito bárbaros da
	# fatia C8, todos em vinte e oito arquétipos, e cada peça dentro do teto do próprio papel. Eram
	# vinte e três até 10/12/2026, quando o colono ganhou peça própria no lugar de repetir o
	# trabalhador. O bárbaro entra nesta prova sem malha nova, vestindo o arquétipo da unidade da
	# mesma função, e é isso que impede o desenho dele de cair no marcador genérico.
	var arquetipos := {}
	var sem_peca := ""
	for id in modelos.ARQUETIPO.keys():
		var a: String = modelos.arquetipo_de(String(id))
		arquetipos[a] = true
		if modelos.triangulos_do_id(String(id)) <= 0:
			sem_peca = String(id)
	_ok_print(sem_peca == "", "todo id do catálogo tem peça com triângulo" + ("" if sem_peca == "" else " (falta %s)" % sem_peca))
	_ok_print(arquetipos.size() == 28, "os vinte e seis ids cabem em vinte e oito arquétipos (contados %d)" % arquetipos.size())
	# Cada arquétipo cabe no teto do próprio papel: 1200 nas catorze peças de forma e 2500 nas peças de
	# infantaria feitas no construtor, teto aprovado em 10/12/2026. Até essa data a prova usava o teto
	# único de 1200 e a legião, com 1284, reprovava aqui mesmo passando na suíte de modelos.
	var estourou := ""
	for a in arquetipos.keys():
		if modelos.triangulos(String(a), Color.WHITE) > ModelosScript.teto_da_peca(String(a)):
			estourou = "%s com %d de teto" % [String(a), ModelosScript.teto_da_peca(String(a))]
	_ok_print(estourou == "", "todo arquétipo de unidade cabe no teto do próprio papel, 1200 fora da infantaria e %d na infantaria%s" % [
		ModelosScript.TETO_DE_INFANTARIA, "" if estourou == "" else " (estourou %s)" % estourou])
	for peca in ModelosScript.CENARIO:
		var tri_peca: int = modelos.triangulos(String(peca), Color.WHITE)
		_ok_print(tri_peca > 0 and tri_peca <= ModelosScript.TETO_CENARIO,
			"peça de cenário %s cabe no teto de %d triângulos (medido %d)" % [String(peca), ModelosScript.TETO_CENARIO, tri_peca])

	_ok_print(cenario_raiz != null and cenario_raiz.get_child_count() >= 1,
		"o cenário foi montado com ao menos uma malha")
	var instancias := 0
	var fora_do_tipo := 0
	var fora_da_altura := 0
	var sem_material := 0
	var tiles_do_cenario := {}
	# Dois níveis: a pedra é filha direta do cenário, e as três silhuetas de árvore são filhas do
	# nó da mata, que também é filho do cenário. Contar só o primeiro nível veria a pedra e
	# perderia toda a floresta.
	for no in cenario_raiz.get_children():
		var donos: Array = []
		if no is MultiMeshInstance3D:
			donos.append(no)
		else:
			for filho in no.get_children():
				if filho is MultiMeshInstance3D:
					donos.append(filho)
		for no_mm in donos:
			var mm_no := no_mm as MultiMeshInstance3D
			if mm_no == null or mm_no.multimesh == null:
				continue
			if mm_no.material_override != modelos.material_do_cenario():
				sem_material += 1
			# A mata nova nomeia os nós como a vegetação antiga ("Arvores", "Arvores2" e
			# "Arvores3"): o prefixo é o que diz se a peça é árvore ou pedra.
			var e_arvore := String(mm_no.name).begins_with("Arvores")
			var permitidos := ["floresta"] if e_arvore else ["colina", "montanha"]
			var mm := mm_no.multimesh
			instancias += mm.instance_count
			for i in range(mm.instance_count):
				var pos: Vector3 = mm.get_instance_transform(i).origin
				var tile: Vector2i = grid.world_to_tile(pos)
				tiles_do_cenario[tile] = true
				if not permitidos.has(jogo.mapa.tipo(tile)):
					fora_do_tipo += 1
					continue
				if absf(pos.y - grid.tile_top(tile)) > 0.02:
					fora_da_altura += 1
	_ok_print(instancias > 20, "o mapa abre com cenário espalhado (contadas %d peças)" % instancias)
	_ok_print(fora_do_tipo == 0, "árvore só nasce em floresta e pedra só em colina ou montanha (fora %d)" % fora_do_tipo)
	_ok_print(fora_da_altura == 0, "peça de cenário pousa no tampo do próprio tile (fora %d)" % fora_da_altura)
	_ok_print(sem_material == 0, "toda malha de cenário usa o material único do mapa (fora %d)" % sem_material)
	var ocupado := 0
	for u in jogo.unidades:
		if tiles_do_cenario.has(u.tile):
			ocupado += 1
	_ok_print(ocupado == 0, "cenário não nasce no tile de uma unidade (ocupados %d)" % ocupado)
	# Floresta como massa: a mata agora é do módulo de árvores, com os modelos do forma, e a
	# vegetação só entrega pedra. A conta sai do módulo, que é quem decide quantas cabem na casa.
	_ok_print(vegetacao != null and vegetacao.arvores() == 0 and vegetacao.pedras() > 0,
		"a vegetação entrega só pedra, sem a árvore antiga (%d árvores, %d pedras)" % [
			0 if vegetacao == null else vegetacao.arvores(), 0 if vegetacao == null else vegetacao.pedras()])
	if arvores_da_mata != null:
		var por_casa := {}
		for posto in arvores_da_mata.postos():
			var casa_do_posto: Vector2i = posto["casa"]
			por_casa[casa_do_posto] = int(por_casa.get(casa_do_posto, 0)) + 1
		var minimo := 99
		var maximo := 0
		var cheias := 0
		for casa_contada in por_casa.keys():
			var quantas := int(por_casa[casa_contada])
			minimo = mini(minimo, quantas)
			maximo = maxi(maximo, quantas)
			if quantas >= 6:
				cheias += 1
		# Três é o piso de propósito: a beirada da mata abre clareira e fica com uma árvore a
		# menos, e o miolo vai até o teto de sete, como o módulo sorteia por semente da casa.
		_ok_print(not por_casa.is_empty() and minimo >= ArvoresScript.ARVORES_MIN,
			"cada casa de floresta com mata tem ao menos %d árvores (mínimo contado %d em %d casas)" % [
				ArvoresScript.ARVORES_MIN, minimo, por_casa.size()])
		_ok_print(maximo <= ArvoresScript.ARVORES_MAX,
			"nenhuma casa de floresta passa do teto de árvores (máximo contado %d, teto %d)" % [
				maximo, ArvoresScript.ARVORES_MAX])
		_ok_print(cheias >= 3,
			"a mata tem casa cheia, não só beirada (contadas %d casas com 6 ou mais árvores)" % cheias)
		_ok_print(arvores_da_mata.casas() == por_casa.size() and arvores_da_mata.instancias() ==
				arvores_da_mata.postos().size(),
			"a mata conta as próprias casas e instâncias (%d casas, %d árvores)" % [
				arvores_da_mata.casas(), arvores_da_mata.instancias()])
		_ok_print(arvores_da_mata.triangulos() > 0,
			"a mata conta os próprios triângulos (%d)" % arvores_da_mata.triangulos())



func _autotest_menu() -> void:
	# O menu cobre a tela antes da partida e barra o mapa. As provas abrem e fecham pelo
	# mesmo caminho do jogador (tecla de verdade) e conferem o que fica na tela.
	# Desde 05/12/2026 o cartão da vitória não aparece mais, então "o menu esconde o cartão"
	# passaria comparando dois vazios. A prova monta antes um cartão de tutorial conhecido e
	# cobra o sumiço e a volta dele, que é o comportamento que o jogador vê.
	hud.mostrar_tutorial({"progresso": "1 de 5", "texto": "prova do menu"})
	var cartao_antes: String = hud.progresso_em_exibicao()
	_ok_print(cartao_antes == "tutorial", "há um cartão no canto antes de abrir o menu")
	_abrir_menu()
	_ok_print(hud.menu_em_exibicao(), "o menu inicial abre")
	_ok_print(hud.progresso_em_exibicao() == "", "o menu esconde o cartão do tutorial")
	_ok_print(hud.menu_pode_carregar() == _tem_jogo_salvo(),
		"o botão de carregar segue a existência do arquivo salvo")
	_ok_print(not hud.cidade_em_exibicao() >= 0, "o menu fecha o painel da cidade")

	# A lista de salvamentos avisa o que se perde antes de o jogador escolher o arquivo: com a
	# partida viva a linha de baixo do título diz que abrir troca a partida em andamento.
	var lista_fechada_antes: bool = not salvamentos.aberto()
	_abrir_lista_de_salvamentos(true)
	_ok_print(lista_fechada_antes and salvamentos.aberto(),
		"o menu abre a lista de salvamentos por cima da partida")
	_ok_print(salvamentos.texto_do_subtitulo().contains("troca a partida em andamento"),
		"a lista avisa que abrir um arquivo troca a partida em andamento")
	# O retrato guarda o id do povo, e a coluna da civilização chegou a escrever "estados_unidos"
	# com o sublinhado do id. A prova cobra o nome escrito e o id desconhecido caindo nele mesmo.
	var civilizacao_escrita: String = String(salvamentos._texto_da_civilizacao(
		{"civilizacao": "estados_unidos"}))
	_ok_print(civilizacao_escrita == "Estados Unidos",
		"a coluna da civilização escreve o nome do povo, não o id do arquivo (saiu '%s')" % civilizacao_escrita)
	_ok_print(String(salvamentos._texto_da_civilizacao({"civilizacao": "povo_fora_do_catalogo"})) \
		== "povo_fora_do_catalogo", "id fora do catálogo continua legível em vez de virar vazio")
	salvamentos.abrir(caminho_salvo.get_base_dir(), false)
	_ok_print(not salvamentos.texto_do_subtitulo().contains("troca a partida"),
		"sem partida viva a lista volta a explicar só onde ficam os arquivos")
	salvamentos.fechar()
	await get_tree().process_frame
	_ok_print(hud.menu_em_exibicao(), "fechar a lista volta para o menu de onde ela veio")

	var turno_no_menu: int = jogo.turno
	var tecla_esc := InputEventKey.new()
	tecla_esc.keycode = KEY_ESCAPE
	tecla_esc.pressed = true
	Input.parse_input_event(tecla_esc)
	await get_tree().process_frame
	_ok_print(not hud.menu_em_exibicao(), "Esc fecha o menu")
	_ok_print(jogo.turno == turno_no_menu, "fechar o menu não mexe na partida")
	# Fechar o menu chama _atualizar_tutorial(), e é ele que decide o canto: cartão de tutorial
	# enquanto o tutorial corre, e nada depois dele, porque o cartão da vitória saiu em
	# 05/12/2026. A prova cobra essa decisão nos dois ramos em vez de "voltou alguma coisa".
	var tutorial_completo: bool = TutorialScript.concluido(tutorial)
	_ok_print(hud.progresso_em_exibicao() == ("" if tutorial_completo else "tutorial"),
		"fechar o menu devolve o canto ao que o tutorial manda (concluído: %s, antes: %s)" % [
			str(tutorial_completo), cartao_antes])

	var tecla_f10 := InputEventKey.new()
	tecla_f10.keycode = KEY_F10
	tecla_f10.pressed = true
	Input.parse_input_event(tecla_f10)
	await get_tree().process_frame
	_ok_print(hud.menu_em_exibicao(), "F10 reabre o menu durante a partida")

	var tecla_enter := InputEventKey.new()
	tecla_enter.keycode = KEY_ENTER
	tecla_enter.pressed = true
	Input.parse_input_event(tecla_enter)
	await get_tree().process_frame
	_ok_print(not hud.menu_em_exibicao(), "Enter continua a partida do ponto em que ela estava")
	_ok_print(jogo.turno == turno_no_menu, "continuar não recomeça a partida")

	# Com o menu aberto o mapa não aceita comando: um clique passa pelo tratador de
	# entrada de verdade e não abre o painel da cidade.
	_abrir_menu()
	if jogo.cidades.size() > 0:
		var clique := InputEventMouseButton.new()
		clique.button_index = MOUSE_BUTTON_LEFT
		clique.pressed = true
		clique.position = get_viewport().get_visible_rect().size * 0.5
		_unhandled_input(clique)
		_ok_print(hud.cidade_em_exibicao() < 0, "o menu barra o clique no mapa")
		_ok_print(hud.menu_em_exibicao(), "e continua aberto depois do clique")

	# O menu da partida não gera mapa nem abre a tela de partida nova: os seis itens dele vão
	# até "Menu principal", e a escolha de nação, líder e adversárias mora no Nova partida do
	# título (tools/teste_titulo.gd) e no botão do painel de fim (passo 11 de
	# _autotest_partida_nova). A prova aqui é a ausência do item antigo, para ninguém reabrir
	# dois caminhos para a mesma tela.
	_ok_print(hud.botao_do_menu_por_texto("Nova partida") == null,
		"o menu da partida não tem item nova partida, que agora é Menu principal")
	_ok_print(hud.botao_do_menu_por_texto("Menu principal") != null,
		"e tem o Menu principal, que é o caminho de volta ao título")


func _autotest_partida_nova() -> void:
	# Tela de partida nova: a escolha é em duas etapas, nação e depois líder, e a partida aceita
	# mais de um adversário. Tudo é feito com clique e tecla de verdade, e o que chega na
	# simulação é conferido no estado dela.
	#
	# Quem abre a tela é o Nova partida do título, pelo _pedido_nova_partida que
	# tools/teste_titulo.gd aciona, e o botão do painel de fim, provado no passo 11. O menu
	# da partida não tem mais esse item: os seis dele vão até "Menu principal", que volta ao
	# título. Aqui a tela é aberta pela função que os dois caminhos chamam, para a bateria não
	# depender de montar o título no meio.
	_abrir_partida_nova()

	# 1. A tela abre no mapa normal com as cinco vagas de IA ocupadas, como o Civ V abre a
	# configuração avançada. Chegar ao mapa sem oponente passou a exigir fechar as cinco, uma a
	# uma, porque a partida não começa sem adversária.
	_ok_print(hud.partida_nova_em_exibicao(), "a tela de partida nova abre")
	_ok_print(not hud.menu_em_exibicao(), "e o menu se fecha atrás dela")
	_ok_print(hud.tamanho_da_partida_nova() == "normal", "a tela abre com o mapa normal escolhido")
	_ok_print(hud.povo_da_partida_nova() == "", "e sem nação escolhida, porque o sorteio manda")
	_ok_print(hud.lider_da_partida_nova() == "", "sem nação escolhida não há líder escolhido")
	var sentadas_no_inicio: Array = hud.oponentes_da_partida_nova()
	_ok_print(sentadas_no_inicio.size() == 5,
		"e as cinco vagas de IA do mapa normal já vêm ocupadas, achou %d" % sentadas_no_inicio.size())
	_ok_print(hud.foco_da_partida_nova().begins_with("[x] Normal"),
		"e o foco começa no mapa normal (%s)" % hud.foco_da_partida_nova())
	var semente_inicial: int = hud.semente_da_partida_nova()
	_ok_print(semente_inicial >= 0 and semente_inicial <= 999999,
		"a tela abre com semente sorteada (%d)" % semente_inicial)
	var campo: LineEdit = hud.campo_da_partida_nova()
	_ok_print(campo != null and campo.text == str(semente_inicial),
		"o campo da semente mostra o número escolhido")
	# O resumo mudou em 10/12/2026 junto com a coluna: as adversárias não são mais sorteadas, são
	# as que o jogador senta nos slots, e o texto conta quantas são.
	var resumo_inicial: String = hud.resumo_da_partida_nova()
	_ok_print(resumo_inicial == "Mapa normal, semente %d, nação e líder sorteados, contra 5"
		% semente_inicial, "o resumo abre no formato do contrato: %s" % resumo_inicial)
	_ok_print(not resumo_inicial.contains("rival"),
		"e o resumo não usa a palavra interna rival: %s" % resumo_inicial)
	_ok_print(hud.resumo_cabe_na_linha(), "e o resumo cabe numa linha só do cartão")
	var cortina: Panel = hud.cortina_da_partida_nova()
	_ok_print(cortina != null, "a tela tem cortina própria")
	if cortina != null:
		var tinta: Color = cortina.get_theme_stylebox("panel").bg_color
		_ok_print(cortina.get_global_rect() == Rect2(0.0, 0.0, 1600.0, 900.0),
			"a cortina cobre o quadro inteiro (%s)" % cortina.get_global_rect())
		_ok_print(is_equal_approx(tinta.a, 1.0), "e é opaca (alfa %.2f)" % tinta.a)

	# 2. A coluna da direita é de slots de jogador, um por vaga, e não uma lista de nações: o
	# slot 1 é o seu e os outros cinco são as vagas de IA, como no Civ V.
	_ok_print(hud.botao_da_adversaria(5) != null and hud.botao_da_adversaria(6) == null,
		"a coluna de jogadores tem os seis slots")
	_ok_print(hud.slot_ativo_da_partida_nova() == 0,
		"e o slot 1 abre ativo, achou %d" % hud.slot_ativo_da_partida_nova())
	var eu: Button = hud.botao_da_adversaria(0)
	_ok_print(_texto_de(eu, "Rotulo") == "Sortear pela semente",
		"o slot 1 escreve o sorteio enquanto a nação não foi escolhida: %s"
			% _texto_de(eu, "Rotulo"))
	_ok_print(_texto_de(eu, "Estado") == "VOCÊ", "e se identifica como o seu")
	var vistos := {}
	for i in range(1, 6):
		var vaga: Button = hud.botao_da_adversaria(i)
		var escrito := _texto_de(vaga, "Rotulo")
		_ok_print(escrito != "" and escrito != "Vaga livre",
			"o slot %d escreve a nação que o ocupa: %s" % [i + 1, escrito])
		_ok_print(_texto_de(vaga, "Estado") == "IA",
			"e o slot %d se identifica como IA (%s)" % [i + 1, _texto_de(vaga, "Estado")])
		vistos[escrito] = true
	_ok_print(vistos.size() == 5, "as cinco vagas têm nações distintas, achou %d" % vistos.size())

	# 3. A sua nação vem da coluna da esquerda e senta no slot 1; a nação que a ocupava numa vaga
	# de IA sai dela, porque a simulação não aceita o mesmo povo dos dois lados.
	var povos: Array = jogo.lideres_para_escolha()
	_ok_print(povos.size() == 8, "a tela recebe as oito nações da simulação, achou %d" % povos.size())
	if povos.size() < 6:
		return
	_ok_print(hud.botao_da_nacao(0) != null, "a coluna das nações abre com a linha do sorteio")
	if hud.botao_da_nacao(0) != null:
		_ok_print(String(hud.botao_da_nacao(0).get_meta("id", "")) == "",
			"e ela é o sorteio pela semente, sem id de nação")
	_ok_print(hud.botao_da_nacao(povos.size() + 1) == null,
		"a coluna das nações acaba na oitava, sem linha a mais")
	_ok_print(hud.botao_de_lider(0) == null,
		"sem nação escolhida a coluna dos líderes fica sem cartão")
	var alvo: Dictionary = povos[1]
	var id_alvo := String(alvo.get("id", ""))
	var lideres_do_alvo: Array = alvo.get("lideres", [])
	_ok_print(lideres_do_alvo.size() == 2,
		"a nação escolhida tem dois líderes (%s, %d)" % [id_alvo, lideres_do_alvo.size()])
	if lideres_do_alvo.size() < 2:
		return
	var linha_da_nacao: Button = hud.botao_da_nacao(2)
	_ok_print(linha_da_nacao != null, "a tela tem a linha da segunda nação da lista")
	if linha_da_nacao == null:
		return
	await _clicar(linha_da_nacao)
	_ok_print(hud.povo_da_partida_nova() == id_alvo,
		"clicar a linha escolhe a nação (%s)" % id_alvo)
	_ok_print(_texto_de(linha_da_nacao, "Rotulo").begins_with("[x] "),
		"e a linha da nação escolhida fica marcada (%s)" % _texto_de(linha_da_nacao, "Rotulo"))
	_ok_print(_texto_de(linha_da_nacao, "Rotulo").contains(String(alvo.get("nome", ""))),
		"com o nome da nação (%s)" % String(alvo.get("nome", "")))
	_ok_print(_texto_de(linha_da_nacao, "Unidade") != "",
		"e a unidade exclusiva dela embaixo (%s)" % _texto_de(linha_da_nacao, "Unidade"))
	var depois_da_escolha: Array = hud.oponentes_da_partida_nova()
	_ok_print(not depois_da_escolha.has(id_alvo),
		"a nação escolhida para você sai da vaga de IA que a tinha")
	_ok_print(depois_da_escolha.size() == 5,
		"e a vaga dela se recompõe com outra nação: cinco sentadas, achou %d"
			% depois_da_escolha.size())
	_ok_print(_texto_de(eu, "Rotulo") == String(alvo.get("nome", "")),
		"o slot 1 passa a escrever a sua nação: %s" % _texto_de(eu, "Rotulo"))
	_ok_print(hud.resumo_da_partida_nova().ends_with("contra 5"),
		"o resumo conta as cinco: %s" % hud.resumo_da_partida_nova())
	_ok_print(hud.botao_de_lider(0) != null and hud.botao_de_lider(1) != null,
		"a coluna dos líderes passa a mostrar os dois da nação")
	_ok_print(hud.botao_de_lider(2) == null, "e nenhum cartão além dos dois")

	# 4. O líder é a segunda escolha: o cartão marca o escolhido e o resumo acompanha.
	var primeiro_lider: Dictionary = lideres_do_alvo[0]
	var segundo_lider: Dictionary = lideres_do_alvo[1]
	_ok_print(hud.lider_da_partida_nova() == String(primeiro_lider.get("id", "")),
		"escolher a nação já marca o primeiro líder dela")
	_ok_print(_texto_de(hud.botao_de_lider(0), "Nome").begins_with("[x] "),
		"e o cartão do primeiro líder fica marcado")
	_ok_print(not _texto_de(hud.botao_de_lider(1), "Nome").begins_with("[x] "),
		"enquanto o do segundo não fica")
	await _clicar(hud.botao_de_lider(1))
	var id_do_segundo := String(segundo_lider.get("id", ""))
	_ok_print(hud.lider_da_partida_nova() == id_do_segundo,
		"clicar o segundo cartão escolhe o líder dele (%s)" % id_do_segundo)
	_ok_print(_texto_de(hud.botao_de_lider(1), "Nome").begins_with("[x] "),
		"e a marca passa para o cartão clicado")
	_ok_print(not _texto_de(hud.botao_de_lider(0), "Nome").begins_with("[x] "),
		"e sai do primeiro")
	# A premissa mudou de propósito em 04/12/2026: o cartão passou a mostrar só o epíteto na
	# segunda linha, porque repetir o nome gastava a largura e cortava o texto no meio da
	# palavra (o título inteiro continua no rótulo do leitor de tela, em set_meta("rotulo")).
	var titulo_inteiro := String(segundo_lider.get("titulo", ""))
	var epiteto_esperado := titulo_inteiro
	if titulo_inteiro.contains(","):
		epiteto_esperado = titulo_inteiro.split(",")[1].strip_edges()
	_ok_print(_texto_de(hud.botao_de_lider(1), "Titulo") == epiteto_esperado,
		"o cartão mostra o epíteto do líder (%s)" % _texto_de(hud.botao_de_lider(1), "Titulo"))
	_ok_print(_texto_de(hud.botao_de_lider(1), "Eixo") != "",
		"e o eixo de personalidade dele (%s)" % _texto_de(hud.botao_de_lider(1), "Eixo"))
	_ok_print(hud.resumo_da_partida_nova().contains("você com %s" % String(alvo.get("nome", ""))),
		"o resumo nomeia a nação do jogador: %s" % hud.resumo_da_partida_nova())
	_ok_print(hud.resumo_da_partida_nova().contains("líder "),
		"e o líder escolhido (%s)" % hud.resumo_da_partida_nova())
	_ok_print(hud.resumo_cabe_na_linha(), "o resumo com nação e líder ainda cabe numa linha")

	# 5. A vaga se fecha e se reabre pelo slot, sem botão de apagar: com a vaga ativa, a linha do
	# sorteio fecha a vaga e a nação clicada senta nela. É o seletor por slot que o dono pediu.
	var vaga_livre: Button = hud.botao_da_adversaria(1)
	await _clicar(vaga_livre)
	_ok_print(hud.slot_ativo_da_partida_nova() == 1,
		"clicar uma vaga de IA faz dela o slot ativo, achou %d" % hud.slot_ativo_da_partida_nova())
	# Com a vaga de IA ativa, a nação do jogador fica bloqueada na coluna da esquerda.
	var linha_sua: Button = null
	for i in povos.size():
		var linha: Button = hud.botao_da_nacao(i + 1)
		if linha != null and String(linha.get_meta("id", "")) == id_alvo:
			linha_sua = linha
	_ok_print(linha_sua != null and linha_sua.disabled,
		"com a vaga de IA ativa, a linha da sua nação fica bloqueada")
	await _clicar(hud.botao_da_nacao(0))
	_ok_print(hud.oponentes_da_partida_nova().size() == 4,
		"a linha do sorteio fecha a vaga de IA, achou %d" % hud.oponentes_da_partida_nova().size())
	_ok_print(_texto_de(vaga_livre, "Rotulo") == "Vaga livre",
		"e a vaga fechada escreve Vaga livre: %s" % _texto_de(vaga_livre, "Rotulo"))
	_ok_print(_texto_de(vaga_livre, "Estado") == "LIVRE",
		"e o estado dela é LIVRE (%s)" % _texto_de(vaga_livre, "Estado"))
	_ok_print(hud.resumo_da_partida_nova().ends_with("contra 4"),
		"o resumo conta quatro: %s" % hud.resumo_da_partida_nova())
	# A nação que ficou de fora senta na vaga ativa, e a coluna volta a cinco.
	var livre := _nacao_livre(povos, id_alvo)
	_ok_print(livre != "", "há nação de fora para sentar na vaga")
	var linha_livre: Button = _linha_da_nacao(povos, livre)
	_ok_print(linha_livre != null and not linha_livre.disabled,
		"a linha da nação de fora aceita clique")
	if linha_livre != null:
		await _clicar(linha_livre)
		var cinco_sentadas: Array = hud.oponentes_da_partida_nova()
		_ok_print(cinco_sentadas.size() == 5 and cinco_sentadas.has(livre),
			"a nação clicada senta na vaga e a coluna volta a cinco (%d)" % cinco_sentadas.size())
		_ok_print(_texto_de(vaga_livre, "Estado") == "IA",
			"e a vaga passa a se identificar como IA (%s)" % _texto_de(vaga_livre, "Estado"))
		_ok_print(hud.resumo_da_partida_nova().ends_with("contra 5"),
			"o resumo acompanha a vaga preenchida: %s" % hud.resumo_da_partida_nova())

	# 6. Sem nenhuma adversária a partida não começa. Este é o buraco que o dono mandou fechar em
	# 10/12/2026: antes, lista vazia queria dizer uma adversária sorteada, e dava para cair no
	# mapa sozinho sem nunca ter escolhido oponente.
	var voltas := 0
	while not hud.oponentes_da_partida_nova().is_empty() and voltas < 10:
		voltas += 1
		var aberta := -1
		for i in range(1, 6):
			if _texto_de(hud.botao_da_adversaria(i), "Estado") == "IA":
				aberta = i
				break
		if aberta < 0:
			break
		await _clicar(hud.botao_da_adversaria(aberta))
		await _clicar(hud.botao_da_nacao(0))
	_ok_print(hud.oponentes_da_partida_nova().is_empty(),
		"fechando as cinco vagas a coluna fica sem adversária")
	_ok_print(hud.resumo_da_partida_nova().ends_with("sem adversária escolhida"),
		"e o resumo avisa que não há nenhuma: %s" % hud.resumo_da_partida_nova())
	var comecar: Button = hud.botao_do_comecar()
	_ok_print(comecar != null, "a tela tem o botão de começar")
	if comecar != null:
		comecar.pressed.emit()
		await get_tree().process_frame
		_ok_print(hud.partida_nova_em_exibicao(), "Começar sem adversária não começa a partida")
		_ok_print(hud.nota_das_adversarias_da_partida_nova().contains("adversária"),
			"e a tela escreve o motivo na coluna: %s" % hud.nota_das_adversarias_da_partida_nova())
	# Sentar uma de volta devolve o direito de começar.
	await _clicar(hud.botao_da_adversaria(1))
	await _clicar(hud.botao_da_nacao(4))
	_ok_print(hud.oponentes_da_partida_nova().size() == 1,
		"sentar uma adversária basta para a partida poder começar, achou %d"
			% hud.oponentes_da_partida_nova().size())

	# 7. O teto vem do mapa: o pequeno tem quatro jogadores, então três adversárias, e as vagas
	# que não cabem fecham em vez de sumirem.
	await _clicar(hud.botao_do_tamanho("pequeno"))
	_ok_print(hud.tamanho_da_partida_nova() == "pequeno", "clicar Pequeno escolhe o mapa pequeno")
	_ok_print(_texto_de(hud.botao_da_adversaria(4), "Rotulo") == "Fechado pelo mapa",
		"o slot 5 escreve Fechado pelo mapa: %s" % _texto_de(hud.botao_da_adversaria(4), "Rotulo"))
	_ok_print(_texto_de(hud.botao_da_adversaria(4), "Estado") == "FECHADO",
		"e o estado dele é FECHADO (%s)" % _texto_de(hud.botao_da_adversaria(4), "Estado"))
	_ok_print(hud.botao_da_adversaria(4).disabled and hud.botao_da_adversaria(5).disabled,
		"e os slots 5 e 6 não aceitam clique")
	# Sentar mais duas preenche as três vagas que o mapa pequeno suporta.
	for vaga_i in [2, 3]:
		await _clicar(hud.botao_da_adversaria(vaga_i))
		var candidata := _nacao_livre(povos, id_alvo)
		var linha_candidata: Button = _linha_da_nacao(povos, candidata)
		_ok_print(linha_candidata != null and not linha_candidata.disabled,
			"a linha da nação de fora aceita clique com o slot %d ativo" % (vaga_i + 1))
		if linha_candidata != null:
			await _clicar(linha_candidata)
	_ok_print(hud.oponentes_da_partida_nova().size() == 3,
		"o mapa pequeno senta três adversárias, achou %d" % hud.oponentes_da_partida_nova().size())
	_ok_print(hud.resumo_da_partida_nova().ends_with("contra 3"),
		"o resumo conta três: %s" % hud.resumo_da_partida_nova())
	_ok_print(hud.resumo_cabe_na_linha(), "o resumo com três adversárias cabe numa linha")

	# 8. A semente é digitada de verdade no campo e o Enter entrega o número sem começar.
	await _clicar(campo)
	_ok_print(hud.foco_da_partida_nova() == "campo", "clicar o campo da semente põe o cursor nele")
	await _apertar_tecla(KEY_END)
	for _i in 8:
		await _apertar_tecla(KEY_BACKSPACE)
	_ok_print(campo.text == "", "Backspace limpa a semente escrita")
	_ok_print(hud.semente_da_partida_nova() == 0, "e o campo vazio vale semente zero")
	for digito in [KEY_1, KEY_2, KEY_3, KEY_4]:
		await _apertar_tecla(digito)
	_ok_print(campo.text == "1234", "quatro teclas escrevem a semente 1234, o campo tem %s" % campo.text)
	_ok_print(hud.semente_da_partida_nova() == 1234, "e a tela passa a valer a semente digitada")
	_ok_print(hud.resumo_da_partida_nova().contains("semente 1234"),
		"o resumo acompanha a semente digitada: %s" % hud.resumo_da_partida_nova())
	await _apertar_tecla(KEY_ENTER)
	_ok_print(hud.foco_da_partida_nova() == "Começar",
		"Enter no campo leva o foco ao Começar (foi para %s)" % hud.foco_da_partida_nova())
	_ok_print(hud.partida_nova_em_exibicao() and hud.semente_da_partida_nova() == 1234,
		"e não começa a partida: a tela segue aberta com a semente 1234")

	# 9. Começar: o que estava na tela é o que a simulação recebe, e a cortina de carregamento
	# cobre a troca de mundo em vez de o jogador cair no mapa sem aviso.
	var escolhidas: Array = hud.oponentes_da_partida_nova()
	await _clicar(hud.botao_do_comecar())
	# O alfa já tem de estar cheio no primeiro quadro em que a cortina aparece. Na versão 1.3.0
	# ela entrava em fade e o trabalho pesado congelava o quadro com alfa 0,17: o mapa antigo
	# ficava visível por mais de um segundo antes de a tela de carregamento aparecer.
	var alfa_da_cortina := -1.0
	if _cortina_visivel():
		alfa_da_cortina = carregamento.alfa_atual()
	_ok_print(alfa_da_cortina >= 0.999,
		"Começar acende a tela de carregamento já opaca por cima do mundo (alfa %.2f)"
			% alfa_da_cortina)
	var quadros_de_cortina := 0
	while _cortina_visivel() and quadros_de_cortina < 600:
		await get_tree().process_frame
		quadros_de_cortina += 1
	_ok_print(not _cortina_visivel(),
		"e ela sai sozinha depois de %d quadros" % quadros_de_cortina)
	_ok_print(not hud.partida_nova_em_exibicao(), "Começar fecha a tela de partida nova")
	_ok_print(int(jogo.mapa.largura) == 24 and int(jogo.mapa.altura) == 18,
		"o mapa nasce no tamanho escolhido, 24x18, veio %dx%d" % [jogo.mapa.largura, jogo.mapa.altura])
	_ok_print(int(jogo.semente) == 1234, "e com a semente do campo (1234), veio %d" % jogo.semente)
	_ok_print(String(jogo.povo_jogador) == id_alvo,
		"e a nação escolhida é a do jogador (%s), veio %s" % [id_alvo, jogo.povo_jogador])
	_ok_print(String(jogo.lider_jogador) == id_do_segundo,
		"e o líder escolhido é o do jogador (%s), veio %s" % [id_do_segundo, jogo.lider_jogador])
	_ok_print(jogo.oponentes.size() == 3,
		"a partida tem as três adversárias sentadas, achou %d" % jogo.oponentes.size())
	_ok_print(jogo.oponentes == escolhidas,
		"e são exatamente as da coluna: %s contra %s" % [str(jogo.oponentes), str(escolhidas)])
	_ok_print(jogo.numero_de_donos() == 4,
		"quatro donos no mapa: o jogador e três adversárias, achou %d" % jogo.numero_de_donos())
	_ok_print(int(jogo.turno) == 1, "a partida começa no turno 1")
	_ok_print(povo_escolhido == id_alvo and oponentes_escolhidos.size() == 3,
		"e a escolha fica guardada para o R recomeçar com ela")

	# 10. O minimapa fica no canto inferior esquerdo, abaixo do botão do turno, e leva a câmera
	# para a casa clicada. O canto direito é do cartão único de 360 px, que precisa do pé da tela.
	var mini = hud.minimapa
	_ok_print(mini != null and mini.esta_pronto(), "o minimapa existe e já conhece a partida")
	if mini != null:
		var caixa: Rect2 = mini.get_global_rect()
		_ok_print(caixa.size == Vector2(280.0, 190.0),
			"o minimapa mede 280x190 (%s)" % str(caixa.size))
		var quadro: Rect2 = get_viewport().get_visible_rect()
		_ok_print(is_equal_approx(caixa.position.x, 20.0)
			and is_equal_approx(quadro.end.y - caixa.end.y, 20.0),
			"e encosta 20 px nas bordas esquerda e de baixo (%s)" % str(caixa))
		var cartao_da_unidade: Control = hud._cartao_unidade
		var caixa_do_cartao: Rect2 = cartao_da_unidade.get_global_rect() if cartao_da_unidade != null else Rect2()
		_ok_print(is_equal_approx(quadro.end.x - caixa_do_cartao.end.x, 16.0)
			and is_equal_approx(caixa_do_cartao.size.x, 360.0),
			"o cartao da unidade fica no canto inferior direito, 360 px e 16 da borda (%s)"
				% str(caixa_do_cartao))
		var botao_do_turno: Button = hud.botao_do_turno()
		var caixa_do_botao: Rect2 = botao_do_turno.get_global_rect() if botao_do_turno != null else Rect2()
		_ok_print(is_equal_approx(caixa.size.x, caixa_do_botao.size.x),
			"e tem a mesma largura do botão do turno (%.0f px)" % caixa_do_botao.size.x)
		_ok_print(is_equal_approx(caixa.position.y - caixa_do_botao.end.y, 8.0),
			"o botão do turno pousa 8 px acima do minimapa (folga %.0f)"
				% (caixa.position.y - caixa_do_botao.end.y))
		_ao_pedir_centro(Vector2(3.0, 2.0))
		var alvo_no_mundo: Vector3 = grid.tile_to_world(3, 2)
		_ok_print(absf(rig.target.x - alvo_no_mundo.x) < 0.5
			and absf(rig.target.z - alvo_no_mundo.z) < 0.5,
			"clicar o minimapa leva a câmera para a casa pedida (%.1f, %.1f)"
				% [rig.target.x, rig.target.z])

	# O minimapa também obedece ao interruptor da névoa: o modo de teste desliga a camada no mapa
	# 3D e a caixa pequena tem de desenhar o mapa à vista, não um retângulo coberto. A API é de
	# outro arquivo, então a falta de qualquer um dos três métodos reprova a prova com o nome do
	# que faltou, em vez de passar calada.
	if mini != null and (mini.has_method("definir_sem_nevoa")
			and mini.has_method("sem_nevoa_ligado")
			and mini.has_method("versao_da_imagem")):
		var versao_antes: int = mini.versao_da_imagem()
		_ok_print(not mini.sem_nevoa_ligado(),
			"sem_nevoa_ligado() começa falso, com a névoa desenhada no minimapa")
		mini.definir_sem_nevoa(true)
		_ok_print(mini.sem_nevoa_ligado(),
			"e definir_sem_nevoa(true) faz sem_nevoa_ligado() responder verdadeiro")
		mini.atualizar()
		_ok_print(mini.versao_da_imagem() > versao_antes,
			"e a imagem do minimapa é montada de novo, versão de %d para %d"
				% [versao_antes, mini.versao_da_imagem()])
		mini.definir_sem_nevoa(false)
		_ok_print(not mini.sem_nevoa_ligado(),
			"e definir_sem_nevoa(false) devolve sem_nevoa_ligado() falso")
	else:
		_ok_print(false, "o minimapa não tem a API da névoa inteira: definir_sem_nevoa, "
			+ "sem_nevoa_ligado e versao_da_imagem")

	# 11. O R recomeça pela mesma função que ele chama: a escolha tem que sobreviver.
	_reiniciar_partida()
	_ok_print(String(jogo.povo_jogador) == id_alvo and String(jogo.lider_jogador) == id_do_segundo,
		"recomeçar mantém nação e líder escolhidos (%s, %s)" % [jogo.povo_jogador, jogo.lider_jogador])
	_ok_print(jogo.oponentes.size() == 3 and jogo.numero_de_donos() == 4,
		"e as três adversárias, com quatro donos (%d donos)" % jogo.numero_de_donos())
	_ok_print(int(jogo.semente) == 1234 and int(jogo.turno) == 1,
		"e a semente 1234 no turno 1 (semente %d, turno %d)" % [jogo.semente, jogo.turno])

	# 12. Voltar não começa nada: a partida anterior continua no mesmo turno e na mesma semente.
	var turno_antes := int(jogo.turno)
	var semente_no_voltar := int(jogo.semente)
	_abrir_partida_nova()
	_ok_print(hud.partida_nova_em_exibicao(), "a tela abre de novo depois de a partida já ter começado")
	await _clicar(hud.botao_do_voltar())
	_ok_print(not hud.partida_nova_em_exibicao(), "Voltar fecha a tela de partida nova")
	_ok_print(hud.menu_em_exibicao(), "e devolve o menu principal")
	_ok_print(int(jogo.turno) == turno_antes and int(jogo.semente) == semente_no_voltar,
		"Voltar não mexe na partida em andamento (turno %d, semente %d)" % [jogo.turno, jogo.semente])

	# 13. Teclado: Tab anda pela ordem das colunas e Enter escolhe o controle com foco.
	_abrir_partida_nova()
	_ok_print(hud.partida_nova_em_exibicao() and hud.tamanho_da_partida_nova() == "normal"
		and hud.povo_da_partida_nova() == "",
		"a tela reabre no mapa normal e sem nação escolhida")
	await _apertar_tecla(KEY_TAB)
	_ok_print(hud.foco_da_partida_nova().begins_with("[ ] Grande"),
		"Tab sai do mapa normal para o grande, na ordem das linhas (foi para %s)"
			% hud.foco_da_partida_nova())
	await _apertar_tecla(KEY_TAB)
	# A linha do sorteio é a escolha da partida no estado inicial, então ela já vem marcada:
	# o Tab que chega nela muda o foco e não o marcador, e é por isso que o rótulo traz [x].
	_ok_print(hud.foco_da_partida_nova().contains("Sortear"),
		"e outro Tab chega na linha do sorteio, que vem marcada (%s)"
			% hud.foco_da_partida_nova())
	await _apertar_tecla(KEY_TAB)
	_ok_print(hud.foco_da_partida_nova().begins_with("[ ] ") and hud.povo_da_partida_nova() == "",
		"e mais um desce para a primeira nação, ainda sem escolher (%s)" % hud.foco_da_partida_nova())
	await _apertar_tecla(KEY_ENTER)
	_ok_print(hud.povo_da_partida_nova() == String(povos[0].get("id", "")),
		"Enter escolhe a nação que está com foco (%s)" % hud.povo_da_partida_nova())
	_ok_print(hud.foco_da_partida_nova().begins_with("[x] "),
		"e a linha com foco passa a marcada (%s)" % hud.foco_da_partida_nova())
	await _apertar_tecla(KEY_ESCAPE)
	_ok_print(not hud.partida_nova_em_exibicao() and hud.menu_em_exibicao(),
		"Esc na tela volta ao menu sem começar partida")
	_ok_print(int(jogo.turno) == turno_antes, "e o Esc não mexeu no turno")

	# 14. O outro caminho de entrada: com a partida encerrada, o painel do fim leva à tela e o
	# Começar começa uma partida nova de verdade, sem o fim da anterior grudado por cima. O menu
	# fica fechado de propósito: aberto, ele fica na frente do painel de fim e o clique da prova
	# cairia num botão do menu em vez do botão do painel.
	_menu_continuar()
	_forcar_vitoria_por_cultura()
	_verificar_fim()
	_ok_print(partida_encerrada, "a partida fecha por cultura para a prova do painel de fim")
	_mostrar_painel_fim()
	_ok_print(hud.painel_fim_em_exibicao() and not hud.menu_em_exibicao(),
		"o painel do fim abre com a partida encerrada e o menu fechado")
	await _clicar(hud._btn_nova_partida)
	_ok_print(hud.partida_nova_em_exibicao() and not hud.painel_fim_em_exibicao(),
		"Nova partida no painel do fim abre a tela e fecha o painel")
	await _clicar(hud.botao_do_tamanho("pequeno"))
	await _clicar(hud.botao_da_nacao(2))
	await _clicar(hud.botao_do_comecar())
	_ok_print(not partida_encerrada and not hud.painel_fim_em_exibicao(),
		"Começar deixa o fim da partida para trás, sem o painel do fim reaparecer")
	_ok_print(jogo.turno == 1 and int(jogo.mapa.largura) == 24 and int(jogo.mapa.altura) == 18,
		"e a partida nova começa do turno 1 no mapa escolhido (%dx%d, turno %d)"
			% [jogo.mapa.largura, jogo.mapa.altura, jogo.turno])
	_ok_print(String(jogo.povo_jogador) == id_alvo,
		"e com a nação escolhida agora no lugar da nação da partida encerrada (%s)" % jogo.povo_jogador)
	_ok_print(jogo.numero_de_donos() == 4 and oponentes_escolhidos.size() == 3,
		"e o mapa pequeno começa com três adversárias sentadas (%d dono(s))" % jogo.numero_de_donos())


# A primeira nação da lista que não está sentada em vaga nenhuma nem é a do jogador: é a
# candidata que a bateria senta quando quer provar o caminho da vaga vazia.
func _nacao_livre(povos: Array, id_do_jogador: String) -> String:
	var sentadas: Array = hud.oponentes_da_partida_nova()
	for entrada in povos:
		var id := String((entrada as Dictionary).get("id", ""))
		if id != "" and id != id_do_jogador and not sentadas.has(id):
			return id
	return ""


# A linha da coluna das nações que senta esta nação: o índice 1 da coluna é a primeira nação,
# porque o índice 0 é a linha do sorteio.
func _linha_da_nacao(povos: Array, id: String) -> Button:
	for i in povos.size():
		if String((povos[i] as Dictionary).get("id", "")) == id:
			return hud.botao_da_nacao(i + 1)
	return null


# Os rótulos dos botões da tela de partida nova são filhos do botão: o texto do Button fica vazio
# para o tema e o foco não brigarem com o desenho. Esta leitura devolve o texto do filho pelo nome.
func _texto_de(botao: Button, filho: String) -> String:
	if botao == null:
		return ""
	var l := botao.get_node_or_null(filho) as Label
	return "" if l == null else l.text


# A coordenada do controle é de canvas e o evento sintético entra na fila do Godot em
# coordenada de janela: o próprio motor converte de volta pelo transform de stretch. Na janela
# de 3440x1440 do dono o canvas mede 2006x840, e mandar o centro em coordenada de canvas caía em
# outro alvo: a sonda de 07/12/2026 (script descartavel em build/, fora do repositorio) mediu
# "sobre=Titulo" na coordenada de canvas e "sobre=Nova partida" na coordenada de janela. Era
# isso que derrubava toda prova que clica de verdade, 15 sítios de `_clicar` no autoteste.
func _no_ponteiro(ponto: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * ponto


func _clicar(botao: Control) -> void:
	# Clique de verdade: o evento entra pela fila de entrada do Godot com o ponteiro no centro
	# do controle, em vez de uma chamada direta do sinal. Assim a prova cobre também o alvo do
	# botão, o foco e a sobreposição que estiver por cima dele.
	if botao == null:
		_ok_print(false, "a prova de clique recebeu um controle nulo")
		return
	var centro: Vector2 = _no_ponteiro(botao.get_global_rect().get_center())
	var aperta := InputEventMouseButton.new()
	aperta.button_index = MOUSE_BUTTON_LEFT
	aperta.pressed = true
	aperta.button_mask = MOUSE_BUTTON_MASK_LEFT
	aperta.position = centro
	aperta.global_position = centro
	_injetar_mouse(aperta)
	await get_tree().process_frame
	var solta := InputEventMouseButton.new()
	solta.button_index = MOUSE_BUTTON_LEFT
	solta.pressed = false
	solta.position = centro
	solta.global_position = centro
	_injetar_mouse(solta)
	# Dois quadros: o botão solta no release e o sinal pode abrir outra tela, que precisa
	# estar montada antes da conferência da prova.
	await get_tree().process_frame
	await get_tree().process_frame


# A linha de adversária pode estar fora da vista e o `_clicar` acerta o centro do controle
# antes de a rolagem trazê-la para dentro: o clique então não chega e a contagem fica uma
# abaixo (aconteceu em duas rodadas de 05/12/2026, sempre na terceira linha). Repete o toque
# só quando a contagem não andou, e espera até seis quadros entre um e outro.
func _marcar_adversaria(botao: Button, quantos: int) -> void:
	for _tentativa in 2:
		await _clicar(botao)
		for _q in range(6):
			if hud.oponentes_da_partida_nova().size() == quantos:
				return
			await get_tree().process_frame


func _apertar_tecla(codigo: int) -> void:
	# Tecla completa, com press e release pelo mesmo caminho do teclado de verdade. O unicode
	# é o que o sistema preenche a partir do layout e é o que o LineEdit usa para escrever o
	# caractere, então as provas que digitam precisam dele: para as teclas imprimíveis o
	# código ASCII do dígito e da letra é o próprio código da tecla.
	var imprimivel: bool = codigo >= 32 and codigo <= 126
	var aperta := InputEventKey.new()
	aperta.keycode = codigo
	aperta.pressed = true
	if imprimivel:
		aperta.unicode = codigo
	Input.parse_input_event(aperta)
	await get_tree().process_frame
	var solta := InputEventKey.new()
	solta.keycode = codigo
	solta.pressed = false
	if imprimivel:
		solta.unicode = codigo
	Input.parse_input_event(solta)
	await get_tree().process_frame


func _segurar_seta(codigo: int, apertada: bool) -> void:
	# A câmera lê o estado da tecla e não o evento, então a prova precisa deixar a seta
	# apertada entre quadros. `Input.parse_input_event` atualiza o mesmo estado que o teclado
	# de verdade atualiza, e é por isso que a seta "segura" anda enquanto os quadros passam.
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.physical_keycode = codigo
	ev.pressed = apertada
	Input.parse_input_event(ev)


func _cidade_do_jogador() -> Dictionary:
	# O adversário também funda cidade, e a lista de cidades não promete ordem: o autoteste
	# procura a cidade do humano pelo dono em vez de confiar no índice zero. Antes da
	# correção da IA o adversário travava e a cidade dele nunca nascia, e por isso o índice
	# zero funcionava por acidente.
	for bruta in jogo.cidades:
		var c: Dictionary = bruta
		if int(c.dono) == DONO_HUMANO:
			return c
	return {}


func _avancar_tutorial_ate(chave: String) -> bool:
	# Avança até o passo pedido (ou até o tutorial acabar, quando chave vem vazia).
	# Devolve se o tutorial chegou lá, sem se importar com quantas atualizações de HUD
	# a cena já tinha feito no caminho.
	if tutorial.is_empty():
		return false
	for _i in 6:
		if chave == "":
			if TutorialScript.concluido(tutorial):
				return true
		elif TutorialScript.chave_atual(tutorial) == chave or TutorialScript.concluido(tutorial):
			return chave == "" or TutorialScript.chave_atual(tutorial) == chave
		var antes := str(tutorial)
		_atualizar_tutorial()
		if str(tutorial) == antes:
			return false
	return chave == "" and TutorialScript.concluido(tutorial)


# A vitória por cultura do modelo de influência não fecha só com número: ela pede a Utopia erguida
# e o dono dominante sobre cada rival. A cena e a captura forçam a condição inteira para o painel
# de fim ter o que desenhar. Devolve o que foi mexido, para a prova restaurar a partida.
func _forcar_vitoria_por_cultura() -> Dictionary:
	var cultura_antes: int = int(jogo.jogadores[0].get("cultura_total", 0))
	if _cidade_do_jogador().is_empty():
		for u in jogo.unidades:
			if int(u.dono) == DONO_HUMANO and String(u.tipo) == "colono":
				jogo.executar({"tipo": "fundar", "unidade": int(u.id)})
				break
		_sincronizar_pecas()
	var maior_rival := 0
	for j in jogo.jogadores:
		if int(j.get("id", 0)) != DONO_HUMANO:
			maior_rival = maxi(maior_rival, int(j.get("cultura_total", 0)))
	# Dominante é 150% do rival: o dobro deixa folga para a prova não depender de arredondamento.
	jogo.jogadores[0]["cultura_total"] = maxi(3, maior_rival * 2)
	var utopia_posta := false
	var cidade: Dictionary = _cidade_do_jogador()
	if not cidade.is_empty():
		var edificios: Array = cidade.get("edificios", [])
		if not edificios.has("utopia"):
			edificios.append("utopia")
			utopia_posta = true
	return {"cultura": cultura_antes, "utopia": utopia_posta}


func _desfazer_vitoria_por_cultura(antes: Dictionary) -> void:
	jogo.jogadores[0]["cultura_total"] = int(antes.get("cultura", 0))
	if not bool(antes.get("utopia", false)):
		return
	var cidade: Dictionary = _cidade_do_jogador()
	if cidade.is_empty():
		return
	var edificios: Array = cidade.get("edificios", [])
	edificios.erase("utopia")


func _autotest_vitoria() -> void:
	# O tutorial anda pelo que o jogador faz, não por chamada de evento: cada prova aqui
	# executa a ação de verdade e confere o passo que aparece no cartão do canto.
	hud.esconder_cidade()
	hud.esconder_casa()
	_esconder_painel_fim()
	partida_encerrada = false
	tutorial = TutorialScript.inicial()
	selecionada = -1
	_atualizar_tutorial()
	var aba_vitoria: Button = hud._aba_vitoria
	_ok_print(aba_vitoria != null and not aba_vitoria.visible,
		"a aba Vitória fica escondida durante o tutorial")
	_ok_print(hud.progresso_em_exibicao() == "tutorial", "o cartão do canto começa no tutorial")
	_ok_print(TutorialScript.progresso(tutorial) == "0 de 5", "o tutorial começa em 0 de 5")
	_ok_print(hud.texto_do_progresso().length() > 20, "o cartão mostra a frase do passo")
	_ok_print(not hud.texto_do_progresso().contains(String(char(0x2014))), "a frase do passo não usa travessão")

	var primeira_unidade := -1
	for unidade in jogo.unidades:
		if int(unidade.dono) == DONO_HUMANO:
			primeira_unidade = int(unidade.id)
			break
	_ok_print(primeira_unidade >= 0, "há unidade do jogador para o passo do colono")
	if primeira_unidade >= 0:
		# Cada ação do jogador passa por _update_hud, que já conta o passo; o laço só
		# garante que o tutorial chegue ao passo seguinte sem depender de quantas vezes
		# a cena atualizou o HUD no caminho.
		_select(primeira_unidade)
		_ok_print(_avancar_tutorial_ate(TutorialScript.FUNDAR), "selecionar a unidade leva o tutorial a fundar")
		_ok_print(_avancar_tutorial_ate(TutorialScript.ABRIR_CIDADE), "a cidade fundada leva o tutorial a abrir a cidade")
		# Abrir a cidade é clique na casa dela, como o jogador faz; a tecla C só abre
		# quando a unidade selecionada está na casa da cidade.
		_ok_print(not _cidade_do_jogador().is_empty(), "há cidade do jogador para o passo de abrir")
		if not _cidade_do_jogador().is_empty():
			var alvo_cidade: Dictionary = _cidade_do_jogador()
			hovered = alvo_cidade.tile
			_click_select()
			if hud.cidade_em_exibicao() < 0:
				_alternar_cidade()
			_ok_print(hud.cidade_em_exibicao() >= 0, "o painel da cidade está aberto para o passo")
		_ok_print(_avancar_tutorial_ate(TutorialScript.ESCOLHER_PRODUCAO), "abrir a cidade leva o tutorial a escolher produção")
		if not _cidade_do_jogador().is_empty():
			var cidade: Dictionary = _cidade_do_jogador()
			if String(cidade.get("fila", "")) == "":
				_produzir(int(cidade.id), "guerreiro")
			_ok_print(_avancar_tutorial_ate(TutorialScript.VIRAR_TURNO), "escolher a produção leva o tutorial a virar o turno")
			hud.esconder_cidade()
			_next_turn()
			_avancar_tutorial_ate("")
			_ok_print(TutorialScript.concluido(tutorial), "virar o turno fecha o tutorial")
			_atualizar_tutorial()
			# Item 8 do doc 100: o cartão "RUMO À VITÓRIA" voltou como aba dedicada, fechado por
			# padrão. O F1 continua sendo só a dica do tutorial e não abre nem fecha o cartão.
			_ok_print(aba_vitoria != null and aba_vitoria.is_visible_in_tree(),
				"a aba Vitória aparece no canto quando o tutorial termina")
			_ok_print(aba_vitoria != null and aba_vitoria.text == "Vitória",
				"a aba dedicada traz o rótulo Vitória")
			_ok_print(aba_vitoria != null
					and (aba_vitoria.size.y >= 32.0 or aba_vitoria.custom_minimum_size.y >= 32.0),
				"a aba Vitória tem alvo de pelo menos 32 pixels de altura")
			_ok_print(aba_vitoria != null
					and aba_vitoria.pressed.is_connected(Callable(hud, "alternar_vitoria")),
				"o clique da aba está ligado ao alternador do cartão")
			_ok_print(hud.progresso_em_exibicao() == "" and not hud.vitoria_em_exibicao(),
				"o cartão RUMO À VITÓRIA nasce fechado")
			_ok_print(hud.rodape_do_progresso().contains("Legado"),
				"o caminho da vitória continua calculado para o painel de fim")
			_ok_print(hud.alternar_vitoria(), "a aba Vitória abre o cartão RUMO À VITÓRIA")
			_ok_print(hud.vitoria_em_exibicao() and hud.progresso_em_exibicao() == "meta",
				"a aba abre o cartão no modo meta")
			_ok_print(hud.titulo_do_progresso() == "RUMO À VITÓRIA",
				"o cartão aberto pela aba mostra RUMO À VITÓRIA")
			_ok_print(hud.texto_do_progresso().contains("Dominação"),
				"o cartão aberto pela aba traz as três corridas")
			hud.alternar_progresso()
			_ok_print(hud.vitoria_em_exibicao(), "F1 não fecha o cartão da vitória aberto pela aba")
			hud.alternar_progresso()
			_ok_print(not hud.alternar_vitoria() and hud.progresso_em_exibicao() == "",
				"um segundo clique na aba fecha o cartão")
			hud.alternar_progresso()
			_ok_print(hud.progresso_em_exibicao() == "", "F1 não abre o cartão da vitória fechado")
			hud.alternar_progresso()

	# (e) O aviso de rival perto da vitória. A decisão mora em funções puras e é provada com
	# retratos mínimos no formato de jogo.estado_para_vitoria(); o caminho ao vivo vem depois,
	# mexendo só na cultura do rival e restaurando em seguida.
	var retrato_influencia: Dictionary = {
		"modelo": VitoriaScript.MODELO_INFLUENCIA,
		"meta_ciencia": 99,
		"vitoria_construcao": false,
		# Partida de três povos pede dominar dois: com um rival só o módulo limita o pedido a 1.
		"rivais_para_dominar": 2,
		"jogadores": [
			{"id": DONO_HUMANO, "nome": "Você", "cultura_total": 10, "tecnologias": []},
			{"id": 1, "nome": "Roma", "cultura_total": 11, "tecnologias": []},
		],
		"cidades": [{"dono": DONO_HUMANO, "edificios": []}],
		"unidades": [
			{"dono": DONO_HUMANO}, {"dono": DONO_HUMANO}, {"dono": DONO_HUMANO},
			{"dono": DONO_HUMANO}, {"dono": DONO_HUMANO}, {"dono": DONO_HUMANO},
		],
	}
	_ok_print(_melhor_vitoria_iminente(retrato_influencia, DONO_HUMANO, {}).is_empty(),
		"rival longe da vitória não gera aviso no modelo de influência")
	retrato_influencia["jogadores"][1]["cultura_total"] = 12
	_ok_print(_melhor_vitoria_iminente(retrato_influencia, DONO_HUMANO, {}).is_empty(),
		"com um rival só, 120% da faixa não acende: 'falta 1' é o estado normal")
	# Com três povos, dominar o Egito e ainda não dominar o jogador é ficar a um rival do
	# requisito da Utopia: esse é o caso que o aviso deve pegar.
	retrato_influencia["jogadores"].append(
		{"id": 2, "nome": "Egito", "cultura_total": 1, "tecnologias": []})
	var aviso_influencia := _melhor_vitoria_iminente(retrato_influencia, DONO_HUMANO, {})
	_ok_print(String(aviso_influencia.get("tipo", "")) == VitoriaScript.CULTURA \
			and _texto_de_vitoria_iminente(retrato_influencia, aviso_influencia) \
				== "Roma está perto de vencer: falta dominar 1 rival e erguer a Utopia. Abra a aba Vitória.",
		"com três povos, dominar todos menos um acende o alerta de influência")
	var ja_avisado := {}
	ja_avisado["1:%s" % VitoriaScript.CULTURA] = true
	_ok_print(_melhor_vitoria_iminente(retrato_influencia, DONO_HUMANO, ja_avisado).is_empty(),
		"o mesmo dono e tipo não repetem o aviso")
	# Com a Utopia erguida, falta dominar o rival basta para o alerta; com a dominação e a
	# Utopia prontas o rival já venceu e não recebe aviso de "perto".
	retrato_influencia["jogadores"][1]["cultura_total"] = 11
	retrato_influencia["cidades"].append({"dono": 1, "edificios": ["utopia"]})
	var aviso_utopia := _melhor_vitoria_iminente(retrato_influencia, DONO_HUMANO, {})
	_ok_print(_texto_de_vitoria_iminente(retrato_influencia, aviso_utopia) \
			== "Roma está perto de vencer: falta dominar 1 rival. Abra a aba Vitória.",
		"com a Utopia pronta o alerta pede o rival que falta dominar")
	retrato_influencia["jogadores"][1]["cultura_total"] = 20
	_ok_print(_melhor_vitoria_iminente(retrato_influencia, DONO_HUMANO, {}).is_empty(),
		"o rival que já fechou a cultura não recebe aviso de perto")
	# Dominar todos sem ter começado a Utopia ainda está longe: a obra custa 600 de produção.
	# Com a obra na fila, o alerta acende e diz exatamente o que falta.
	retrato_influencia["cidades"].pop_back()
	_ok_print(_melhor_vitoria_iminente(retrato_influencia, DONO_HUMANO, {}).is_empty(),
		"dominar todos sem a Utopia em produção não acende o alarme")
	retrato_influencia["cidades"].append(
		{"dono": 1, "edificios": [], "produzindo": "utopia"})
	var aviso_em_obra := _melhor_vitoria_iminente(retrato_influencia, DONO_HUMANO, {})
	_ok_print(_texto_de_vitoria_iminente(retrato_influencia, aviso_em_obra) \
			== "Roma está perto de vencer: falta erguer a Utopia. Abra a aba Vitória.",
		"com todos dominados e a Utopia na fila o alerta diz que falta erguer a obra")

	var retrato_900: Dictionary = retrato_influencia.duplicate(true)
	retrato_900["modelo"] = VitoriaScript.MODELO_CULTURA_900
	retrato_900["jogadores"][1]["cultura_total"] = 700
	_ok_print(_melhor_vitoria_iminente(retrato_900, DONO_HUMANO, {}).is_empty(),
		"cultura em 700 de 900 ainda está longe")
	retrato_900["jogadores"][1]["cultura_total"] = 760
	var aviso_900 := _melhor_vitoria_iminente(retrato_900, DONO_HUMANO, {})
	_ok_print(_texto_de_vitoria_iminente(retrato_900, aviso_900) \
			== "Roma está perto de vencer: cultura em 760 de 900. Abra a aba Vitória.",
		"cultura em 760 de 900 acende o aviso dos 80%")

	var retrato_obras: Dictionary = retrato_900.duplicate(true)
	retrato_obras["vitoria_construcao"] = true
	retrato_obras["obras_da_corrida"] = ["universidade", "observatorio"]
	retrato_obras["jogadores"][1]["cultura_total"] = 0
	var cidade_da_obra := {"dono": 1, "edificios": []}
	retrato_obras["cidades"].append(cidade_da_obra)
	_ok_print(_melhor_vitoria_iminente(retrato_obras, DONO_HUMANO, {}).is_empty(),
		"duas obras faltando ainda não acendem o aviso de ciência")
	cidade_da_obra["edificios"].append("universidade")
	var aviso_obras := _melhor_vitoria_iminente(retrato_obras, DONO_HUMANO, {})
	_ok_print(_texto_de_vitoria_iminente(retrato_obras, aviso_obras) \
			== "Roma está perto de vencer: falta 1 obra da corrida. Abra a aba Vitória.",
		"a última obra da corrida acende o aviso de ciência")

	var retrato_tec: Dictionary = retrato_obras.duplicate(true)
	retrato_tec["vitoria_construcao"] = false
	retrato_tec["meta_ciencia"] = 3
	retrato_tec["jogadores"][1]["tecnologias"] = []
	_ok_print(_melhor_vitoria_iminente(retrato_tec, DONO_HUMANO, {}).is_empty(),
		"três tecnologias faltando ainda não acendem o aviso de ciência")
	retrato_tec["jogadores"][1]["tecnologias"] = ["agricultura"]
	var aviso_tec := _melhor_vitoria_iminente(retrato_tec, DONO_HUMANO, {})
	_ok_print(_texto_de_vitoria_iminente(retrato_tec, aviso_tec) \
			== "Roma está perto de vencer: faltam 2 tecnologias para a meta de ciência. Abra a aba Vitória.",
		"duas tecnologias faltando acendem o aviso de ciência")

	var retrato_dom: Dictionary = {
		"modelo": VitoriaScript.MODELO_CULTURA_900,
		"meta_ciencia": 99,
		"vitoria_construcao": false,
		"jogadores": [
			{"id": DONO_HUMANO, "nome": "Você", "cultura_total": 0, "tecnologias": []},
			{"id": 1, "nome": "Roma", "cultura_total": 0, "tecnologias": []},
		],
		"cidades": [],
		"unidades": [
			{"dono": 1}, {"dono": 1}, {"dono": 1},
			{"dono": DONO_HUMANO}, {"dono": DONO_HUMANO}, {"dono": DONO_HUMANO},
		],
	}
	_ok_print(_melhor_vitoria_iminente(retrato_dom, DONO_HUMANO, {}).is_empty(),
		"três peças no mapa ainda não acendem o aviso de dominação")
	retrato_dom["unidades"].pop_back()
	var aviso_dom := _melhor_vitoria_iminente(retrato_dom, DONO_HUMANO, {})
	_ok_print(_texto_de_vitoria_iminente(retrato_dom, aviso_dom) \
			== "Roma está perto de vencer: restam 2 peças no mapa. Abra a aba Vitória.",
		"duas peças restantes acendem o aviso de dominação")
	# O rival com as mesmas duas peças iniciais do jogador não cerca ninguém: o aviso de
	# dominação só sai quando ele tem mais peças do que todos os adversários somados.
	var retrato_inicio: Dictionary = retrato_dom.duplicate(true)
	retrato_inicio["unidades"] = [
		{"dono": DONO_HUMANO}, {"dono": DONO_HUMANO},
		{"dono": 1}, {"dono": 1},
	]
	_ok_print(_melhor_vitoria_iminente(retrato_inicio, DONO_HUMANO, {}).is_empty(),
		"dois contra dois no começo não acende o aviso de dominação")

	# Dois rivais: no empate de urgência vence o menor id (Roma, 1), mesmo com o Egito (2)
	# listado antes; quando o Egito está mais perto, a urgência maior dele vence o id.
	var retrato_dois: Dictionary = {
		"modelo": VitoriaScript.MODELO_CULTURA_900,
		"meta_ciencia": 3,
		"vitoria_construcao": false,
		"jogadores": [
			{"id": DONO_HUMANO, "nome": "Você", "cultura_total": 0, "tecnologias": []},
			{"id": 2, "nome": "Egito", "cultura_total": 0, "tecnologias": ["agricultura"]},
			{"id": 1, "nome": "Roma", "cultura_total": 0, "tecnologias": ["agricultura"]},
		],
		"cidades": [],
		"unidades": [{"dono": DONO_HUMANO}, {"dono": DONO_HUMANO}],
	}
	var aviso_dois := _melhor_vitoria_iminente(retrato_dois, DONO_HUMANO, {})
	_ok_print(int(aviso_dois.get("dono", -1)) == 1 \
			and _texto_de_vitoria_iminente(retrato_dois, aviso_dois).contains("Roma"),
		"no empate entre dois rivais o aviso fica com o menor id (Roma)")
	retrato_dois["jogadores"][1]["tecnologias"] = ["agricultura", "ceramica"]
	var aviso_urgente := _melhor_vitoria_iminente(retrato_dois, DONO_HUMANO, {})
	_ok_print(int(aviso_urgente.get("dono", -1)) == 2 \
			and _texto_de_vitoria_iminente(retrato_dois, aviso_urgente).begins_with(
				"Egito está perto de vencer: falta 1 tecnologia"),
		"o rival mais perto vence o empate por id")

	# Caminho ao vivo: a cena monta o retrato de verdade, entra na pilha de avisos e marca
	# dono e tipo. A cultura do rival é restaurada logo depois, sem virar turno nem salvar.
	var indice_rival := -1
	var rival_id := -1
	for i in jogo.jogadores.size():
		if int(jogo.jogadores[i].get("id", 0)) != DONO_HUMANO:
			indice_rival = i
			rival_id = int(jogo.jogadores[i].get("id", 0))
			break
	_ok_print(indice_rival >= 0 and rival_id >= 0, "há um povo rival para a prova do aviso")
	if indice_rival >= 0 and rival_id >= 0:
		var avisadas_antes: Dictionary = _vitorias_iminentes_avisadas.duplicate()
		var cultura_rival_antes := int(jogo.jogadores[indice_rival].get("cultura_total", 0))
		var cultura_humana_antes := int(jogo.jogadores[0].get("cultura_total", 0))
		# Dominar todos só vira "perto" com a Utopia na fila: a prova põe a obra em produção
		# numa cidade do rival e devolve a fila depois, como faz com a cultura.
		var cidade_do_rival: Dictionary = {}
		var fila_do_rival_antes := ""
		for c in jogo.cidades:
			if int(c.get("dono", -1)) == rival_id:
				cidade_do_rival = c
				fila_do_rival_antes = String(c.get("fila", ""))
				break
		_ok_print(not cidade_do_rival.is_empty(),
			"há cidade do rival para a prova do aviso de cultura")
		if not cidade_do_rival.is_empty():
			cidade_do_rival["fila"] = "utopia"
		_vitorias_iminentes_avisadas.clear()
		jogo.jogadores[indice_rival]["cultura_total"] = \
			maxi(cultura_humana_antes * 2, cultura_rival_antes) + 100
		_ok_print(_verificar_vitoria_iminente(), "o rival a um passo de vencer gera um aviso na cena")
		var aviso_iminente := _ultimo_aviso(hud._pilha_avisos)
		var aviso_cita_rival := false
		var estado_do_aviso: Dictionary = jogo.estado_para_vitoria()
		for j in jogo.jogadores:
			if int(j.get("id", 0)) != DONO_HUMANO \
					and aviso_iminente.begins_with(VitoriaScript.nome_do_dono(
						estado_do_aviso, int(j.get("id", 0)))):
				aviso_cita_rival = true
		_ok_print(aviso_cita_rival and aviso_iminente.contains("perto de vencer") \
				and aviso_iminente.contains("Utopia") and aviso_iminente.contains("aba Vitória"),
			"o aviso diz quem, o que falta e onde abrir (%s)" % aviso_iminente)
		var marcou_tipo := false
		for chave in _vitorias_iminentes_avisadas.keys():
			if String(chave).ends_with(":%s" % VitoriaScript.CULTURA):
				marcou_tipo = true
		_ok_print(marcou_tipo,
			"o aviso fica marcado por dono e tipo para não repetir")
		if not cidade_do_rival.is_empty():
			cidade_do_rival["fila"] = fila_do_rival_antes
		jogo.jogadores[indice_rival]["cultura_total"] = cultura_rival_antes
		_vitorias_iminentes_avisadas = avisadas_antes

	# O cartão fica aberto de propósito antes do fim: o painel de fim tem de fechá-lo, e a aba
	# some junto. A prova do aviso em partida encerrada vem logo depois de _verificar_fim().
	_ok_print(hud.alternar_vitoria(), "o cartão da vitória fica aberto antes do painel de fim")

	# Vitória por cultura pelo caminho da cena: a simulação decide, o painel desenha.
	var antes_da_cultura: Dictionary = _forcar_vitoria_por_cultura()
	var estado: Dictionary = jogo.estado_partida()
	_ok_print(String(estado.get("fase", "")) == "vitoria", "cultura dominante com a Utopia erguida fecha a partida na cena")
	_verificar_fim()
	_ok_print(hud.painel_fim_em_exibicao(), "o painel de fim abre na vitória")
	_ok_print(hud.titulo_do_fim() == "Vitória", "o título do painel é Vitória")
	var fim: String = hud.texto_do_fim()
	_ok_print(fim.contains("cultura"), "o painel diz que a vitória veio da cultura")
	_ok_print(fim.begins_with("Você venceu"),
		"o motivo chama o jogador de Você, não de Jogador (%s)" % fim.split("\n")[0])
	_ok_print(not fim.contains("Jogador"), "o motivo não deixa o nome interno Jogador na tela")
	_ok_print(fim.contains("Legado"), "o painel lista o Legado dos dois lados")
	_ok_print(fim.contains("Ciência"), "o painel lista as tecnologias da partida")
	_ok_print(hud.progresso_em_exibicao() == "" and not hud.vitoria_em_exibicao(),
		"o cartão do canto sai quando o painel de fim abre")
	_ok_print(aba_vitoria != null and not aba_vitoria.visible,
		"a aba Vitória some quando o painel de fim abre")
	var aviso_antes_do_fim := _ultimo_aviso(hud._pilha_avisos)
	_ok_print(not _verificar_vitoria_iminente(),
		"a partida encerrada não recebe aviso de rival perto da vitória")
	_ok_print(_ultimo_aviso(hud._pilha_avisos) == aviso_antes_do_fim,
		"e a pilha de avisos fica como estava")

	# O painel de fim entra no mesmo caminho do menu: Nova partida abre a T17 em vez de gerar
	# o mapa na hora, e o Voltar devolve o menu sem tocar na partida encerrada.
	_mostrar_painel_fim()
	_ok_print(hud.painel_fim_em_exibicao(),
		"o painel de fim reabre a partir do estado guardado da partida")
	var btn_fim: Button = hud._btn_nova_partida
	_ok_print(btn_fim != null, "o painel de fim tem o botão nova partida")
	if btn_fim != null:
		# O clique do painel de fim é o caminho do jogador: se alguma camada de cima comer o
		# evento, a prova falha calada e o botão parece quebrado. Antes de clicar, a prova
		# confere que o HUD está na tela e que o ponteiro, no centro do botão, encontra ele.
		_ok_print(not hud.hud_escondido_pelo_menu(),
			"a prova do painel de fim roda com o HUD na tela")
		var centro_fim: Vector2 = _no_ponteiro(btn_fim.get_global_rect().get_center())
		Input.warp_mouse(centro_fim)
		# O ponteiro do sistema só conta se a janela estiver na frente: com outra janela por
		# cima, o warp move o cursor e a janela do jogo não recebe o movimento, e a prova
		# acusava "nada" sem nada na frente do botão. O evento sintético entra pela mesma
		# porta do movimento real, então a prova mede o que quer medir (a camada de cima) e
		# não o foco do sistema.
		#
		# Os dois quadros vêm antes do evento: o painel de fim acabou de ser montado, e o passo
		# de layout que assenta a posição dos controles só roda no fim do quadro. Com o evento
		# entregue na hora pelo `push_input`, disparar antes do layout fazia a prova procurar o
		# botão na posição velha e responder "nada" (aconteceu em 08/12/2026, uma rodada em
		# quatro); depois do layout o botão já está onde a prova vai ler.
		await get_tree().process_frame
		await get_tree().process_frame
		centro_fim = _no_ponteiro(btn_fim.get_global_rect().get_center())
		var movimento_do_ponteiro := InputEventMouseMotion.new()
		movimento_do_ponteiro.position = centro_fim
		movimento_do_ponteiro.global_position = centro_fim
		_injetar_mouse(movimento_do_ponteiro)
		var sob_o_ponteiro: Control = get_viewport().gui_get_hovered_control()
		_ok_print(sob_o_ponteiro == btn_fim,
			"o ponteiro em %s encontra o botão Nova partida, encontrou %s" % [
				str(centro_fim),
				"nada" if sob_o_ponteiro == null else String(sob_o_ponteiro.name)])
		await _clicar(btn_fim)
		_ok_print(hud.partida_nova_em_exibicao(),
			"Nova partida no painel de fim abre a T17, não gera o mapa")
		_ok_print(not hud.painel_fim_em_exibicao(), "e o painel de fim se fecha")
		await _clicar(hud.botao_do_voltar())
		_ok_print(hud.menu_em_exibicao() and not hud.partida_nova_em_exibicao(),
			"Voltar da T17 devolve o menu com a partida encerrada de pé")
		_ok_print(partida_encerrada and int(jogo.turno) > 0,
			"e a partida encerrada não foi reiniciada pelo caminho do painel de fim")
		# O menu fica aberto: a prova do painel de fim termina com a partida clara para o R.
		hud.esconder_menu()
	_desfazer_vitoria_por_cultura(antes_da_cultura)
	_esconder_painel_fim()
	partida_encerrada = false
	_ok_print(not hud.painel_fim_em_exibicao(), "a prova fecha o painel para o R continuar valendo")


func _autotest_entrada() -> void:
	# Prova de cada caminho de entrada que antes voltava calado: a mesma função que o
	# jogador aciona tem de deixar um aviso na pilha do HUD. O estado é restaurado no fim
	# para o R que zera a partida continuar valendo.
	var pilha: VBoxContainer = hud._pilha_avisos
	_ok_print(pilha != null, "a pilha de avisos do HUD existe para as provas de entrada")
	if pilha == null:
		return
	var unidade_prova := -1
	for uni in jogo.unidades:
		if int(uni.dono) == 0:
			unidade_prova = int(uni.id)
			break
	_ok_print(unidade_prova >= 0, "ha unidade do jogador para as provas de entrada")
	if unidade_prova < 0:
		return
	var casa_da_unidade: Vector2i = jogo.unidade_por_id(unidade_prova).tile

	# 1. Clique esquerdo fora do mapa: fecha o que estiver aberto e não avisa nada (o dono não
	# quer saber que errou o alvo, 05/12/2026).
	_select(unidade_prova)
	var aviso_antes_do_vazio: String = _ultimo_aviso(pilha)
	hovered = Vector2i(-999, -999)
	_click_select()
	_ok_print(selecionada < 0, "clique esquerdo fora do mapa limpa a seleção")
	_ok_print(_ultimo_aviso(pilha) == aviso_antes_do_vazio,
		"clique esquerdo fora do mapa não enche a pilha de aviso")

	# 2. Clique direito fora do mapa com unidade selecionada: também calado.
	_select(unidade_prova)
	hovered = Vector2i(-999, -999)
	_click_move()
	_ok_print(_ultimo_aviso(pilha) == aviso_antes_do_vazio,
		"clique direito fora do mapa não avisa que o alvo ficou fora")

	# 3. Clique direito durante a animação do turno.
	busy = true
	hovered = casa_da_unidade
	_click_move()
	_ok_print(_ultimo_aviso(pilha).contains("em andamento"),
		"clique direito durante a animacao avisa em vez de calar")
	busy = false

	# 4. Tecla N durante a animação: avisa e não vira o turno.
	var turno_antes_da_espera: int = jogo.turno
	busy = true
	_tecla_do_teste(KEY_N)
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("em andamento") and jogo.turno == turno_antes_da_espera,
		"tecla N durante a animacao avisa e nao vira o turno")
	busy = false

	# 5. Botão Próximo turno durante a animação: o sinal é o mesmo do clique no botão.
	var botao_turno: Button = hud._btn_turno
	busy = true
	botao_turno.pressed.emit()
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("em andamento") and jogo.turno == turno_antes_da_espera,
		"botao Proximo turno durante a animacao avisa em vez de calar")
	busy = false

	# 6. Tecla B com a unidade selecionada já fora do mapa.
	_select(999999)
	_tecla_do_teste(KEY_B)
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("existe mais"),
		"tecla B com unidade morta avisa que ela nao existe mais")
	_select(-1)

	# 7. Tecla C com a cidade em foco sem detalhe: a simulação é trocada por um stub que
	# acha a cidade pelo tile e devolve detalhe vazio, para o caminho real do C responder.
	hud.esconder_cidade()
	_select(-1)
	var jogo_guardado = jogo
	jogo = SimSemCidade.new()
	hovered = casa_da_unidade
	_alternar_cidade()
	jogo = jogo_guardado
	_ok_print(_ultimo_aviso(pilha).contains("abriu o painel"),
		"tecla C com detalhe vazio avisa que a cidade nao abriu")
	hovered = Vector2i(-999, -999)

	# 8. Clique esquerdo em inimigo durante a animação: avisa e não ataca.
	var guerreiro_prova := -1
	for uni in jogo.unidades:
		if int(uni.dono) == 0 and String(uni.tipo) == "guerreiro":
			guerreiro_prova = int(uni.id)
			break
	_ok_print(guerreiro_prova >= 0, "ha guerreiro do jogador para a prova do clique no inimigo")
	if guerreiro_prova >= 0:
		_select(guerreiro_prova)
		var mim: Dictionary = jogo.unidade_por_id(guerreiro_prova)
		mim.movimentos = 2
		var casa_inimiga: Vector2i = _vizinho_livre(mim.tile)
		if casa_inimiga == Vector2i(-999, -999):
			_ok_print(false, "ha casa vizinha livre para o inimigo da prova")
		else:
			var rival_prova: int = jogo._criar_unidade(1, "guerreiro", casa_inimiga, 0)
			_sincronizar_pecas()
			_select(guerreiro_prova)
			_ok_print(bool(_previa_de_ataque(casa_inimiga).get("ok", false)),
				"a previa do ataque vale antes do clique bloqueado")
			hovered = casa_inimiga
			busy = true
			_click_select()
			_ok_print(_ultimo_aviso(pilha).contains("em andamento")
				and not jogo.unidade_por_id(rival_prova).is_empty(),
				"clique esquerdo em inimigo durante a animacao avisa e nao ataca")
			busy = false

	# 9. N, B, C, F5 e F9 com a partida encerrada avisam, sem mexer no jogo.
	partida_encerrada = true
	var turno_antes_do_fim: int = jogo.turno
	var teclas_de_fim: Array[Key] = [KEY_N, KEY_B, KEY_C, KEY_F5, KEY_F9]
	for codigo in teclas_de_fim:
		_tecla_do_teste(codigo)
		await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("A partida acabou") and jogo.turno == turno_antes_do_fim,
		"N, B, C, F5 e F9 com a partida encerrada avisam e nao mexem no jogo")

	# 10. R continua armando o recomeço com a partida encerrada.
	_tecla_do_teste(KEY_R)
	await get_tree().process_frame
	_ok_print(_recomeco_armado_em > 0.0 and _ultimo_aviso(pilha).contains("R de novo"),
		"R com a partida encerrada continua armando o recomeco")
	_recomeco_armado_em = 0.0
	partida_encerrada = false

	# 11. Esc continua fechando o painel da cidade.
	hud.mostrar_cidade({"id": 1, "nome": "Cidade da prova", "dono": 0, "pop": 1,
		"tile": Vector2i(0, 0), "producao": 1, "fila": "", "progresso": 0,
		"custo": 0, "turnos_restantes": 0, "opcoes": []})
	_tecla_do_teste(KEY_ESCAPE)
	await get_tree().process_frame
	_ok_print(hud.cidade_em_exibicao() == -1, "Esc continua fechando o painel da cidade")

	# 12. Unidade que nao e colono nao ganha Fundar apagado: o botao sai da linha, e o
	# Atacar entra no lugar dele, apagado quando nao ha alvo, com o motivo escrito. A
	# condicao de classe nao e erro do jogador, entao o texto e secundario, nao vermelho.
	var nao_colono := -1
	for uni in jogo.unidades:
		if int(uni.dono) == 0 and String(uni.tipo) != "colono":
			nao_colono = int(uni.id)
			break
	_ok_print(nao_colono >= 0, "ha unidade que nao e colono para a prova do cartao")
	if nao_colono >= 0:
		var botao_fundar: Button = hud._btn_fundar
		var ajuda: Label = hud._lbl_unid_ajuda
		_select(nao_colono)
		_ok_print(not botao_fundar.visible,
			"o Fundar sai da linha em vez de virar botao apagado para quem nao e colono")
		_ok_print(hud._btn_atacar.visible,
			"o Atacar entra no primeiro slot da unidade com forca")
		_ok_print(ajuda != null and ajuda.text != "",
			"o cartao escreve o motivo quando o Atacar nasce apagado")
		if ajuda != null:
			_ok_print(ajuda.get_theme_color("font_color") == hud.SECUNDARIO,
				"o motivo do Atacar e texto secundario, nao vermelho de recusa: %s" % ajuda.text)
			_ok_print(not ajuda.text.contains("Só o colono"),
				"o cartao nao acusa a condicao de classe do colono")
			_ok_print(not ajuda.text.contains("nao ataca") or ajuda.text.contains("não"),
				"o motivo cru da simulacao nao chega a tela: %s" % ajuda.text)

	# 13. A prévia de combate escreve a palavra em português, não o rótulo antigo.
	var rotulo_mata: Label = hud._lbl_prev_mata
	hud.mostrar_previsao({"ok": true, "mata": true, "dano_no_alvo": 50, "dano_no_atacante": 0})
	_ok_print(rotulo_mata.visible and rotulo_mata.text == "mata",
		"a previa de combate escreve mata em vez de MATA")
	hud.esconder_previsao()

	# 14. A lista de produção: linha de baixo com tipo, custo e turnos; opção bloqueada
	# some da lista clicável e sobra só o resumo no fim, agrupado e em ordem decrescente.
	var lista_cidade: VBoxContainer = hud._lista_cidade
	var cidade_prova := {"id": 1, "nome": "Cidade da prova", "dono": 0, "pop": 1,
		"tile": Vector2i(0, 0), "producao": 2, "fila": "", "progresso": 0,
		"custo": 0, "turnos_restantes": 0}
	cidade_prova["opcoes"] = [
		{"id": "lanceiro", "nome": "Lanceiro", "tipo": "unidade", "custo": 15},
		{"id": "banco", "nome": "Banco", "tipo": "edificio", "custo": 20,
			"bloqueio": "exige a tecnologia Escrita"},
		{"id": "monumento", "nome": "Monumento", "tipo": "edificio", "custo": 10,
			"bloqueio": "Ja construido"},
	]
	hud.mostrar_cidade(cidade_prova)
	var texto_lista := _texto_da_lista_cidade(lista_cidade)
	_ok_print(texto_lista.contains("Unidade · 15 produção · 8 turnos"),
		"a linha visível escreve tipo, custo e turnos: %s" % texto_lista)
	var linhas_visiveis := 0
	for filho in lista_cidade.get_children():
		# O cabeçalho do grupo também é Button desde que a lista passou a separar unidade de
		# edifício (_lbl_fim_titulo em hud.gd), e contar todo Button achava 2 onde havia 1 linha: a prova
		# acusava defeito na lista sem defeito nenhum (log 168 da bateria de 07/12/2026).
		# A linha é o único Button com o item na meta.
		if filho is Button and (filho as Button).has_meta("item_id"):
			linhas_visiveis += 1
	_ok_print(linhas_visiveis == 1 and _linha_da_cidade_com(1, "banco") == null
		and _linha_da_cidade_com(1, "monumento") == null,
		"a lista desenha 1 das 3 opções e não cria botão para as 2 bloqueadas")
	_ok_print(texto_lista.contains("2 ocultos: 1 já construído, 1 sem tecnologia"),
		"o resumo dos ocultos agrupa e ordena os motivos: %s" % texto_lista)
	_ok_print(_filho_da_linha_com_papel(_linha_da_cidade_com(1, "lanceiro"),
		"comprar") == null,
		"sem preco_ouro a linha não inventa botão de compra")

	# Fila no mesmo item: a linha de baixo passa a mostrar o que falta, não o custo cheio.
	cidade_prova["fila"] = {"id": "lanceiro", "nome": "Lanceiro"}
	cidade_prova["progresso"] = 8
	hud.mostrar_cidade(cidade_prova)
	_ok_print(_texto_da_lista_cidade(lista_cidade).contains("faltam 7 de 15 · 4 turnos"),
		"o item na fila mostra o restante e os turnos que faltam")
	cidade_prova["fila"] = ""
	cidade_prova["progresso"] = 0

	# Sem nenhuma opção visível, a lista ainda diz o que fazer e mantém o resumo.
	cidade_prova["opcoes"] = [
		{"id": "banco", "nome": "Banco", "tipo": "edificio", "custo": 20,
			"bloqueio": "exige a tecnologia Escrita"},
	]
	hud.mostrar_cidade(cidade_prova)
	var texto_vazio := _texto_da_lista_cidade(lista_cidade)
	_ok_print(texto_vazio.contains("Nada disponível para produzir agora.")
		and texto_vazio.contains("1 oculto: 1 sem tecnologia"),
		"sem opção visível a lista escreve o vazio e ainda conta o oculto: %s" % texto_vazio)

	# Plural do resumo: dois construídos e um sem tecnologia, contados e ordenados, com o
	# rótulo concordando com o número. Antes a frase saía "3 já construído".
	cidade_prova["opcoes"] = [
		{"id": "monumento", "nome": "Monumento", "tipo": "edificio", "custo": 10,
			"bloqueio": "já construído"},
		{"id": "celeiro", "nome": "Celeiro", "tipo": "edificio", "custo": 12,
			"bloqueio": "já construído"},
		{"id": "banco", "nome": "Banco", "tipo": "edificio", "custo": 20,
			"bloqueio": "exige a tecnologia Escrita"},
	]
	hud.mostrar_cidade(cidade_prova)
	var texto_plural := _texto_da_lista_cidade(lista_cidade)
	_ok_print(texto_plural.contains("3 ocultos: 2 já construídos, 1 sem tecnologia"),
		"o resumo concorda o rótulo com o número e ordena do maior para o menor: %s"
		% texto_plural)

	# Produção zero não promete turnos: escreve sem produção no lugar da conta.
	cidade_prova["producao"] = 0
	cidade_prova["opcoes"] = [{"id": "lanceiro", "nome": "Lanceiro", "tipo": "unidade",
		"custo": 10}]
	hud.mostrar_cidade(cidade_prova)
	_ok_print(_texto_da_lista_cidade(lista_cidade).contains(
		"Unidade · 10 produção · sem produção"),
		"produção zero escreve sem produção em vez de dividir por zero")
	cidade_prova["producao"] = 2

	# preco_ouro opcional: cria o botão pequeno e o sinal leva cidade e item.
	cidade_prova["opcoes"] = [{"id": "lanceiro", "nome": "Lanceiro", "tipo": "unidade",
		"custo": 15, "preco_ouro": 7}]
	hud.mostrar_cidade(cidade_prova)
	var linha_compra := _linha_da_cidade_com(1, "lanceiro")
	var botao_compra := _filho_da_linha_com_papel(linha_compra, "comprar") as Button
	var compras: Array = []
	var ao_comprar := func(cidade_id: int, item_id: String) -> void:
		compras.append([cidade_id, item_id])
	hud.pedido_comprar_producao.connect(ao_comprar)
	if botao_compra != null:
		botao_compra.pressed.emit()
	hud.pedido_comprar_producao.disconnect(ao_comprar)
	_ok_print(botao_compra != null and botao_compra.text == "Comprar 7"
		and compras == [[1, "lanceiro"]],
		"preco_ouro 7 cria Comprar 7 e o clique emite cidade e item")

	# Cidade adversária: mesma ocultação, nenhuma compra e linha desligada.
	cidade_prova["dono"] = 1
	cidade_prova["opcoes"] = [
		{"id": "lanceiro", "nome": "Lanceiro", "tipo": "unidade", "custo": 15,
			"preco_ouro": 7},
		{"id": "monumento", "nome": "Monumento", "tipo": "edificio", "custo": 10,
			"bloqueio": "Ja construido"},
	]
	hud.mostrar_cidade(cidade_prova)
	var linha_rival := _linha_da_cidade_com(1, "lanceiro")
	_ok_print(linha_rival != null and linha_rival.disabled
		and _filho_da_linha_com_papel(linha_rival, "comprar") == null
		and _texto_da_lista_cidade(lista_cidade).contains("1 oculto: 1 já construído"),
		"cidade rival esconde o construído e não oferece compra")
	hud.esconder_cidade()

	# 15. Fechar o painel clicando fora já é resposta na tela: não pode virar aviso de
	# erro, senão o jogador lê que errou o clique quando acertou o que queria.
	hud.mostrar_cidade({"id": 1, "nome": "Cidade da prova", "dono": 0, "pop": 1,
		"tile": Vector2i(0, 0), "producao": 1, "fila": "", "progresso": 0,
		"custo": 0, "turnos_restantes": 0, "opcoes": []})
	var aviso_antes: String = _ultimo_aviso(pilha)
	hovered = Vector2i(-999, -999)
	_click_select()
	_ok_print(hud.cidade_em_exibicao() < 0 and _ultimo_aviso(pilha) == aviso_antes,
		"clique fora com o painel aberto fecha sem acusar clique errado")

	# 16. Botão direito com a unidade selecionada já fora do mapa.
	var selecionada_antes: int = selecionada
	selecionada = 999999
	hovered = casa_da_unidade
	_click_move()
	_ok_print(_ultimo_aviso(pilha).contains("não existe mais"),
		"clique direito com unidade que sumiu avisa que ela nao existe mais")
	selecionada = selecionada_antes
	_select(-1)


func _autotest_tecnologia() -> void:
	# Tela de tecnologia pela mesma porta do jogador: tecla de verdade, clique de verdade
	# no no e o aviso que a propria tela escreve. A lista de escolhiveis e a da simulacao:
	# a tela nao recalcula pre-requisito nem inventa tecnologia.
	var pilha: VBoxContainer = hud._pilha_avisos
	_ok_print(pilha != null, "a pilha de avisos existe para as provas da tela de tecnologia")
	if pilha == null:
		return
	busy = false
	partida_encerrada = false
	_tec_confirmacao = ""
	hud.esconder_cidade()
	hud.esconder_diplomacia()
	hud.esconder_casa()
	hud.esconder_tecnologia()
	_select(-1)

	# 1. T abre a tela e T fecha.
	await _apertar_tecla(KEY_T)
	_ok_print(hud.tecnologia_em_exibicao(), "a tecla T abre a tela de tecnologia")
	await _apertar_tecla(KEY_T)
	_ok_print(not hud.tecnologia_em_exibicao(), "a tecla T fecha a tela de tecnologia")

	# 2. Esc fecha a tela antes de limpar a selecao.
	var unidade_da_prova := -1
	for uni in jogo.unidades:
		if int(uni.dono) == DONO_HUMANO:
			unidade_da_prova = int(uni.id)
			break
	if unidade_da_prova >= 0:
		_select(unidade_da_prova)
	await _apertar_tecla(KEY_T)
	await _apertar_tecla(KEY_ESCAPE)
	_ok_print(not hud.tecnologia_em_exibicao() and selecionada == unidade_da_prova,
		"Esc fecha a tela de tecnologia antes de limpar a selecao")
	_select(-1)

	# 3. A tela desenha um no para cada tecnologia do arquivo, nas eras do arquivo.
	await _apertar_tecla(KEY_T)
	var total_tecnologias: int = jogo.tecnologias.size()
	var total_eras: int = TecnologiasScript.eras(jogo.tecnologias).size()
	_ok_print(hud._botoes_tec.size() == total_tecnologias,
		"a tela desenha um no para cada uma das %d tecnologias do arquivo" % total_tecnologias)
	_ok_print(hud._tec_eras_desenhadas == total_eras,
		"a tela desenha as %d eras do arquivo em vez de um numero fixo" % total_eras)

	# 3b. O no diz o que a tecnologia destrava, nao so o nome e o custo.
	var no_com_libera := ""
	for chave in jogo.tecnologias.keys():
		var dados_no: Dictionary = jogo.tecnologias[chave]
		var bruto_alvos = dados_no.get("desbloqueia", [])
		var alvos: Array = bruto_alvos if bruto_alvos is Array else []
		if not alvos.is_empty():
			no_com_libera = String(chave)
			break
	_ok_print(no_com_libera != "" and hud.texto_do_no(no_com_libera).contains("Libera: "),
		"o no da tecnologia escreve o que ela destrava")

	# 3d. O no escreve o tempo, nao so o custo: "Custo 22" nao diz se a tecnologia sai antes
	# ou depois da proxima era, e a escolha entre dois nos e uma escolha de tempo. A conta e a
	# mesma da previa de producao, com a ciencia por turno que a simulacao informa.
	var ciencia_do_turno := int(jogo.rendimento(DONO_HUMANO).get("ciencia", 0))
	var custos_dos_nos: Dictionary = hud._fluxo_tec.custos()
	var estados_dos_nos: Dictionary = hud._fluxo_tec.estados()
	var no_com_tempo := ""
	for chave in custos_dos_nos.keys():
		if String(estados_dos_nos.get(chave, "")) == "disponivel":
			no_com_tempo = String(chave)
			break
	_ok_print(no_com_tempo != "" and ciencia_do_turno > 0,
		"ha tecnologia disponivel e ciencia por turno para a prova do tempo no no")
	if no_com_tempo != "" and ciencia_do_turno > 0:
		var dados_do_no: Dictionary = jogo.tecnologias.get(no_com_tempo, {})
		var custo_do_tempo := int(dados_do_no.get("custo", 0))
		var turnos_do_tempo := maxi(custo_do_tempo / ciencia_do_turno, 1)
		if custo_do_tempo % ciencia_do_turno != 0:
			turnos_do_tempo = maxi(int(ceil(float(custo_do_tempo) / float(ciencia_do_turno))), 1)
		var esperado_do_tempo := "Custo %d · %d turnos" % [custo_do_tempo, turnos_do_tempo]
		if turnos_do_tempo == 1:
			esperado_do_tempo = "Custo %d · 1 turno" % custo_do_tempo
		_ok_print(String(custos_dos_nos.get(no_com_tempo, "")) == esperado_do_tempo,
			"o no escreve custo e tempo com a ciencia do turno: %s" % esperado_do_tempo)

	# 3c. Rodape: concluidas sobre o total, contado do arquivo.
	var feitas_no_rodape: Array = jogo.tecnologias_concluidas(DONO_HUMANO)
	_ok_print(String(hud._lbl_tec_rodape.text) == "%d de %d concluídas" % [
		feitas_no_rodape.size(), total_tecnologias],
		"o rodape mostra as concluidas sobre o total de tecnologias")

	# 4. As duas sobreposicoes nunca ficam abertas juntas.
	var cidade_da_prova := {"id": 1, "nome": "Cidade da prova", "dono": 0, "pop": 1,
		"tile": Vector2i(0, 0), "producao": 1, "fila": "", "progresso": 0,
		"custo": 0, "turnos_restantes": 0, "felicidade": 0, "faixa_felicidade": "",
		"multiplicador_producao": 1.0, "opcoes": []}
	hud.esconder_tecnologia()
	hud.mostrar_cidade(cidade_da_prova)
	await _apertar_tecla(KEY_T)
	_ok_print(hud.tecnologia_em_exibicao() and hud.cidade_em_exibicao() < 0,
		"abrir a tela de tecnologia fecha o painel da cidade")
	hud.mostrar_cidade(cidade_da_prova)
	_ok_print(not hud.tecnologia_em_exibicao() and hud.cidade_em_exibicao() == 1,
		"abrir o painel da cidade fecha a tela de tecnologia")
	hud.esconder_cidade()

	# 5. No concluido: estado e texto vem da simulacao.
	await _apertar_tecla(KEY_T)
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	var bruto_concluidas = estado.get("concluidas", [])
	var concluidas: Array = bruto_concluidas if bruto_concluidas is Array else []
	var forjada := ""
	if concluidas.is_empty():
		# Partida sem nada concluido: uma tecnologia entra na lista so para a prova e sai
		# no fim, para as provas seguintes verem o estado de antes.
		for chave in jogo.tecnologias.keys():
			if String(chave) != String(estado.get("atual", "")):
				forjada = String(chave)
				concluidas.append(forjada)
				break
		_atualizar_tela_tecnologia()
	_ok_print(not concluidas.is_empty(), "ha tecnologia concluida para a prova do no")
	if not concluidas.is_empty():
		var concluida := String(concluidas[0])
		_ok_print(hud.estado_do_no(concluida) == "concluida"
			and hud.texto_do_no(concluida).contains("Concluída"),
			"o no da tecnologia concluida escreve o estado de concluida")

	# 6. No bloqueado: escreve o que falta e o clique nao manda ordem.
	var bloqueada := ""
	for chave in hud._botoes_tec.keys():
		if hud.estado_do_no(String(chave)) == "bloqueada":
			bloqueada = String(chave)
			break
	_ok_print(bloqueada != "", "ha tecnologia bloqueada por pre-requisito para a prova")
	if bloqueada != "":
		_ok_print(hud.texto_do_no(bloqueada).contains("Falta"),
			"o no bloqueado escreve o pre-requisito que falta")
		var atual_antes_do_clique: String = jogo.pesquisa_atual(DONO_HUMANO)
		# A tela pode ter sido fechada por uma prova anterior: sem ela aberta o aviso nao
		# chega na linha do rodape e a prova acusaria errado o que o clique fez.
		if not hud.tecnologia_em_exibicao():
			_tecla_do_teste(KEY_T)
			await get_tree().process_frame
		var caminho_bloqueado := await _clicar_no_da_tecnologia(bloqueada)
		_ok_print(caminho_bloqueado != "", "o clique do no bloqueado sai por algum caminho")
		_ok_print(jogo.pesquisa_atual(DONO_HUMANO) == atual_antes_do_clique,
			"clicar no no bloqueado nao manda ordem de pesquisa")
		_ok_print(_ultimo_aviso(pilha).contains("não está disponível")
			and String(hud._lbl_tec_aviso.text).contains("não está disponível"),
			"o clique no no bloqueado explica o motivo na propria tela (caminho %s)"
			% caminho_bloqueado)

	# 7. No disponivel: o clique escolhe na simulacao e fecha a tela.
	var atual_agora: String = jogo.pesquisa_atual(DONO_HUMANO)
	var alvo := ""
	for bruto_id in jogo.tecnologias_disponiveis(DONO_HUMANO):
		if String(bruto_id) != atual_agora:
			alvo = String(bruto_id)
			break
	_ok_print(alvo != "", "ha tecnologia disponivel para a prova do clique")
	if alvo != "":
		estado.acumulado = 0
		_atualizar_tela_tecnologia()
		var caminho_do_clique := await _clicar_no_da_tecnologia(alvo)
		_ok_print(caminho_do_clique == "mouse",
			"o clique na tecnologia disponivel alcanca o no pela coordenada de verdade")
		_ok_print(jogo.pesquisa_atual(DONO_HUMANO) == alvo,
			"clicar no no disponivel escolhe a pesquisa na simulacao")
		_ok_print(not hud.tecnologia_em_exibicao(),
			"a escolha fecha a tela e devolve o mapa")
		_ok_print(String(hud._lbl_pesq_nome.text) == _nome_da_tecnologia(alvo),
			"o cartao de pesquisa passa a mostrar o nome da tecnologia escolhida")

	# 8. Troca com acumulado: o primeiro clique pergunta, o segundo troca.
	await _apertar_tecla(KEY_T)
	var alternativa := ""
	for bruto_id in jogo.tecnologias_disponiveis(DONO_HUMANO):
		if String(bruto_id) != alvo:
			alternativa = String(bruto_id)
			break
	_ok_print(alternativa != "", "ha outra tecnologia disponivel para a prova da troca")
	if alternativa != "":
		estado.acumulado = 30
		_atualizar_tela_tecnologia()
		var caminho_troca := await _clicar_no_da_tecnologia(alternativa)
		_ok_print(caminho_troca != "" and jogo.pesquisa_atual(DONO_HUMANO) == alvo
			and _ultimo_aviso(pilha).contains("clique de novo"),
			"trocar com acumulado pede confirmacao em vez de zerar calado")
		_ok_print(hud.estado_do_no(alternativa) == "confirmar"
			and hud.texto_do_no(alternativa).contains("Clique de novo para confirmar"),
			"o no da troca pendente avisa que falta um segundo clique")
		var caminho_confirma := await _clicar_no_da_tecnologia(alternativa)
		var confirmado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
		_ok_print(caminho_confirma != "" and String(confirmado.get("atual", "")) == alternativa
			and int(confirmado.get("acumulado", 0)) == 0,
			"o segundo clique troca a pesquisa e zera o acumulado")

	# 9. Com o turno em andamento o clique avisa em vez de calar.
	await _apertar_tecla(KEY_T)
	var atual_pausado: String = jogo.pesquisa_atual(DONO_HUMANO)
	var chave_qualquer := ""
	# O no escolhido precisa estar disponivel: no bloqueado ou concluido quem recusa e o
	# HUD, antes do pedido chegar na cena, e a prova nao mediria o aviso do turno.
	for chave in hud._botoes_tec.keys():
		if hud.estado_do_no(String(chave)) == "disponivel":
			chave_qualquer = String(chave)
			break
	busy = true
	if chave_qualquer != "":
		hud._botoes_tec[chave_qualquer].pressed.emit()
		await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("em andamento")
		and jogo.pesquisa_atual(DONO_HUMANO) == atual_pausado,
		"clique com o turno em andamento avisa e nao muda a pesquisa")
	busy = false

	# 10. Com a partida encerrada o clique avisa; T e Esc continuam valendo.
	partida_encerrada = true
	if chave_qualquer != "":
		hud._botoes_tec[chave_qualquer].pressed.emit()
		await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("A partida acabou")
		and jogo.pesquisa_atual(DONO_HUMANO) == atual_pausado,
		"clique com a partida encerrada avisa e nao muda a pesquisa")
	await _apertar_tecla(KEY_ESCAPE)
	_ok_print(not hud.tecnologia_em_exibicao(),
		"Esc fecha a tela de tecnologia na partida encerrada")
	await _apertar_tecla(KEY_T)
	_ok_print(hud.tecnologia_em_exibicao(),
		"T abre a tela de tecnologia na partida encerrada")
	partida_encerrada = false

	# Devolve o que a prova mexeu: a tecnologia forjada sai e a tela fecha.
	if forjada != "":
		jogo.tecnologias_concluidas(DONO_HUMANO).erase(forjada)
	busy = false
	_tec_confirmacao = ""
	_fechar_tecnologia()
	_select(-1)


func _autotest_escolha_da_pesquisa() -> void:
	# A escolha da pesquisa e do jogador: a tela lista so o que a simulacao oferece, o
	# cartao mostra a escolha em andamento e, quando a pesquisa termina sem proxima
	# escolhida, a tela volta sozinha em vez de o turno passar acumulando zero.
	if hud == null:
		_ok_print(false, "ha HUD para as provas da escolha da pesquisa")
		return
	busy = false
	partida_encerrada = false
	hud.esconder_cidade()
	hud.esconder_diplomacia()
	hud.esconder_casa()
	hud.esconder_tecnologia()
	_select(-1)
	_tec_confirmacao = ""
	var estado: Dictionary = jogo.estado_pesquisa(DONO_HUMANO)
	if estado.is_empty():
		_ok_print(false, "a simulacao guarda o estado de pesquisa do humano")
		return
	var atual_antes := String(estado.get("atual", ""))
	var acumulado_antes := int(estado.get("acumulado", 0))
	var abertura_antes := _abertura_automatica
	_abertura_automatica = false
	estado.atual = ""
	estado.acumulado = 0
	_update_hud()

	# 1. Cartao de pesquisa sem escolha: nome e apoio em linhas que nao se sobrepoem.
	_ok_print(String(hud._lbl_pesq_nome.text) == "Nenhuma pesquisa escolhida",
		"o cartao de pesquisa sem escolha diz que nao ha pesquisa escolhida")
	# A tecla saiu do texto de apoio e virou botão no próprio cartão: o apoio diz o que falta e
	# o botão ao lado escreve a tecla que abre a tela. A prova mede o botão que o jogador vê.
	var btn_pesquisa: Button = hud._btn_pesquisa
	_ok_print(btn_pesquisa != null and btn_pesquisa.visible
		and String(btn_pesquisa.text).contains("T")
		and String(btn_pesquisa.text).to_lower().contains("pesquisa"),
		"e o cartao sem escolha ensina a tecla que abre a tela (%s)" % (
			"sem botão" if btn_pesquisa == null else String(btn_pesquisa.text)))
	var retangulos: Array = hud.retangulos_da_pesquisa()
	_ok_print(retangulos.size() == 3, "o cartao de pesquisa tem tres textos para conferir")
	var encostam := false
	for i in range(retangulos.size()):
		for j in range(i + 1, retangulos.size()):
			var a: Rect2 = retangulos[i]
			var b: Rect2 = retangulos[j]
			if a.intersects(b):
				encostam = true
	_ok_print(not encostam,
		"os tres textos do cartao de pesquisa nao se sobrepoem, com os retangulos do HUD")

	# 2. T abre a tela e ela lista exatamente o que a simulacao oferece.
	await _apertar_tecla(KEY_T)
	_ok_print(hud.tecnologia_em_exibicao(), "a tecla T abre a tela da escolha da pesquisa")
	var disponiveis: Array = jogo.tecnologias_disponiveis(DONO_HUMANO).duplicate()
	disponiveis.sort()
	var escolhiveis: Array = []
	for chave in hud._botoes_tec.keys():
		if hud.tecnologia_escolhivel(String(chave)):
			escolhiveis.append(String(chave))
	escolhiveis.sort()
	_ok_print(str(escolhiveis) == str(disponiveis),
		"a tela oferece exatamente as %d tecnologias que a simulacao lista" % disponiveis.size())
	_ok_print(String(hud._lbl_tec_status.text).contains(
		"%d disponíveis para escolher" % disponiveis.size()),
		"o topo da tela diz quantas tecnologias estao disponiveis agora")
	var estado_de_cada := ""
	for chave in hud._botoes_tec.keys():
		var id := String(chave)
		if hud.tecnologia_escolhivel(id) and hud.estado_do_no(id) != "disponivel":
			estado_de_cada = id
	_ok_print(estado_de_cada == "",
		"todo no que a simulacao oferece esta desenhado como disponivel")

	# 3. No fora da lista: o clique nao manda ordem e explica na tela.
	var fora_da_lista := ""
	for chave in hud._botoes_tec.keys():
		if not hud.tecnologia_escolhivel(String(chave)):
			fora_da_lista = String(chave)
			break
	_ok_print(fora_da_lista != "", "a tela desenha no que a simulacao nao oferece agora")
	if fora_da_lista != "":
		var caminho_recusado := await _clicar_no_da_tecnologia(fora_da_lista)
		_ok_print(caminho_recusado != "" and jogo.pesquisa_atual(DONO_HUMANO) == "",
			"clicar no no fora da lista nao manda ordem de pesquisa")
		_ok_print(_ultimo_aviso(hud._pilha_avisos).contains("não está disponível"),
			"e o aviso explica por que aquele no nao responde")

	# 4. No disponivel: escolhe de verdade, fecha a tela e o cartao mostra a escolha.
	var alvo := ""
	if not disponiveis.is_empty():
		alvo = String(disponiveis[0])
	if alvo == "":
		_ok_print(false, "ha tecnologia disponivel para a prova da escolha")
	else:
		_ok_print(String(hud._lbl_tec_status.text).contains("clique numa"),
			"a tela sem pesquisa escolhida ensina que o clique escolhe")
		var caminho_escolha := await _clicar_no_da_tecnologia(alvo)
		_ok_print(caminho_escolha == "mouse" and jogo.pesquisa_atual(DONO_HUMANO) == alvo,
			"o clique na tecnologia disponivel manda a ordem de pesquisa")
		_ok_print(not hud.tecnologia_em_exibicao(),
			"a escolha fecha a tela: o jogador volta a ver o mapa")
		_ok_print(String(hud._lbl_pesq_nome.text) == _nome_da_tecnologia(alvo)
			and String(hud._lbl_pesq_rotulo.text) == "PESQUISANDO",
			"o cartao de pesquisa passa a mostrar a escolha em andamento")

	# 5. A pesquisa termina sem proxima escolha: a tela abre sozinha.
	if alvo != "":
		var custo: int = jogo.custo_pesquisa(alvo)
		estado.acumulado = maxi(custo - 1, 0)
		_abertura_automatica = true
		for _i in range(12):
			if jogo.pesquisa_atual(DONO_HUMANO) != alvo:
				break
			_next_turn()
			await get_tree().process_frame
		_abertura_automatica = false
		var concluidas: Array = jogo.tecnologias_concluidas(DONO_HUMANO)
		_ok_print(concluidas.has(alvo),
			"o turno com o acumulado cheio conclui a pesquisa escolhida")
		_ok_print(hud.tecnologia_em_exibicao(),
			"a tela da pesquisa abre sozinha quando a pesquisa termina sem proxima escolha")
		_ok_print(not _ultimo_aviso(hud._pilha_avisos).contains("Escolha o que pesquisar"),
			"e nenhum cartao repete o pedido que a tela ja faz")
		var reaberta: Array = jogo.tecnologias_disponiveis(DONO_HUMANO)
		_ok_print(reaberta.size() >= 1 and not reaberta.has(alvo),
			"a tecnologia concluida sai da lista de disponiveis da tela")
		_fechar_tecnologia()
		concluidas.erase(alvo)

	# Devolve o estado que as provas seguintes esperam.
	estado.atual = atual_antes
	estado.acumulado = acumulado_antes
	_abertura_automatica = abertura_antes
	_tec_confirmacao = ""
	hud.esconder_tecnologia()
	_update_hud()
	_select(-1)


func _autotest_construcoes_da_cidade() -> void:
	# Construcao e unidade bloqueadas somem da lista clicavel e viram uma linha fraca de
	# resumo no fim: o jogador nao clica no que a simulacao ja recusou. O Banco so libera
	# com a tecnologia e o Trirreme so em cidade costeira.
	if hud == null:
		_ok_print(false, "ha HUD para as provas da lista de construcoes")
		return
	var cidade: Dictionary = _cidade_do_jogador()
	_ok_print(not cidade.is_empty(), "ha cidade do jogador para a lista de construcoes")
	if cidade.is_empty():
		return
	var id := int(cidade.id)
	var pilha: VBoxContainer = hud._pilha_avisos
	busy = false
	partida_encerrada = false
	hud.esconder_tecnologia()
	hud.esconder_diplomacia()
	hud.esconder_casa()
	_select(-1)
	# Abre o painel pelo mesmo caminho do clique na cidade.
	hovered = Vector2i(cidade.tile)
	_alternar_cidade()
	_ok_print(hud.cidade_em_exibicao() == id, "o painel da cidade abre para as provas da lista")
	if hud.cidade_em_exibicao() != id:
		return
	# A fila que ja existia volta no fim: a prova mexe na fila para ver o pedido entrar.
	var fila_antes: String = String(hud._ler_fila(cidade).get("id", ""))
	if fila_antes != "":
		jogo.executar({"tipo": "cancelar", "jogador": DONO_HUMANO, "cidade": id})
		hud.mostrar_cidade(jogo.cidade_detalhe(id))

	# 1. Edificio bloqueado por tecnologia: aparece na lista com o motivo escrito.
	var concluidas: Array = jogo.tecnologias_concluidas(DONO_HUMANO)
	var bloqueado := ""
	var tech_do_bloqueado := ""
	for chave in jogo.catalogo_edificios.keys():
		var ed: Dictionary = jogo.catalogo_edificios[chave]
		var exige := String(ed.get("requer_tecnologia", ""))
		if exige == "" or concluidas.has(exige):
			continue
		if (cidade.get("edificios", []) as Array).has(String(chave)):
			continue
		if bloqueado == "" or String(chave) == "banco":
			bloqueado = String(chave)
			tech_do_bloqueado = exige
	_ok_print(bloqueado != "", "ha edificio bloqueado por tecnologia para a prova da lista")
	if bloqueado != "":
		var nome_do_bloqueado := String(
			(jogo.catalogo_edificios[bloqueado] as Dictionary).get("nome", bloqueado))
		var motivo_esperado := "exige a tecnologia " + _nome_da_tecnologia(tech_do_bloqueado)
		_ok_print(String(jogo.disponibilidade(id, bloqueado).get("motivo", "")) == motivo_esperado,
			"a simulacao recusa o edificio sem a tecnologia: %s" % motivo_esperado)
		var texto_lista := _texto_da_lista_cidade(hud._lista_cidade)
		_ok_print(not texto_lista.contains(nome_do_bloqueado)
			and texto_lista.contains("sem tecnologia"),
			"a lista esconde o edificio bloqueado e resume o motivo no fim")
		var caminho_bloqueado := await _clicar_na_linha_da_cidade(id, bloqueado)
		var fila_depois: String = String(hud._ler_fila(jogo.cidade_por_id(id)).get("id", ""))
		_ok_print(caminho_bloqueado == "" and fila_depois == "",
			"a linha bloqueada nem existe para o clique enfileirar alguma coisa")
		_ok_print(_linha_da_cidade_com(id, bloqueado) == null
			and _ultimo_aviso(pilha).find("indisponível") < 0,
			"e nao ha botao bloqueado para explicar motivo na tela")

		# 2. Com a tecnologia concluida o mesmo edificio passa a entrar na fila.
		concluidas.append(tech_do_bloqueado)
		hud.mostrar_cidade(jogo.cidade_detalhe(id))
		_ok_print(bool(jogo.disponibilidade(id, bloqueado).get("pode", false)),
			"com a tecnologia concluida o edificio fica disponivel")
		_ok_print(_linha_da_cidade_com(id, bloqueado) != null
			and _texto_da_lista_cidade(hud._lista_cidade).contains(nome_do_bloqueado),
			"e a linha do edificio volta a existir com o nome visivel")
		var caminho_livre := await _clicar_na_linha_da_cidade(id, bloqueado)
		var fila_liberada: String = String(hud._ler_fila(jogo.cidade_por_id(id)).get("id", ""))
		_ok_print(caminho_livre != "" and fila_liberada == bloqueado,
			"o clique na linha liberada enfileira o edificio")
		jogo.executar({"tipo": "cancelar", "jogador": DONO_HUMANO, "cidade": id})
		concluidas.erase(tech_do_bloqueado)
		hud.mostrar_cidade(jogo.cidade_detalhe(id))

	# 3. Trirreme: so cidade costeira constroi. O tile da cidade e trocado so nesta prova,
	# para a regra valer mesmo quando a partida sorteou uma cidade costeira. A tecnologia da
	# unidade entra antes: sem Navegacao o motivo seria "exige a tecnologia Navegacao"
	# (jogo.disponibilidade, que olha a tecnologia antes da costa) e a prova mediria a tecnologia
	# em vez da costa (logs 222 e 223 da bateria de 07/12/2026).
	var tech_do_navio: String = String(jogo.tecnologia_da_unidade.get("trirreme", ""))
	var navio_ja_concluido: bool = tech_do_navio == "" or concluidas.has(tech_do_navio)
	if not navio_ja_concluido:
		concluidas.append(tech_do_navio)
		hud.mostrar_cidade(jogo.cidade_detalhe(id))
	var tile_original: Vector2i = cidade.tile
	var tile_inland := _tile_de_terra(tile_original, false)
	var tile_costa := _tile_de_terra(tile_original, true)
	_ok_print(tile_inland.x >= 0 and tile_costa.x >= 0,
		"o mapa tem casa de terra com e sem agua vizinha para a prova da costa")
	if tile_inland.x >= 0 and tile_costa.x >= 0:
		cidade.tile = tile_inland
		hud.mostrar_cidade(jogo.cidade_detalhe(id))
		_ok_print(String(jogo.disponibilidade(id, "trirreme").get("motivo", ""))
			== "exige cidade costeira",
			"cidade sem costa nao oferece o Trirreme")
		var texto_sem_costa := _texto_da_lista_cidade(hud._lista_cidade)
		_ok_print(texto_sem_costa.contains("sem costa")
			and not texto_sem_costa.contains("Trirreme"),
			"o resumo escreve o motivo da costa sem oferecer o Trirreme como linha: %s"
			% texto_sem_costa)
		var recusa: Dictionary = jogo.executar({"tipo": "produzir", "jogador": DONO_HUMANO,
			"cidade": id, "item": "trirreme"})
		_ok_print(not bool(recusa.get("ok", false)),
			"a ordem de produzir navio em cidade sem costa e recusada pela simulacao")
		var caminho_navio_bloqueado := await _clicar_na_linha_da_cidade(id, "trirreme")
		_ok_print(caminho_navio_bloqueado == ""
			and _linha_da_cidade_com(id, "trirreme") == null
			and String(hud._ler_fila(jogo.cidade_por_id(id)).get("id", "")) == "",
			"e nao existe linha do navio bloqueado para o clique enfileirar")
		cidade.tile = tile_costa
		hud.mostrar_cidade(jogo.cidade_detalhe(id))
		_ok_print(bool(jogo.disponibilidade(id, "trirreme").get("pode", false)),
			"cidade costeira oferece o Trirreme")
		var caminho_navio := await _clicar_na_linha_da_cidade(id, "trirreme")
		_ok_print(caminho_navio != ""
			and String(hud._ler_fila(jogo.cidade_por_id(id)).get("id", "")) == "trirreme",
			"e o clique na linha do Trirreme enfileira o navio")
		jogo.executar({"tipo": "cancelar", "jogador": DONO_HUMANO, "cidade": id})
	cidade.tile = tile_original
	if not navio_ja_concluido:
		concluidas.erase(tech_do_navio)
		hud.mostrar_cidade(jogo.cidade_detalhe(id))
	# Devolve a fila de antes e fecha o painel.
	jogo.executar({"tipo": "cancelar", "jogador": DONO_HUMANO, "cidade": id})
	if fila_antes != "":
		jogo.executar({"tipo": "produzir", "jogador": DONO_HUMANO, "cidade": id,
			"item": fila_antes})
	hud.mostrar_cidade(jogo.cidade_detalhe(id))
	hud.esconder_cidade()
	_select(-1)


func _autotest_renomear_cidade() -> void:
	# Renomear pelo mesmo caminho do jogador: botao do painel, campo com o nome atual,
	# Enter confirma e Esc cancela. Quem aceita ou recusa o nome e a simulacao, e a recusa
	# fica na linha do painel sem fechar o campo.
	if hud == null:
		_ok_print(false, "ha HUD para as provas do renomeio")
		return
	var cidade: Dictionary = _cidade_do_jogador()
	_ok_print(not cidade.is_empty(), "ha cidade do jogador para as provas do renomeio")
	if cidade.is_empty():
		return
	var id := int(cidade.id)
	busy = false
	partida_encerrada = false
	hud.esconder_tecnologia()
	hud.esconder_diplomacia()
	hud.esconder_casa()
	_select(-1)
	hovered = Vector2i(cidade.tile)
	_alternar_cidade()
	_ok_print(hud.cidade_em_exibicao() == id, "o painel da cidade abre para as provas do renomeio")
	if hud.cidade_em_exibicao() != id:
		return
	var nome_original := String(cidade.get("nome", ""))
	# O campo nasce fechado: so o botao (ou o F2) abre.
	_ok_print(not hud.renomeando(), "o campo de nome nasce fechado no painel da cidade")

	# 1. O botao Renomear abre o campo com o nome atual e o foco no texto.
	await _clicar(hud._btn_renomear)
	_ok_print(hud.renomeando(), "o botao Renomear abre o campo de nome")
	_ok_print(String(hud._campo_nome.text) == nome_original,
		"o campo abre com o nome atual da cidade")
	_ok_print(hud._campo_nome.has_focus(), "e o campo ja esta com o foco para digitar")
	_ok_print(not hud._btn_fechar_rodape.visible and not hud._btn_renomear.visible,
		"com o campo aberto os botoes do rodape saem da frente")

	# 2. Digitar seis teclas e confirmar com Enter troca o nome no modelo e na tela.
	for letra in [KEY_A, KEY_U, KEY_R, KEY_O, KEY_R, KEY_A]:
		await _apertar_tecla(letra)
	_ok_print(String(hud._campo_nome.text) == "AURORA",
		"as teclas escrevem o nome novo no campo")
	await _apertar_tecla(KEY_ENTER)
	_ok_print(String(jogo.cidade_por_id(id).get("nome", "")) == "AURORA",
		"Enter confirma o nome na simulacao")
	_ok_print(not hud.renomeando(), "e o campo fecha depois de confirmar")
	_ok_print(String(hud._lbl_cid_nome.text) == "AURORA",
		"o nome novo aparece no titulo do painel da cidade")
	hud.mostrar_casa(jogo.dados_da_casa(Vector2i(cidade.tile), DONO_HUMANO))
	_ok_print(String(hud._lbl_casa_dono.text).contains("AURORA"),
		"o nome novo aparece tambem onde o nome da cidade e desenhado na casa")
	hud.mostrar_cidade(jogo.cidade_detalhe(id))
	_ok_print(str(jogo.retrato_para_arquivo()).contains("AURORA"),
		"o nome novo esta no retrato que o jogo salva")

	# 3. Nome vazio: a simulacao recusa, o campo continua aberto e a linha diz o motivo.
	await _clicar(hud._btn_renomear)
	hud._campo_nome.text = ""
	await _apertar_tecla(KEY_ENTER)
	_ok_print(hud.renomeando(), "nome vazio nao fecha o campo de nome")
	_ok_print(String(jogo.cidade_por_id(id).get("nome", "")) == "AURORA",
		"e o nome da cidade continua o de antes")
	_ok_print(String(hud._lbl_cid_aviso.text).contains("nome vazio"),
		"a linha do painel escreve o motivo da recusa do nome vazio")

	# 4. Nome longo demais: a recusa tambem fica na tela, sem fechar o campo. A prova digita
	# as teclas em vez de escrever no texto, porque e digitando que a pessoa passa do limite;
	# de quebra, ela cobre o campo continuar aceitando teclas depois de um Enter recusado.
	for letra in range(25):
		await _apertar_tecla(KEY_A)
	_ok_print(String(hud._campo_nome.text).length() == 25,
		"depois da recusa o campo ainda aceita teclas: 25 letras, uma acima do limite")
	await _apertar_tecla(KEY_ENTER)
	_ok_print(hud.renomeando()
		and String(jogo.cidade_por_id(id).get("nome", "")) == "AURORA",
		"nome acima do limite e recusado sem mexer no nome")
	_ok_print(String(hud._lbl_cid_aviso.text).contains("nome longo demais"),
		"e a linha do painel escreve o motivo do nome longo")

	# 5. Esc cancela o campo e deixa o painel aberto com o nome de antes.
	await _apertar_tecla(KEY_ESCAPE)
	_ok_print(not hud.renomeando() and hud.cidade_em_exibicao() == id,
		"Esc cancela o campo e o painel da cidade continua aberto")
	_ok_print(String(hud._lbl_cid_nome.text) == "AURORA",
		"o cancelamento nao mexe no nome da cidade")

	# 6. O nome volta ao original pela ordem de verdade.
	var volta: Dictionary = jogo.executar({"tipo": "renomear", "jogador": DONO_HUMANO,
		"cidade": id, "nome": nome_original})
	_ok_print(bool(volta.get("ok", false))
		and String(jogo.cidade_por_id(id).get("nome", "")) == nome_original,
		"o nome original volta pela ordem de renomear")
	hud.mostrar_cidade(jogo.cidade_detalhe(id))
	hud.esconder_cidade()
	_select(-1)


func _autotest_parar_rota() -> void:
	# Unidade com rota agendada anda sozinha nos turnos seguintes: o cartao da unidade tem
	# o controle Parar e a tecla P, e o arrasto do mapa nao pode disparar nenhum dos dois.
	if hud == null:
		_ok_print(false, "ha HUD para as provas de parar a rota")
		return
	var pilha: VBoxContainer = hud._pilha_avisos
	busy = false
	partida_encerrada = false
	hud.esconder_cidade()
	hud.esconder_tecnologia()
	hud.esconder_diplomacia()
	hud.esconder_casa()
	_select(-1)
	var unidade_id := -1
	for uni in jogo.unidades:
		if int(uni.dono) == DONO_HUMANO:
			unidade_id = int(uni.id)
			break
	_ok_print(unidade_id >= 0, "ha unidade do jogador para as provas da rota")
	if unidade_id < 0:
		return
	var u: Dictionary = jogo.unidade_por_id(unidade_id)
	var movimentos_antes := int(u.movimentos)
	var rota_antes: Array = jogo.rota_da_unidade(unidade_id).duplicate()
	u.rota = []
	u.movimentos = 1
	_update_hud()

	# 1. Ordem para longe com um movimento so: sobra rota para os proximos turnos.
	var rota: Array = []
	var destino := _casa_alcancavel_da_linha(Vector2i(u.tile), 1)
	for _tentativa in range(3):
		if destino.x < 0:
			destino = _destino_com_sobra(u)
		if destino.x < 0:
			break
		u.movimentos = 1
		_select(unidade_id)
		hovered = destino
		_click_move()
		await _esperar_ocioso()
		rota = jogo.rota_da_unidade(unidade_id)
		if not rota.is_empty():
			break
		_select(unidade_id)
		destino = _destino_com_sobra(u)
	_ok_print(not rota.is_empty(),
		"ordem para longe com um movimento deixa rota agendada para os proximos turnos")
	# A ordem sem passo nenhum (primeiro passo mais caro que o movimento) não tem animação
	# para esperar: o desenho dos números sai no quadro seguinte, como para o jogador.
	await get_tree().process_frame
	await get_tree().process_frame
	_ok_print(not rotulos.ficha().is_empty()
		and rotulos.ficha().size() == jogo.paradas_da_rota(unidade_id).size(),
		"a rota ordenada pelo clique direito ja mostra os numeros das paradas")
	_ok_print(hud._btn_parar.visible,
		"o cartao da unidade mostra o controle Parar com rota marcada")

	# 2. O clique no controle manda a ordem de parar e o controle some.
	if hud._btn_parar.visible:
		await _clicar(hud._btn_parar)
		await _esperar_ocioso()
		_ok_print(jogo.rota_da_unidade(unidade_id).is_empty(),
			"o clique no Parar do cartao zera a rota na simulacao")
		_ok_print(rotulos.ficha().is_empty(), "e os numeros da rota somem com o cancelamento")
		_ok_print(not hud._btn_parar.visible,
			"e o controle some porque nao ha mais rota para parar")
		_ok_print(_ultimo_aviso(pilha).contains("Rota cancelada"),
			"e o aviso diz que a rota foi cancelada")

	# 3. A tecla P faz o mesmo pela unidade selecionada, com uma rota nova marcada.
	var destino_p := _casa_alcancavel_da_linha(Vector2i(u.tile), 1)
	if destino_p.x < 0:
		destino_p = _destino_com_sobra(u)
	if destino_p.x >= 0:
		u.movimentos = 1
		u.rota = [destino_p]
		_select(unidade_id)
		_update_hud()
		_ok_print(hud._btn_parar.visible, "a rota marcada pela prova acende o controle Parar")
		await _apertar_tecla(KEY_P)
		_ok_print(jogo.rota_da_unidade(unidade_id).is_empty(),
			"a tecla P zera a rota da unidade selecionada")
		_ok_print(rotulos.ficha().is_empty(), "e a tecla P tambem apaga os numeros da rota")
		_ok_print(_ultimo_aviso(pilha).contains("Rota cancelada")
			and not hud._btn_parar.visible,
			"e o cartao perde o controle junto com o aviso da rota cancelada")

	# 4. Arrastar o mapa nao dispara a ordem de parar.
	u.rota = [destino_p] if destino_p.x >= 0 else []
	_select(unidade_id)
	_update_hud()
	var rota_do_arrasto: Array = jogo.rota_da_unidade(unidade_id).duplicate()
	var aviso_antes_do_arrasto := _ultimo_aviso(pilha)
	hover_travado = true
	var tela: Vector2 = get_viewport().get_visible_rect().size * 0.5
	_mouse_apertado(tela)
	await get_tree().process_frame
	_mouse_arrastado(tela, tela + Vector2(220.0, 0.0))
	await get_tree().process_frame
	_mouse_solto(tela + Vector2(220.0, 0.0))
	await get_tree().process_frame
	hover_travado = false
	_ok_print(str(jogo.rota_da_unidade(unidade_id)) == str(rota_do_arrasto)
		and _ultimo_aviso(pilha) == aviso_antes_do_arrasto,
		"arrastar o mapa nao dispara a ordem de parar nem muda a rota")
	if not jogo.rota_da_unidade(unidade_id).is_empty():
		jogo.executar({"tipo": "parar", "unidade": unidade_id})

	# 5. P sem rota e P sem unidade avisam em vez de calar.
	_select(unidade_id)
	await _apertar_tecla(KEY_P)
	_ok_print(_ultimo_aviso(pilha).contains("não tem rota marcada"),
		"P com a unidade parada avisa que nao ha rota marcada")
	_select(-1)
	await _apertar_tecla(KEY_P)
	_ok_print(_ultimo_aviso(pilha).contains("Selecione a unidade"),
		"P sem unidade selecionada avisa que falta escolher a unidade")

	# Devolve o que a prova mexeu e fecha o cartao da unidade.
	u.movimentos = movimentos_antes
	u.rota = rota_antes
	_select(-1)
	_update_hud()
	_ok_print(rotulos.ficha().is_empty(), "sem unidade selecionada os numeros continuam apagados")


func _autotest_atalhos_com_busca() -> void:
	# Fatia 5 do doc 96. O cartão de 27 atalhos não mostra campo de busca; do 31º em diante ele
	# mostra campo, contador e três colunas, filtra por tecla e por frase sem acento, e as
	# letras digitadas viram texto da busca em vez de abrir tela atrás do cartão. O catálogo
	# tem 27, então a prova completa com 9 atalhos sintéticos até 36 para medir o estado
	# dormente, e devolve o catálogo de verdade no fim.
	if hud == null:
		_ok_print(false, "ha HUD para as provas da busca dos atalhos")
		return
	partida_encerrada = false
	_update_hud()
	await get_tree().process_frame
	var lista_de_verdade: Array = hud.atalhos_do_catalogo()
	_ok_print(lista_de_verdade.size() == 27 and not hud.busca_em_exibicao(),
		"com os 27 atalhos de hoje o cartao nao mostra busca (lista=%d)" % lista_de_verdade.size())
	var cartao_antes: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	_ok_print(int(cartao_antes.size.x) == 672 and int(cartao_antes.size.y) == 454,
		"o cartao sem busca mede 672 x 454, mediu %.0f x %.0f" % [
			cartao_antes.size.x, cartao_antes.size.y])

	# Lista sintética de 36 atalhos, além do limite de 30.
	var muitos: Array = []
	for item in lista_de_verdade:
		muitos.append(item.duplicate())
	for i in 9:
		muitos.append({"tecla": "F%d" % (i + 3), "acao": "Atalho de prova numero %d" % (i + 1)})
	hud.montar_atalhos(muitos)
	await get_tree().process_frame
	var cartao: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	_ok_print(hud.busca_em_exibicao() and hud.atalhos_do_painel().size() == 36,
		"com 36 atalhos o cartao abre a busca e lista os 36 (busca=%s, linhas=%d)" % [
			str(hud.busca_em_exibicao()), hud.atalhos_do_painel().size()])
	_ok_print(int(cartao.size.x) == 980 and cartao.position.x >= 0.0
		and cartao.end.x <= hud.largura_da_tela() and cartao.end.y <= hud.altura_da_tela(),
		"com busca o cartao alarga para 980 e cabe na tela (%.0f x %.0f em %.0f,%.0f)" % [
			cartao.size.x, cartao.size.y, cartao.position.x, cartao.position.y])
	var campo: Rect2 = hud.caixa_da_busca()
	_ok_print(campo.size.x > 0.0 and cartao.encloses(campo),
		"o campo de busca cabe no cartao (%.0f x %.0f em %.0f,%.0f)" % [
			campo.size.x, campo.size.y, campo.position.x, campo.position.y])
	var visiveis: Array = hud.atalhos_visiveis()
	var fora := 0
	for caixa in hud.caixa_de_cada_atalho(true):
		if not cartao.encloses(caixa):
			fora += 1
	_ok_print(visiveis.size() == 36 and fora == 0,
		"os 36 atalhos aparecem e cada tecla cai dentro do cartao (fora=%d)" % fora)
	_ok_print(hud.contador_da_busca() == "36 de 36",
		"o contador diz 36 de 36 sem filtro, disse %s" % hud.contador_da_busca())

	# Filtro por frase, por tecla e sem acento.
	hud.buscar_atalhos("salva")
	await get_tree().process_frame
	var por_frase: Array = hud.atalhos_visiveis()
	_ok_print(por_frase.size() == 1 and String(por_frase[0]["tecla"]) == "F5"
		and hud.contador_da_busca() == "1 de 36",
		"a busca salva acha o F5 e conta 1 de 36 (achou=%d, contador=%s)" % [
			por_frase.size(), hud.contador_da_busca()])
	hud.buscar_atalhos("promocao")
	await get_tree().process_frame
	var sem_acento: Array = hud.atalhos_visiveis()
	_ok_print(sem_acento.size() == 1 and String(sem_acento[0]["tecla"]) == "V",
		"a busca sem acento acha Promocao da unidade pelo V (achou=%d)" % sem_acento.size())
	hud.buscar_atalhos("zzz")
	await get_tree().process_frame
	_ok_print(hud.atalhos_visiveis().is_empty() and hud.mensagem_dos_atalhos() != ""
		and hud.contador_da_busca() == "0 de 36",
		"busca sem resultado mostra a frase e conta 0 de 36 (frase=%s, contador=%s)" % [
			hud.mensagem_dos_atalhos(), hud.contador_da_busca()])
	hud.buscar_atalhos("")
	await get_tree().process_frame

	# Prova de teclado de verdade: F1 abre com o campo focado, as letras entram no campo e o T
	# não abre a tecnologia escondida atrás do cartão; Esc fecha o cartão e solta o foco.
	if hud.legenda_em_exibicao():
		hud.alternar_legenda()
	await get_tree().process_frame
	await _tecla_de_prova(KEY_F1, 0)
	await get_tree().process_frame
	var aberto: bool = hud.atalhos_em_exibicao()
	var foco: bool = hud._busca_atalhos.has_focus()
	_ok_print(aberto and foco, "F1 abre o cartao com a busca focada (aberto=%s, foco=%s)" % [
		str(aberto), str(foco)])
	await _tecla_de_prova(KEY_T, "t".unicode_at(0))
	await _tecla_de_prova(KEY_E, "e".unicode_at(0))
	await _tecla_de_prova(KEY_C, "c".unicode_at(0))
	await get_tree().process_frame
	_ok_print(hud.texto_da_busca() == "tec" and not hud.tecnologia_em_exibicao(),
		"digitar tec com o cartao aberto escreve na busca e nao abre a tecnologia (texto=%s, tecnologia=%s)" % [
			hud.texto_da_busca(), str(hud.tecnologia_em_exibicao())])
	# "tec" só existe em "Tecnologia": o filtro sem acento deixa um único atalho, o T. "te"
	# sozinho pegaria também "Dorme até acordar", que é o que a prova quer separar.
	var filtrados: Array = hud.atalhos_visiveis()
	_ok_print(filtrados.size() == 1 and String(filtrados[0]["tecla"]) == "T",
		"o filtro digitado no campo vale na lista (sobrou %d de 36, tecla=%s)" % [
			filtrados.size(), String(filtrados[0]["tecla"]) if filtrados.size() == 1 else "-"])
	_ok_print(hud.contador_da_busca() == "1 de 36",
		"o contador acompanha o filtro digitado (disse %s)" % hud.contador_da_busca())
	await _tecla_de_prova(KEY_ESCAPE, 0)
	await get_tree().process_frame
	var fechado: bool = not hud.atalhos_em_exibicao()
	var soltou: bool = not hud._busca_atalhos.has_focus()
	_ok_print(fechado and soltou, "Esc fecha o cartao e solta o foco da busca (fechado=%s, foco=%s)" % [
		str(fechado), str(hud._busca_atalhos.has_focus())])

	# De volta ao catálogo de verdade: o cartão volta a ser o de 27, sem busca.
	hud.montar_atalhos(lista_de_verdade)
	await get_tree().process_frame
	var cartao_fim: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	var voltou: Array = hud.atalhos_visiveis()
	_ok_print(voltou.size() == 27 and not hud.busca_em_exibicao()
		and int(cartao_fim.size.x) == 672 and int(cartao_fim.size.y) == 454
		and hud.contador_da_busca() == "",
		"o catalogo de volta tem 27 atalhos, sem busca e no cartao 672 x 454 (linhas=%d, %.0f x %.0f)" % [
			voltou.size(), cartao_fim.size.x, cartao_fim.size.y])

	# Com os 27 de hoje não há campo para receber letras: quem impede o T de abrir a tecnologia
	# atrás do cartão é a modalidade do F1. F1 abre, T não abre nada, Esc fecha.
	await _tecla_de_prova(KEY_F1, 0)
	await get_tree().process_frame
	var sem_busca_aberto: bool = hud.atalhos_em_exibicao()
	await _tecla_de_prova(KEY_T, 0)
	await get_tree().process_frame
	_ok_print(sem_busca_aberto and not hud.tecnologia_em_exibicao()
		and hud.atalhos_em_exibicao(),
		"com o cartao aberto e sem busca o T nao abre a tecnologia (cartao=%s, tecnologia=%s)" % [
			str(hud.atalhos_em_exibicao()), str(hud.tecnologia_em_exibicao())])
	await _tecla_de_prova(KEY_ESCAPE, 0)
	await get_tree().process_frame
	_ok_print(not hud.atalhos_em_exibicao(), "Esc fecha o cartao sem busca")


func _tecla_de_prova(codigo: int, unicode: int) -> void:
	# Aperta e solta uma tecla de verdade pelo mesmo caminho que o teclado do jogador usa.
	var aperta := InputEventKey.new()
	aperta.keycode = codigo
	aperta.physical_keycode = codigo
	aperta.unicode = unicode
	aperta.pressed = true
	Input.parse_input_event(aperta)
	await get_tree().process_frame
	var solta := InputEventKey.new()
	solta.keycode = codigo
	solta.physical_keycode = codigo
	solta.unicode = unicode
	solta.pressed = false
	Input.parse_input_event(solta)
	await get_tree().process_frame


func _autotest_dica_da_barra() -> void:
	# A dica da barra do topo cresceu com os atalhos novos e passou a desenhar tres linhas
	# de 19 px dentro de um fundo de 56 px: a terceira caia fora da barra, em cima do mapa.
	# A prova mede o retangulo do Label contra o da barra, contra a altura que a fonte exige
	# e contra o resumo do adversário. Geometria medida, nao olho.
	if hud == null:
		_ok_print(false, "ha HUD para as provas da dica da barra")
		return
	partida_encerrada = false
	_update_hud()
	await get_tree().process_frame
	var barra: Rect2 = hud.retangulo_da_barra()
	# A dica só aparece com a legenda aberta (F1), e é nesse estado que a caixa dela tem de caber
	# na barra. Com as fichas na fita ela está escondida e a caixa encolhe até a faixa delas,
	# estreita demais para as duas linhas: medir a caixa escondida reprovava a barra por uma
	# caixa que ninguém vê. A prova abre a legenda, mede, e fecha de novo.
	if not hud.legenda_em_exibicao():
		hud.alternar_legenda()
	await get_tree().process_frame
	var dica: Rect2 = hud.retangulo_da_dica()
	_ok_print(hud.legenda_em_exibicao(),
		"a prova da dica mede a caixa com a legenda aberta, o único estado em que ela aparece")
	_ok_print(barra.size.x > 0.0 and dica.size.x > 0.0,
		"a barra do topo e a dica da barra existem para a prova de encaixe")
	_ok_print(dica.position.y >= barra.position.y
		and dica.position.y + dica.size.y <= barra.position.y + barra.size.y,
		"a dica cabe no fundo da barra: base em %.0f, fundo da barra em %.0f" % [
			dica.position.y + dica.size.y, barra.position.y + barra.size.y])
	# De volta à fita normal: a legenda fecha, as fichas voltam e a caixa da dica encolhe até
	# elas. É essa caixa escondida que as provas de vizinhança medem daqui para baixo.
	if hud.legenda_em_exibicao():
		hud.alternar_legenda()
	await get_tree().process_frame
	dica = hud.retangulo_da_dica()
	# O bloco do outro povo saiu da fita antes do primeiro contato, mas não foi apagado: ele
	# entra quando o mapa entrega o encontro. A prova desliga e religa o contato na mão, para o
	# silêncio não passar por bloco removido sem ninguém notar.
	var contato_antes: bool = jogo.conhece(jogo.DONO_RIVAL)
	jogo.contatos[jogo.DONO_RIVAL] = false
	hud.atualizar(jogo, {})
	_ok_print(not hud.rival_em_exibicao() and hud.texto_do_rival() == "",
		"sem contato a fita não mostra nada do outro povo")
	jogo.marcar_contato(jogo.DONO_RIVAL)
	hud.atualizar(jogo, {})
	_ok_print(hud.rival_em_exibicao() and hud.texto_do_rival() != ""
		and not hud.texto_do_rival().to_lower().contains("desconhecido"),
		"o primeiro contato devolve o bloco do outro povo na fita (%s)" % hud.texto_do_rival())
	if not contato_antes:
		jogo.contatos[jogo.DONO_RIVAL] = false
		hud.atualizar(jogo, {})
	var rival: Rect2 = hud.retangulo_do_rival()
	# Sem contato com o outro povo o bloco do rival não aparece (05/12/2026), então o limite da
	# dica passa a ser a borda direita da fita, não a posição de um bloco invisível.
	var limite_da_dica: float = rival.position.x
	if not hud.rival_em_exibicao():
		limite_da_dica = barra.end.x
	_ok_print(dica.end.x <= limite_da_dica,
		"a dica termina em x=%.0f, antes do resumo do rival em x=%.0f" % [
			dica.end.x, limite_da_dica])
	_ok_print(not hud.rival_em_exibicao() or not dica.intersects(rival),
		"o retangulo da dica nao cruza o do resumo do rival")
	var linhas: PackedStringArray = hud.linhas_da_dica()
	_ok_print(linhas.size() == 2,
		"a dica e pedida em duas linhas, nao em tres (linhas=%d)" % linhas.size())
	var altura_da_fonte: float = hud.altura_minima_da_dica()
	_ok_print(altura_da_fonte <= dica.size.y,
		"as linhas que a fonte exige (%.0f) cabem na altura reservada (%.0f)" % [
			altura_da_fonte, dica.size.y])
	var larguras: PackedFloat32Array = hud.largura_das_linhas_da_dica()
	var todas_cabem := true
	for largura in larguras:
		if largura > dica.size.x - 4.0:
			todas_cabem = false
	_ok_print(todas_cabem,
		"cada linha da dica cabe nos %.0f px reservados, com folga" % dica.size.x)
	var texto := String(hud._lbl_dica.text)
	# P saiu da dica: o Parar tem botao com a tecla escrita no cartao.
	for atalho in ["T pesquisa", "F2 renomeia", "G grade", "Esc fecha"]:
		_ok_print(texto.contains(atalho), "a dica da barra anuncia %s" % atalho)
	_ok_print(not texto.contains("P para a rota"),
		"a dica nao repete a tecla P, que ja mora no botao Parar")

	# Ressalva 1 do dono ("muito verboso e muita informacao condensada"): a fita nao escreve
	# mais atalho nenhum. O F1 abre um cartao de leitura com a lista inteira. As provas medem
	# o cartao, as linhas e o vai e volta da tecla, porque a lista e o que o jogador le agora.
	_ok_print(not bool(hud._lbl_dica.visible),
		"a fita nao escreve atalho nenhum: a dica existe so como fonte medida")
	var cartao: Rect2 = hud.retangulo_do_cartao_de_atalhos()
	_ok_print(cartao.size.x > 0.0 and cartao.size.y > 0.0
		and cartao.position.x >= 0.0 and cartao.position.y >= 0.0
		and cartao.end.x <= hud.largura_da_tela() and cartao.end.y <= hud.altura_da_tela(),
		"o cartao dos atalhos cabe na tela (%.0f x %.0f em %.0f,%.0f)" % [
			cartao.size.x, cartao.size.y, cartao.position.x, cartao.position.y])
	var lista: Array = hud.atalhos_do_painel()
	_ok_print(lista.size() == 27,
		"o cartao dos atalhos lista os 27 atalhos (lista=%d)" % lista.size())
	var vazios := 0
	var chaves := {}
	var repetidas: Array = []
	for item in lista:
		var tecla := String(item["tecla"])
		var acao := String(item["acao"])
		if tecla.is_empty() or acao.is_empty():
			vazios += 1
		if chaves.has(tecla):
			repetidas.append(tecla)
		chaves[tecla] = true
	_ok_print(vazios == 0, "todo atalho do cartao tem tecla e frase (vazios=%d)" % vazios)
	_ok_print(repetidas.is_empty(),
		"nenhuma tecla aparece duas vezes no cartao (repetidas=%s)" % str(repetidas))
	var caixas: Array = hud.caixa_de_cada_atalho()
	_ok_print(caixas.size() == lista.size(),
		"cada atalho da lista tem a caixa da tecla desenhada (caixas=%d)" % caixas.size())
	var fora := 0
	var cruzam := 0
	for i in caixas.size():
		var caixa: Rect2 = caixas[i]
		if not cartao.encloses(caixa):
			fora += 1
		for j in range(i + 1, caixas.size()):
			var outra: Rect2 = caixas[j]
			if caixa.intersects(outra):
				cruzam += 1
	_ok_print(fora == 0, "toda tecla do cartao cai dentro do cartao (fora=%d)" % fora)
	_ok_print(cruzam == 0, "as teclas do cartao nao se cruzam (cruzamentos=%d)" % cruzam)
	# As frases também não podem invadir a coluna do lado: cada rótulo tem de terminar antes do
	# começo da coluna seguinte, que é o defeito de "informação condensada" do dono.
	var frase_longa := 0
	for linha in hud._linhas_atalhos:
		var rotulo: Label = linha["rotulo"]
		var largura := float(rotulo.size.x)
		if rotulo.position.x + largura > hud.ATALHOS_LARGURA - 24.0:
			frase_longa += 1
	_ok_print(frase_longa == 0, "as frases do cartao cabem na coluna (longas=%d)" % frase_longa)
	var aberto_antes: bool = hud.legenda_em_exibicao()
	hud.alternar_legenda()
	var aberto: bool = hud.legenda_em_exibicao()
	hud.alternar_legenda()
	_ok_print(not aberto_antes and aberto and not hud.legenda_em_exibicao(),
		"F1 abre e fecha o cartao dos atalhos")


func _autotest_grade_de_leitura() -> void:
	# O hex_grid ganhou definir_linhas e o comentario prometia a tecla G, mas nenhuma tecla
	# chamava a funcao. A prova liga e desliga pela tecla de verdade, olha a malha de linhas
	# desenhada e repete o arrasto do mapa para o G nao disparar no meio de um pan.
	if hud == null or grid == null:
		_ok_print(false, "ha HUD e grid para as provas da grade de leitura")
		return
	var pilha: VBoxContainer = hud._pilha_avisos
	busy = false
	partida_encerrada = false
	grid.definir_linhas(false)
	_ok_print(not bool(grid.mostrar_linhas)
		and (grid.line_mesh == null or grid.line_mesh.mesh == null),
		"a grade de leitura nasce desligada, sem malha de linhas")
	await _apertar_tecla(KEY_G)
	_ok_print(bool(grid.mostrar_linhas), "a tecla G liga a grade de leitura")
	_ok_print(grid.line_mesh != null and grid.line_mesh.mesh != null
		and grid.line_mesh.mesh.get_surface_count() == 1,
		"com G a malha de linhas passa a ter superficie desenhada")
	_ok_print(_ultimo_aviso(pilha).contains("Grade ligada"),
		"e o aviso diz que a grade ficou ligada")
	await _apertar_tecla(KEY_G)
	_ok_print(not bool(grid.mostrar_linhas)
		and (grid.line_mesh == null or grid.line_mesh.mesh == null),
		"G de novo desliga a grade e a malha de linhas some")
	_ok_print(_ultimo_aviso(pilha).contains("Grade desligada"),
		"e o aviso diz que a grade ficou desligada")
	# Arrastar o mapa nao e tecla: a grade tem de ficar como estava e o aviso nao mudar.
	var aviso_antes := _ultimo_aviso(pilha)
	var tela: Vector2 = get_viewport().get_visible_rect().size * 0.5
	hover_travado = true
	_mouse_apertado(tela)
	await get_tree().process_frame
	_mouse_arrastado(tela, tela + Vector2(180.0, 0.0))
	await get_tree().process_frame
	_mouse_solto(tela + Vector2(180.0, 0.0))
	await get_tree().process_frame
	hover_travado = false
	_ok_print(not bool(grid.mostrar_linhas)
		and (grid.line_mesh == null or grid.line_mesh.mesh == null)
		and _ultimo_aviso(pilha) == aviso_antes,
		"arrastar o mapa nao dispara a tecla G nem liga a grade")
	_ok_print(String(hud._lbl_dica.text).contains("G grade"),
		"e a dica da barra anuncia a tecla G")


func _autotest_abertura_da_pesquisa() -> void:
	# Sem pesquisa escolhida o turno nao acumula nada: a tela abre sozinha no primeiro turno da
	# partida, pela mesma chave que a partida de verdade usa (o autoteste desliga a abertura
	# enquanto roda, para o mapa ficar limpo). O recomeco abre no mapa de proposito: quem cobra
	# a pesquisa e o turno, nao o instante em que o mapa nasce (o _montar_partida).
	if hud == null:
		_ok_print(false, "ha HUD para as provas da abertura automatica da pesquisa")
		return
	_abertura_automatica = false
	_reiniciar_partida()
	_next_turn()
	_ok_print(not hud.tecnologia_em_exibicao(),
		"com a abertura automatica desligada a tela de pesquisa nao abre sozinha")
	_abertura_automatica = true
	_reiniciar_partida()
	_ok_print(not hud.tecnologia_em_exibicao(),
		"a partida recem-recomecada abre no mapa, nao na tela de pesquisa")
	_next_turn()
	_ok_print(hud.tecnologia_em_exibicao(),
		"com a abertura automatica ligada a tela de pesquisa abre no primeiro turno")
	_ok_print(not _ultimo_aviso(hud._pilha_avisos).contains("Escolha o que pesquisar"),
		"e nenhum cartao repete o pedido que a tela ja faz")
	var disponiveis: Array = jogo.tecnologias_disponiveis(DONO_HUMANO)
	_ok_print(disponiveis.size() > 0 and jogo.pesquisa_atual(DONO_HUMANO) == "",
		"a partida nova nasce sem pesquisa escolhida e com tecnologia para escolher")
	_abertura_automatica = false
	_fechar_tecnologia()
	_select(-1)


func _esperar_ocioso(limite := 300) -> void:
	# Espera a animacao do turno terminar, como o jogador esperaria antes de clicar de novo.
	for _i in range(limite):
		if not busy:
			return
		await get_tree().process_frame


func _clicar_no_da_tecnologia(tec_id: String) -> String:
	# Clique de verdade no no quando ele esta dentro do cartao; no fora do cartao o evento
	# cairia noutro controle, entao o clique vai pelo sinal e a prova diz o caminho.
	if hud == null or not hud._botoes_tec.has(tec_id):
		return ""
	var botao: Button = hud._botoes_tec[tec_id]
	if botao == null or not botao.is_visible_in_tree():
		return ""
	var dentro_do_cartao: bool = botao.position.y + botao.size.y \
		<= float(HudScript.TEC_RODAPE_Y) - 4.0
	var dentro_da_janela: bool = botao.position.x + botao.size.x <= float(HudScript.TEC_LARGURA)
	if dentro_do_cartao and dentro_da_janela:
		await _clicar(botao)
		return "mouse"
	botao.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	return "sinal"


func _destino_com_sobra(u: Dictionary) -> Vector2i:
	# Casa livre a duas ou mais casas de distancia: com um movimento so, o passo deste
	# turno nao chega ao destino e a rota fica agendada para os turnos seguintes.
	var origem: Vector2i = u.tile
	var fila: Array = [origem]
	var saltos := {origem: 0}
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		var passos := int(saltos[atual])
		if passos >= 2 and jogo.unidade_no_tile(atual).is_empty() \
				and jogo.cidade_no_tile(atual).is_empty() \
				and not jogo.caminho(origem, atual, ALCANCE_DA_LINHA).is_empty():
			return atual
		if passos >= 6:
			continue
		for vizinha in jogo.mapa.vizinhos(atual):
			if saltos.has(vizinha):
				continue
			if not jogo.mapa.existe(vizinha) or not jogo.mapa.passavel(vizinha):
				continue
			saltos[vizinha] = passos + 1
			fila.append(vizinha)
	return Vector2i(-999, -999)


func _tile_de_terra(origem: Vector2i, quer_costa: bool) -> Vector2i:
	# Primeira casa de terra passavel, em largura a partir da origem, com ou sem agua
	# vizinha: serve para provar a regra da costa sem depender do mapa sorteado.
	var fila: Array = [origem]
	var vistos := {origem: true}
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		if jogo.mapa.existe(atual) and jogo.mapa.passavel(atual):
			var tem_agua := false
			for vizinha in jogo.mapa.vizinhos(atual):
				if String(jogo.mapa.tipo(vizinha)) == "água":
					tem_agua = true
					break
			if tem_agua == quer_costa:
				return atual
		for vizinha in jogo.mapa.vizinhos(atual):
			if vistos.has(vizinha):
				continue
			vistos[vizinha] = true
			fila.append(vizinha)
	return Vector2i(-999, -999)


func _linha_da_cidade_com(_cidade_id: int, item_id: String) -> Button:
	# A lista esconde as opções bloqueadas, então a posição na simulação não é mais a
	# posição na tela: a linha visível carrega o id do item como metadado.
	if hud == null:
		return null
	for filho in hud._lista_cidade.get_children():
		var linha := filho as Button
		if linha != null and String(linha.get_meta("item_id", "")) == item_id:
			return linha
	return null


func _filho_da_linha_com_papel(linha: Button, papel: String) -> Control:
	if linha == null:
		return null
	for filho in linha.get_children():
		var controle := filho as Control
		if controle != null and String(controle.get_meta("papel", "")) == papel:
			return controle
	return null


func _clicar_na_linha_da_cidade(cidade_id: int, item_id: String) -> String:
	# Clique de verdade na linha quando ela esta visivel na rolagem; fora da vista o evento
	# cairia noutra linha, entao o clique vai pelo sinal e a prova diz o caminho.
	var linha := _linha_da_cidade_com(cidade_id, item_id)
	if linha == null or not linha.is_visible_in_tree():
		return ""
	var caixa := linha.get_parent()
	var rolagem: ScrollContainer = null
	if caixa != null and caixa.get_parent() is ScrollContainer:
		rolagem = caixa.get_parent() as ScrollContainer
	if rolagem != null:
		rolagem.ensure_control_visible(linha)
		await get_tree().process_frame
		await get_tree().process_frame
	var vista := Rect2(Vector2.ZERO, Vector2(HudScript.LARGURA, HudScript.ALTURA))
	if rolagem != null:
		vista = rolagem.get_global_rect()
	var alvo: Rect2 = linha.get_global_rect()
	if vista.encloses(alvo) and hud._painel_cidade.get_global_rect().encloses(alvo):
		await _clicar(linha)
		return "mouse"
	linha.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	return "sinal"


# Desenha o dossiê da partida trocando só o gênero do líder e devolve as frases que falam dele.
# A prova de gênero usa o mesmo retrato, a mesma relação e o mesmo pedido, para a única variável
# ser o campo: "Ela pede:" e "Ela ainda guarda um segredo." no feminino, "Ele..." no masculino.
func _dossie_com_genero(visao: Dictionary, genero: String) -> String:
	var copia: Dictionary = visao.duplicate(true)
	var lider: Dictionary = _identidade_do_lider(jogo.lider())
	lider["genero"] = genero
	copia["lider"] = lider
	hud.mostrar_diplomacia(copia)
	return " ".join([hud.texto_da_promessa(), hud.texto_do_tratado(), hud.texto_da_guerra()])


func _autotest_diplomacia() -> void:
	# Prova a tela pela mesma porta do jogador: tecla de verdade, clique de verdade e o
	# aviso que aparece na pilha. Guarda ouro e relação no começo e devolve no fim, para
	# não contaminar as provas que vêm depois.
	var pilha: VBoxContainer = hud._pilha_avisos
	if pilha == null:
		_ok_print(false, "a pilha de avisos existe para as provas da diplomacia")
		return
	var ouro_antes := int(jogo.jogadores[DONO_HUMANO].get("ouro", 0))
	var relacao_antes: Dictionary = jogo.relacao.duplicate(true)
	var turno_antes: int = jogo.turno

	# A relação desta partida chega aqui marcada pelo combate das provas anteriores. A tela
	# se prova sobre uma relação limpa, com memória positiva conhecida, para cada prova
	# saber o que devia aparecer em vez de adivinhar o histórico.
	jogo.relacao = DiplomaciaScript.nova_relacao(String(jogo.lider().get("id", "")), jogo.turno)
	DiplomaciaScript.registrar(jogo.relacao, "tratado_aberto", 40, jogo.turno,
		"Assinou tratado com você.")
	jogo.jogadores[DONO_HUMANO].ouro = maxi(ouro_antes, 100)

	# 1. D abre a tela com o líder desta partida: nome, título, opinião com número e a
	# palavra da faixa (quem não distingue cor lê a mesma informação).
	# A prova começa do encontro feito, que é o estado normal da tela: sem encontro, D só
	# avisa que o outro povo ainda não apareceu, e é essa recusa que se prova primeiro.
	jogo.marcar_contato(jogo.DONO_RIVAL)
	_tecla_do_teste(KEY_D)
	await get_tree().process_frame
	_ok_print(hud.diplomacia_em_exibicao(), "D abre a tela de diplomacia")
	var lider: Dictionary = jogo.lider()
	var nome_do_lider := String(lider.get("nome", ""))
	var texto_lider: String = hud.texto_do_lider()
	_ok_print(nome_do_lider != "" and texto_lider.contains(nome_do_lider)
		and texto_lider.contains(String(lider.get("titulo", ""))),
		"a tela mostra o nome e o título do líder")

	# 1b. A placa do líder: o dossiê era a única tela de personagem sem cara do jogo. A prova
	# lê o que a placa escreveu e desenhou (povo em caixa alta, PNG achado) e mede a geometria
	# contra o cartão, que é o que pode quebrar sem ninguém ver: placa por cima do dossiê ou
	# solta no meio da cortina.
	var placa: Dictionary = hud.placa_do_lider()
	_ok_print(bool(placa.get("visivel", false)), "a placa do líder aparece ao lado do dossiê")
	_ok_print(String(placa.get("povo_na_placa", "")) == String(lider.get("povo", "")).to_upper(),
		"a placa escreve o povo em caixa alta: \"%s\"" % String(placa.get("povo_na_placa", "")))
	_ok_print(bool(placa.get("tem_png", false)),
		"o retrato do líder %s tem PNG em assets/retratos" % String(lider.get("id", "")))
	# A placa recebe identidade visual, não a ficha do líder: segredo e eixos não atravessam o
	# contrato da tela, senão o retrato viraria placa de leitura do que ele esconde.
	_ok_print(not placa.has("segredo") and not placa.has("eixos") and not placa.has("promessa"),
		"a identidade que chega à placa não leva segredo, eixos nem promessa")
	var placa_no: Control = hud._cartao_do_lider
	var cartao_do_dossie: Control = hud._cartao_dip
	_ok_print(is_equal_approx(placa_no.position.y, cartao_do_dossie.position.y),
		"a placa encosta no topo do cartão: %.0f e %.0f" % [
			placa_no.position.y, cartao_do_dossie.position.y])
	var vao := cartao_do_dossie.position.x - (placa_no.position.x + placa_no.size.x)
	_ok_print(is_equal_approx(vao, hud.DIP_LIDER_GAP),
		"a placa para %.0f px antes do cartão, o vão pedido é %.0f" % [vao, hud.DIP_LIDER_GAP])
	_ok_print(placa_no.position.x >= 0.0
		and placa_no.position.x + placa_no.size.x <= hud.largura_da_tela(),
		"a placa cabe na tela: começa em %.0f e termina em %.0f de %.0f" % [
			placa_no.position.x, placa_no.position.x + placa_no.size.x, hud.largura_da_tela()])
	# 1c. A placa do espelho: o dossiê mostrava a cara de quem fala com você e nenhuma sua, então
	# a conversa era entre duas pessoas com uma foto só. As provas separam o que é do desenho (de
	# quem é o rosto, a legenda, o PNG) do que é do lugar (o vão simétrico e a placa na tela).
	var eu: Dictionary = hud.placa_do_jogador()
	var placa_eu: Control = hud._cartao_do_jogador
	var id_do_jogador := String(jogo.lider_do_jogador().get("id", ""))
	_ok_print(bool(eu.get("visivel", false)),
		"a placa do jogador aparece do outro lado do dossiê")
	_ok_print(String(eu.get("papel_na_placa", "")) == "VOCÊ",
		"e a legenda dela diz de quem é o rosto: \"%s\"" % String(eu.get("papel_na_placa", "")))
	_ok_print(id_do_jogador != "" and String(eu.get("id", "")) == id_do_jogador
		and id_do_jogador != String(lider.get("id", "")),
		"o retrato do espelho é o líder do jogador (%s), não o do outro povo (%s)" % [
			String(eu.get("id", "")), String(lider.get("id", ""))])
	_ok_print(bool(eu.get("tem_png", false)),
		"o retrato do jogador %s tem PNG em assets/retratos" % String(eu.get("id", "")))
	var vao_do_espelho := placa_eu.position.x - (cartao_do_dossie.position.x + cartao_do_dossie.size.x)
	_ok_print(is_equal_approx(vao_do_espelho, vao),
		"as duas placas ficam no mesmo vão do dossiê: %.0f de um lado e %.0f do outro" % [
			vao, vao_do_espelho])
	_ok_print(placa_eu.position.x + placa_eu.size.x <= hud.largura_da_tela(),
		"a placa do jogador cabe na tela: começa em %.0f e termina em %.0f de %.0f" % [
			placa_eu.position.x, placa_eu.position.x + placa_eu.size.x, hud.largura_da_tela()])
	# O rosto do espelho não tem humor: o jogador não tem relação consigo mesmo, e a placa dele
	# não pode aparecer de raiva porque uma briga entre ele e o outro povo desceu a faixa.
	_ok_print(String(eu.get("humor", "sem chave")) == "",
		"o rosto do espelho é o de repouso mesmo com a relação em guerra")
	# A legenda dos dezesseis povos, não só a do povo desta partida: um nome comprido cortado no
	# rodapé da placa é o defeito que só aparece com o outro povo na tela.
	var mais_largo := ""
	var largura_do_mais_largo := 0.0
	var cabem := 0
	var povos_da_placa := 0
	for nacao in jogo.lideres_para_escolha():
		for perfil in nacao.get("lideres", []):
			var nome_do_povo := String(perfil.get("povo", nacao.get("nome", "")))
			povos_da_placa += 1
			var largura: float = hud.largura_na_legenda(nome_do_povo)
			if largura > largura_do_mais_largo:
				largura_do_mais_largo = largura
				mais_largo = nome_do_povo
			if hud.nome_cabe_na_placa(nome_do_povo):
				cabem += 1
	_ok_print(cabem == povos_da_placa and povos_da_placa == 16,
		"os %d povos cabem na legenda da placa; o mais largo é \"%s\" com %.0f px em %.0f" % [
			povos_da_placa, mais_largo, largura_do_mais_largo, hud._lbl_do_lider.size.x])
	# A opinião que a tela mostra é a avaliada pela simulação, não o campo cru da relação:
	# a prova confere contra a mesma visão que a tela recebeu.
	var visao: Dictionary = jogo.visao_diplomacia()
	var texto_opiniao: String = hud.texto_da_opiniao()
	var opiniao_esperada := "Opinião: %d de 100 (%s)" % [int(visao.get("opiniao", 0)),
		hud.maiuscula_inicial(String(visao.get("faixa", "")))]
	_ok_print(texto_opiniao == opiniao_esperada,
		"a opinião aparece como número e com a palavra da faixa, não só a cor")

	# 2. A placa mostra só a ação que tem o que fazer. Recusar promessa e denunciar tratado
	# dependem de existir promessa pendente e tratado em pé; sem eles a linha inteira sai da
	# placa em vez de gastar meia tela dizendo "não há nada" (ver _acao_aparece na HUD, que
	# estreita a placa de 382 para 278 px). A prova conta as linhas na tela e exige nome e
	# motivo escrito em cada uma.
	var nomes_na_tela: Array[String] = []
	var ocultas: Array[String] = []
	for acao in DiplomaciaScript.ACOES:
		if hud.estado_do_botao_diplomacia(acao) == "oculta":
			ocultas.append(acao)
			continue
		var botao: Button = hud.botao_diplomacia(acao)
		var motivo: String = hud.motivo_do_botao_diplomacia(acao)
		if botao != null and botao.text != "" and motivo != "":
			nomes_na_tela.append(acao)
	_ok_print(not nomes_na_tela.is_empty()
		and nomes_na_tela.size() + ocultas.size() == DiplomaciaScript.ACOES.size()
		and nomes_na_tela.size() == DiplomaciaScript.ACOES.size() - ocultas.size(),
		"as %d ações na placa aparecem com nome e com motivo escrito" % nomes_na_tela.size())
	_ok_print(ocultas.has(DiplomaciaScript.DENUNCIA) and ocultas.has(DiplomaciaScript.RECUSAR),
		"sem tratado e sem promessa, denunciar e recusar saem da placa: %s ocultas"
			% str(ocultas))

	# 3. Uma sobreposição por vez: a tela de tecnologia fecha a diplomacia e o painel da
	# cidade também.
	_tecla_do_teste(KEY_T)
	await get_tree().process_frame
	_ok_print(not hud.diplomacia_em_exibicao() and hud.tecnologia_em_exibicao(),
		"abrir a tela de tecnologia fecha a diplomacia")
	_tecla_do_teste(KEY_D)
	await get_tree().process_frame
	_ok_print(hud.diplomacia_em_exibicao() and not hud.tecnologia_em_exibicao(),
		"abrir a diplomacia fecha a tela de tecnologia")
	if not jogo.cidades.is_empty():
		hud.mostrar_cidade(jogo.cidade_detalhe(int(jogo.cidades[0].get("id", -1))))
		_ok_print(not hud.diplomacia_em_exibicao() and hud.cidade_em_exibicao() >= 0,
			"abrir o painel da cidade fecha a diplomacia")
		hud.esconder_cidade()
	_tecla_do_teste(KEY_D)
	await get_tree().process_frame

	# 4. A promessa proposta aparece escrita, para o botão de aceitar ter contexto. O pronome
	# acompanha o gênero do líder da partida, que mora no catálogo e não na visão da relação.
	var rival_feminino := DiplomaciaScript.genero_de(jogo.lider()) == "f"
	_ok_print(hud.texto_da_promessa().contains("%s pede:" % ("Ela" if rival_feminino else "Ele")),
		"a tela escreve a promessa que %s propõe" % ("ela" if rival_feminino else "ele"))

	# 5. O dossiê fala do líder no gênero que o dado diz, e não no masculino de sempre: os três
	# títulos e as frases do pedido, do tratado e do segredo acompanham. O id não serve de
	# pista (`senhora_das_estradas` é o Thomas Jefferson), então a prova desenha o mesmo dossiê
	# com o campo trocado e exige os dois lados. O preço e a faixa são valores soltos no começo
	# de uma frase curta: abrem com maiúscula.
	var dossie_fem: String = _dossie_com_genero(visao, "f")
	var titulos_fem: Array[String] = hud.titulos_da_diplomacia()
	_ok_print(titulos_fem.size() == 3 and titulos_fem[0].contains("DELA")
		and titulos_fem[1].contains("ELA") and titulos_fem[2].contains("ELA")
		and dossie_fem.contains("Ela pede:") and dossie_fem.contains("Ela ainda guarda um segredo.")
		and not dossie_fem.contains("Ele") and not dossie_fem.contains(" dele"),
		"o dossiê de uma rainha escreve %s e trata a líder no feminino: %s" % [
			str(titulos_fem), dossie_fem])
	var dossie_masc: String = _dossie_com_genero(visao, "m")
	var titulos_masc: Array[String] = hud.titulos_da_diplomacia()
	_ok_print(titulos_masc.size() == 3 and titulos_masc[0].contains("DELE")
		and titulos_masc[1].contains("ELE") and titulos_masc[2].contains("ELE")
		and dossie_masc.contains("Ele pede:") and dossie_masc.contains("Ele ainda guarda um segredo."),
		"o dossiê de um rei continua no masculino: %s" % str(titulos_masc))
	var custo_na_tela: String = hud.custo_do_botao_diplomacia(DiplomaciaScript.TRATADO)
	_ok_print(custo_na_tela.begins_with("Custa ") and custo_na_tela.ends_with(" de ouro"),
		"o preço da ação abre com maiúscula: \"%s\"" % custo_na_tela)
	_ok_print(hud.custo_do_botao_diplomacia(DiplomaciaScript.GUERRA) == "Sem custo",
		"a ação sem preço escreve \"Sem custo\", e não \"sem custo\"")
	# O dossiê volta ao líder da partida, com a identidade que a cena monta, para as provas
	# seguintes rodarem sobre o mesmo painel que o jogador vê.
	_dossie_com_genero(visao, DiplomaciaScript.genero_de(jogo.lider()))
	var titulos_do_rival: Array[String] = hud.titulos_da_diplomacia()
	_ok_print(titulos_do_rival.size() == 3
		and titulos_do_rival[0].contains("DELA" if rival_feminino else "DELE"),
		"o dossiê volta ao líder da partida no gênero dele: %s" % str(titulos_do_rival))

	# 6. Propor tratado passa pela simulação: o tratado fica ativo, o ouro cai o custo e
	# o aviso sai na tela da própria sobreposição.
	var custo_tratado := int(DiplomaciaScript.CUSTO_DO_TRATADO)
	var ouro_do_tratado := int(jogo.jogadores[DONO_HUMANO].get("ouro", 0))
	var botao_tratado: Button = hud.botao_diplomacia(DiplomaciaScript.TRATADO)
	_ok_print(botao_tratado != null and not botao_tratado.disabled,
		"com a relação limpa e ouro, propor tratado fica liberado")
	if botao_tratado != null and not botao_tratado.disabled:
		botao_tratado.pressed.emit()
	await get_tree().process_frame
	_ok_print(bool(jogo.relacao.get("tratado", {}).get("ativo", false)),
		"o clique em propor tratado assina o tratado na simulação")
	_ok_print(int(jogo.jogadores[DONO_HUMANO].get("ouro", 0)) == ouro_do_tratado - custo_tratado,
		"o tratado cobra o custo em ouro")
	_ok_print(hud.texto_do_aviso_da_diplomacia() != "",
		"a resposta do clique aparece no aviso da própria tela")
	_ok_print(hud.texto_do_tratado().contains("em vigor"),
		"a tela passa a dizer que o tratado está em vigor")
	_ok_print(hud.estado_do_botao_diplomacia(DiplomaciaScript.DENUNCIA) == "ok",
		"com tratado, denunciar fica liberado")
	_ok_print(hud.estado_do_botao_diplomacia(DiplomaciaScript.TRATADO) == "recusada",
		"e propor tratado de novo fica recusado")

	# 6. Pagar tributo entra na memória da relação, e a tela mostra o motivo com o turno.
	var ouro_do_tributo := int(jogo.jogadores[DONO_HUMANO].get("ouro", 0))
	var botao_tributo: Button = hud.botao_diplomacia(DiplomaciaScript.TRIBUTO)
	_ok_print(botao_tributo != null and not botao_tributo.disabled,
		"pagar tributo fica liberado com ouro no bolso")
	if botao_tributo != null and not botao_tributo.disabled:
		botao_tributo.pressed.emit()
		await get_tree().process_frame
	var achou_tributo := false
	for i in hud.motivos_na_tela():
		var linha: String = hud.texto_do_motivo(i)
		if linha.contains("tributo") and linha.contains("Turno"):
			achou_tributo = true
	_ok_print(achou_tributo, "o tributo vira motivo na memória, escrito com o turno")
	_ok_print(int(jogo.jogadores[DONO_HUMANO].get("ouro", 0))
		== ouro_do_tributo - int(DiplomaciaScript.CUSTO_DO_TRIBUTO),
		"e o tributo sai do ouro do jogador")

	# 7. Sem ouro o botão fica recusado e o motivo na tela fala em ouro: nada é cobrado.
	jogo.jogadores[DONO_HUMANO].ouro = 0
	jogo.relacao["ultimo_tributo"] = 0
	_atualizar_tela_diplomacia()
	await get_tree().process_frame
	_ok_print(hud.estado_do_botao_diplomacia(DiplomaciaScript.TRIBUTO) == "recusada"
		and hud.motivo_do_botao_diplomacia(DiplomaciaScript.TRIBUTO).contains("ouro"),
		"sem ouro, o tributo fica recusado e o motivo na tela fala em ouro")

	# 8. Com o turno em andamento o clique avisa e não muda a relação.
	busy = true
	var botao_prometer: Button = hud.botao_diplomacia(DiplomaciaScript.PROMETER)
	if botao_prometer != null:
		botao_prometer.pressed.emit()
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("em andamento")
		and jogo.relacao.get("promessa", {}).is_empty(),
		"clique com o turno em andamento avisa e não aceita a promessa")
	busy = false

	# 9. Com a partida encerrada a tela continua abrindo e fechando, mas agir só avisa.
	partida_encerrada = true
	_tecla_do_teste(KEY_ESCAPE)
	await get_tree().process_frame
	_ok_print(not hud.diplomacia_em_exibicao(), "Esc fecha a diplomacia")
	_tecla_do_teste(KEY_D)
	await get_tree().process_frame
	_ok_print(hud.diplomacia_em_exibicao(), "D abre a diplomacia na partida encerrada")
	var botao_prometer_fim: Button = hud.botao_diplomacia(DiplomaciaScript.PROMETER)
	if botao_prometer_fim != null:
		botao_prometer_fim.pressed.emit()
	await get_tree().process_frame
	_ok_print(_ultimo_aviso(pilha).contains("A partida acabou"),
		"clique com a partida encerrada avisa e não age")
	partida_encerrada = false

	# Devolve o estado que as provas seguintes esperam.
	jogo.relacao = relacao_antes
	jogo.jogadores[DONO_HUMANO].ouro = ouro_antes
	jogo.turno = turno_antes
	_fechar_diplomacia()


class SimSemCidade:
	# Stub de simulação para a prova do C sem detalhe: acha a cidade pelo tile e devolve
	# detalhe vazio. Só a prova usa; a partida nunca roda com ele.

	func unidade_por_id(_id: int) -> Dictionary:
		return {}

	func cidade_no_tile(p: Vector2i) -> Dictionary:
		return {"id": 424242, "tile": p}

	func cidade_detalhe(_id: int) -> Dictionary:
		return {}


func _tecla_do_teste(codigo: Key) -> void:
	# Mesma rota do teclado do jogo: o evento entra pelo _unhandled_input. A tecla sobe logo
	# depois de descer, porque A e D disparam o comando no soltar (frente 12): o teste que só
	# apertasse deixaria a letra presa e o toque não resolveria. Para segurar de verdade, a
	# prova usa `_segurar_seta`.
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	Input.parse_input_event(evento)
	var soltar := InputEventKey.new()
	soltar.keycode = codigo
	soltar.pressed = false
	Input.parse_input_event(soltar)


func _texto_da_lista_cidade(lista: VBoxContainer) -> String:
	# Junta o texto que a lista de produção está desenhando, para a prova ler a tela.
	# A varredura é recursiva porque o resumo de ocultos mora dentro de uma margem.
	var texto := ""
	if lista == null:
		return texto
	for rotulo_bruto in lista.find_children("*", "Label", true, false):
		var rotulo := rotulo_bruto as Label
		if rotulo != null:
			texto += rotulo.text + " "
	return texto


func _autotest_casa() -> void:
	# Painel da casa: a tecla I, o rendimento que ele escreve, o botão que manda a
	# compra pela simulação e a exclusão mútua com o painel da cidade.
	if hud == null or jogo.cidades.is_empty():
		_ok_print(false, "há cidade para as provas do painel da casa")
		return
	hud.esconder_cidade()
	hud.esconder_tecnologia()
	hud.esconder_casa()
	# Sem janela o mouse fica parado no canto e _update_hover desfaria a casa escolhida
	# pela prova antes da tecla chegar.
	hover_travado = true

	var cidade_jogador := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			cidade_jogador = int(c.id)
			break
	_ok_print(cidade_jogador >= 0, "há cidade do jogador para o painel da casa")
	if cidade_jogador < 0:
		hover_travado = false
		return

	var centro: Vector2i = jogo.cidade_por_id(cidade_jogador).tile
	hovered = centro
	_tecla_do_teste(KEY_I)
	await get_tree().process_frame
	_ok_print(hud.casa_em_exibicao() == centro, "I abre o painel da casa sob o ponteiro")
	_ok_print(hud._lbl_casa_titulo.text == "Casa %d, %d" % [centro.x, centro.y],
		"o painel escreve a casa aberta no título")
	var dados_centro: Dictionary = jogo.dados_da_casa(centro, 0)
	var renda: Dictionary = dados_centro.get("rendimento", {})
	var chaves := ["comida", "producao", "ouro", "ciencia", "cultura"]
	var renda_certa := true
	for i in range(chaves.size()):
		if hud._lbl_casa_renda[i].text != "+%d" % int(renda.get(chaves[i], 0)):
			renda_certa = false
	_ok_print(renda_certa, "as cinco linhas do painel são o rendimento da casa")
	_ok_print(hud._lbl_casa_dono.text.contains(String(jogo.cidade_por_id(cidade_jogador).nome)),
		"o painel diz de que cidade é a casa")
	_tecla_do_teste(KEY_I)
	await get_tree().process_frame
	_ok_print(hud.casa_em_exibicao() == Vector2i(-1, -1), "I de novo fecha o painel da casa")
	_tecla_do_teste(KEY_I)
	await get_tree().process_frame
	_tecla_do_teste(KEY_ESCAPE)
	await get_tree().process_frame
	_ok_print(hud.casa_em_exibicao() == Vector2i(-1, -1), "Esc fecha o painel da casa")

	# Uma casa livre encostada na cidade, achada pelo painel: sem botão de compra
	# escondido, o jogador tem de ver o preço e o botão habilitado.
	var alvo_livre := Vector2i(-1, -1)
	for casa_bruta in jogo.tiles_da_cidade(cidade_jogador):
		var casa: Vector2i = casa_bruta
		for vizinha_bruta in jogo.mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if jogo.cidade_do_tile(vizinha) >= 0:
				continue
			var dados_vizinha: Dictionary = jogo.dados_da_casa(vizinha, 0)
			if bool(dados_vizinha.get("pode_comprar", false)) or int(dados_vizinha.get("preco", 0)) > 0:
				alvo_livre = vizinha
				break
		if alvo_livre.x >= 0:
			break
	_ok_print(alvo_livre.x >= 0, "há casa livre encostada na cidade para a prova de compra")
	if alvo_livre.x >= 0:
		# Ouro suficiente para a prova não depender do turno em que o teste caiu.
		jogo.jogador(0).ouro = 500
		hovered = alvo_livre
		_tecla_do_teste(KEY_I)
		await get_tree().process_frame
		var dados_alvo: Dictionary = jogo.dados_da_casa(alvo_livre, 0)
		var preco := int(dados_alvo.get("preco", 0))
		_ok_print(hud._btn_comprar_casa.visible and not hud._btn_comprar_casa.disabled
			and hud._btn_comprar_casa.text.contains(str(preco)),
			"o painel mostra o botão de compra com o preço da casa")
		var ouro_antes := int(jogo.jogador(0).ouro)
		# O clique passa pelo sinal do botão, não por chamada direta à simulação.
		hud._btn_comprar_casa.emit_signal("pressed")
		await get_tree().process_frame
		_ok_print(jogo.cidade_do_tile(alvo_livre) == cidade_jogador,
			"o botão do painel compra a casa pela simulação")
		_ok_print(int(jogo.jogador(0).ouro) == ouro_antes - preco,
			"a compra pelo painel cobra o preço do ouro")
		_ok_print(hud._lbl_casa_dono.text.contains(String(jogo.cidade_por_id(cidade_jogador).nome)),
			"o painel repinta a casa já com o nome da cidade depois da compra")
		_ok_print(not hud._btn_comprar_casa.visible,
			"casa comprada não oferece mais o botão de compra")

	# Casa livre sem cidade encostada: o botão continua na tela, apagado, com o motivo.
	var longe := Vector2i(-1, -1)
	var vazio: Vector2i = jogo.cidades[0].tile
	for passo in range(1, 40):
		var tentativa := Vector2i(vazio.x + passo, vazio.y)
		if not jogo.mapa.existe(tentativa):
			continue
		var dados_longe: Dictionary = jogo.dados_da_casa(tentativa, 0)
		if int(dados_longe.get("preco", 0)) == 0 and int(dados_longe.get("dono", -1)) < 0 \
			and String(dados_longe.get("motivo", "")) != "":
			longe = tentativa
			break
	if longe.x >= 0:
		hovered = longe
		_tecla_do_teste(KEY_I)
		await get_tree().process_frame
		_ok_print(hud._btn_comprar_casa.visible and hud._btn_comprar_casa.disabled
			and hud._lbl_casa_motivo.text != "",
			"casa sem cidade encostada mantém o botão na tela com o motivo")
		_tecla_do_teste(KEY_I)
		await get_tree().process_frame

	# Exclusão mútua: abrir a cidade fecha o painel da casa e o contrário também.
	hovered = centro
	hud.mostrar_casa(jogo.dados_da_casa(centro, 0))
	hud.mostrar_cidade(jogo.cidade_detalhe(cidade_jogador))
	_ok_print(hud.cidade_em_exibicao() == cidade_jogador and hud.casa_em_exibicao().x < 0,
		"abrir a cidade fecha o painel da casa")
	hovered = centro
	_tecla_do_teste(KEY_I)
	await get_tree().process_frame
	_ok_print(hud.casa_em_exibicao() == centro and hud.cidade_em_exibicao() < 0,
		"abrir o painel da casa fecha o painel da cidade")
	hud.esconder_casa()
	hovered = Vector2i(-1, -1)
	hover_travado = false


func _autotest_fronteira() -> void:
	# A fronteira é malha desenhada, não texto: a prova lê o MeshInstance3D do mapa.
	if fronteira == null or grid == null:
		_ok_print(false, "a fronteira foi montada na cena")
		return
	_atualizar_fronteira(true)
	# A malha usa o mapa conhecido inteiro, com -1 nas casas sem dono, para a borda
	# externa do território aparecer: a prova monta o mesmo dicionário.
	var posses: Dictionary = fronteira.posses_do_jogo(jogo)
	for chave in grid.tiles.keys():
		if not posses.has(chave):
			posses[chave] = -1
	var arestas: Array = fronteira.arestas_de_fronteira(posses)
	_ok_print(not arestas.is_empty(), "há aresta de fronteira entre casas de donos diferentes")
	var malha: ArrayMesh = null
	var no_da_malha := grid.get_node_or_null("Fronteira") as MeshInstance3D
	if no_da_malha != null:
		malha = no_da_malha.mesh as ArrayMesh
	if malha == null:
		# O nó pode ter outro nome se o módulo mudar: procura o primeiro MeshInstance3D
		# filho da grade que tenha superfície desenhada e material de vértice.
		for filho in grid.get_children():
			var mi := filho as MeshInstance3D
			if mi != null and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0:
				malha = mi.mesh as ArrayMesh
				break
	_ok_print(malha != null and malha.get_surface_count() > 0,
		"a malha da fronteira tem superfície para desenhar")
	if malha == null:
		return
	var vertices: int = malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	_ok_print(vertices > 0 and vertices % 6 == 0,
		"cada aresta da fronteira gasta seis vértices")
	_ok_print(vertices == arestas.size() * 6,
		"a malha desenha uma aresta por aresta de fronteira")
	# Comprar uma casa muda a fronteira e a malha precisa ser refeita na hora.
	var cidade_jogador := -1
	for c in jogo.cidades:
		if int(c.dono) == 0:
			cidade_jogador = int(c.id)
			break
	var comprou := false
	if cidade_jogador >= 0:
		var centro: Vector2i = jogo.cidade_por_id(cidade_jogador).tile
		for casa_bruta in jogo.tiles_da_cidade(cidade_jogador):
			var casa: Vector2i = casa_bruta
			for vizinha_bruta in jogo.mapa.vizinhos(casa):
				var vizinha: Vector2i = vizinha_bruta
				if jogo.cidade_do_tile(vizinha) >= 0:
					continue
				jogo.jogador(0).ouro = 500
				if bool(jogo.dados_da_casa(vizinha, 0).get("pode_comprar", false)):
					comprou = bool(jogo.executar({"tipo": "comprar_tile",
						"cidade": cidade_jogador, "alvo": vizinha, "jogador": 0}).get("ok", false))
					break
			if comprou:
				break
		_ok_print(comprou, "a prova de fronteira consegue comprar uma casa")
		if comprou:
			_atualizar_fronteira()
			var depois: int = 0
			if no_da_malha != null and no_da_malha.mesh != null:
				var m2 := no_da_malha.mesh as ArrayMesh
				if m2 != null and m2.get_surface_count() > 0:
					depois = m2.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
			_ok_print(depois != vertices,
				"comprar uma casa reconstrói a malha da fronteira")
			# Segundo update sem mudança não refaz nada: a digital segura a reconstrução.
			var digital_antes := _fronteira_digital
			_atualizar_fronteira()
			_ok_print(_fronteira_digital == digital_antes,
				"sem mudança de posse a fronteira não é reconstruída")
	# Sem território nenhum a malha fica vazia e o nó invisível, em vez de desenhar lixo.
	if no_da_malha != null and jogo.cidades.size() > 0:
		var guardadas := []
		for c in jogo.cidades:
			var cidade: Dictionary = c
			guardadas.append(cidade.get("tiles", []).duplicate())
			cidade.tiles = []
		_atualizar_fronteira(true)
		_ok_print(not no_da_malha.visible or no_da_malha.mesh == null
			or no_da_malha.mesh.get_surface_count() == 0,
			"sem território a fronteira some do mapa")
		for i in range(jogo.cidades.size()):
			jogo.cidades[i].tiles = guardadas[i]
		_atualizar_fronteira(true)
		_ok_print(no_da_malha.visible, "com o território de volta a fronteira reaparece")


func _autotest_nevoa() -> void:
	# A prova do clique espera a animação terminar, então esta função é uma corrotina como as
	# outras provas de cena.
	# A névoa não é mais desenhada: ela é pintada no fragmento do terreno, a partir de uma imagem de
	# estado do tamanho do mapa. A prova lê a imagem, o material do terreno e o que cada peça do
	# adversário faz na tela, e não uma malha de tinta que não existe.
	if nevoa == null or grid == null:
		_ok_print(false, "a névoa foi montada na cena")
		return
	sem_nevoa = false
	_aplicar_nevoa_no_minimapa()
	_nevoa_digital = ""
	_cenario_digital = ""
	_sincronizar_pecas()

	var total := 0
	for linha in range(int(jogo.mapa.altura)):
		for coluna in range(int(jogo.mapa.largura)):
			if jogo.mapa.existe(Vector2i(coluna, linha)):
				total += 1
	# A chapa plana foi reprovada porque vazava pela parede do degrau. Agora não existe plano: nada
	# de MultiMesh, nada de malha de tinta, nada flutuando acima do terreno.
	var quantos_nos := 0
	for filho in grid.get_children():
		if String(filho.name) == "Nevoa" or String(filho.name) == "NevoaExplorada":
			quantos_nos += 1
	_ok_print(quantos_nos == 0, "a névoa não monta nó nenhum na cena: não existe tinta flutuando")

	var material := _material_do_terreno()
	var mat := material as ShaderMaterial
	_ok_print(mat != null, "o terreno tem material de shader para a névoa pintar")
	if mat == null:
		return
	_ok_print(mat.get_shader_parameter("nevoa_estado") is ImageTexture,
		"o material do terreno recebe a imagem de estado da névoa")
	var tamanho: Vector2 = mat.get_shader_parameter("nevoa_tamanho")
	_ok_print(tamanho == Vector2(float(grid.width), float(grid.height))
		and nevoa.tamanho() == Vector2i(int(grid.width), int(grid.height)),
		"a imagem de estado tem o tamanho do mapa e o shader recebe o mesmo tamanho")
	_ok_print(is_equal_approx(float(mat.get_shader_parameter("nevoa_ligada")), 1.0),
		"com a névoa ligada o shader do terreno pinta a casa")
	# As tintas e os raios saem de scripts/nevoa3d.gd e chegam ao shader como parâmetro de material:
	# a prova lê o parâmetro, e não o texto do shader, para saber que o número é o mesmo.
	var cor_desconhecida: Vector3 = mat.get_shader_parameter("nevoa_cor_desconhecida")
	var cor_do_anel: Vector3 = mat.get_shader_parameter("nevoa_cor_anel")
	var cor_explorada: Vector3 = mat.get_shader_parameter("nevoa_cor_explorada")
	_ok_print(cor_desconhecida.is_equal_approx(NevoaScript.vetor_de(NevoaScript.COR_DESCONHECIDA))
		and cor_do_anel.is_equal_approx(NevoaScript.vetor_de(NevoaScript.COR_DO_ANEL))
		and cor_explorada.is_equal_approx(NevoaScript.vetor_de(NevoaScript.COR_EXPLORADA))
		and is_equal_approx(float(mat.get_shader_parameter("nevoa_raio_do_miolo")),
			NevoaScript.RAIO_DO_MIOLO)
		and is_equal_approx(float(mat.get_shader_parameter("nevoa_raio_da_casa")),
			NevoaScript.R)
		and is_equal_approx(float(mat.get_shader_parameter("nevoa_jitter_maximo")),
			NevoaScript.JITTER_MAXIMO),
		"o shader recebe as três tintas, o raio do miolo e o tom de nevoa3d.gd, sem número repetido")

	var tinta: Dictionary = nevoa.contar_por_tinta()
	var visiveis: int = jogo.casas_visiveis(DONO_HUMANO)
	var exploradas: int = jogo.casas_exploradas(DONO_HUMANO)
	_ok_print(total > 0 and int(tinta["desconhecida"]) + int(tinta["explorada"])
		+ int(tinta["visivel"]) == total, "toda casa do mapa tem um estado de névoa")
	_ok_print(int(tinta["visivel"]) == visiveis, "a casa em visão não recebe tinta")
	_ok_print(int(tinta["explorada"]) == exploradas - visiveis,
		"a tinta escura cobre o já visto que não está em visão")
	_ok_print(int(tinta["desconhecida"]) == total - exploradas,
		"a tinta de cobertura cobre o resto do mapa")
	_ok_print(int(tinta["desconhecida"]) > 0, "boa parte do mapa começa desconhecida")
	_ok_print(exploradas >= visiveis, "o já explorado contém tudo que está em visão")

	# A imagem que o shader amostra tem que dizer o mesmo que a regra da visão, casa a casa: é ela
	# que decide o que o jogador vê coberto.
	var divergentes := 0
	var leitura_errada := 0
	for linha in range(int(jogo.mapa.altura)):
		for coluna in range(int(jogo.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if not jogo.mapa.existe(p):
				continue
			var esperado: int = NevoaScript.EM_VISAO
			if not jogo.explorado_por(DONO_HUMANO, p):
				esperado = NevoaScript.DESCONHECIDA
			elif not jogo.visivel_para(DONO_HUMANO, p):
				esperado = NevoaScript.EXPLORADA
			var byte := int(round(nevoa.imagem().get_pixel(p.x, p.y).r * 255.0))
			if byte != esperado:
				divergentes += 1
			if nevoa.estado_da_casa(p) != esperado:
				leitura_errada += 1
	_ok_print(divergentes == 0, "a imagem de névoa diz o mesmo que a regra da visão em toda casa")
	_ok_print(leitura_errada == 0,
		"o estado lido por casa vem da mesma imagem, e não de uma segunda conta")

	var uma_coberta := Vector2i(-1, -1)
	for linha in range(int(jogo.mapa.altura)):
		for coluna in range(int(jogo.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if jogo.mapa.existe(p) and not jogo.explorado_por(DONO_HUMANO, p):
				uma_coberta = p
				break
		if uma_coberta.x >= 0:
			break
	if uma_coberta.x >= 0:
		var j1 := NevoaScript.jitter_da_casa(uma_coberta)
		var j2 := NevoaScript.jitter_da_casa(uma_coberta)
		var j3 := NevoaScript.jitter_da_casa(uma_coberta + Vector2i(1, 0))
		var j4 := NevoaScript.jitter_da_casa(uma_coberta + Vector2i(0, 1))
		_ok_print(is_equal_approx(j1, j2) and absf(j1) <= NevoaScript.JITTER_MAXIMO
			and (not is_equal_approx(j1, j3) or not is_equal_approx(j1, j4)),
			"o tom da casa coberta é determinístico, pequeno e diferente do da vizinha")
		var canal := int(round(nevoa.imagem().get_pixel(uma_coberta.x, uma_coberta.y).g * 255.0))
		var esperado_canal := int(round((j1 / NevoaScript.JITTER_MAXIMO + 1.0) * 0.5 * 255.0))
		_ok_print(abs(canal - esperado_canal) <= 1,
			"o canal G da imagem guarda o tom da casa, que é o que o shader usa para diferenciar vizinhas")

	# A tinta da casa depende do estado dela, e só dele: visão é branco, que é neutro na memória.
	_ok_print(nevoa.cor_da_casa(uma_coberta) == NevoaScript.COR_DESCONHECIDA
		and NevoaScript.cor_do_estado(NevoaScript.EM_VISAO) == Color(1, 1, 1),
		"a casa desconhecida leva a tinta do corpo e a casa em visão fica sem tinta")


	# Cada peça do adversário só aparece quando a visão do jogador alcança a casa dela. A prova não
	# cria peça nenhuma: confere o que já está na cena contra a regra da simulação.
	var rival_escondido := 0
	var rival_na_tela := 0
	var jogador_na_tela := 0
	var fora_da_regra := 0
	for u in jogo.unidades:
		var id := int(u.id)
		if not unidades_view.has(id):
			continue
		var deveria: bool = int(u.dono) == DONO_HUMANO or jogo.visivel_para(DONO_HUMANO, u.tile)
		if bool(unidades_view[id].visible) != deveria:
			fora_da_regra += 1
		if int(u.dono) == DONO_HUMANO:
			if unidades_view[id].visible:
				jogador_na_tela += 1
			continue
		if bool(unidades_view[id].visible):
			rival_na_tela += 1
		else:
			rival_escondido += 1
	for c in jogo.cidades:
		var id := int(c.id)
		if not cidades_view.has(id):
			continue
		var deveria: bool = int(c.dono) == DONO_HUMANO or jogo.visivel_para(DONO_HUMANO, c.tile)
		if bool(cidades_view[id].visible) != deveria:
			fora_da_regra += 1
		if int(c.dono) == DONO_HUMANO:
			if cidades_view[id].visible:
				jogador_na_tela += 1
			continue
		if bool(cidades_view[id].visible):
			rival_na_tela += 1
		else:
			rival_escondido += 1
	_ok_print(fora_da_regra == 0, "toda peça na tela segue a regra da visão")
	_ok_print(jogador_na_tela > 0, "a peça do jogador nunca some por causa da névoa")
	_ok_print(rival_escondido > 0, "há peça do rival escondida pela névoa")
	print("névoa: rival escondido=", rival_escondido, " na tela=", rival_na_tela,
		" jogador=", jogador_na_tela)

	# Andar muda a tinta na hora, e o que a unidade deixou de enxergar continua explorado.
	var centro := Vector2i(-1, -1)
	for c in jogo.cidades:
		if int(c.dono) == DONO_HUMANO:
			centro = c.tile
			break
	var exploradas_antes: int = jogo.casas_exploradas(DONO_HUMANO)
	var digital_antes := _nevoa_digital
	if centro.x >= 0 and await _andar_para_longe_do_centro(centro):
		_sincronizar_pecas()
		_ok_print(_nevoa_digital != digital_antes, "andar com a unidade refaz a névoa na hora")
		_ok_print(jogo.casas_exploradas(DONO_HUMANO) >= exploradas_antes,
			"o mapa já visto nunca encolhe depois de andar")
		var depois: int = jogo.casas_exploradas(DONO_HUMANO)
		var ainda: int = nevoa.contar_por_tinta()["explorada"]
		_ok_print(ainda == depois - jogo.casas_visiveis(DONO_HUMANO),
			"a tinta escura acompanha a casa que saiu de visão")
	else:
		_ok_print(false, "a prova da névoa consegue andar com a unidade")

	# O clique direito move pela função do mouse e a névoa tem de abrir no mesmo quadro da ordem.
	# Em 04/12/2026 o autor apontou o defeito: a casa da unidade e o anel dela continuavam cobertos
	# até o turno seguinte, porque esta ordem era a única que mudava a visão sem refazer a névoa.
	var andarilho := -1
	for u in jogo.unidades:
		if int(u.dono) == DONO_HUMANO and String(u.tipo) == "guerreiro":
			andarilho = int(u.id)
			break
	_ok_print(andarilho >= 0, "há guerreiro do jogador para a prova do clique na névoa")
	if andarilho >= 0:
		var antes_do_clique: Dictionary = jogo.unidade_por_id(andarilho)
		var origem_do_clique: Vector2i = antes_do_clique.tile
		# Destino longe de propósito: um passo só não prova nada, porque a casa de destino ainda
		# está dentro do anel que a névoa já tinha aberto. Com cinco casas de distância o anel
		# novo cai em cima de casas que estavam cobertas antes da ordem.
		# A memória de mapa é aberta só na volta da origem, e só na memória: a tinta da névoa não
		# muda, então o que a prova mede continua sendo o anel novo que o passo revela. Sem isso,
		# desde a fatia 12 o plano para casa a cinco casas para na borda do conhecido e a peça anda
		# uma casa só, que é justo o que a prova não pode medir.
		for linha in range(int(jogo.mapa.altura)):
			for coluna in range(int(jogo.mapa.largura)):
				var perto := Vector2i(coluna, linha)
				if jogo.mapa.existe(perto) and jogo._distancia_hex(origem_do_clique, perto) <= 8:
					jogo.explorado_do_jogador[perto] = true
		var alvo := Vector2i(-999, -999)
		for linha in range(int(jogo.mapa.altura)):
			for coluna in range(int(jogo.mapa.largura)):
				var p := Vector2i(coluna, linha)
				if alvo != Vector2i(-999, -999):
					continue
				if not jogo.mapa.passavel(p) or not jogo.unidade_no_tile(p).is_empty():
					continue
				if jogo._distancia_hex(origem_do_clique, p) < 5:
					continue
				var caminho_do_clique: Array = jogo.caminho(origem_do_clique, p, ALCANCE_DA_LINHA, antes_do_clique)
				if caminho_do_clique.is_empty():
					continue
				# A caminhada da prova tem de caber no turno inteiro, sem peça no caminho: bárbaro
				# ou guarnição de cidade-estado (fatias C7 e C8) param a unidade no meio do trajeto,
				# e a prova é da névoa abrindo no mesmo quadro, não do desvio em volta de trânsito.
				var caminho_limpo := true
				for casa_do_caminho_bruta in caminho_do_clique:
					var casa_do_caminho: Vector2i = casa_do_caminho_bruta
					if not jogo.mapa.passavel(casa_do_caminho):
						caminho_limpo = false
						break
					if not jogo.unidade_no_tile(casa_do_caminho).is_empty():
						caminho_limpo = false
						break
					if not jogo.cidade_no_tile(casa_do_caminho).is_empty():
						caminho_limpo = false
						break
					if not jogo.cidade_estado_no_tile(casa_do_caminho).is_empty():
						caminho_limpo = false
						break
				if not caminho_limpo:
					continue
				# A prova é da névoa abrindo no mesmo quadro, não do orçamento de movimento: se o
				# terreno comesse o turno, a peça pararia na primeira casa e a conta de distância
				# mediria terreno em vez da ordem do clique. Por isso a casa de destino só vale
				# quando os dois primeiros passos cabem no movimento que a prova vai emprestar.
				var custo_dois := 0
				for k in range(mini(2, caminho_do_clique.size())):
					var casa_do_passo: Vector2i = caminho_do_clique[k]
					custo_dois += jogo.custo_do_passo(antes_do_clique, casa_do_passo)
				if custo_dois > MOVIMENTO_DA_PROVA_DA_NEVOA:
					continue
				alvo = p
		_ok_print(alvo != Vector2i(-999, -999), "há casa livre a cinco casas para o clique da prova")
		if alvo != Vector2i(-999, -999):
			# O guerreiro já gastou o turno no passo anterior: devolve o movimento para o clique
			# valer, que é o estado do jogador quando ele escolhe a unidade no começo do turno.
			# O valor emprestado é maior de propósito: a prova mede a névoa no mesmo quadro, e com
			# dois de movimento um terreno de custo 2 pararia a peça na primeira casa.
			var movimento_antes := int(antes_do_clique.get("movimentos", 0))
			var maximo_antes := int(antes_do_clique.movimentos_max)
			antes_do_clique.movimentos_max = MOVIMENTO_DA_PROVA_DA_NEVOA
			antes_do_clique["movimentos"] = MOVIMENTO_DA_PROVA_DA_NEVOA
			_select(andarilho)
			hovered = alvo
			_click_move()
			await get_tree().process_frame
			var depois_do_clique: Dictionary = jogo.unidade_por_id(andarilho)
			var parou: Vector2i = depois_do_clique.tile
			_ok_print(jogo._distancia_hex(origem_do_clique, parou) >= 2,
				"o clique direito andou mais de uma casa na prova da névoa")
			_ok_print(nevoa.estado_da_casa(parou) == NevoaScript.EM_VISAO,
				"a casa da unidade sai de coberta no mesmo quadro do clique")
			var vizinhas_cobertas := 0
			for vizinha_bruta in jogo.mapa.vizinhos(parou):
				var vizinha: Vector2i = vizinha_bruta
				if jogo.mapa.existe(vizinha) \
						and nevoa.estado_da_casa(vizinha) != NevoaScript.EM_VISAO:
					vizinhas_cobertas += 1
			_ok_print(vizinhas_cobertas == 0,
				"a névoa em volta da unidade abre no mesmo quadro do clique")
			while busy:
				await get_tree().process_frame
			# O empréstimo de movimento vale só dentro da prova: o resto do autoteste conta com o
			# turno que a peça já tinha gasto.
			antes_do_clique.movimentos_max = maximo_antes
			antes_do_clique["movimentos"] = movimento_antes

	# Casa ainda coberta não responde: nem painel da casa, nem painel de cidade do adversário.
	var coberta := Vector2i(-1, -1)
	for linha in range(int(jogo.mapa.altura)):
		for coluna in range(int(jogo.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if jogo.mapa.existe(p) and not jogo.explorado_por(DONO_HUMANO, p):
				coberta = p
				break
		if coberta.x >= 0:
			break
	_ok_print(coberta.x >= 0, "há casa não explorada para a prova do que ela esconde")
	if coberta.x >= 0:
		_ok_print(not _casa_mostravel(coberta), "casa não explorada não é mostrável")
		if hud != null:
			hud.esconder_casa()
			hovered = coberta
			_alternar_casa()
			_ok_print(hud.casa_em_exibicao().x < 0
				and _ultimo_aviso(hud._pilha_avisos).contains("ainda não foi explorada"),
				"I em casa não explorada avisa em vez de mostrar o terreno")
			_select(-1)
			_click_select()
			_ok_print(selecionada < 0 and hud.cidade_em_exibicao() < 0,
				"clique em casa não explorada não abre painel nem seleciona peça escondida")

	# O realce do ponteiro, o disco da unidade selecionada e o disco de alvo são malha desenhada
	# por cima do terreno, então não passam pelo shader que pinta a névoa: cada um tem de
	# consultar o mesmo predicado da casa mostrável, senão a tinta escurece o chão e o desenho
	# entrega a peça. hover_travado segura o ponteiro do jogador fora da conta enquanto a prova
	# chama as funções de desenho com a casa escolhida.
	var dono_rival := -1
	for jogador_de_prova in jogo.jogadores:
		if int(jogador_de_prova.id) != DONO_HUMANO:
			dono_rival = int(jogador_de_prova.id)
			break
	var memoria := Vector2i(-1, -1)
	for linha in range(int(jogo.mapa.altura)):
		for coluna in range(int(jogo.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if jogo.mapa.existe(p) and jogo.explorado_por(DONO_HUMANO, p) \
				and not jogo.visivel_para(DONO_HUMANO, p):
				memoria = p
				break
		if memoria.x >= 0:
			break
	hover_travado = true
	_realce_do_ponteiro(coberta)
	_ok_print(hovered == coberta and not hover_marker.visible,
		"o realce do ponteiro não acende a casa que o jogador ainda não explorou")
	if memoria.x >= 0:
		_realce_do_ponteiro(memoria)
		_ok_print(hovered == memoria and hover_marker.visible,
			"o realce do ponteiro acende a casa já explorada, mesmo fora de visão agora")
	if centro.x >= 0:
		_realce_do_ponteiro(centro)
		_ok_print(hovered == centro and hover_marker.visible,
			"o realce do ponteiro acende a casa visível")
	# Disco da unidade selecionada: a peça do jogador acende, e a peça do adversário escondida pela
	# névoa não acende nem quando a seleção é forçada por dentro, que é o caso defensivo.
	var humana_de_prova := -1
	for uni in jogo.unidades:
		if int(uni.dono) == DONO_HUMANO:
			humana_de_prova = int(uni.id)
			break
	if humana_de_prova >= 0:
		_select(humana_de_prova)
		_ok_print(select_marker.visible
			and _casa_mostravel(jogo.unidade_por_id(humana_de_prova).tile),
			"o disco da unidade selecionada acende na casa da peça do jogador")
	_select(-1)
	var rival_id := -1
	if dono_rival >= 0:
		for linha in range(int(jogo.mapa.altura)):
			for coluna in range(int(jogo.mapa.largura)):
				var p := Vector2i(coluna, linha)
				if not jogo.mapa.existe(p) or jogo.explorado_por(DONO_HUMANO, p):
					continue
				if not jogo.unidade_no_tile(p).is_empty() or not jogo.cidade_no_tile(p).is_empty():
					continue
				rival_id = jogo._criar_unidade(dono_rival, "guerreiro", p, 2)
				break
			if rival_id >= 0:
				break
	if rival_id >= 0:
		_select(rival_id)
		_ok_print(not select_marker.visible,
			"o disco de seleção não acende em peça que a névoa esconde")
		_select(-1)
		# Peça criada para a prova sai do mapa antes da próxima, senão ela apareceria nas provas
		# seguintes como se fosse do jogo.
		for indice in range(jogo.unidades.size() - 1, -1, -1):
			if int(jogo.unidades[indice].id) == rival_id:
				jogo.unidades.remove_at(indice)
		jogo._recalcular_visao()
		_sincronizar_pecas()
	# Disco de alvo e cartão de prévia: o caso que escapa da visão normal é o alcance 3 da
	# artilharia, porque a peça enxerga 2 casas e atira em 3. A prova monta o caso no mapa de
	# verdade (peça do adversário em casa desconhecida a três casas de uma artilharia do jogador) e
	# confere que a simulação aceita o ataque e o desenho não sai.
	var alvo_oculto := Vector2i(-1, -1)
	var posto_da_artilharia := Vector2i(-1, -1)
	var rival_oculto := -1
	var artilharia := -1
	if dono_rival >= 0:
		for linha in range(int(jogo.mapa.altura)):
			for coluna in range(int(jogo.mapa.largura)):
				var p := Vector2i(coluna, linha)
				if not jogo.mapa.existe(p) or jogo.explorado_por(DONO_HUMANO, p):
					continue
				# A casa do alvo e o posto da artilharia não podem ter cidade nem cidade-estado: o
				# `cabe_na_casa` recusa as duas e a peça criada mudaria de casa calada (fatia C7).
				if not jogo.unidade_no_tile(p).is_empty() or not jogo.cidade_no_tile(p).is_empty():
					continue
				if not jogo.cidade_estado_no_tile(p).is_empty():
					continue
				for passeio in range(-3, 4):
					for passo in range(-3, 4):
						var q := p + Vector2i(passo, passeio)
						if not jogo.mapa.existe(q) or jogo._distancia_hex(p, q) != 3:
							continue
						if not jogo.unidade_no_tile(q).is_empty() or not jogo.cidade_no_tile(q).is_empty():
							continue
						if not jogo.cidade_estado_no_tile(q).is_empty():
							continue
						# Peça de terra em casa de água conta como embarcada, e embarcada de alcance
						# três não ataca: o caso da prova sumiria com a artilharia no mar. O
						# `cabe_na_casa` só olha ocupante, não terreno, então o filtro é aqui.
						if not jogo.mapa.passavel(q) or String(jogo.mapa.tipo(q)) == "água":
							continue
						# Artilharia em relevo alto enxergaria as três casas e o caso sumiria: o
						# posto tem de ser plano o bastante para ela ficar com o raio base.
						if jogo.mapa.nivel(q) >= 3:
							continue
						alvo_oculto = p
						posto_da_artilharia = q
						break
					if alvo_oculto.x >= 0:
						break
				if alvo_oculto.x >= 0:
					break
			if alvo_oculto.x >= 0:
				break
	if alvo_oculto.x >= 0:
		rival_oculto = jogo._criar_unidade(dono_rival, "guerreiro", alvo_oculto, 2)
		artilharia = jogo._criar_unidade(DONO_HUMANO, "artilharia", posto_da_artilharia, 1)
		# As duas peças têm de nascer na casa pedida: `_criar_unidade` procura casa vizinha livre
		# quando a casa está ocupada, e a prova mediria outra distância sem avisar. A linha existe
		# porque em 13/12/2026 a prova reprovava com as peças desviadas pela cidade-estado.
		var rival_na_casa: Dictionary = jogo.unidade_por_id(rival_oculto)
		var artilharia_na_casa: Dictionary = jogo.unidade_por_id(artilharia)
		_ok_print(not rival_na_casa.is_empty() and rival_na_casa.tile == alvo_oculto,
			"a peça do rival nasce na casa desconhecida a três casas")
		_ok_print(not artilharia_na_casa.is_empty()
				and artilharia_na_casa.tile == posto_da_artilharia,
			"a artilharia do jogador nasce no posto a três casas do alvo")
		# A peça criada abre visão em volta dela: se a artilharia passou a enxergar a casa do
		# alvo, o caso perdeu a graça e a prova diz isso em vez de fingir que mediu.
		_ok_print(not jogo.explorado_por(DONO_HUMANO, alvo_oculto),
			"a casa do alvo continua desconhecida com a artilharia a três casas")
		_select(artilharia)
		hovered = alvo_oculto
		_previa_chave = ""
		_atualizar_previa()
		_ok_print(bool(_previa_de_ataque(alvo_oculto).get("ok", false)),
			"a simulação aceita o ataque a três casas, então o vazamento tinha caso real")
		_ok_print(not alvo_marker.visible,
			"o disco de alvo não acende na casa que o jogador ainda não explorou")
		_ok_print(hud == null or not hud._cartao_previa.visible,
			"e o cartão de prévia não conta o inimigo que a névoa esconde")
		# Com a casa em visão, disco e cartão voltam: o filtro é da névoa, não um desligamento.
		jogo.explorado_do_jogador[alvo_oculto] = true
		jogo.visivel_do_jogador[alvo_oculto] = true
		_previa_chave = ""
		_atualizar_previa()
		_ok_print(alvo_marker.visible,
			"com a casa em visão o disco de alvo acende")
		_ok_print(hud == null or hud._cartao_previa.visible,
			"e o cartão de prévia volta a contar o ataque")
		# Desmonte: a casa forçada sai da visão e da memória, as duas peças de prova saem do
		# mapa, e a cena se redesenha com o estado de antes.
		jogo.visivel_do_jogador.erase(alvo_oculto)
		jogo.explorado_do_jogador.erase(alvo_oculto)
		for indice in range(jogo.unidades.size() - 1, -1, -1):
			if int(jogo.unidades[indice].id) == rival_oculto \
				or int(jogo.unidades[indice].id) == artilharia:
				jogo.unidades.remove_at(indice)
		jogo._recalcular_visao()
		_nevoa_digital = ""
		_previa_chave = ""
		_select(-1)
		_marcar_alvo(Vector2i(-999, -999))
		hovered = Vector2i(-999, -999)
		_sincronizar_pecas()
		_ok_print(not alvo_marker.visible and jogo.unidade_por_id(artilharia).is_empty(),
			"o desmonte da prova tira o disco de alvo e as peças criadas")
	hover_travado = false

	# A vegetação é outro nó, com MultiMesh próprio, e também não passa pelo shader da névoa: ela
	# consulta o mesmo predicado, então só nasce em casa mostrável. Casa já vista que saiu de
	# visão continua com a mata desenhada de propósito, para o mapa não piscar quando a unidade
	# anda; é por isso que a mata da memória aparece mais clara que o chão tingido.
	if vegetacao != null:
		var postos: Array = vegetacao.postos()
		var postos_fora_da_regra := 0
		var em_memoria := 0
		for posto in postos:
			var p: Vector2i = posto["casa"]
			if not _casa_mostravel(p):
				postos_fora_da_regra += 1
			elif not jogo.visivel_para(DONO_HUMANO, p):
				em_memoria += 1
		_ok_print(not postos.is_empty() and postos_fora_da_regra == 0,
			"vegetação só nasce em casa que o jogador pode ver (%d postos)" % postos.size())
		_ok_print(em_memoria > 0,
			"e a mata da casa já vista continua desenhada fora de visão (%d postos), de propósito"
			% em_memoria)
	# A grade de leitura (tecla G) é a exceção conhecida: ela desenha as arestas de toda casa, com
	# a altura do relevo, inclusive nas desconhecidas. Nasce desligada e mora no hex_grid, fora
	# desta cena, então fica medida aqui como limite registrado, com a malha contada.
	grid.definir_linhas(true)
	var vertices_da_grade := 0
	if grid.line_mesh != null and grid.line_mesh.mesh != null \
		and grid.line_mesh.mesh.get_surface_count() == 1:
		var dados_da_grade: Array = grid.line_mesh.mesh.surface_get_arrays(0)
		if dados_da_grade.size() > Mesh.ARRAY_VERTEX:
			vertices_da_grade = (dados_da_grade[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var casas_do_mapa := int(grid.tiles.size())
	_ok_print(casas_do_mapa > 0 and vertices_da_grade == casas_do_mapa * 12,
		"a grade de leitura desenha as 6 arestas das %d casas do mapa, inclusive as desconhecidas: limite registrado"
		% casas_do_mapa)
	grid.definir_linhas(false)

	# A fronteira do adversário não atravessa a névoa: com o conjunto das exploradas, a malha
	# não guarda nenhuma casa fora dele.
	var posses_prova: Dictionary = fronteira.posses_do_jogo(jogo)
	var mapa_filtrado: Dictionary = fronteira._com_mapa(posses_prova, grid,
		jogo.explorado_do_jogador)
	var fora := 0
	for chave in mapa_filtrado.keys():
		var casa_filtrada: Vector2i = chave
		if not jogo.explorado_por(DONO_HUMANO, casa_filtrada):
			fora += 1
	_ok_print(fora == 0, "fronteira só desenha casa já explorada")
	var mapa_cheio: Dictionary = fronteira._com_mapa(posses_prova, grid)
	_ok_print(mapa_cheio.size() > mapa_filtrado.size(),
		"sem o filtro da névoa a fronteira cobriria o mapa inteiro")

	# Sem mudança de visão a camada não é refeita: a digital segura a reconstrução.
	var digital_parada := _nevoa_digital
	_atualizar_nevoa()
	_ok_print(_nevoa_digital == digital_parada, "sem mudança de visão a névoa não é reconstruída")

	# Com a pintura desligada, nada fica coberto: é o estado que as provas antigas de cena usam, e o
	# shader tem de devolver o terreno intacto, sem tinta nenhuma.
	sem_nevoa = true
	_aplicar_nevoa_no_minimapa()
	_nevoa_digital = ""
	_sincronizar_pecas()
	var sem_tinta: Dictionary = nevoa.contar_por_tinta()
	_ok_print(int(sem_tinta["desconhecida"]) == 0 and int(sem_tinta["explorada"]) == 0,
		"com a névoa desligada nenhuma casa fica coberta")
	_ok_print(is_equal_approx(float(mat.get_shader_parameter("nevoa_ligada")), 0.0),
		"com a névoa desligada o shader do terreno não pinta nada")
	sem_nevoa = false
	_aplicar_nevoa_no_minimapa()
	_nevoa_digital = ""
	_sincronizar_pecas()
	_ok_print(int(nevoa.contar_por_tinta()["desconhecida"]) > 0,
		"religar a névoa cobre o mapa de novo")
	_ok_print(is_equal_approx(float(mat.get_shader_parameter("nevoa_ligada")), 1.0),
		"religar a névoa volta a mandar o shader pintar")


func _autotest_ponteiro() -> void:
	# Prova do caminho de entrada: o clique e a tecla que o jogador usa, passando pelas
	# mesmas funções da cena. Um hexágono na tela tem de voltar para si mesmo no raio.
	var total: int = grid.width * grid.height
	var visiveis := 0
	var erros_centro := 0
	var erros_topo := 0
	var ocultas := 0
	var desvio_max := 0.0
	var area: Vector2 = get_viewport().get_visible_rect().size
	for col in range(grid.width):
		for row in range(grid.height):
			var casa := Vector2i(col, row)
			if not grid.has_tile(casa):
				continue
			var base: Vector3 = grid.tile_to_world(col, row)
			var tela: Vector2 = rig.cam.unproject_position(base)
			if tela.x < 0.0 or tela.y < 0.0 or tela.x > area.x or tela.y > area.y:
				continue
			visiveis += 1
			var raio: Array = rig.ray_from_screen(tela)
			var acerto = Plane(Vector3.UP, 0.0).intersects_ray(raio[0], raio[1])
			if acerto == null or grid.world_to_tile(acerto) != casa:
				erros_centro += 1
				continue
			# O olho mira o alto do hexágono, não o chão: o relevo desloca o tampo até 1,5 casa na
			# tela, então a casa tem de ser lida pelo raio que atravessa o tampo, não pelo plano do
			# chão. O desvio que o relevo causa fica medido para o número não sair do lugar em
			# silêncio.
			var topo: Vector3 = base + Vector3(0.0, grid.tile_top(casa), 0.0)
			var raio_topo: Array = rig.ray_from_screen(rig.cam.unproject_position(topo))
			# Duas respostas certas: a própria casa, ou a casa da frente que tapa esse pixel porque é
			# mais alta e está mais perto da câmera. O resto é erro de mira.
			var volta: Vector2i = grid.tile_at_ray(raio_topo[0], raio_topo[1])
			if volta != casa:
				var tapada := false
				if grid.has_tile(volta) and grid.tile_top(volta) > grid.tile_top(casa):
					var topo_volta: Vector3 = grid.tile_to_world(volta.x, volta.y) + Vector3(0.0, grid.tile_top(volta), 0.0)
					if (rig.cam.global_position - topo_volta).length() < (rig.cam.global_position - topo).length():
						tapada = true
				if tapada:
					ocultas += 1
				else:
					erros_topo += 1
			var acerto_topo = Plane(Vector3.UP, 0.0).intersects_ray(raio_topo[0], raio_topo[1])
			if acerto_topo != null:
				desvio_max = maxf(desvio_max,
					Vector2(acerto_topo.x - acerto.x, acerto_topo.z - acerto.z).length())
	print("ponteiro: %d casas no mapa, %d dentro da tela, desvio do topo %.2f, tapadas pelo relevo %d" %
		[total, visiveis, desvio_max, ocultas])
	_ok_print(visiveis > 100, "há casas na tela para conferir o ponteiro")
	_ok_print(erros_centro == 0,
		"clique no centro acerta a própria casa em %d casas" % visiveis)
	_ok_print(erros_topo == 0,
		"clique no alto aparente ainda cai na mesma casa em %d casas" % visiveis)
	_ok_print(ocultas * 20 <= visiveis,
		"o relevo tapa menos de cinco por cento das casas na tela, veio %d de %d" % [ocultas, visiveis])

	# Clique direito pela função que o mouse chama, não pela conveniência do teste.
	var u: Dictionary = jogo.unidade_por_id(selecionada)
	_ok_print(not u.is_empty(), "o ponteiro tem unidade selecionada para mover")
	if u.is_empty():
		return
	var origem: Vector2i = u.tile
	var destino := Vector2i(-999, -999)
	for vizinho in grid.neighbors(origem):
		var v: Vector2i = vizinho
		if grid.is_passable(v) and jogo.unidade_no_tile(v).is_empty():
			destino = v
			break
	_ok_print(destino != Vector2i(-999, -999), "há casa vizinha livre para o clique mover")
	if destino == Vector2i(-999, -999):
		return
	hovered = destino
	_click_move()
	await get_tree().process_frame
	var depois: Dictionary = jogo.unidade_por_id(selecionada)
	_ok_print(Vector2i(depois.tile) == destino,
		"clique direito move a unidade pela função do mouse")

	# Teclado pelo mesmo _unhandled_input do jogo. A espera é porque o movimento
	# do clique ainda está animando e o turno não anda com a cena ocupada.
	while busy:
		await get_tree().process_frame
	var turno_antes: int = jogo.turno
	var tecla_n := InputEventKey.new()
	tecla_n.keycode = KEY_N
	tecla_n.pressed = true
	Input.parse_input_event(tecla_n)
	await get_tree().process_frame
	_ok_print(jogo.turno == turno_antes + 1, "tecla N encerra o turno pelo caminho do teclado")


# Prova da seleção múltipla e da ordem em grupo na cena: o laço, o Shift e o botão direito com
# cinco peças. A regra de quem fica com qual casa é da simulação e já tem suíte própria; aqui se
# prova que a cena usa essa regra em vez de inventar uma.
func _autotest_grupo() -> void:
	print("-- seleção múltipla --")
	var minhas := []
	for bruta in jogo.unidades:
		if int(bruta.dono) == 0:
			minhas.append(bruta)
	_ok_print(minhas.size() >= 2, "há duas peças do jogador para a prova do grupo")
	if minhas.size() < 2:
		return
	var a: Dictionary = minhas[0]
	var b: Dictionary = minhas[1]
	_selecionar_varias([int(b.id), int(a.id)])
	_ok_print(selecionadas.size() == 2, "o grupo recebe as duas peças")
	_ok_print(selecionada == mini(int(a.id), int(b.id)), "a peça do cartão é a de menor id do grupo")
	_ok_print(aneis_do_grupo.size() >= 1 and aneis_do_grupo[0].visible,
		"a segunda peça do grupo ganha anel próprio na tela")
	_alternar_no_grupo(int(selecionadas[1]))
	_ok_print(selecionadas.size() == 1, "Shift no clique tira a peça do grupo")
	_alternar_no_grupo(int(selecionadas[0]) if selecionadas[0] != int(a.id) else int(b.id))
	_ok_print(selecionadas.size() == 2, "Shift no clique soma a peça de volta")
	var cantos: Array[Vector2] = []
	for u in [a, b]:
		var mundo: Vector3 = grid.tile_to_world(u.tile.x, u.tile.y)
		mundo.y += grid.tile_top(u.tile)
		cantos.append(rig.cam.unproject_position(mundo))
	var caixa := Rect2(cantos[0], Vector2.ZERO).expand(cantos[1]).grow(12.0)
	var pegas := _unidades_no_retangulo(caixa)
	_ok_print(pegas.has(int(a.id)) and pegas.has(int(b.id)), "o laço pega as duas peças da caixa")
	_ok_print(pegas.size() >= 2, "o laço não devolve menos do que as duas peças da prova")
	var fora := Rect2(cantos[0] + Vector2(0.0, 400.0), Vector2(8.0, 8.0))
	_ok_print(_unidades_no_retangulo(fora).is_empty(), "o laço longe das peças não pega ninguém")
	_selecionar_varias(pegas)
	_ok_print(selecionadas.size() == pegas.size(), "o laço vira a seleção do grupo")
	var destino := _vizinho_livre(a.tile)
	_ok_print(destino != Vector2i(-999, -999), "há casa vizinha livre para o destino do grupo")
	if destino == Vector2i(-999, -999):
		return
	var antes := {}
	for u in [a, b]:
		antes[int(u.id)] = u.tile
	_ordenar_grupo(destino)
	var mudou := false
	for u in [a, b]:
		if u.tile != antes[int(u.id)] or not jogo.rota_da_unidade(int(u.id)).is_empty():
			mudou = true
	_ok_print(mudou, "a ordem de grupo moveu ou agendou pelo menos uma peça")
	var casas := {}
	var repetiu := false
	for bruta in jogo.unidades:
		if int(bruta.dono) != 0:
			continue
		var chave := "%d,%d" % [bruta.tile.x, bruta.tile.y]
		if casas.has(chave):
			repetiu = true
		casas[chave] = true
	_ok_print(not repetiu, "o grupo não empilhou duas peças na mesma casa")
	_select(int(a.id))
	_ok_print(selecionadas.size() == 1, "clicar numa peça desfaz o grupo")
	_ok_print(aneis_do_grupo.is_empty() or not aneis_do_grupo[0].visible,
		"o anel do grupo some quando o grupo volta a ser um só")


func _achar_casa_do_combate() -> Dictionary:
	# Peça do jogador que aceita um inimigo do teste ao lado sem ficar com dois alvos. O cartão
	# calcula o alvo com o movimento da peça, então a peça sem movimento hoje passaria no filtro e
	# ganharia um segundo alvo no teste: a candidata é julgada com o movimento que a prova vai
	# definir, e o valor antigo volta na hora, porque quem paga o turno é a simulação, não o teste.
	for uni in jogo.unidades:
		if int(uni.dono) != 0 or int(uni.get("forca", 0)) <= 0:
			continue
		var vizinha := _vizinho_livre(uni.tile)
		if vizinha == Vector2i(-999, -999) or not jogo.visivel_para(0, vizinha):
			continue
		var movimentos_antes := int(uni.get("movimentos", 0))
		uni.movimentos = maxi(movimentos_antes, 2)
		var ja_tinha: Array = hud._alvos_do_ataque(jogo, uni)
		uni.movimentos = movimentos_antes
		if not ja_tinha.is_empty():
			continue
		return {"unidade": int(uni.id), "casa": vizinha}
	return {}


func _autotest_combate() -> void:
	# Combate pela cena: inimigo ferido ao lado, ataque de verdade, morte e casa liberada.
	# O alvo tem que ser único: com dois inimigos ao lado o cartão nasce apagado de propósito, e a
	# prova mediria a ambiguidade em vez da tecla. Desde que bárbaro e cidade-estado entraram no
	# mapa, o turno 14 do autoteste pode ter mais de um vizinho hostil, então o cenário escolhe a
	# peça do jogador que hoje não tem nenhum e é ela que ganha o inimigo do teste.
	var guerreiro := -1
	var casa := Vector2i(-999, -999)
	var achou := _achar_casa_do_combate()
	if achou.is_empty():
		# O adversário e os bárbaros podem ter limpado as peças do jogador nos turnos anteriores:
		# cria uma num canto livre e o cenário volta a existir.
		var base := Vector2i(-999, -999)
		for uni in jogo.unidades:
			if int(uni.dono) == 0:
				base = uni.tile
				break
		if base == Vector2i(-999, -999):
			for c in jogo.cidades:
				if int(c.dono) == 0:
					base = c.tile
					break
		if base != Vector2i(-999, -999):
			var livre := _terra_livre_perto(base)
			guerreiro = jogo._criar_unidade(0, "guerreiro", livre, 2)
			_sincronizar_pecas()
			achou = _achar_casa_do_combate()
	if not achou.is_empty():
		guerreiro = int(achou.get("unidade", -1))
		casa = achou.get("casa", Vector2i(-999, -999))
	_ok_print(guerreiro >= 0 and casa != Vector2i(-999, -999),
		"o jogador tem guerreiro com um alvo só para o teste de combate")
	if guerreiro < 0 or casa == Vector2i(-999, -999):
		return
	_select(guerreiro)
	var mim: Dictionary = jogo.unidade_por_id(guerreiro)
	var rival: int = jogo._criar_unidade(1, "guerreiro", casa, 0)
	var alvo: Dictionary = jogo.unidade_por_id(rival)
	if alvo.is_empty():
		_ok_print(false, "o inimigo do teste nasceu")
		return

	# A tecla A faz o mesmo caminho do botão: o alvo vem do veredito do cartão, não do mouse.
	# A prova também segura a câmera: A saiu do mapa WASD, então o mapa não pode andar de lado
	# enquanto o ataque acontece. O inimigo fica com 80 de vida para o golpe da tecla não
	# matá-lo, e o teste do golpe mortal continua logo abaixo, no mesmo inimigo.
	alvo.vida = 80
	mim.movimentos = 2
	_sincronizar_pecas()
	_select(guerreiro)
	await get_tree().process_frame
	await get_tree().process_frame
	_ok_print(hud.alvo_do_ataque() == casa,
		"o cartão entrega à tecla o inimigo ao lado: %s" % str(hud.alvo_do_ataque()))
	# Com um alvo só, o cartão da prévia não depende do ponteiro: ele é o mesmo alvo que a tecla
	# A usa, então fica aberto enquanto o jogador lê o dano, e o disco marca de quem se fala.
	hovered = Vector2i(-999, -999)
	_previa_chave = ""
	_atualizar_previa()
	_ok_print(hud._cartao_previa.visible,
		"a prévia fica aberta com o ponteiro longe do alvo único")
	_ok_print(String(hud._lbl_prev_custo.text) == "Custa 2 de 2 movimentos",
		"e escreve o preço do ataque em movimento: '%s'" % String(hud._lbl_prev_custo.text))
	var mundo_do_alvo: Vector3 = grid.tile_to_world(casa.x, casa.y)
	_ok_print(alvo_marker.visible and absf(alvo_marker.position.x - mundo_do_alvo.x) < 0.01 \
		and absf(alvo_marker.position.z - mundo_do_alvo.z) < 0.01,
		"o disco de alvo aceso sem ponteiro fica na casa do alvo do cartão")
	# Força sem consequência é número solto: o cartão passou a escrever ao lado dela o dano que a
	# unidade faria num alvo de força igual, tirado da mesma conta do combate.
	var dano_do_cartao: int = jogo.dano_de_referencia(guerreiro)
	var detalhe_do_cartao: String = hud.texto_do_detalhe_da_unidade()
	_ok_print(dano_do_cartao > 0 and detalhe_do_cartao.contains("dano %d" % dano_do_cartao),
		"o cartão escreve o dano da força ao lado dela: '%s' com dano %d" % [
			detalhe_do_cartao, dano_do_cartao])
	var vida_do_guerreiro: int = int(mim.vida)
	mim.vida = 40
	var dano_ferido: int = jogo.dano_de_referencia(guerreiro)
	mim.vida = vida_do_guerreiro
	_ok_print(dano_ferido < dano_do_cartao,
		"unidade ferida bate mais fraco: %d de dano com 40 de vida contra %d com a vida cheia" % [
			dano_ferido, dano_do_cartao])
	var camera_antes: Vector3 = rig.target
	await _apertar_tecla(KEY_A)
	await get_tree().create_timer(0.5).timeout
	_ok_print(int(jogo.unidade_por_id(rival).get("vida", 100)) < 80,
		"a tecla A ataca o alvo do cartão e fere o inimigo")
	_ok_print(rig.target.is_equal_approx(camera_antes),
		"a tecla A não move a câmera: o alvo saiu de %.2f para %.2f em x" % [
			camera_antes.x, rig.target.x])
	# A ressalva 13 do dono: o ataque encerra o turno da unidade. A tecla A gasta todo o
	# movimento e a segunda pressão no mesmo turno não fere de novo o mesmo alvo.
	var vida_depois_do_golpe: int = int(jogo.unidade_por_id(rival).get("vida", 0))
	_ok_print(int(jogo.unidade_por_id(guerreiro).movimentos) == 0,
		"o ataque pela tecla A gasta todo o movimento da unidade, veio %d" % int(jogo.unidade_por_id(guerreiro).movimentos))
	await _apertar_tecla(KEY_A)
	await get_tree().create_timer(0.5).timeout
	_ok_print(int(jogo.unidade_por_id(rival).get("vida", 0)) == vida_depois_do_golpe,
		"a tecla A repetida no mesmo turno não fere o alvo de novo: %d para %d" % [
			vida_depois_do_golpe, int(jogo.unidade_por_id(rival).get("vida", 0))])

	alvo = jogo.unidade_por_id(rival)
	if alvo.is_empty():
		_ok_print(false, "o inimigo sobreviveu ao golpe da tecla para o teste do golpe mortal")
		return
	alvo.vida = 12
	jogo.unidade_por_id(guerreiro).movimentos = 2
	_sincronizar_pecas()
	var antes: int = jogo.unidades.size()
	await _atacar_selecionada(casa)
	_ok_print(jogo.unidade_por_id(rival).is_empty(), "o ataque pela cena mata o inimigo ferido")
	_ok_print(jogo.unidades.size() == antes - 1, "a cena removeu a peça morta")
	_ok_print(jogo.unidade_no_tile(casa).is_empty(), "a casa do morto ficou livre")
	_ok_print(jogo.unidade_por_id(guerreiro).vida <= 100, "o atacante continua com vida válida")


func _vizinho_livre(tile: Vector2i) -> Vector2i:
	for n in jogo.mapa.vizinhos(tile):
		var p: Vector2i = n
		if not jogo.mapa.passavel(p):
			continue
		if not jogo.unidade_no_tile(p).is_empty() or not jogo.cidade_no_tile(p).is_empty():
			continue
		return p
	return Vector2i(-999, -999)


func _ultimo_aviso(pilha: VBoxContainer) -> String:
	# A pilha guarda no máximo quatro cartões: o último filho é sempre o mais novo.
	if pilha == null or pilha.get_child_count() == 0:
		return ""
	var cartao := pilha.get_child(pilha.get_child_count() - 1)
	if cartao.get_child_count() == 0:
		return ""
	var rotulo := cartao.get_child(0) as Label
	return "" if rotulo == null else rotulo.text


# ------------------------------------ provas do arrasto e da linha da rota (fase 17)

func _injetar_mouse(evento: InputEvent) -> void:
	# `Input.parse_input_event` guarda o evento e o entrega no quadro seguinte, e é essa espera
	# que deixava o mouse do sistema entrar no meio do gesto. `push_input` entrega na hora, pela
	# mesma porta do evento real, então a marca vale exatamente para ele e mais nada.
	_entrada_da_prova = true
	get_viewport().push_input(evento)
	_entrada_da_prova = false


func _mouse_apertado(pos: Vector2) -> void:
	# Aperto de esquerda de verdade na fila de entrada do Godot: é o mesmo evento que o mouse
	# do jogador entrega, com o botão marcado como apertado.
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = true
	evento.button_mask = MOUSE_BUTTON_MASK_LEFT
	evento.position = pos
	evento.global_position = pos
	_injetar_mouse(evento)


func _mouse_solto(pos: Vector2) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.pressed = false
	evento.position = pos
	evento.global_position = pos
	_injetar_mouse(evento)


func _mouse_arrastado(de: Vector2, para: Vector2) -> void:
	# Um passo de arrasto: o movimento carrega o botão esquerdo apertado, como o Godot entrega
	# enquanto o jogador segura o botão.
	var evento := InputEventMouseMotion.new()
	evento.position = para
	evento.global_position = para
	evento.relative = para - de
	evento.button_mask = MOUSE_BUTTON_MASK_LEFT
	_injetar_mouse(evento)


func _mouse_meio_apertado(pos: Vector2) -> void:
	# Aperto do botão do meio de verdade na fila de entrada, no mesmo molde do botão esquerdo.
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_MIDDLE
	evento.pressed = true
	evento.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	evento.position = pos
	evento.global_position = pos
	_injetar_mouse(evento)


func _mouse_meio_solto(pos: Vector2) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_MIDDLE
	evento.pressed = false
	evento.position = pos
	evento.global_position = pos
	_injetar_mouse(evento)


func _mouse_meio_arrastado(de: Vector2, para: Vector2) -> void:
	# O movimento carrega o botão do meio apertado, que é o que o arrasto do meio lê.
	var evento := InputEventMouseMotion.new()
	evento.position = para
	evento.global_position = para
	evento.relative = para - de
	evento.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	_injetar_mouse(evento)


func _ponto_da_casa(casa: Vector2i) -> Vector3:
	# Onde a linha e o selo pousam nesta casa: centro do hexágono, acima do tampo e do relevo.
	# Sem o relevo o ponto ficaria no nível da borda, e o domo da colina cobriria o traço.
	var mundo: Vector3 = grid.tile_to_world(casa.x, casa.y)
	var altura: float = float(grid.tile_top(casa)) + float(grid.altura_do_relevo(casa)) \
		+ LinhaRota.DESLOCAMENTO_Y
	return Vector3(mundo.x, altura, mundo.z)


func _casa_do_ponto(ponto: Vector3) -> Vector2i:
	return grid.world_to_tile(Vector3(ponto.x, 0.0, ponto.z))


func _casa_de_colina_com_vizinha(evitar: Vector2i) -> Array:
	# Par (colina, vizinha passavel e nao colina) para a prova do traco sobre relevo. A rota de
	# prova nao depende de a partida ter colina no caminho sorteado. A casa da unidade fica de
	# fora: a rota de prova ja comeca nela, e repetir a casa nao provaria a subida.
	for linha in range(int(grid.height)):
		for coluna in range(int(grid.width)):
			var colina := Vector2i(coluna, linha)
			if colina == evitar:
				continue
			var tile: Dictionary = grid.tile_at(colina)
			if tile.is_empty() or String(tile.get("type", "")) != "colina":
				continue
			for vizinha_bruta in jogo.mapa.vizinhos(colina):
				var vizinha: Vector2i = vizinha_bruta
				if vizinha == evitar or not jogo.mapa.passavel(vizinha):
					continue
				if String(grid.tile_at(vizinha).get("type", "")) == "colina":
					continue
				return [colina, vizinha]
	return []


func _altura_do_tampo(casa: Vector2i, ponto: Vector3) -> float:
	# Altura conservadora do tampo da casa no ponto: modela o cone do miolo pelo raio maior e,
	# fora do miolo, fica no anel em vez de descer a parede. Serve para exigir folga do traco
	# sem depender da malha desenhada; numero maior que o real so aperta a prova.
	var mundo: Vector3 = grid.tile_to_world(casa.x, casa.y)
	var raio := Vector2(ponto.x - mundo.x, ponto.z - mundo.z).length()
	var h: float = float(grid.tile_top(casa))
	var relevo: float = float(grid.altura_do_relevo(casa))
	if relevo <= 0.001:
		return h
	var bisel: float = float(HexGridScript.BISEL_ALTURA)
	var raio_miolo: float = float(HexGridScript.BISEL_RAIO) * float(HexGridScript.R)
	if raio >= raio_miolo:
		return h + bisel
	return h + bisel + (relevo - bisel) * (1.0 - raio / raio_miolo)


func _casa_alcancavel_da_linha(origem: Vector2i, movimentos: int) -> Vector2i:
	# Casa explorada, passável, vazia e com rota inteira em casa explorada. Prefere uma cujo
	# custo passe do movimento do turno, para a linha ter o trecho claro e o trecho apagado.
	var primeiro := Vector2i(-999, -999)
	var longo := Vector2i(-999, -999)
	var longo_custo := 1 << 30
	var longo_passos := 99
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		if casa == origem or not jogo.mapa.passavel(casa):
			continue
		if not jogo.unidade_no_tile(casa).is_empty() or not jogo.cidade_no_tile(casa).is_empty():
			continue
		var passos: Array = jogo.caminho(origem, casa, ALCANCE_DA_LINHA)
		if passos.size() < 2 or passos.size() > 5:
			continue
		var tudo_explorado := true
		var custo := 0
		for passo_bruto in passos:
			var passo: Vector2i = passo_bruto
			if not jogo.explorado_por(DONO_HUMANO, passo):
				tudo_explorado = false
				break
			custo += int(jogo.mapa.custo_movimento(passo))
		if not tudo_explorado:
			continue
		if primeiro.x == -999:
			primeiro = casa
		if custo > movimentos and (custo < longo_custo
				or (custo == longo_custo and passos.size() < longo_passos)):
			longo = casa
			longo_custo = custo
			longo_passos = passos.size()
	if longo.x != -999:
		return longo
	return primeiro


func _outra_casa_alcancavel(origem: Vector2i, evitar: Vector2i) -> Vector2i:
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		if casa == origem or casa == evitar or not jogo.mapa.passavel(casa):
			continue
		if not jogo.explorado_por(DONO_HUMANO, casa):
			continue
		if jogo.caminho(origem, casa, ALCANCE_DA_LINHA).is_empty():
			continue
		return casa
	return Vector2i(-999, -999)


func _casa_desconhecida_alcancavel(origem: Vector2i) -> Vector2i:
	# Casa passável fora da visão que ainda tem rota a partir da unidade: é o destino que prova
	# que a linha para no escuro em vez de desenhar o mapa inteiro. A rota mais curta é a que
	# deixa mais trecho explorado antes do primeiro ponto cego.
	var melhor := Vector2i(-999, -999)
	var melhor_passos := 1 << 30
	for linha in range(int(grid.height)):
		for coluna in range(int(grid.width)):
			var casa := Vector2i(coluna, linha)
			if not grid.has_tile(casa) or not jogo.mapa.passavel(casa):
				continue
			if jogo.explorado_por(DONO_HUMANO, casa):
				continue
			var passos: Array = jogo.caminho(origem, casa, ALCANCE_DA_LINHA)
			if passos.is_empty():
				continue
			if passos.size() < melhor_passos:
				melhor_passos = passos.size()
				melhor = casa
	return melhor


func _casa_de_passo_caro(origem: Vector2i, orcamento: int) -> Vector2i:
	# Destino cujo primeiro passo da rota custa mais do que este turno paga: a unidade não anda,
	# guarda a rota inteira, e é o caso em que a animação antiga levava a peça até a casa
	# clicada sem a simulação ter andado nada.
	for casa_bruta in jogo.tiles_explorados(DONO_HUMANO):
		var casa: Vector2i = casa_bruta
		if casa == origem or not jogo.mapa.passavel(casa):
			continue
		if not jogo.unidade_no_tile(casa).is_empty() or not jogo.cidade_no_tile(casa).is_empty():
			continue
		var passos: Array = jogo.caminho(origem, casa, ALCANCE_DA_LINHA)
		if passos.size() < 2:
			continue
		if int(jogo.mapa.custo_movimento(Vector2i(passos[0]))) <= orcamento:
			continue
		var tudo_explorado := true
		for passo_bruto in passos:
			if not jogo.explorado_por(DONO_HUMANO, Vector2i(passo_bruto)):
				tudo_explorado = false
				break
		if not tudo_explorado:
			continue
		return casa
	return Vector2i(-999, -999)



# Confere os selos dos números da rota contra a simulação: mesma quantidade de paradas, mesmo
# número em cada casa, mesma posição na tela. A câmera já tem de estar enquadrando a rota; o
# chamador põe a câmera e espera os quadros antes de chamar.
func _conferir_selos_da_rota(unidade_prova: int) -> void:
	_ok_print(rotulos != null and rotulos.raiz != null,
		"ha camada dos numeros da rota montada na cena")
	if rotulos == null or rotulos.raiz == null:
		return
	var paradas: Array = jogo.paradas_da_rota(unidade_prova)
	var selos: Array = rotulos.ficha()
	_ok_print(not paradas.is_empty() and selos.size() == paradas.size(),
		"cada parada da rota tem um selo: %d selos para %d paradas" % [selos.size(), paradas.size()])
	var casas: Array = jogo.rota_da_unidade(unidade_prova)
	var por_indice := {}
	for selo_bruto in selos:
		por_indice[int(selo_bruto.indice)] = selo_bruto
	var indices_esperados: Array = []
	for parada in paradas:
		indices_esperados.append(int(parada.indice))
		var indice := int(parada.indice)
		var selo: Dictionary = por_indice.get(indice, {})
		if selo.is_empty():
			_ok_print(false, "o selo da parada %d existe" % indice)
			continue
		_ok_print(String(selo.texto) == str(int(parada.turno)) and int(selo.turno) == int(parada.turno),
			"o selo da parada %d escreve o turno %d: '%s'" % [indice, int(parada.turno), String(selo.texto)])
	var indices_selos: Array = []
	for selo_bruto in selos:
		indices_selos.append(int(selo_bruto.indice))
	indices_esperados.sort()
	indices_selos.sort()
	_ok_print(indices_selos == indices_esperados,
		"os selos cobrem exatamente as paradas da rota: %s" % str(indices_selos))

	# A posição é a projeção do tampo da casa, com o mesmo deslocamento para cima que a camada
	# usa. Um pixel de arredondamento é o limite; os selos são círculos de 28 px.
	var todos_visiveis := true
	var posicoes_ok := true
	var detalhe := ""
	var cam: Camera3D = rig.cam
	for selo_bruto in selos:
		var selo: Dictionary = selo_bruto
		if not bool(selo.visivel):
			todos_visiveis = false
		var indice := int(selo.indice)
		if indice < 0 or indice >= casas.size():
			posicoes_ok = false
			detalhe = " indice %d fora da rota" % indice
			continue
		var mundo: Vector3 = _ponto_da_casa(Vector2i(casas[indice]))
		if cam.is_position_behind(mundo):
			posicoes_ok = false
			detalhe = " indice %d atras da camera" % indice
			continue
		var p := cam.unproject_position(mundo)
		p.y -= _deslocamento_do_selo(Vector2i(casas[indice]))
		var esperado := Vector2(round(p.x - RotulosRotaScript.DIAMETRO * 0.5),
			round(p.y - RotulosRotaScript.DIAMETRO * 0.5))
		var retangulo: Rect2 = selo.retangulo
		if retangulo.position.distance_to(esperado) > 1.0:
			posicoes_ok = false
			detalhe = " indice %d em %s, esperado %s" % [indice, str(retangulo.position), str(esperado)]
	_ok_print(posicoes_ok, "cada selo fica sobre a casa da sua parada, projetada na tela" + detalhe)
	_ok_print(todos_visiveis, "com a rota enquadrada todos os selos ficam visiveis")
	# O pedido do dono: o número pousa no centro do tile, não flutuando 30 px acima. Casa vazia
	# tem de ficar a no máximo 12 px do centro projetado; casa com peça sobe mais para não tapar
	# a peça, e essa exceção é a única.
	var centro_ok := true
	var centro_detalhe := ""
	var maior_desvio := 0.0
	for selo_bruto in selos:
		var selo: Dictionary = selo_bruto
		var indice := int(selo.indice)
		if indice < 0 or indice >= casas.size():
			continue
		var casa := Vector2i(casas[indice])
		if _deslocamento_do_selo(casa) > RotulosRotaScript.DESLOCAMENTO_Y + 0.001:
			continue
		var mundo := _ponto_da_casa(casa)
		if cam.is_position_behind(mundo):
			continue
		var p := cam.unproject_position(mundo)
		var ret: Rect2 = selo.retangulo
		var centro := ret.position + ret.size * 0.5
		var desvio: float = absf(centro.y - p.y)
		if desvio > maior_desvio:
			maior_desvio = desvio
		if desvio > RotulosRotaScript.DESLOCAMENTO_Y + 1.0:
			centro_ok = false
			centro_detalhe = " indice %d dy %.1f" % [indice, centro.y - p.y]
	_ok_print(centro_ok, "o selo de casa vazia fica no maximo a 12 px do centro do tile: maior desvio %.1f px" % maior_desvio + centro_detalhe)
	_ok_print(rotulos.get_index() < placas.get_index() and placas.get_index() < hud.get_index(),
		"os numeros ficam por baixo da placa de cidade e do HUD")

	# O selo é leitura: nem a camada nem o selo nem o rótulo pegam o ponteiro.
	var atravessavel: bool = rotulos.raiz.mouse_filter == Control.MOUSE_FILTER_IGNORE
	for chave in rotulos._selos.keys():
		var no: Control = rotulos._selos[chave].no
		var fundo := no.get_node_or_null("Fundo")
		var rotulo := no.get_node_or_null("Numero")
		if no.mouse_filter != Control.MOUSE_FILTER_IGNORE 				or not (fundo is Control) or (fundo as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE 				or not (rotulo is Control) or (rotulo as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			atravessavel = false
	_ok_print(atravessavel, "os selos nao pegam o ponteiro: o clique continua sendo do mapa")

func _autotest_linha_e_arrasto() -> void:
	# Os dois pedidos da fase 17 pelo caminho do mouse de verdade: clicar e arrastar move a
	# câmera, e a linha pontilhada mostra unidade, rota e onde o turno para.
	_ok_print(_linha_rota != null, "ha controlador da linha da rota montado na cena")
	hud.esconder_cidade()
	hud.esconder_casa()
	hud.esconder_tecnologia()
	hud.esconder_diplomacia()
	hud.esconder_unidade()
	while busy:
		await get_tree().process_frame
	# O mouse de verdade fica parado longe do mapa durante a prova: quem escolhe a casa sob o
	# ponteiro é a prova, como a prova da casa já faz.
	hover_travado = true
	var tela: Vector2 = get_viewport().get_visible_rect().size * 0.5

	# Arrasto de 200 px: o alvo da câmera anda, e nada de inclinação, giro ou zoom muda.
	var antes_alvo: Vector3 = rig.target
	var antes_tombo: float = rig.pitch_deg
	var antes_giro: float = rig.yaw_deg
	var antes_zoom: float = rig.distance
	_mouse_apertado(tela)
	await get_tree().process_frame
	_mouse_arrastado(tela, tela + Vector2(200.0, 0.0))
	await get_tree().process_frame
	var andou: float = (rig.target - antes_alvo).length()
	_ok_print(andou > 1.0, "arrasto de 200 px anda com o alvo da camera: %.2f" % andou)
	_ok_print(is_equal_approx(rig.pitch_deg, antes_tombo),
		"o arrasto mantem a inclinacao da camera em %.1f" % rig.pitch_deg)
	_ok_print(is_equal_approx(rig.yaw_deg, antes_giro),
		"o arrasto mantem o giro da camera em %.1f" % rig.yaw_deg)
	_ok_print(is_equal_approx(rig.distance, antes_zoom),
		"o arrasto mantem o zoom da camera em %.1f" % rig.distance)
	# Sentido: arrastar para a direita leva o mapa para a direita, então o alvo anda para a
	# esquerda do mundo, no mesmo tanto que o cursor andou no plano do chão.
	_ok_print(rig.target.x < antes_alvo.x, "o alvo da camera anda no sentido do arrasto")
	# A forma do cursor é do gesto, mas quem a escreve é o quadro seguinte ao evento, e a máquina
	# do dono roda outras coisas ao mesmo tempo: sob carga o motor aplica a forma depois de mais
	# quadros. O teto de 40 quadros não é o que a prova afirma; se ele passar sem a mão, o
	# arrasto é reenviado uma vez, porque o evento sintético pode ter caído num quadro em que a
	# janela não desenhou. A propriedade continua a mesma: durante o arrasto o cursor é mão.
	var virou_mao := false
	for _q in range(40):
		if Input.get_current_cursor_shape() == Input.CURSOR_DRAG:
			virou_mao = true
			break
		await get_tree().process_frame
	if not virou_mao:
		_mouse_arrastado(tela, tela + Vector2(200.0, 0.0))
		for _q in range(40):
			if Input.get_current_cursor_shape() == Input.CURSOR_DRAG:
				virou_mao = true
				break
			await get_tree().process_frame
	_ok_print(virou_mao or Input.get_current_cursor_shape() == Input.CURSOR_DRAG,
		"o cursor vira mao durante o arrasto")
	_mouse_solto(tela + Vector2(200.0, 0.0))
	await get_tree().process_frame
	_ok_print(Input.get_current_cursor_shape() == Input.CURSOR_ARROW,
		"o cursor volta ao normal ao soltar o botao")

	# Arrasto de 3 px: abaixo do limiar é clique, então não mexe na câmera e seleciona.
	var unidade_prova := -1
	for uni in jogo.unidades:
		if int(uni.dono) != DONO_HUMANO or String(uni.tipo) == "colono":
			continue
		if not jogo.cidade_no_tile(Vector2i(uni.tile)).is_empty():
			continue
		# Unidade com rota agendada desenha a rota dela, e não a prévia do ponteiro: as provas da
		# prévia precisam de uma unidade parada.
		if not jogo.rota_da_unidade(int(uni.id)).is_empty():
			continue
		unidade_prova = int(uni.id)
		break
	_ok_print(unidade_prova >= 0, "ha unidade do jogador livre para as provas do clique")
	var casa_unidade := Vector2i(-999, -999)
	if unidade_prova >= 0:
		var mim_clique: Dictionary = jogo.unidade_por_id(unidade_prova)
		casa_unidade = Vector2i(mim_clique.tile)
		_center_on(casa_unidade)
		selecionada = -1
		_atualizar_marcador()
		hovered = casa_unidade
		var antes_curto: Vector3 = rig.target
		_mouse_apertado(tela)
		await get_tree().process_frame
		_mouse_arrastado(tela, tela + Vector2(3.0, 0.0))
		_mouse_solto(tela + Vector2(3.0, 0.0))
		await get_tree().process_frame
		_ok_print((rig.target - antes_curto).length() < 0.001,
			"arrasto de 3 px nao move a camera")
		_ok_print(selecionada == unidade_prova, "arrasto de 3 px ainda seleciona a unidade")

	# Arrasto com o botão do meio: anda com o mapa desde o primeiro pixel e não arma clique
	# nenhum, então a unidade selecionada e a linha da rota ficam como estavam. É o gesto
	# pedido para andar pelo mapa sem desfazer a seleção.
	if unidade_prova >= 0:
		var chave_da_linha := _linha_chave
		var antes_meio: Vector3 = rig.target
		var hash_meio: int = jogo.assinatura().hash()
		_mouse_meio_apertado(tela)
		await get_tree().process_frame
		_ok_print(not _arrasto_armado and not _arrastando,
			"o aperto do meio nao arma o clique do esquerdo")
		_mouse_meio_arrastado(tela, tela + Vector2(2.0, 0.0))
		await get_tree().process_frame
		var andou_dois: float = (rig.target - antes_meio).length()
		_ok_print(andou_dois > 0.001, "arrasto de 2 px com o meio ja anda, sem limiar: %.4f" % andou_dois)
		_mouse_meio_arrastado(tela + Vector2(2.0, 0.0), tela + Vector2(200.0, 0.0))
		await get_tree().process_frame
		_ok_print(rig.target.x < antes_meio.x, "o alvo da camera anda no sentido do arrasto do meio")
		_ok_print(is_equal_approx(rig.pitch_deg, antes_tombo) and is_equal_approx(rig.yaw_deg, antes_giro) \
			and is_equal_approx(rig.distance, antes_zoom),
			"o arrasto do meio mantem inclinacao, giro e zoom")
		# Mesma espera do arrasto do esquerdo: a forma chega no quadro seguinte ao evento e a
		# máquina ocupada atrasa mais que isso. Se os 40 quadros passarem sem a mão, o arrasto é
		# reenviado uma vez e a espera recomeça, porque um evento sintético pode ter caído num
		# quadro em que a janela não desenhou. A prova continua sendo a mesma.
		var virou_mao_do_meio := false
		for _q in range(40):
			if Input.get_current_cursor_shape() == Input.CURSOR_DRAG:
				virou_mao_do_meio = true
				break
			await get_tree().process_frame
		if not virou_mao_do_meio:
			_mouse_meio_arrastado(tela + Vector2(2.0, 0.0), tela + Vector2(200.0, 0.0))
			for _q in range(40):
				if Input.get_current_cursor_shape() == Input.CURSOR_DRAG:
					virou_mao_do_meio = true
					break
				await get_tree().process_frame
		_ok_print(virou_mao_do_meio or Input.get_current_cursor_shape() == Input.CURSOR_DRAG,
			"o cursor vira mao durante o arrasto do meio")
		_mouse_meio_solto(tela + Vector2(200.0, 0.0))
		await get_tree().process_frame
		_ok_print(Input.get_current_cursor_shape() == Input.CURSOR_ARROW,
			"o cursor volta ao normal ao soltar o botao do meio")
		_ok_print(selecionada == unidade_prova, "o arrasto do meio nao mexe na unidade selecionada")
		_ok_print(_linha_chave == chave_da_linha, "o arrasto do meio nao apaga a linha da rota")
		_ok_print(jogo.assinatura().hash() == hash_meio, "o arrasto do meio nao muda a partida")

	# A seta tem dois donos: fora de painel ela anda o mapa, dentro de painel ela escolhe item,
	# linha ou nó. A prova segura a tecla de verdade, porque a câmera lê o estado e não o evento,
	# e confere os dois lados: primeiro que a seta anda o mapa com tudo fechado, senão o segundo
	# lado passaria sem testar nada.
	var alvo_da_seta: Vector3 = rig.target
	_segurar_seta(KEY_LEFT, true)
	await get_tree().process_frame
	await get_tree().process_frame
	var andou_da_seta: float = (rig.target - alvo_da_seta).length()
	_segurar_seta(KEY_LEFT, false)
	await get_tree().process_frame
	_ok_print(andou_da_seta > 0.01,
		"com os paineis fechados a seta esquerda anda o mapa: %.4f" % andou_da_seta)

	var alvo_com_tecnologia: Vector3 = rig.target
	await _apertar_tecla(KEY_T)
	_ok_print(hud.tecnologia_em_exibicao() and _painel_usa_as_setas(),
		"a tela de tecnologia aberta toma as setas para si")
	_segurar_seta(KEY_LEFT, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_segurar_seta(KEY_LEFT, false)
	await get_tree().process_frame
	_ok_print((rig.target - alvo_com_tecnologia).length() < 0.001,
		"com a tecnologia aberta a seta nao anda o mapa atras do painel: %.4f px" % [
			(rig.target - alvo_com_tecnologia).length()])
	await _apertar_tecla(KEY_T)

	var cidade_da_seta := -1
	for c_da_seta in jogo.cidades:
		if int(c_da_seta.dono) == DONO_HUMANO:
			cidade_da_seta = int(c_da_seta.id)
			break
	if cidade_da_seta >= 0:
		var alvo_com_cidade: Vector3 = rig.target
		hud.mostrar_cidade(jogo.cidade_detalhe(cidade_da_seta))
		_ok_print(_painel_usa_as_setas(), "o painel da cidade aberto toma as setas para si")
		_segurar_seta(KEY_RIGHT, true)
		await get_tree().process_frame
		await get_tree().process_frame
		_segurar_seta(KEY_RIGHT, false)
		await get_tree().process_frame
		_ok_print((rig.target - alvo_com_cidade).length() < 0.001,
			"com o painel da cidade aberto a seta nao anda o mapa: %.4f px" % [
				(rig.target - alvo_com_cidade).length()])
		hud.esconder_cidade()
		await get_tree().process_frame
		_ok_print(not _painel_usa_as_setas(), "fechado o painel, as setas voltam para o mapa")

	# Arrasto acima do limiar com o ponteiro em cima de uma cidade: nenhuma seleção entra e o
	# painel da cidade não abre, porque o clique foi cancelado.
	var cidade_prova := -1
	for c in jogo.cidades:
		if int(c.dono) == DONO_HUMANO:
			cidade_prova = int(c.id)
			break
	_ok_print(cidade_prova >= 0, "ha cidade do jogador para a prova do arrasto que cancela o clique")
	if cidade_prova >= 0:
		var hash_antes: int = jogo.assinatura().hash()
		selecionada = -1
		_atualizar_marcador()
		hovered = Vector2i(jogo.cidade_por_id(cidade_prova).tile)
		_mouse_apertado(tela)
		await get_tree().process_frame
		for passo in range(1, 5):
			_mouse_arrastado(tela + Vector2(50.0 * float(passo - 1), 0.0),
				tela + Vector2(50.0 * float(passo), 0.0))
			await get_tree().process_frame
		_mouse_solto(tela + Vector2(200.0, 0.0))
		await get_tree().process_frame
		_ok_print(selecionada == -1, "arrasto acima do limiar nao seleciona unidade")
		_ok_print(hud.cidade_em_exibicao() == -1, "arrasto acima do limiar nao abre o painel da cidade")
		_ok_print(jogo.assinatura().hash() == hash_antes, "arrasto acima do limiar nao muda a partida")

	# Arrasto de 5000 px: o alvo da câmera não pode sair do retângulo do mapa.
	rig.set_distance(rig.max_distance)
	_center_on(Vector2i(int(grid.width) / 2, int(grid.height) / 2))
	var antes_longe: Vector3 = rig.target
	_mouse_apertado(tela + Vector2(-300.0, 0.0))
	await get_tree().process_frame
	_mouse_arrastado(tela + Vector2(-300.0, 0.0), tela + Vector2(4700.0, 0.0))
	await get_tree().process_frame
	_mouse_solto(tela + Vector2(4700.0, 0.0))
	await get_tree().process_frame
	_ok_print((rig.target - antes_longe).length() > 1.0, "arrasto de 5000 px anda com o alvo da camera")
	var dentro: bool = rig.target.x >= rig.bounds_min.x - 0.001 and rig.target.x <= rig.bounds_max.x + 0.001 \
		and rig.target.z >= rig.bounds_min.z - 0.001 and rig.target.z <= rig.bounds_max.z + 0.001
	_ok_print(dentro, "arrasto de 5000 px mantem o alvo dentro do mapa: %.2f,%.2f" % [
		rig.target.x, rig.target.z])
	rig.set_distance(24.0)
	_center_on(casa_unidade if unidade_prova >= 0 else Vector2i(0, 0))

	# Linha da unidade: só a rota agendada desenha. O ponteiro numa casa vizinha, sem rota,
	# deixa a linha vazia; ela nasce quando o clique direito agenda o caminho.
	if unidade_prova >= 0:
		var mim: Dictionary = jogo.unidade_por_id(unidade_prova)
		var casa_da_unidade := Vector2i(mim.tile)
		var guarda_rota: Array = (mim.get("rota", []) as Array).duplicate()
		_center_on(casa_da_unidade)
		_select(unidade_prova)
		mim["rota"] = []
		_atualizar_linha_rota()
		var vizinha := Vector2i(-999, -999)
		for casa_bruta in jogo.mapa.vizinhos(casa_da_unidade):
			var casa: Vector2i = casa_bruta
			if jogo.mapa.passavel(casa) and jogo.explorado_por(DONO_HUMANO, casa):
				vizinha = casa
				break
		_ok_print(vizinha.x != -999, "ha casa vizinha explorada para a prova da linha vazia")
		if vizinha.x != -999:
			hovered = vizinha
			_atualizar_linha_rota()
			_ok_print(not _linha_rota.visivel() and _linha_chave == "sem",
				"com o ponteiro na casa vizinha e sem rota agendada a linha fica vazia")
		var destino := _casa_de_passo_caro(casa_da_unidade, 1)
		_ok_print(destino.x != -999, "ha destino de rota longa para a prova da linha")
		if destino.x != -999:
			# Rota agendada de verdade: o caminho que a simulação guarda, começando na
			# unidade. O ponteiro fica no destino, mas é a rota que manda no desenho.
			var rota_agendada: Array = jogo.caminho(casa_da_unidade, destino,
				ALCANCE_DA_LINHA, mim)
			mim["rota"] = rota_agendada
			hovered = destino
			_atualizar_linha_rota()
			var pontos: Array = _linha_rota.pontos().duplicate()
			_ok_print(_linha_rota.visivel(), "a linha aparece quando a unidade tem rota agendada")
			_ok_print(pontos.size() == rota_agendada.size() + 1,
				"a linha desenha a rota agendada inteira: %d pontos para %d passos" % [
					pontos.size(), rota_agendada.size()])
			if pontos.size() >= 2:
				var primeira: Vector3 = pontos[0]
				_ok_print(primeira.distance_to(_ponto_da_casa(casa_da_unidade)) < 0.001,
					"o primeiro ponto da linha e o centro da casa da unidade")
				_ok_print(_casa_do_ponto(Vector3(pontos[pontos.size() - 1])) == destino,
					"a ponta da linha e o destino guardado na rota")
				var altura_ok := true
				var altura_detalhe := ""
				for ponto_bruto in pontos:
					var ponto: Vector3 = ponto_bruto
					var casa := _casa_do_ponto(ponto)
					var altura: float = ponto.y - float(grid.tile_top(casa))
					if altura <= 0.0 or altura >= 0.3:
						altura_ok = false
						altura_detalhe = " casa %d,%d altura %.3f" % [casa.x, casa.y, altura]
						break
				_ok_print(altura_ok, "cada ponto fica acima do tampo da casa e abaixo de 0,30" + altura_detalhe)
				# O traço sobe a colina: a rota sorteada pode não cruzar relevo, então a prova
				# monta uma rota de duas casas com uma colina e mede a malha desenhada. O centro
				# fica sobre o cume, a emenda no ponto médio da aresta na altura da casa mais
				# alta, e o traço mantém folga acima do tampo em toda a encosta, não só no centro.
				var par_colina := _casa_de_colina_com_vizinha(casa_da_unidade)
				_ok_print(par_colina.size() == 2,
					"ha colina com vizinha passavel para a prova do traco sobre relevo")
				if par_colina.size() == 2:
					var casa_alta: Vector2i = par_colina[0]
					var casa_baixa: Vector2i = par_colina[1]
					var explorado_antes: Dictionary = jogo.explorado_do_jogador.duplicate()
					jogo.explorado_do_jogador[casa_alta] = true
					jogo.explorado_do_jogador[casa_baixa] = true
					mim["rota"] = [casa_alta, casa_baixa]
					_atualizar_linha_rota()
					var malha: Array = _linha_rota.malha().duplicate()
					# A rota temporária sai da casa da unidade e passa pela colina e pela vizinha:
					# centro da origem, emenda, centro da colina, emenda, centro da planície.
					_ok_print(malha.size() == 5,
						"a rota com colina tem centro, emenda, centro, emenda e centro: %d vertices" % malha.size())
					if malha.size() == 5:
						var a: Vector3 = malha[2]
						var s: Vector3 = malha[3]
						var b: Vector3 = malha[4]
						var centro_alto := _ponto_da_casa(casa_alta)
						var centro_baixo := _ponto_da_casa(casa_baixa)
						_ok_print(malha[0].distance_to(_ponto_da_casa(casa_da_unidade)) < 0.001 \
								and a.distance_to(centro_alto) < 0.001 \
								and b.distance_to(centro_baixo) < 0.001,
							"os tres centros da malha sao as casas da rota, cada um no cume do proprio relevo")
						var esperado_s := Vector3((a.x + b.x) * 0.5,
							maxf(float(grid.tile_top(casa_alta)), float(grid.tile_top(casa_baixa))) \
								+ LinhaRota.DESLOCAMENTO_Y,
							(a.z + b.z) * 0.5)
						_ok_print(s.distance_to(esperado_s) < 0.001,
							"a emenda fica no ponto medio da aresta, na altura da casa mais alta")
						var folga := 999.0
						var pior := ""
						# Os tres trechos que sobem e descem a colina e o trecho que entra na
						# planície: em cada um, amostras a 25, 50 e 75 por cento do vão.
						var trechos := [[1, 2, casa_alta], [2, 3, casa_alta], [3, 4, casa_baixa]]
						for trecho_bruto in trechos:
							var trecho: Array = trecho_bruto
							var inicio: Vector3 = malha[int(trecho[0])]
							var fim: Vector3 = malha[int(trecho[1])]
							var casa_do_lado: Vector2i = trecho[2]
							for quarto in range(1, 4):
								var t := float(quarto) * 0.25
								var ponto: Vector3 = inicio.lerp(fim, t)
								var sobra: float = ponto.y - _altura_do_tampo(casa_do_lado, ponto)
								if sobra < folga:
									folga = sobra
									pior = "casa %d,%d t %.2f" % [casa_do_lado.x, casa_do_lado.y, t]
						_ok_print(folga >= 0.03,
							"o traco fica acima do tampo da colina e da planicie em toda a encosta: folga minima %.3f (%s)" % [folga, pior])
					mim["rota"] = rota_agendada
					jogo.explorado_do_jogador = explorado_antes
					_atualizar_linha_rota()
					pontos = _linha_rota.pontos().duplicate()
				_ok_print(_linha_rota.divisao() >= 0, "a linha separa o trecho do turno do resto da rota")
				# O âmbar claro tem de terminar na última casa que o movimento alcança, não na
				# primeira que passa. Compara a distância gravada com a soma dos trechos da malha
				# até o centro dessa casa; centro N fica no vértice 2N, entre as emendas de relevo.
				var limite_ok := false
				var limite_detalhe := ""
				var divisao_rota: int = _linha_rota.divisao()
				var malha_rota: Array = _linha_rota.malha()
				if divisao_rota > 0:
					var indice_centro := (divisao_rota - 1) * 2
					if indice_centro >= 0 and indice_centro < malha_rota.size():
						var acumulado := 0.0
						for i in range(1, indice_centro + 1):
							acumulado += malha_rota[i].distance_to(malha_rota[i - 1])
						var limite: float = _linha_rota.limite_do_turno()
						limite_ok = absf(limite - acumulado) < 0.001
						limite_detalhe = " limite %.3f esperado %.3f parada %d" % [
							limite, acumulado, divisao_rota - 1]
				_ok_print(limite_ok,
					"o trecho claro termina na casa em que a unidade para hoje" + limite_detalhe)
				_ok_print(_linha_rota.tracos_do_turno() > 0, "o trecho do turno tem traco claro")
				_ok_print(_linha_rota.tracos_futuros() > 0, "o resto da rota tem traco apagado")
				# A linha não é refeita a cada quadro enquanto a rota e o turno não mudam.
				var reconstrucoes: int = _linha_rota.reconstrucoes()
				for quadro in range(10):
					await get_tree().process_frame
				_ok_print(_linha_rota.reconstrucoes() == reconstrucoes,
					"rota parada nao reconstroi a malha da linha em 10 quadros")
				# Ponteiro em outra casa não troca a ponta: não existe mais prévia de ponteiro.
				var outra_casa := _outra_casa_alcancavel(casa_da_unidade, destino)
				_ok_print(outra_casa.x != -999,
					"ha outra casa alcancavel para a prova do ponteiro sem previa")
				if outra_casa.x != -999:
					var ponta_antes: Vector3 = pontos[pontos.size() - 1]
					hovered = outra_casa
					_atualizar_linha_rota()
					var pontos_outro: Array = _linha_rota.pontos().duplicate()
					_ok_print(_linha_rota.visivel() and pontos_outro.size() == pontos.size(),
						"mover o ponteiro nao troca a linha da rota agendada")
					_ok_print(_casa_do_ponto(Vector3(pontos_outro[pontos_outro.size() - 1]))
						== _casa_do_ponto(ponta_antes),
						"e a ponta continua no destino da rota, nao na casa do ponteiro")
				# Os números da rota: com a câmera enquadrando a rota inteira, cada parada da
				# simulação tem seu selo na casa projetada, e o selo não pega o ponteiro.
				hovered = destino
				_atualizar_linha_rota()
				rig.set_distance(30.0)
				_center_on(Vector2i((casa_da_unidade.x + destino.x) / 2,
					(casa_da_unidade.y + destino.y) / 2))
				for _q in range(3):
					await get_tree().process_frame
				_atualizar_linha_rota()
				_conferir_selos_da_rota(unidade_prova)
				rig.set_distance(24.0)
				_center_on(casa_da_unidade)
				for _q in range(2):
					await get_tree().process_frame
				_atualizar_linha_rota()
			# Rota que passa pelo escuro: a linha para na última casa explorada. A rota é a que a
			# simulação guarda hoje, que é a marcha parcial: o plano vai até a borda do conhecido.
			var escura := _casa_desconhecida_alcancavel(casa_da_unidade)
			_ok_print(escura.x != -999, "ha casa desconhecida alcancavel para a prova da nevoa")
			if escura.x != -999:
				mim["rota"] = jogo._rota_ate_a_nevoa(mim, escura)
				hovered = escura
				_atualizar_linha_rota()
				var pontos_escuro: Array = _linha_rota.pontos().duplicate()
				var todas_exploradas := true
				for ponto_bruto in pontos_escuro:
					var ponto: Vector3 = ponto_bruto
					if not jogo.explorado_por(DONO_HUMANO, _casa_do_ponto(ponto)):
						todas_exploradas = false
				_ok_print(todas_exploradas and pontos_escuro.size() >= 1,
					"com rota no escuro a linha so cobre casa explorada: %d pontos" % pontos_escuro.size())
				if pontos_escuro.size() >= 1:
					var ultima := _casa_do_ponto(Vector3(pontos_escuro[pontos_escuro.size() - 1]))
					_ok_print(ultima != escura,
						"com rota no escuro nenhum ponto chega a casa desconhecida")
				var selos_escuro: Array = rotulos.ficha()
				_ok_print(selos_escuro.size() == jogo.paradas_da_rota(unidade_prova).size(),
					"com rota no escuro os numeros cobrem so as paradas que a rota guardou")
			# De volta à rota conhecida: visível; sem unidade some; sem rota some mesmo com
			# o ponteiro no destino.
			mim["rota"] = rota_agendada
			hovered = destino
			_atualizar_linha_rota()
			_ok_print(_linha_rota.visivel(), "a linha esta visivel antes das provas de sumico")
			selecionada = -1
			_atualizar_marcador()
			_atualizar_linha_rota()
			_ok_print(not _linha_rota.visivel(), "sem unidade selecionada a linha some")
			_ok_print(rotulos.ficha().is_empty(), "sem unidade selecionada os numeros da rota somem")
			_select(unidade_prova)
			_atualizar_linha_rota()
			_ok_print(_linha_rota.visivel(), "ao selecionar de novo a linha da rota volta")
			_ok_print(not rotulos.ficha().is_empty(), "ao selecionar de novo os numeros da rota voltam")
			# Arrastar apaga a linha na hora, e soltar traz de volta. O aperto e o movimento entram
			# pela fila de entrada do Godot, que pode entregar no quadro seguinte: a prova espera o
			# arrasto começar de fato em vez de cravar um quadro só, que já falhou uma vez com a
			# máquina ocupada.
			_mouse_apertado(tela)
			await get_tree().process_frame
			_mouse_arrastado(tela, tela + Vector2(40.0, 0.0))
			for _q in range(8):
				if _arrastando:
					break
				await get_tree().process_frame
			_ok_print(_arrastando, "o arrasto comeca de verdade antes da prova da linha")
			await get_tree().process_frame
			_ok_print(not _linha_rota.visivel(), "comecar o arrasto apaga a linha da rota")
			_ok_print(rotulos.ficha().is_empty(), "comecar o arrasto apaga os numeros da rota")
			_mouse_solto(tela + Vector2(40.0, 0.0))
			# Dois quadros: o sinal process_frame chega antes do _process, e é o _process do
			# quadro seguinte que refaz a linha com o arrasto já encerrado. A espera pelo fim do
			# arrasto é a mesma do começo, pelo mesmo motivo.
			for _q in range(8):
				if not _arrastando:
					break
				await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			_ok_print(_linha_rota.visivel(), "ao soltar o arrasto a linha volta")
			# Sem rota, o ponteiro no destino não inventa linha nenhuma.
			mim["rota"] = []
			hovered = destino
			_atualizar_linha_rota()
			_ok_print(not _linha_rota.visivel(),
				"sem rota agendada o ponteiro no destino nao desenha previa")
			_ok_print(rotulos.ficha().is_empty(), "sem rota agendada nao sobra numero no mapa")
			mim["rota"] = guarda_rota
			_atualizar_linha_rota()

	# Ordem de movimento com rota de vários turnos: a unidade não anda neste turno, e a peça não
	# pode ir para a casa clicada. É o defeito que a animação antiga tinha quando a rota passava
	# do movimento do turno, e é o que a ordem de hoje não pode repetir.
	if unidade_prova >= 0:
		var u_mov: Dictionary = jogo.unidade_por_id(unidade_prova)
		var casa_parta := Vector2i(u_mov.tile)
		var mov_antes := int(u_mov.get("movimentos", 0))
		var rota_antes: Array = (u_mov.get("rota", []) as Array).duplicate()
		u_mov["movimentos"] = 1
		var destino_caro := _casa_de_passo_caro(casa_parta, 1)
		_ok_print(destino_caro.x != -999, "ha destino de primeiro passo caro para a prova da animacao")
		if destino_caro.x != -999:
			_select(unidade_prova)
			hovered = destino_caro
			_click_move()
			while busy:
				await get_tree().process_frame
			await get_tree().process_frame
			var u_parou: Dictionary = jogo.unidade_por_id(unidade_prova)
			_ok_print(Vector2i(u_parou.tile) == casa_parta,
				"a unidade nao anda quando o primeiro passo custa mais que o turno")
			_ok_print(not jogo.rota_da_unidade(unidade_prova).is_empty(),
				"e o clique direito deixa a rota agendada para os proximos turnos")
			_ok_print(_linha_rota.visivel(),
				"e a linha da rota aparece depois do clique direito, sem previa de ponteiro")
			var no_unidade = unidades_view.get(unidade_prova)
			if no_unidade != null:
				_ok_print(no_unidade.position.distance_to(_unit_position(casa_parta)) < 0.05,
					"a peca fica na casa em que a unidade parou, nao na casa clicada")
			# Devolve a unidade ao estado de antes: as provas seguintes contam com ele.
			u_parou["tile"] = casa_parta
			u_parou["movimentos"] = mov_antes
			u_parou["rota"] = rota_antes
			if no_unidade != null:
				no_unidade.position = _unit_position(casa_parta)
			_atualizar_marcador()
			_atualizar_linha_rota()

	# Devolve a cena ao estado das provas seguintes: sem travamento de ponteiro e sem seleção.
	hover_travado = false
	hovered = Vector2i(-999, -999)
	selecionada = -1
	_atualizar_marcador()
	_atualizar_linha_rota()
	_mouse_solto(tela)
	await get_tree().process_frame


func _ok_print(condicao: bool, texto: String) -> void:
	if condicao:
		autotest_oks += 1
		print("ok: ", texto)
	else:
		autotest_falhas += 1
		print("FALHOU: ", texto)


func _terra_livre_perto(origem: Vector2i) -> Vector2i:
	# Procura em largura a primeira casa passável e vazia, até 4 passos.
	var fila := [origem]
	var vistos := {origem: true}
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		for n in jogo.mapa.vizinhos(atual):
			if vistos.has(n):
				continue
			vistos[n] = true
			if jogo.mapa.passavel(n) and jogo.unidade_no_tile(n).is_empty() and jogo.cidade_no_tile(n).is_empty():
				return n
			fila.append(n)
	return origem

func _casas_do_alcance_para_prova(centro: Vector2i, alcance: int) -> Array:
	var saida := []
	for bruta in TerritorioScript.tiles_validos(jogo.mapa, centro, alcance):
		var casa: Vector2i = bruta
		if casa != centro and _casa_mostravel(casa):
			saida.append(casa)
	return saida


func _casas_marcadas_pelo_alcance() -> Array:
	var saida := []
	for anel in aneis_de_alcance:
		if anel.visible:
			saida.append(grid.world_to_tile(anel.position))
	return saida


func _conferir_alcance(esperado: Array, rotulo: String) -> bool:
	var marcadas := _casas_marcadas_pelo_alcance()
	var faltando := 0
	for casa in esperado:
		if not marcadas.has(casa):
			faltando += 1
	var sobrando := 0
	for casa in marcadas:
		if not esperado.has(casa):
			sobrando += 1
	var certo := marcadas.size() == esperado.size() and faltando == 0 and sobrando == 0
	_ok_print(certo, "%s: %d casas esperadas, %d acesas, %d faltando, %d sobrando"
		% [rotulo, esperado.size(), marcadas.size(), faltando, sobrando])
	return certo


func _autotest_alcance_de_ataque() -> void:
	# Item 6 do doc 100: ao selecionar a unidade, as casas que ela alcança com o ataque ganham
	# anel vermelho no chão. A prova cria peças em casas de terra livres (fora da borda, para o
	# raio 2 ter as 18 casas) e mede raio 1, raio 2, unidade sem movimento, civil e deseleção.
	# A névoa fica aberta só aqui: em partida normal o anel respeita a mesma memória do mapa.
	var nevoa_antes := sem_nevoa
	sem_nevoa = true
	_select(-1)
	_atualizar_marcador()
	_ok_print(_casas_marcadas_pelo_alcance().is_empty(),
		"sem unidade selecionada não há anel de alcance aceso")
	var livres: Array[Vector2i] = []
	for faixa in range(2):
		for y in range(2, int(jogo.mapa.altura) - 2):
			for x in range(2, int(jogo.mapa.largura) - 2):
				var p := Vector2i(x, y)
				if not jogo.mapa.passavel(p) or String(jogo.mapa.tipo(p)) == "água":
					continue
				if not jogo.unidade_no_tile(p).is_empty() or not jogo.cidade_no_tile(p).is_empty():
					continue
				if not jogo.cidade_estado_no_tile(p).is_empty():
					continue
				if not livres.has(p):
					livres.append(p)
				if livres.size() >= 3:
					break
			if livres.size() >= 3:
				break
		if livres.size() >= 3 or faixa == 1:
			break
		# Sem três casas interiores, aceita qualquer casa de terra livre: o esperado é medido.
		livres.clear()
		for y in range(1, int(jogo.mapa.altura) - 1):
			for x in range(1, int(jogo.mapa.largura) - 1):
				var q := Vector2i(x, y)
				if not jogo.mapa.passavel(q) or String(jogo.mapa.tipo(q)) == "água":
					continue
				if not jogo.unidade_no_tile(q).is_empty() or not jogo.cidade_no_tile(q).is_empty():
					continue
				if not jogo.cidade_estado_no_tile(q).is_empty():
					continue
				livres.append(q)
				if livres.size() >= 3:
					break
			if livres.size() >= 3:
				break
	_ok_print(livres.size() >= 3, "há três casas de terra livres para a prova do alcance")
	if livres.size() < 3:
		sem_nevoa = nevoa_antes
		return
	var arqueiro: int = int(jogo._criar_unidade(DONO_HUMANO, "arqueiro", livres[0], 2))
	var guerreiro: int = int(jogo._criar_unidade(DONO_HUMANO, "guerreiro", livres[1], 2))
	var colono: int = int(jogo._criar_unidade(DONO_HUMANO, "colono", livres[2], 2))
	_sincronizar_pecas()
	var u_arqueiro: Dictionary = jogo.unidade_por_id(arqueiro)
	var u_guerreiro: Dictionary = jogo.unidade_por_id(guerreiro)
	var u_colono: Dictionary = jogo.unidade_por_id(colono)
	_ok_print(not u_arqueiro.is_empty() and not u_guerreiro.is_empty() and not u_colono.is_empty(),
		"as três peças da prova do alcance nasceram")
	if u_arqueiro.is_empty() or u_guerreiro.is_empty() or u_colono.is_empty():
		sem_nevoa = nevoa_antes
		return
	_ok_print(u_arqueiro.tile == livres[0] and u_guerreiro.tile == livres[1] and u_colono.tile == livres[2],
		"as peças nasceram nas casas de terra pedidas")
	# Arqueiro: alcance 2. O interior tem 18 casas fora o centro.
	_select(arqueiro)
	_atualizar_marcador()
	var esperado_arqueiro := _casas_do_alcance_para_prova(u_arqueiro.tile, 2)
	_ok_print(esperado_arqueiro.size() == 18,
		"o arqueiro em casa interior alcança 18 casas fora a dele: %d" % esperado_arqueiro.size())
	_conferir_alcance(esperado_arqueiro, "arqueiro de alcance 2")
	# Guerreiro: alcance 1, as seis vizinhas.
	_select(guerreiro)
	_atualizar_marcador()
	var esperado_guerreiro := _casas_do_alcance_para_prova(u_guerreiro.tile, 1)
	_ok_print(esperado_guerreiro.size() == 6,
		"o guerreiro em casa interior alcança 6 casas fora a dele: %d" % esperado_guerreiro.size())
	_conferir_alcance(esperado_guerreiro, "guerreiro de alcance 1")
	_ok_print(esperado_arqueiro.size() > esperado_guerreiro.size(),
		"o arqueiro desenha mais casas que o guerreiro na mesma situação")
	# Unidade sem movimento não ataca: o anel some enquanto o turno não volta.
	u_arqueiro.movimentos = 0
	_select(arqueiro)
	_atualizar_marcador()
	_ok_print(_casas_marcadas_pelo_alcance().is_empty(),
		"arqueiro sem movimento não desenha alcance")
	u_arqueiro.movimentos = 2
	_select(arqueiro)
	_atualizar_marcador()
	_conferir_alcance(esperado_arqueiro, "arqueiro com o movimento de volta")
	# Civil não ataca e não ganha anel de alcance.
	_select(colono)
	_atualizar_marcador()
	_ok_print(_casas_marcadas_pelo_alcance().is_empty(),
		"unidade civil não desenha alcance de ataque")
	# Deselecionar apaga tudo, inclusive o que já estava aceso.
	_select(-1)
	_atualizar_marcador()
	_ok_print(_casas_marcadas_pelo_alcance().is_empty(),
		"deselecionar apaga os anéis de alcance")
	# Desmonte: as peças criadas saem do mapa e a névoa volta ao estado de antes.
	for indice in range(jogo.unidades.size() - 1, -1, -1):
		var id := int(jogo.unidades[indice].id)
		if id == arqueiro or id == guerreiro or id == colono:
			jogo.unidades.remove_at(indice)
	jogo._recalcular_visao()
	_nevoa_digital = ""
	sem_nevoa = nevoa_antes
	_select(-1)
	_sincronizar_pecas()


func _autotest_anel_de_gasto() -> void:
	# A unidade gasta anda até zerar os movimentos pela mesma ordem do mouse e a cena tem de
	# desenhar o anel sem ninguém pedir. O outro lado também entra: quem tem movimento não
	# desenha anel, senão o anel não diria nada.
	# A unidade escolhida tem de ter para onde ir: quem nasce cercado de casa que custa mais do
	# que o movimento do turno não gasta movimento nenhum, e a prova reprovava por causa do
	# terreno e não da ordem do mouse. Prefere a que tem vizinha de custo 1, que é a que zera o
	# movimento em passos inteiros e deixa o anel aparecer.
	var gasta := -1
	var gasta_barato := -1
	for unidade in jogo.unidades:
		if int(unidade.dono) != DONO_HUMANO or String(unidade.tipo) == "colono":
			continue
		var vizinha: Vector2i = _vizinho_livre_para_ordem(unidade)
		if vizinha.x < 0:
			continue
		if gasta < 0:
			gasta = int(unidade.id)
		if jogo.mapa.custo_movimento(vizinha) == 1:
			gasta_barato = int(unidade.id)
			break
	if gasta_barato >= 0:
		gasta = gasta_barato
	_ok_print(gasta >= 0, "há unidade do jogador para a prova do anel de gasto")
	if gasta < 0:
		return
	_ok_print(not _anel_visivel(gasta), "a unidade com movimento começa sem anel")
	var ordens := 0
	while int(jogo.unidade_por_id(gasta).movimentos) > 0 and ordens < 4:
		var destino := _vizinho_livre_para_ordem(jogo.unidade_por_id(gasta))
		if destino.x < 0:
			break
		_select(gasta)
		hovered = destino
		await _mover_selecionada(destino)
		ordens += 1
	_ok_print(int(jogo.unidade_por_id(gasta).movimentos) == 0,
		"a ordem do mouse gastou os movimentos em %d passo(s), sobraram %d" % [
			ordens, int(jogo.unidade_por_id(gasta).movimentos)])
	_ok_print(_anel_visivel(gasta), "a peça que gastou os movimentos desenha o anel")
	# Item 5 do doc 100: o disco de dono não some quando o anel de gasto aparece; os dois
	# convivem no chão (disco por baixo, anel por fora). A prova olha aqui, com o anel aceso.
	var marca_da_gasta := _marca_de_dono(gasta)
	_ok_print(marca_da_gasta != null and marca_da_gasta.visible and _anel_visivel(gasta),
		"a unidade que gastou o movimento mantém o disco de dono e ganha o anel de gasto")
	var inteira := -1
	for unidade in jogo.unidades:
		if int(unidade.dono) != DONO_HUMANO or int(unidade.id) == gasta:
			continue
		if int(unidade.movimentos) > 0:
			inteira = int(unidade.id)
			break
	if inteira >= 0:
		_ok_print(not _anel_visivel(inteira),
			"a unidade com %d de movimento fica sem anel" % int(jogo.unidade_por_id(inteira).movimentos))
	_select(-1)
	_next_turn()
	await get_tree().process_frame
	_ok_print(int(jogo.unidade_por_id(gasta).movimentos) > 0 and not _anel_visivel(gasta),
		"o turno novo devolve o movimento e apaga o anel")
	# A placa do turno acompanha a simulação e mostra o teto da partida: sem isso o jogador
	# não sabia que a partida termina, e o número podia ficar parado num erro de atualização.
	_ok_print(String(hud._lbl_turno.text) == str(int(jogo.turno)),
		"a placa do turno escreve o turno da simulação: '%s' com jogo em %d" % [
			String(hud._lbl_turno.text), int(jogo.turno)])
	_ok_print(hud != null and String(hud._lbl_turno_limite.text) == "/%d" % int(jogo.TURNO_LIMITE),
		"e o teto da partida ao lado do número: '%s'" % String(hud._lbl_turno_limite.text))
	# O botão do turno diz quantas unidades ainda podem agir antes do clique. No turno novo
	# todas têm movimento, então o número é o de unidades do jogador sem rota; sem nenhuma, some.
	var pendentes_do_turno := _unidades_sem_ordem()
	_ok_print(pendentes_do_turno > 0 and String(hud.texto_do_turno()).begins_with("%d podem agir" % pendentes_do_turno),
		"o botao do turno avisa as %d unidades que podem agir: '%s'" % [pendentes_do_turno, hud.texto_do_turno()])
	_ok_print(String(hud.texto_do_turno()).contains("Próximo turno  N"),
		"e nao engole a acao nem a tecla: '%s'" % hud.texto_do_turno())
	for unidade in jogo.unidades:
		if int(unidade.dono) == DONO_HUMANO:
			unidade["movimentos"] = 0
	_update_hud()
	_ok_print(String(hud.texto_do_turno()) == "Próximo turno  N",
		"sem unidade pendente o botao volta a dizer so a acao: '%s'" % hud.texto_do_turno())
	# Anel em peça de outro povo diria ao jogador que a unidade alheia já andou, e a tela não
	# entrega isso: nenhuma peça que não é do jogador entra no registro de anéis.
	var alheias := 0
	var com_anel := 0
	for unidade in jogo.unidades:
		if int(unidade.dono) == DONO_HUMANO:
			continue
		alheias += 1
		if aneis_gasto.has(int(unidade.id)):
			com_anel += 1
	_ok_print(alheias > 0 and com_anel == 0,
		"as %d peças de outro povo ficam sem anel, com anel: %d" % [alheias, com_anel])
	# Item 5 do doc 100: a marca de dono no chão vale para toda unidade, e a cor é a do dono.
	# O anel de gasto continua sendo só do jogador e só depois de andar; o disco não some.
	var com_marca := 0
	var marcas_erradas := 0
	var cor_do_jogador := Color(-1.0, -1.0, -1.0, -1.0)
	var cor_de_outro := Color(-1.0, -1.0, -1.0, -1.0)
	for unidade in jogo.unidades:
		var marca := _marca_de_dono(int(unidade.id))
		if marca == null or not marca.visible or marca.mesh == null:
			continue
		com_marca += 1
		var esperada := _cor_do_dono(int(unidade.dono))
		var meta_cor: Color = marca.get_meta("cor", Color(0, 0, 0, 0))
		if int(marca.get_meta("dono", -1)) != int(unidade.dono) or not meta_cor.is_equal_approx(esperada):
			marcas_erradas += 1
		if int(unidade.dono) == DONO_HUMANO:
			cor_do_jogador = meta_cor
		else:
			cor_de_outro = meta_cor
	_ok_print(com_marca == jogo.unidades.size() and marcas_erradas == 0,
		"as %d unidades do mapa têm marca de dono no chão, com cor errada: %d" % [com_marca, marcas_erradas])
	_ok_print(cor_de_outro.a < 0.0 or not cor_de_outro.is_equal_approx(cor_do_jogador),
		"a cor do jogador e a do outro povo são diferentes no chão")
	_ok_print(marca_da_gasta != null and marca_da_gasta.visible and not _anel_visivel(gasta),
		"o disco de dono continua no chão depois do turno novo, e o anel apaga")


func _autotest_economia() -> void:
	# Prova o que a fase 11 acrescentou na tela: a faixa de felicidade no painel da cidade,
	# o ouro líquido na barra e o aviso de manutenção que não cabe no rendimento.
	_ok_print(hud._texto_da_faixa("contente", 1.25) == "(contente, +25% produção)",
		"a faixa contente escreve o ganho de produção por extenso")
	_ok_print(hud._texto_da_faixa("infeliz", 0.75) == "(infeliz, -25% produção)",
		"a faixa infeliz escreve a perda de produção por extenso")
	_ok_print(hud._texto_da_faixa("neutra", 1.0) == "(neutra)",
		"a faixa neutra não promete ganho nem perda")
	_ok_print(hud._texto_da_faixa("", 1.0) == "",
		"cidade sem faixa calculada não escreve parênteses vazio")

	var cidade: Dictionary = _cidade_do_jogador()
	_ok_print(not cidade.is_empty(), "há cidade do jogador para a prova da felicidade")
	if cidade.is_empty():
		return
	var detalhe: Dictionary = jogo.cidade_detalhe(int(cidade.id))
	hud.mostrar_cidade(detalhe)
	_ok_print(hud._lbl_cid_info.text.contains("Felicidade"),
		"o painel da cidade mostra a felicidade")
	_ok_print(hud._lbl_cid_info.text.contains(hud._texto_da_faixa(
		String(detalhe.get("faixa_felicidade", "")), float(detalhe.get("multiplicador_producao", 1.0)))),
		"o painel da cidade mostra a faixa de felicidade junto do número")
	# A conta da produção e o aviso do acumulado ocupam linhas separadas: na mesma linha o
	# número do acumulado saía por baixo do texto do aviso e ninguém lia quanto já tinha.
	var retangulos: Array[Rect2] = hud.retangulos_da_fila()
	_ok_print(retangulos.size() == 2, "o painel da cidade entrega as duas linhas da fila")
	if retangulos.size() == 2:
		_ok_print(retangulos[1].end.y <= retangulos[0].position.y,
			"o aviso do acumulado fica em outra linha, acima da conta da produção")
		_ok_print(not retangulos[0].intersects(retangulos[1]),
			"a conta da produção e o aviso do acumulado não se sobrepõem")
	hud.esconder_cidade()

	# Ouro líquido: sem manutenção a barra mostra só o saldo; com exército acima da isenção
	# ela avisa quanto da manutenção não coube, em vez de escrever um rendimento que o
	# jogador não recebe.
	hud.atualizar(jogo, {})
	_ok_print(int(jogo.manutencao_do_dono(DONO_HUMANO)) == 0
		and not hud.texto_do_ouro().contains("man."),
		"sem manutenção a barra mostra só o ouro do turno")
	var unidades_antes: Array = jogo.unidades.duplicate()
	var casa_da_tropa: Vector2i = cidade.tile
	for i in 10:
		jogo._criar_unidade(DONO_HUMANO, "guerreiro", casa_da_tropa, 2)
	hud.atualizar(jogo, {})
	_ok_print(int(jogo.divida_do_dono(DONO_HUMANO)) > 0,
		"com dez soldados acima da isenção o dono entra em dívida")
	# A barra é um par de rótulos desde 05/12/2026: o saldo em corpo e a conta do turno em
	# letra miúda. A prova lê os dois juntos, como o jogador lê, e cobra a frase por extenso
	# na dica do grupo, que é onde ela cabe.
	_ok_print(hud.texto_do_ouro().contains("man.") and hud.texto_do_ouro().contains("-"),
		"em dívida a barra avisa a manutenção e o que sobra")
	# A frase começa com maiúscula ("Manutenção de 20 por turno: sobram -12 de ouro"), então a
	# prova compara em minúsculas e cobra o número junto: sem o número ela passaria com a dica
	# de qualquer outro turno.
	var dica_do_ouro: String = hud.dica_do_ouro().to_lower()
	_ok_print(dica_do_ouro.contains("manutenção") and dica_do_ouro.contains("sobram")
		and dica_do_ouro.contains(str(int(jogo.manutencao_do_dono(DONO_HUMANO)))),
		"a dica do ouro explica a manutenção por extenso")
	jogo.unidades = unidades_antes
	hud.atualizar(jogo, {})
	_ok_print(not hud.texto_do_ouro().contains("man."),
		"sem o exército a barra volta a mostrar só o saldo")


func _so_construcao() -> void:
	# Roda só as provas de cena da cidade e sai: quem mexe em scripts/construcao.gd ajusta a vista
	# em segundos. Funda a cidade primeiro, que é o estado que a prova precisa ver desenhado.
	_perparar_vila_para_captura()
	await get_tree().create_timer(0.2).timeout
	await _autotest_cidade()
	print("log provas_ok=", autotest_oks, " falhas=", autotest_falhas)
	get_tree().quit(1 if autotest_falhas > 0 else 0)


func _so_textura() -> void:
	# Roda só a prova de quadro da textura e sai: o ajuste da prova acontece em segundos, sem esperar
	# o autoteste inteiro. A partida já está montada; o menu fica fechado.
	# A névoa tem de ficar desligada aqui também, como no autoteste: com ela ligada a faixa medida cai
	# em casa não explorada, que o shader pinta de escuro, e a conta compara duas imagens quase
	# pretas. Medido em 08/12/2026 na primeira rodada deste modo: razão 1.0002, faixa no escuro.
	sem_nevoa = true
	_aplicar_nevoa_no_minimapa()
	_nevoa_digital = ""
	_sincronizar_pecas()
	await get_tree().create_timer(0.6).timeout
	await _autotest_textura()
	print("log provas_ok=", autotest_oks, " falhas=", autotest_falhas)
	get_tree().quit(1 if autotest_falhas > 0 else 0)


func _autotest_textura() -> void:
	# A textura do terreno não é imagem: é conta feita no fragmento, guiada pelo UV2 do vértice.
	# A prova olha o material, o UV2 da malha da cena e, principalmente, o quadro: compara duas
	# capturas da mesma câmera, uma com a textura ligada e outra com ela desligada.
	var mat := grid.land_mesh.material_override as ShaderMaterial
	_ok_print(mat != null, "o terreno da cena usa material de shader")
	_ok_print(mat != null and mat.shader != null
		and str(mat.shader.resource_path) == "res://shaders/terreno.gdshader",
		"o terreno da cena usa o shader de textura")
	_ok_print(mat != null
		and is_equal_approx(float(mat.get_shader_parameter("textura_forca")), HexGridScript.TEXTURA_FORCA),
		"a força da textura está no material da cena")

	var arr: Array = (grid.land_mesh.mesh as ArrayMesh).surface_get_arrays(0)
	var vertices: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv2 = arr[Mesh.ARRAY_TEX_UV2]
	var uv: PackedVector2Array = uv2
	_ok_print(uv2 != null and uv.size() == vertices.size(),
		"a malha da cena carrega UV2 em todo vértice")
	var presentes := {}
	for tile in grid.tiles.values():
		presentes[grid.camada_do_tipo(str(tile.type))] = true
	_ok_print(presentes.size() >= 3, "o mapa da cena tem pelo menos três biomas")
	var no_uv2 := {}
	for i in range(uv.size()):
		no_uv2[uv[i].x] = true
	var cobre := true
	for camada in presentes.keys():
		if not no_uv2.has(camada):
			cobre = false
	_ok_print(cobre, "todo bioma do mapa da cena chega ao shader pelo UV2")

	# A prova do quadro vem antes de todas no autoteste, então a câmera já está no enquadramento de
	# abertura: o zoom de 24 e o meio do mapa são garantidos aqui de novo, porque a prova também roda
	# sozinha no modo --so-textura. Mudar um parâmetro do shader custa alguns quadros até a imagem
	# assentar (o quadro logo depois da troca sai sem a luz do sol, medido aqui), então cada captura
	# espera a imagem parar de mudar.
	rig.set_distance(24.0)
	_center_on(Vector2i(17, 12))
	rig.clamp_target()
	await get_tree().create_timer(0.3).timeout
	# A prova mede o terreno, e a câmera de abertura tem árvore, peça e névoa por cima dele. Tudo
	# isso aparece igual nas duas capturas, então a conta passaria a comparar árvore com árvore e a
	# razão da variação fina cairia junto com a vegetação, sem o shader ter piorado. Por isso a
	# captura esconde o que fica em cima: só o terreno e a luz continuam na cena.
	var ocultos: Array[Node3D] = []
	for filho in get_children():
		if filho == grid or filho is Light3D or filho is Camera3D:
			continue
		var no3 := filho as Node3D
		if no3 != null and no3.visible:
			ocultos.append(no3)
			no3.visible = false
	_ok_print(ocultos.size() >= 3,
		"a prova da textura esconde o que fica em cima do terreno (escondidos %d nós)" % ocultos.size())
	await get_tree().process_frame
	var com_textura := await _imagem_estavel("build/grao_com.png")
	grid.ajustar_textura(0.0)
	var sem_textura := await _imagem_estavel("build/grao_sem.png")
	grid.ajustar_textura(HexGridScript.TEXTURA_FORCA)
	var medida := _medida_do_terreno(com_textura, sem_textura)
	print("textura no quadro: pixels diferentes=", medida["fracao"], " diferenca media=", medida["media"],
		" variacao fina=", medida["razao"], " ganho=", medida["ganho"])
	_ok_print(float(medida["fracao"]) > 0.15, "a textura muda a cor de boa parte da faixa de terreno")
	_ok_print(float(medida["razao"]) > 1.3 and float(medida["ganho"]) > 0.001,
		"o terreno com textura tem mais variação fina que o mesmo terreno chapado (%.2f e %.4f)"
			% [medida["razao"], medida["ganho"]])
	_ok_print(is_equal_approx(float(mat.get_shader_parameter("textura_forca")), HexGridScript.TEXTURA_FORCA),
		"a prova devolve a textura que a partida usa")
	for no in ocultos:
		no.visible = true
	_ok_print(ocultos.size() == 0 or ocultos[ocultos.size() - 1].visible,
		"a prova da textura devolve o cenário à tela")
	await get_tree().process_frame


func _imagem_estavel(rotulo: String = "") -> Image:
	# Espera a imagem parar de mudar: duas amostras seguidas quase iguais. Sem isso a captura pega
	# o quadro de transição logo depois de mexer no material, que sai sem a luz do sol.
	var anterior: Image = null
	for i in 20:
		await get_tree().create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img == null:
			continue
		if anterior != null and _diferenca_media(anterior, img) < 0.002:
			if rotulo != "":
				# Ajuda a conferir a olho quando a medida sai fora do esperado. build/ fica fora
				# do repositório.
				img.save_png(ProjectSettings.globalize_path("res://" + rotulo))
			return img
		anterior = img
	if anterior != null and rotulo != "":
		anterior.save_png(ProjectSettings.globalize_path("res://" + rotulo))
	return anterior


func _diferenca_media(a: Image, b: Image) -> float:
	if a == null or b == null or a.get_size() != b.get_size():
		return 1.0
	var soma := 0.0
	var n := 0
	for y in range(0, a.get_height(), 8):
		for x in range(0, a.get_width(), 8):
			var pa := a.get_pixel(x, y)
			var pb := b.get_pixel(x, y)
			soma += (absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b)) / 3.0
			n += 1
	return soma / float(maxi(n, 1))


func _medida_do_terreno(com_textura: Image, sem_textura: Image) -> Dictionary:
	# Duas medidas na faixa de terreno da tela: quanto a textura muda a cor (fração de pixels e média)
	# e quanta variação fina cada quadro tem (diferença média entre pixels vizinhos). A variação fina
	# é a que separa material de chapa. A faixa é o meio de baixo do mapa: fica fora dos painéis da
	# esquerda, do botão da direita e da barra de cima.
	#
	# A razão só conta os pixels em que o quadro chapado já é liso, isto é, o metade mais lisa dele.
	# Antes de 09/12/2026 ela somava a faixa inteira e passava com 1,49; a serra nova, que tem relevo
	# e sombra próprios, encheu parte da faixa de variação fina e derrubou a mesma conta para 1,04,
	# sem a textura ter mudado. Medir no chapado liso mede o que a prova diz medir: onde o terreno é
	# chapa, a textura é quem põe material. O limiar de 0,008 fica acima do ruído de dithering da
	# tela, que é de 1/255.
	var vazio := {"fracao": 0.0, "media": 0.0, "razao": 0.0, "ganho": 0.0}
	if com_textura == null or sem_textura == null:
		return vazio
	var x0 := int(com_textura.get_width() * 0.36)
	var x1 := int(com_textura.get_width() * 0.64)
	var y0 := int(com_textura.get_height() * 0.72)
	var y1 := int(com_textura.get_height() * 0.94)
	var mudados := 0
	var total := 0
	var soma := 0.0
	var finas_com: Array[float] = []
	var finas_sem: Array[float] = []
	for y in range(y0, y1, 2):
		for x in range(x0, x1 - 2, 2):
			var pa := com_textura.get_pixel(x, y)
			var pb := sem_textura.get_pixel(x, y)
			var d := (absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b)) / 3.0
			soma += d
			total += 1
			if d > 0.008:
				mudados += 1
			var qa := com_textura.get_pixel(x + 2, y)
			var qb := sem_textura.get_pixel(x + 2, y)
			finas_com.append((absf(pa.r - qa.r) + absf(pa.g - qa.g) + absf(pa.b - qa.b)) / 3.0)
			finas_sem.append((absf(pb.r - qb.r) + absf(pb.g - qb.g) + absf(pb.b - qb.b)) / 3.0)
	var n := float(maxi(total, 1))
	# A amostra da razão é a faixa do meio do quadro chapado, entre o quarto mais liso e o quarto
	# mais grosso: o relevo tem variação própria e não serve de testemunha para separar material de
	# chapa, e o pixel mais liso de todos divide por quase zero. Além da razão, a prova cobra o
	# ganho absoluto de variação fina, que é o grão que o jogador vê.
	var ordenadas := finas_sem.duplicate()
	ordenadas.sort()
	var baixo := 0.0
	var alto := 0.0
	if not ordenadas.is_empty():
		baixo = float(ordenadas[int(ordenadas.size() * 0.25)])
		alto = float(ordenadas[int(ordenadas.size() * 0.75)])
	var fina_com := 0.0
	var fina_sem := 0.0
	var amostras := 0
	for i in range(finas_sem.size()):
		if finas_sem[i] >= baixo and finas_sem[i] <= alto:
			fina_com += finas_com[i]
			fina_sem += finas_sem[i]
			amostras += 1
	var razao := 0.0
	var ganho := 0.0
	if fina_sem > 0.0:
		razao = fina_com / fina_sem
	if amostras > 0:
		ganho = (fina_com - fina_sem) / float(amostras)
	return {
		"fracao": float(mudados) / n,
		"media": soma / n,
		"razao": razao,
		"ganho": ganho,
	}


# ------------------------------------------------------- linha da rota (fase 17)

class LinhaRota extends RefCounted:
	# Pontilhado do destino pela mesma receita do fronteira3d e do nevoa3d: um controlador dono
	# de uma malha só, criado uma vez e reconstruído inteiro quando o destino muda. Não existe
	# nó por casa e não existe reconstrução por quadro: quem chama já comparou a digital.
	#
	# O traço segue o relevo. Cada casa contribui com um ponto no cume do próprio tampo; cada
	# par de casas vizinhas contribui com uma emenda no ponto médio, na altura da casa mais
	# alta. Sem essa emenda o segmento reto entre dois centros afunda no paredão da colina e
	# some embaixo do terreno. A sobra do pontilhado é dividida só nas duas pontas da rota
	# inteira, não em cada casa: assim o vão entre traços é sempre o mesmo e o centro do tile
	# não abre um buraco maior.
	const DESLOCAMENTO_Y := 0.07
	const COMPRIMENTO_DO_TRACO := 0.26
	const ESPACO_ENTRE_TRACOS := 0.20
	const LARGURA_DO_TRACO := 0.085
	# Âmbar claro é o que o movimento deste turno alcança. O resto sai mais apagado e mais
	# transparente, para o jogador ver onde a unidade para hoje sem perder o destino de vista.
	# Cor de vértice no Godot é linear: 0,99/0,62/0,14 sai na tela como âmbar claro. Valor
	# pensado em sRGB aqui sairia lavado, quase branco.
	const COR_DO_TURNO := Color(0.99, 0.62, 0.14)
	const COR_DOS_PROXIMOS := Color(0.55, 0.34, 0.07, 0.85)
	# Contorno escuro em volta de cada traço: sem ele o pontilhado some sobre areia.
	const COR_DO_CONTORNO := Color(0.02, 0.015, 0.01, 0.78)
	const CONTORNO_MAIS_LARGO := 2.0

	var _no: MeshInstance3D = null
	var _material: StandardMaterial3D = null
	var _grade = null
	var _pontos: Array[Vector3] = []
	var _malha: Array[Vector3] = []
	var _indices_dos_centros: Array[int] = []
	var _dividir_em := -1
	var _limite_do_turno := -1.0
	var _reconstrucoes := 0
	var _tracos_do_turno := 0
	var _tracos_futuros := 0

	func construir(pai: Node3D, grade) -> void:
		# Chamar de novo não duplica o nó: o que existe é reaproveitado, e só muda de pai se o
		# pai pedido for outro. É a mesma defesa do nevoa3d.construir.
		_grade = grade
		if _no == null:
			_no = MeshInstance3D.new()
			_no.name = "LinhaDaRota"
			# Traço chapado por cima do terreno não projeta sombra.
			_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_no.material_override = material()
		if pai == null:
			return
		if _no.get_parent() != pai:
			if _no.get_parent() != null:
				_no.get_parent().remove_child(_no)
			pai.add_child(_no)

	func material() -> StandardMaterial3D:
		# Material próprio, sem shader novo e sem textura, criado uma vez. O traço lê como
		# pintura no chão e não recebe sol, então sobe a encosta sem mudar de cor.
		if _material == null:
			_material = StandardMaterial3D.new()
			_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_material.vertex_color_use_as_albedo = true
			_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_material.albedo_color = Color.WHITE
			_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		return _material

	func atualizar(pontos: Array, dividir_em: int, casas: Array = []) -> void:
		# Reconstrói a malha inteira de uma vez. "pontos" traz um centro por casa, na ordem da
		# rota; "casas" traz as coordenadas dessas casas para a emenda de relevo; "dividir_em" é
		# o índice da primeira casa que passa do movimento do turno, ou -1 se a rota toda cabe.
		_pontos.clear()
		for ponto in pontos:
			_pontos.append(ponto)
		_dividir_em = dividir_em
		_limite_do_turno = -1.0
		_tracos_do_turno = 0
		_tracos_futuros = 0
		_malha.clear()
		_indices_dos_centros.clear()
		for i in range(_pontos.size()):
			if i > 0 and casas.size() == _pontos.size() and _grade != null:
				var anterior: Vector2i = casas[i - 1]
				var atual: Vector2i = casas[i]
				var a: Vector3 = _grade.tile_to_world(anterior.x, anterior.y)
				var b: Vector3 = _grade.tile_to_world(atual.x, atual.y)
				var alto: float = maxf(float(_grade.tile_top(anterior)),
					float(_grade.tile_top(atual)))
				_malha.append(Vector3((a.x + b.x) * 0.5, alto + DESLOCAMENTO_Y,
					(a.z + b.z) * 0.5))
			_indices_dos_centros.append(_malha.size())
			_malha.append(_pontos[i])
		if _no == null:
			return
		if _malha.size() < 2:
			_no.mesh = null
			_no.visible = false
			return
		var cum: Array[float] = [0.0]
		for i in range(1, _malha.size()):
			cum.append(cum[i - 1] + _malha[i].distance_to(_malha[i - 1]))
		var total: float = cum[cum.size() - 1]
		var limite := -1.0
		# "_dividir_em" é a primeira casa que passa do movimento do turno. O âmbar termina na
		# casa anterior, que é onde a unidade realmente para hoje; o trecho seguinte já é futuro.
		if _dividir_em > 0 and _dividir_em < _indices_dos_centros.size():
			limite = cum[_indices_dos_centros[_dividir_em - 1]]
		_limite_do_turno = limite
		var partes := _distribuir_tracos(total, limite)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for parte in partes:
			_desenhar_trecho(st, cum, float(parte.ini), float(parte.fim), COR_DO_CONTORNO,
				CONTORNO_MAIS_LARGO)
		for parte in partes:
			_desenhar_trecho(st, cum, float(parte.ini), float(parte.fim), parte.cor, 1.0)
		_no.mesh = st.commit()
		_no.visible = true
		_reconstrucoes += 1

	func _distribuir_tracos(total: float, limite: float) -> Array[Dictionary]:
		# Devolve os vãos coloridos do pontilhado em distância percorrida. O padrão atravessa a
		# rota inteira; quando um traço cruza a fronteira do turno, ele é partido no ponto exato
		# da parada, para o âmbar claro terminar onde a unidade para hoje.
		var passo := COMPRIMENTO_DO_TRACO + ESPACO_ENTRE_TRACOS
		var quantos := maxi(int(floor(total / passo)), 1)
		var total_dos_tracos := float(quantos) * COMPRIMENTO_DO_TRACO \
			+ float(quantos - 1) * ESPACO_ENTRE_TRACOS
		var inicio := maxf((total - total_dos_tracos) * 0.5, 0.0)
		var partes: Array[Dictionary] = []
		for k in range(quantos):
			var ini := inicio + float(k) * passo
			if ini >= total - 0.001:
				break
			var fim := minf(ini + COMPRIMENTO_DO_TRACO, total)
			if limite >= 0.0 and ini < limite - 0.001 and fim > limite + 0.001:
				partes.append({"ini": ini, "fim": limite, "cor": COR_DO_TURNO,
					"futuro": false})
				partes.append({"ini": limite, "fim": fim, "cor": COR_DOS_PROXIMOS,
					"futuro": true})
			elif limite >= 0.0 and ini >= limite - 0.001:
				partes.append({"ini": ini, "fim": fim, "cor": COR_DOS_PROXIMOS,
					"futuro": true})
			else:
				partes.append({"ini": ini, "fim": fim, "cor": COR_DO_TURNO, "futuro": false})
		for parte in partes:
			if bool(parte.futuro):
				_tracos_futuros += 1
			else:
				_tracos_do_turno += 1
		return partes

	func _ponto_em(cum: Array[float], indice: int, distancia: float) -> Vector3:
		var a := _malha[indice]
		var b := _malha[indice + 1]
		var ini := cum[indice]
		var fim := cum[indice + 1]
		var t := clampf((distancia - ini) / maxf(fim - ini, 0.0001), 0.0, 1.0)
		return a.lerp(b, t)

	func _desenhar_trecho(st: SurfaceTool, cum: Array[float], ini: float, fim: float,
			cor: Color, fator: float) -> void:
		# Um vão pode atravessar uma ou mais emendas de relevo: é picado nos vértices da malha
		# para acompanhar a subida em vez de cortar o ar por cima da encosta.
		if fim - ini <= 0.001:
			return
		var indice := 0
		while indice < _malha.size() - 1 and cum[indice + 1] <= ini + 0.0001:
			indice += 1
		var pos := ini
		while pos < fim - 0.0001 and indice < _malha.size() - 1:
			var trecho_fim := minf(fim, cum[indice + 1])
			if trecho_fim > pos + 0.0001:
				var p0 := _ponto_em(cum, indice, pos)
				var p1 := _ponto_em(cum, indice, trecho_fim)
				var delta := p1 - p0
				var horizontal := Vector2(delta.x, delta.z)
				if horizontal.length() >= 0.001:
					var dir := delta / maxf(delta.length(), 0.001)
					var lado := Vector3(-dir.z, 0.0, dir.x).normalized() \
						* (LARGURA_DO_TRACO * 0.5 * fator)
					_riscar(st, p0, p1, cor, lado)
			pos = trecho_fim
			indice += 1

	func limpar() -> void:
		# A linha some sem gastar malha: solta a malha do nó e esquece os pontos, para a próxima
		# atualizar reconstruir do zero em vez de herdar trecho velho.
		_pontos.clear()
		_malha.clear()
		_indices_dos_centros.clear()
		_dividir_em = -1
		_limite_do_turno = -1.0
		_tracos_do_turno = 0
		_tracos_futuros = 0
		if _no != null:
			_no.mesh = null
			_no.visible = false

	func _riscar(st: SurfaceTool, p0: Vector3, p1: Vector3, cor: Color, largura: Vector3) -> void:
		# Uma faixa de dois triângulos entre dois pontos, no plano da casa. O contorno usa a
		# mesma receita com largura maior e é desenhado antes, então sobra em volta do traço.
		st.set_color(cor)
		st.add_vertex(p0 - largura)
		st.add_vertex(p0 + largura)
		st.add_vertex(p1 + largura)
		st.add_vertex(p0 - largura)
		st.add_vertex(p1 + largura)
		st.add_vertex(p1 - largura)

	func pontos() -> Array[Vector3]:
		# Um ponto por casa, na ordem da rota: o centro onde o selo pousa. A malha desenhada
		# inclui também as emendas de relevo; quem quer a linha inteira usa malha().
		return _pontos

	func malha() -> Array[Vector3]:
		# Todos os vértices do caminho desenhado, alternando centros e emendas de relevo.
		return _malha

	func divisao() -> int:
		# Índice da primeira casa que passa do movimento do turno, ou -1 quando a rota toda cabe.
		return _dividir_em

	func limite_do_turno() -> float:
		# Distância percorrida na malha até a casa em que a unidade para hoje; -1 quando a rota
		# toda cabe no turno. É onde o âmbar claro termina e o trecho apagado começa.
		return _limite_do_turno

	func visivel() -> bool:
		return _no != null and _no.visible and _no.mesh != null

	func reconstrucoes() -> int:
		# Quantas vezes a malha foi refeita: é o que prova que o quadro parado não reconstrói.
		return _reconstrucoes

	func tracos_do_turno() -> int:
		return _tracos_do_turno

	func tracos_futuros() -> int:
		return _tracos_futuros
