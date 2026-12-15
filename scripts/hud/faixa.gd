extends CanvasLayer
# Interface do jogo, camada de base: a barra de recursos, o cartão de pesquisa, os avisos,
# o botão do turno, o minimapa e as medidas e ferramentas que todas as camadas usam. Só
# desenha o que a simulação informa; nenhuma regra mora aqui. As camadas seguintes
# (hud/cartao.gd, hud/telas.gd, hud/atalhos.gd e hud.gd) herdam desta, uma da outra, e a HUD
# (hud.gd) é a fachada.

const TemaScript := preload("res://scripts/ui/tema.gd")

signal pedido_turno
signal pedido_fundar
signal pedido_produzir(cidade_id: int, item: String)
# Compra direta de um item da lista: só existe quando a simulação manda preco_ouro no item.
signal pedido_comprar_producao(cidade_id: int, item_id: String)
signal pedido_nova_partida
signal pedido_cancelar(cidade_id: int)
signal pedido_pesquisar(tecnologia: String)
# Cancelar a pesquisa é ordem do jogador: a tela só pede, quem guarda o acumulado no nó é a
# simulação. O botão vive no rodapé do cartão e só aparece quando há pesquisa em andamento.
signal pedido_cancelar_pesquisa
# A escolha da pesquisa é do jogador: o cartão e a tecla T abrem a tela onde ele decide.
signal pedido_abrir_tecnologia
# Renomear a cidade e parar a rota agendada são ordens do jogador, não desenho do HUD.
signal pedido_renomear(cidade_id: int, nome: String)
signal pedido_parar(unidade: int)
# Atacar é a ação de classe de quem tem força: o botão do primeiro slot carrega o alvo que a
# simulação já aceitou, e a tecla A faz o mesmo caminho do clique no mapa.
signal pedido_atacar(alvo: Vector2i)
# Ordens de postura do cartão da unidade: uma porta só, com o id da tabela de ações, para o
# main não ganhar um sinal por verbo (fortificar, dormir, explorar, desbandar).
signal pedido_acao(id: String)
# Promoção é a única ordem do cartão que precisa de escolha: o botão abre a lista e o clique
# numa opção leva unidade e id da promoção. O main não guarda a lista, só repassa a ordem.
signal pedido_promocao(unidade: int, promocao: String)
# Escolha em lista: políticas sociais e doutrinas usam o mesmo desenho, e o que o jogador
# escolhe volta pelo id do item. A tela só pede; quem aplica a escolha é o main.
signal pedido_escolha(id: String)
signal pedido_diplomacia(acao: String)
signal pedido_comprar_tile(cidade_id: int, alvo: Vector2i)
# O clique no aviso pede a câmera sobre a casa que originou a notificação (ressalva 7 do dono).
# O cartão guarda o alvo junto do texto porque a frase já chegou pronta da simulação: sem isso,
# a única saída seria adivinhar o lugar lendo o texto, que é o que o jogador já faz a olho.
signal pedido_centro(posicao: Vector2)
# O item "Nova partida" da coluna foi substituído pela tela de partida nova em 04/12/2026: o
# sinal e o tratador ficaram sem emissor e saíram junto com a limpeza de código morto.
signal pedido_menu_continuar
signal pedido_menu_carregar
# Opções e som saíram em 04/12/2026: o cartão de dois interruptores virou a tela de
# Configurações, que mexe em som, tela e gráficos e grava tudo em user://config.cfg. O HUD
# desenha e avisa; quem aplica no AudioServer, na janela e no viewport é o main.
signal pedido_configuracao(chave: String, valor: Variant)
signal pedido_menu_sair
# Som de interface: todo botão criado pelas fábricas deste arquivo pede o carimbo de clique ao
# nó de som, que mora no main. O HUD não sabe tocar nada, só avisa que alguém apertou.
signal pedido_som(nome: String)
# As duas ordens que o menu da partida ganhou em 04/12/2026: gravar a partida sem passar por
# atalho de teclado e voltar para a abertura do jogo, com a partida descartada.
signal pedido_menu_salvar
signal pedido_menu_principal
# Tela de partida nova (T17): o Começar manda a configuração escolhida de uma vez e o
# Voltar só pede o menu de volta. Nenhuma regra de mapa mora aqui.
signal pedido_partida_nova(semente: int, largura: int, altura: int, povo: String,
		lider: String, oponentes: Array, opcoes: Dictionary)
signal pedido_partida_nova_voltar

# A meta de cultura vem do módulo de vitória para a barra poder mostrar o placar
# acumulado contra ela; número solto aqui voltaria a divergir com o tempo.
const VITORIA := preload("res://scripts/sim/vitoria.gd")
# A tabela de ações por tipo de unidade mora na simulação: o cartão lê de lá em vez de decidir
# aqui quais botões nascem, e a prova automática lê a mesma tabela.
const ACOES := preload("res://scripts/sim/acoes.gd")
# A regra de onde a melhoria cabe e o que ela rende é do módulo de melhorias: o cartão do
# trabalhador pergunta a ele em vez de repetir a tabela de terreno e tecnologia.
const MELHORIAS := preload("res://scripts/sim/melhorias.gd")
const DIPLOMACIA := preload("res://scripts/sim/diplomacia.gd")
# Só para ler a tabela de tamanhos de mapa e o nome de cada um: a tabela mora na simulação,
# e uma segunda cópia aqui divergiria do que o jogo realmente gera.
const SIM := preload("res://scripts/sim/jogo.gd")

# Os tokens visuais moram em scripts/ui/tokens.gd: escala de cinza de 12 passos, escala
# de espaço e de tipo, raios e elevação. Aqui ficam só os apelidos semânticos que as
# telas escrevem, para não haver um segundo valor de cor no projeto.
const T := preload("res://scripts/ui/tokens.gd")
# O corpo do painel de tecnologia é o fluxograma: colunas por era, um nó por tecnologia e
# a linha de cada pré-requisito. O grafo desenha, o HUD entrega os dados e a ordem de clique.
const FLUXO_PESQUISA := preload("res://scripts/ui/fluxo_pesquisa.gd")
# A tela de partida nova é um Control próprio: o HUD só a embute na capa e repassa estado.
const ESCOLHA_DE_PARTIDA := preload("res://scripts/ui/escolha_de_partida.gd")
# A marca do jogo, a mesma da tela de título: a abertura do jogo mostra o símbolo, nunca o
# nome escrito.
const MARCA_SCRIPT := preload("res://scripts/ui/marca.gd")
const RETRATO := preload("res://scripts/ui/retrato.gd")
const EMBLEMA_SCRIPT := preload("res://scripts/ui/emblema.gd")
const CONFIGURACOES_SCRIPT := preload("res://scripts/ui/configuracoes.gd")
const ICONES := preload("res://scripts/ui/icones.gd")
# A seta do cabeçalho da lista é forma, não texto: o título do bloco deixou de ser legenda e
# virou botão que abre e fecha as linhas, e um "v" no rótulo entraria na leitura de tela.
const SETA := preload("res://scripts/ui/seta.gd")
# Minimapa do canto inferior direito (scripts/ui/minimapa.gd). É do HUD e nasce antes dos
# painéis: assim cidade, tecnologia e diplomacia, que são criados depois, cobrem ele quando
# abrem em vez de ficar com o mapa pequeno por cima do cartão.
const MINIMAPA_SCRIPT := preload("res://scripts/ui/minimapa.gd")

const FUNDO := T.FUNDO
const CARTAO := T.CARTAO
const CONTROLE := T.CONTROLE
const BORDA := T.BORDA
const TEXTO := T.TEXTO
const SECUNDARIO := T.TEXTO_SECUNDARIO
const FRACO := T.FRACO
const AMBAR := T.AMBAR
const VERDE := T.VERDE
const VERMELHO := T.VERMELHO

# Teto da coluna de avisos: tres cartoes na tela, e o quarto em diante espera na fila. Ate
# 14/12/2026 a pilha jogava o mais antigo fora, calada: sete avisos no mesmo turno viravam tres e
# quatro sumiam sem o jogador saber que existiram (§3 do documento 96).
const TETO_DE_AVISOS := 3
# A frase do ouro na faixa: em dia ela e a dica do grupo, e em divida a dica vira a
# conta da manutencao, que e a informacao que morde.
const DICA_DO_OURO := "Ouro no tesouro, e o saldo que sobra por turno"

# Regra da fatia 4 do documento 96: texto de cartao nao cresce sem teto. Duas linhas e o
# teto do corpo de cartao; a nota do turno tem tres porque o aviso real mais longo do
# jogo mede tres linhas (medido no HUD de antes da fatia) e tres cartoes de tres
# linhas, com as duas folgas de 8 px, medem 262 px nos 300 da coluna. O texto do
# progresso tem quatro porque a lista da vitoria tem tres e a do tutorial, duas.
const LINHAS_DO_TETO := 2
const LINHAS_DA_NOTA := 3
const LINHAS_DO_PROGRESSO := 4
# O cartao do fim e de leitura, nao de nota: motivo, legado e ciencia/cultura sao quatro ou
# cinco linhas de texto real. O teto dele e a caixa de 148 px, que cabe sete linhas de 14 px.
const LINHAS_DO_FIM := 7

# Base do projeto. Não é a tela do jogador: com stretch em canvas_items e aspecto expand a
# largura lógica cresce junto com a janela (2153 em 3166x1323) e a altura cresce em janela mais
# alta que 16:9 (1200 em 1280x960). Quem desenha lê largura_da_tela e altura_da_tela; estes dois
# números ficam como a medida de referência dos consts abaixo, e em 1600x900 os dois coincidem.
const LARGURA := 1600.0
const ALTURA := 900.0


# Teto da barra de vida: a vida máxima que o contrato de combate fixa em 100.
const VIDA_CHEIA := 100

# Medidas da barra do topo. A placa do turno tem largura própria e a fita tem altura própria
# porque as duas coisas deixam de ser texto solto e passam a ser peça: a placa é o pulso da
# partida e os grupos são o mostrador do jogador. Na fatia 1 do rework (14/12/2026) a faixa
# virou uma linha só: glifo, número grande e a conta miúda ao lado do número, os dois
# assentados no mesmo pé. As legendas em caixa alta saíram da tela, porque o glifo e a cor já
# dizem de que número se trata, e o nome por extenso virou dica de ponteiro. BARRA_VALOR_Y é o
# topo do número de 19 px e BARRA_EXTRA_Y é o topo do extra de 13 px, 6 px abaixo dele.
const BARRA_ALTURA := 56.0
const BARRA_PLACA := 100.0
const BARRA_ICONE := 15.0
const BARRA_VALOR_Y := 16.0
const BARRA_EXTRA_Y := 22.0

# Fichas do turno, no canto direito da fita: uma por povo, na ordem em que jogam, dizendo o
# que aquele povo fez no último avanço de turno. A fita dizia de quem era o número do turno
# (de todos) e quanto o outro povo tinha (quantidade), mas não dizia quem tinha acabado de
# jogar: o jogador apertava Próximo turno e o Egito movia, atacava e produzia sem que a tela
# dissesse que aquilo era o Egito jogando. A ficha é 40 px dentro dos 56 da fita, com o glifo
# de bandeira do povo, o nome em 13 px e o feito em 13 px embaixo, e a ficha de quem age agora
# ganha o filete de ouro na base.
#
# A ficha ocupa a altura inteira da fita, como a placa do turno, e não flutua dentro dela: no
# primeiro desenho ela era uma placa de 40 px boiando no canto direito, e o filete de ouro
# ficava 4 px acima da borda de baixo, o que lia como aviso deslizante em vez de ficha presa na
# fita. Cada uma tem uma régua de 1 px à esquerda, e a de quem age sobe de degrau e ganha 2 px
# de ouro encostados na borda de baixo da fita.
const FICHA_ALTURA := BARRA_ALTURA
const FICHA_TOPO := 0.0
const FICHA_MARGEM := 10.0
const FICHA_GLIFO := 12.0
const FICHA_RECUO := 6.0
const FICHA_ESPACO := 0.0
const FICHA_LARGURA_MINIMA := 96.0
# Nome e feito em duas linhas de 13 px centralizadas na altura da fita: 16 + 16 de linha dão 32,
# e sobram 12 em cima e 12 embaixo.
const FICHA_NOME_Y := 11.0
const FICHA_FEITO_Y := 27.0
# Seis é o teto de donos que a partida sabe montar (o jogador e cinco oponentes). Ficha sobrando
# nasce escondida: criar na hora de atualizar deixaria os rótulos dela fora das provas de
# contraste e de tamanho, que recolhem a árvore uma vez só, na montagem.
const FICHAS_MAX := 6

# Coluna mínima da dica de teclas na barra do topo: fica depois do pior caso dos grupos
# (cultura com meta e ganho escritos) e antes do resumo do adversário.
const DICA_X := 780.0

# Painel da cidade: sobreposição lateral direita, abaixo da barra superior. Ele entra depois do
# botão de turno e do minimapa na árvore e por isso os cobre: com 700 de altura a coluna fecha em
# 772, e o minimapa começa em 690, então o painel passa por cima dos 82 px de cima do mapa.
const LARGURA_CIDADE := 380.0
const CIDADE_X := LARGURA - LARGURA_CIDADE - 16.0
const CIDADE_Y := 72.0
const CIDADE_ALTURA := 700.0
const CIDADE_MARGEM := 16.0
# O Cancelar cresce quando está armado e toma o lugar do Renomear, mas não passa da coluna
# do Fechar: 16 + 204 + 16 de vão = 236, que é onde o Fechar começa.
const CIDADE_LARGURA_DO_CANCELAR := 84.0
const CIDADE_LARGURA_DO_CANCELAR_ARMADO := 204.0
const CIDADE_INTERNA := LARGURA_CIDADE - 2.0 * CIDADE_MARGEM
const CIDADE_LINHA := 56.0

# Painel da casa: sobreposição lateral esquerda, na faixa livre entre a barra superior
# e o cartão da unidade. Fica do lado oposto ao painel da cidade para os dois conviverem.
const LARGURA_CASA := 360.0
const CASA_X := 16.0
const CASA_Y := 72.0
const CASA_ALTURA := 384.0
const CASA_MARGEM := 16.0
const CASA_INTERNA := LARGURA_CASA - 2.0 * CASA_MARGEM
const CASA_LINHA := 24.0

# Painel de fim de partida: sobreposição única, cartão centrado no mapa.
const FIM_LARGURA := 520.0
const FIM_ALTURA := 340.0
const FIM_X := (LARGURA - FIM_LARGURA) * 0.5
const FIM_Y := (ALTURA - FIM_ALTURA) * 0.5

# Cartão do canto inferior esquerdo: tutorial enquanto ele corre, resumo da vitória
# depois. Fica abaixo do painel da casa, que termina em 456, e acima do rodapé.
# 104 é a altura do tutorial, medida na fonte do tema: título 16 com 10 de folga em cima e 4
# abaixo, duas linhas de 13 px (36), respiro 4, rodapé 16 e 10 de folga embaixo dão 96, e sobram
# 8. A lista da vitória tem três linhas fixas (54) e não cabe aqui, então ela cresce por medida
# em _ajustar_cartao_progresso() em vez de encostar no rodapé.
const PROG_LARGURA := 360.0
const PROG_X := 16.0
const PROG_Y := 468.0
const PROG_ALTURA := 104.0
# Distância entre o pé do cartão do progresso e o pé lógico do quadro. Em 1600x900 o cartão
# mais alto (132) termina em 600 e o botão do turno começa em 630; ancorado embaixo, o cartão
# sobe junto quando a tela lógica encolhe em 3440x1440 (790 de altura), onde o topo fixo em
# 468 o faria invadir o botão e o minimapa empilhados no canto esquerdo.
const PROG_FUNDO := 300.0

# Menu da partida (Esc e F10): a mesma abertura da tela de título, nas mesmas medidas de
# scripts/ui/titulo.gd (layout_para): item de 384 x 46,8 nascendo em y 307,8, passo de 59,4, e a
# marca de 96 px em 752, 90. Não é um cartão: é a cortina escura com a marca no alto e a coluna
# de itens, igual à abertura do jogo. Se a medida mudar lá, muda aqui no mesmo commit.
const MENU_ITEM := Vector2(608.0, 307.8)
const MENU_TAMANHO_DO_ITEM := Vector2(384.0, 46.8)
const MENU_PASSO := 59.4
const MENU_MARCA := Rect2(752.0, 90.0, 96.0, 96.0)
const MENU_CORTINA := T.FUNDO

# Tela de partida nova (T17): as medidas do cartão, das três colunas e dos controles moram
# em scripts/ui/escolha_de_partida.gd, que é quem posiciona cada peça. Aqui fica só a capa
# de tela inteira, porque é ela que impede o jogo de receber clique atrás da tela.

# Tela de tecnologia: sobreposição única, cartão grande cujo corpo é o fluxograma da
# pesquisa. As medidas de coluna, de nó e de cabeçalho de era moram em
# scripts/ui/fluxo_pesquisa.gd, que é quem posiciona as caixas; aqui fica o retângulo do
# cartão e as duas faixas de texto, a de cima e a do rodapé.
const TEC_X := 80.0
const TEC_Y := 60.0
const TEC_LARGURA := 1440.0
# 780 é o teto da altura do cartão, o que cabe em 1600x900 com a margem de baixo: 60 + 780 + 16
# fecha em 856. Em quadro lógico mais baixo que isso o cartão encolhe, ver altura_do_cartao_tec.
const TEC_ALTURA := 780.0
const TEC_MARGEM := 24.0
# O grafo começa exatamente onde a primeira era começava, logo abaixo do separador do
# cabeçalho. As duas linhas de baixo são as da base 1600x900, com o cartão em 780: o divisor
# fica 80 px acima do pé do cartão (700) e o rodapé 58 (722), que é a linha dos dois botões e
# das duas dicas. Em tela mais larga que 16:9 o quadro lógico fica mais baixo que 856, o cartão
# encolhe com altura_do_cartao_tec() e as duas medidas saem de _medidas_da_tecnologia(), com a
# faixa do grafo encurtando junto e a rolagem vertical entrando no lugar.
const TEC_ERA_Y := 88.0
const TEC_DIVISOR_Y := 700.0
const TEC_RODAPE_Y := 722.0

# Tela de diplomacia: um dossiê em duas colunas. À esquerda quem ele é e por que pensa o
# que pensa; à direita o que o jogador pode fazer. Medidas fechadas para o texto nunca
# empurrar botão para fora do cartão.
const DIP_LARGURA := 1200.0
# Altura de construção, com o cartão ainda invisível: o desenho troca por medida real do
# conteúdo (ver _posicionar_rodape_dip). 718 é o teto medido do pior caso, oito motivos e a
# proposta mais comprida, e ainda cabe na tela: 60 + 718 = 778.
const DIP_ALTURA := 718.0
const DIP_X := (LARGURA - DIP_LARGURA) * 0.5
const DIP_Y := 60.0
# Onde o dossiê nasce, medido do dossiê mais curto que o jogo abre: três motivos, 587 px de
# altura, centrado em 156. Daqui ele cresce para baixo quando a relação acrescenta linhas, e
# a placa do líder não sai do lugar.
const DIP_TOPO := 156.0
const DIP_MARGEM := 24.0
const DIP_INTERNA := DIP_LARGURA - 2.0 * DIP_MARGEM
# Coluna da esquerda fechada em 620: o resto da largura interna é a placa de ações.
const DIP_COLUNA := 620.0
const DIP_ACOES_X := 664.0
const DIP_ACOES_LARGURA := 512.0
const DIP_ACOES_Y := 88.0
const DIP_ACOES_ALTURA := 382.0
# Recheio interno da placa, para o botão não encostar na borda dela.
const DIP_PLACA := 12.0
const DIP_ALTURA_DA_ACAO := 34.0
const DIP_LINHA_DA_ACAO := 52.0
# Respiro entre o grupo que coopera e o grupo que hostiliza.
const DIP_GRUPO := 24.0
# Cada motivo ocupa uma linha de 24 px: faixa do turno, frase e emblema do delta.
const DIP_MOTIVOS_Y := 214.0
const DIP_MOTIVO_LINHA := 24.0
const DIP_FAIXA_DO_TURNO := 26.0
const DIP_TEXTO_DO_MOTIVO := 520.0
const DIP_BADGE_L := 54.0
const DIP_BADGE_A := 18.0
# Rodapé medido, não fixado: o separador fica 24 px depois do fim do conteúdo, o botão
# Fechar 16 px abaixo dele, a dica 18 e o aviso 36, e a margem de baixo fecha em 24 px
# depois da última linha do rodapé. DIP_RODAPE_CONSTRUCAO é só onde o rodapé nasce, antes
# do primeiro desenho, para o cartão nunca existir sem rodapé válido.
const DIP_RODAPE_GAP := 24.0
const DIP_RODAPE_MARGEM := 24.0
const DIP_RODAPE_CONSTRUCAO := 80.0

# A placa do líder: o retrato do outro povo em papel, encostado à esquerda do dossiê. A
# diplomacia era a única tela de personagem sem cara: o nome do povo escrito e nada de quem
# fala. A largura é a margem que sobra fora do cartão na tela de 1600 (200 px antes da
# borda), e a placa é irmã do cartão, ancorada no mesmo centro, para andar junto quando ele
# é centrado pela altura do conteúdo. A legenda embaixo é a única repetição aceita: placa de
# retrato sem nome é quadro solto na cortina, e o nome mais largo dos dezesseis povos
# ("Estados Unidos") mede 115 px nos 149 px da legenda.
const DIP_LIDER_LARGURA := 184.0
const DIP_LIDER_RECUO := 8.0
const DIP_LIDER_GAP := 8.0
const DIP_LIDER_TOPO := 0.0
const DIP_LIDER_RETRATO := 168.0
const DIP_LIDER_FAIXA_Y := 190.0
const DIP_LIDER_FAIXA_A := 2.0
const DIP_LIDER_NOME_Y := 197.0
const DIP_LIDER_EMBLEMA := 13.0
const DIP_LIDER_NOME_X := 27.0
const DIP_LIDER_ALTURA := 226.0
# O PNG do retrato é 512x512 com o busto inteiro dentro do papel: a placa mostra a folha toda.
# O recorte de 86 por cento que existia aqui cortava o queixo nas dezesseis placas, e o defeito
# aparecia em 168 px: coroa no topo, queixo fora do quadro. Quem enquadra agora é o PNG.

# Tela de escolhas: uma lista genérica de uma coluna, alimentada por dicionário, usada pelas
# políticas sociais e pelas doutrinas. 960 de largura é o miolo que cabe em 1600 com 320 de
# cada lado; a altura sai da tela em _tela_das_escolhas, como o cartão de tecnologia faz.
const ESC_X := 320.0
const ESC_Y := 70.0
const ESC_LARGURA := 960.0
const ESC_MARGEM := T.MARGEM_CARTAO
# Teto da altura do cartão: em 1600x900 sobram 900 - 70 - 16 = 814 para o pé, então vale o teto.
# Em quadro lógico mais baixo a função encolhe o cartão e a lista passa a rolar.
const ESC_ALTURA := 780.0

var _lbl_turno: Label
# A placa de "quem está jogando" (ressalva 4 do dono). Fica no centro de baixo, aparece só
# enquanto o turno está sendo processado e some quando a vez volta para o jogador.
var _caixa_da_vez: Control
var _lbl_da_vez: Label
var _faixa_da_vez: Panel
# O teto de turnos da partida, escrito miúdo ao lado do número. Sem ele a placa dizia "1" e
# nenhum lugar da tela dizia que a partida termina: quem joga não sabia contra o que corre.
var _lbl_turno_limite: Label
var _lbl_ouro: Label
var _lbl_ciencia: Label
var _lbl_cultura: Label
var _lbl_era: Label
# Os cinco números do topo na ordem em que aparecem, para a barra os posicionar em fluxo.
var _recursos: Array[Label] = []
# Cada número do topo é um grupo, não uma frase: glifo, legenda e valor. A legenda é o que
# nomeia ("OURO") e o valor é o que muda a cada turno ("20"). Enquanto os dois eram o mesmo
# texto ("Ouro  20   (+6)") a barra não tinha hierarquia nenhuma: tudo no mesmo corpo, tudo
# na mesma tinta, cinco frases correndo para a direita.
var _grupos: Array[Dictionary] = []
# Legenda e valor do turno, que fica numa placa própria à esquerda da barra.
var _lbl_turno_legenda: Label
# Fichas do turno: uma por povo, com o glifo de bandeira, o nome e o que ele fez no último
# avanço. Quem manda no conteúdo é atualizar(), e quem manda no lugar é _reflow_da_barra().
var _fichas: Array[Dictionary] = []
# Último retrato da partida que escreveu as fichas. Serve para o F1 devolver a fita com o
# conteúdo do turno corrente quando a legenda fecha, sem esperar o próximo atualizar.
var _ultimo_jogo = null
var _lbl_pesq_rotulo: Label
var _lbl_pesq_nome: Label
var _lbl_pesq_valor: Label
var _barra_pesquisa: Panel
# Trilho do medidor: só existe quando há pesquisa em andamento. Sem escolha, um trilho vazio
# de 328 px não mede nada e ainda lê como régua solta embaixo do texto.
var _trilho_pesquisa: Panel
# Botão do cartão: abre a tela onde o jogador escolhe o que pesquisar.
var _btn_pesquisa: Button
var _cartao_unidade: Panel
var _lbl_unid_nome: Label
var _lbl_unid_vida: Label
var _trilho_unidade: Panel
var _barra_unidade: Panel
var _lbl_unid_detalhe: Label
var _btn_fundar: Button
# Atacar é a primeira ação de classe do cartão (docs/estudio/38, seção 1.2). Ele nasce
# junto com a unidade que tem força, desabilitado e com o motivo escrito quando não há alvo.
var _btn_atacar: Button
# Parar a rota agendada só aparece quando existe rota: sem ela o botão não teria o que parar.
var _btn_parar: Button
# Linha de ajuda do cartão: é ela que diz o motivo do botão apagado e a frase do estado vazio.
var _lbl_unid_ajuda: Label
var _btn_turno: Button
# O minimapa mora no HUD e o main alimenta: configurar(jogo), atualizar() por quadro e
# definir_vista() com o retângulo que a câmera enxerga.
var minimapa
var _turno_armado := false
# Unidades do jogador ainda com movimento, guardadas para o rótulo de repouso voltar certo
# depois de um "Virar mesmo?" cancelado.
var _pendentes := 0
var _pilha_avisos: VBoxContainer
# A coluna que segura os cartões e o contador «+N» embaixo deles. É ela que anda pela tela e
# que some com o menu; os cartões ficam numa caixa dentro dela para a contagem de cartões na
# tela continuar sendo `_pilha_avisos.get_child_count()`.
var _coluna_avisos: VBoxContainer
# Memória do aviso do topo: o mesmo texto repetido não vira cartão novo, ele reescreve o
# cartão que já está lá com a contagem. Sem isso, apertar B quatro vezes sem cidade livre
# enfileirava quatro cartões iguais e comia um terço da tela.
var _aviso_repetido: String = ""
var _aviso_repeticoes: int = 0
var _aviso_cartao: PanelContainer = null
var _aviso_rotulo: Label = null
# A fila dos avisos que nao couberam na tela. Cada item e um dicionario com texto, cor e casa,
# e sai daqui para a coluna na ordem em que chegou. Fila, e nao pilha: aviso do turno e noticia,
# e noticia nao se descarta por idade sem avisar.
var _fila_avisos: Array[Dictionary] = []
# O «+N» embaixo da coluna. Fica fora da pilha para a pilha continuar contando so cartoes.
var _lbl_mais_avisos: Label = null
# Segundos que uma nota fica na tela antes de sair sozinha. Variavel, e nao const, para a prova
# poder encurtar o relogio em vez de esperar o tempo de leitura de verdade.
var segundos_do_aviso: float = 10.0
# Fundo da barra superior: guardado para as provas de encaixe medirem a dica contra ele.
var _barra_topo: Panel
var _lbl_dica: Label

var _cartao_previa: Control
# Qual cartão do momento está na tela: "unidade", "previa", "cidade", "casa" ou vazio. A
# fatia 2 da nota 96 promete um cartão por vez, e esta é a resposta que a prova e o main leem
# em vez de adivinhar por visibilidade de nó.
var _cartao_ativo: String = ""
# A prévia do ataque não é um segundo cartão: é uma faixa interna do cartão da unidade, entre o
# detalhe e a grade de ações. Este sinalizador lembra se a faixa estava na tela, para ela voltar
# junto com o cartão quando um painel de leitura (cidade, casa) fechar.
var _previa_aberta: bool = false
var _lbl_prev_alvo: Label
var _lbl_prev_volta: Label
var _lbl_prev_mata: Label
var _lbl_prev_custo: Label
var _lbl_prev_motivo: Label

var _painel_fim: Panel
var _lbl_fim_titulo: Label
var _lbl_fim_motivo: Label
var _btn_nova_partida: Button

# Cartão do canto inferior esquerdo: tutorial em andamento ou resumo da vitória.
var _painel_prog: Panel
var _lbl_prog_titulo: Label
var _lbl_prog_texto: Label
var _lbl_prog_rodape: Label
var _prog_modo := ""
var _prog_escondido := false
# Aba própria do caminho da vitória (item 8 do doc 100): o cartão nasce fechado, como o dono
# pediu, e só abre por esta aba. O estado fica aqui, e não na cena, porque é o HUD que decide
# o que o canto mostra.
var _vitoria_aberta := false
var _aba_vitoria: Button

# Menu da partida.
var _painel_menu: Panel
var _btn_menu_carregar: Button
var _btn_menu_salvar: Button
var _botoes_menu: Array[Button] = []
# Opções do menu da partida: a tela de Configurações, de tela inteira, sobre a mesma cortina.
# Nasce escondida e é o item "Configurações" que abre. O estado dos ajustes não mora aqui: mora
# no objeto config que o main cria e entrega em definir_config().
var _tela_config
# O objeto de configurações, criado pelo main e entregue em definir_config(). O HUD lê e
# escreve nele; quem grava e aplica é o main.
var config = null
# A camada que segura o HUD inteiro (barra, avisos, cartões, botão de turno). Ela some quando o
# menu abre, para a cortina não deixar o HUD escrito por baixo.
var _raiz_do_hud: Control

# Legenda de teclas da barra: nasce escondida e o F1 alterna. O rótulo continua criado e
# medido mesmo escondido, porque é dele que saem as provas geométricas da dica.
var legenda_aberta := false
# O cartão dos atalhos que o F1 abre (ressalva 1 do dono): a cortina que escurece o mapa, o
# cartão em si e a lista das linhas na ordem em que foram desenhadas.
var _capa_atalhos: Control
var _cartao_atalhos: Panel
var _linhas_atalhos: Array = []
# Fatia 5: o campo de busca do F1, o contador, o aviso de busca vazia, os cabeçalhos de grupo
# (que somem no modo busca), a lista inteira sem filtro e o rótulo do canto ("F1 ou Esc fecha").
var _busca_atalhos: LineEdit
var _lbl_atalhos_conta: Label
var _lbl_atalhos_vazio: Label
var _lbl_atalhos_fecha: Label
var _cabecalhos_atalhos: Array = []
var _atalhos_lista: Array = []
var _atalhos_com_busca := false

# Tela de partida nova (T17). A capa é um CanvasLayer com número de camada maior que o do
# HUD: é isso que impede o jogo de aparecer (e de receber clique) atrás das escolhas.
var _capa_pn: CanvasLayer
var _painel_pn: Panel
# O Control da tela nova. O HUD não guarda cópia das escolhas: tamanho, semente, nação,
# líder e adversárias são lidos do próprio Control, que é a única fonte de verdade.
var _escolha_pn

var _painel_cidade: Panel
var _lbl_cid_nome: Label
var _lbl_cid_info: Label
var _lbl_cid_fila_rotulo: Label
var _lbl_cid_fila_nome: Label
var _lbl_cid_fila_turnos: Label
var _trilho_cidade: Panel
var _barra_cidade: Panel
var _lbl_cid_fila_progresso: Label
var _lbl_cid_dica_fila: Label
var _lbl_cid_vazio: Label
var _lista_cidade: VBoxContainer
# Rolo da lista de construções: a captura rola até os itens travados, que ficam no fim.
var _rolo_cidade: ScrollContainer
var _btn_cancelar_fila: Button
# Cancelar a fila é a única ação do painel que joga produção fora para sempre, então ela
# pede dois cliques: o primeiro arma o botão, escreve o que se perde ("Cancela 12 de 20") e
# esconde o Renomear, que não tem nada a ver com o que está acontecendo. O segundo cancela.
var _cancelar_armado := false
# Números do item em produção no momento do desenho: o rótulo armado os repete sem pedir
# nada novo à simulação.
var _cancelar_custo := 0
var _cancelar_progresso := 0
var _cidade_id := -1
# Nome que o painel está mostrando: é ele que o campo de renomear abre preenchido e é ele
# que volta ao título quando o renomeio é cancelado.
var _nome_cidade := ""
var _unidade_em_exibicao := -1
# Renomeio em andamento no painel da cidade: o campo e os dois botões tomam o rodapé e a
# linha de informação vira a linha que explica a recusa.
var _btn_renomear: Button
var _campo_nome: LineEdit
var _btn_salvar_nome: Button
var _btn_cancelar_nome: Button
var _lbl_cid_aviso: Label
var _btn_fechar_rodape: Button
var _renomeando := false
# Nome de cada linha da lista de produção: a resposta do clique indisponível usa ele.
var _nomes_opcoes := {}
# Blocos da lista de produção fechados pelo jogador, na ordem de GRUPOS_DA_LISTA. O estado
# mora aqui e não nos nós porque o painel refaz a lista a cada ordem: fechar EDIFÍCIOS e
# produzir uma unidade não pode reabrir o bloco. Também é o estado que sobrevive a trocar de
# cidade, que é o que o jogador espera de uma preferência de leitura. Três blocos: unidades,
# edifícios e maravilhas.
var _blocos_fechados: Array[bool] = [false, false, false]
# Último detalhe desenhado: o cabeçalho, ao ser clicado, precisa refazer a própria lista sem
# esperar o próximo turno, e o painel não guarda o detalhe em nenhum outro lugar.
var _ultimo_detalhe := {}
var _ultimo_rival := false

var _painel_casa: Panel
var _lbl_casa_titulo: Label
var _lbl_casa_terreno: Label
var _lbl_casa_dono: Label
var _lbl_casa_renda: Array[Label] = []
var _lbl_casa_motivo: Label
var _btn_comprar_casa: Button
var _btn_casa_fechar: Button
var _casa_em_exibicao := Vector2i(-1, -1)
var _casa_cidade := -1

var _painel_tec: Panel
var _cartao_tec: Panel
var _corpo_tec: Control
# A linha que fecha o corpo do cartão de tecnologia, logo acima do rodapé: ela anda junto com o
# pé do cartão quando a tela encurta, por isso fica guardada em vez de nascer anônima.
var _divisor_tec: Panel
# A janela de rolagem do grafo: com 8 eras o grafo mede 2270 px e a faixa do cartão mostra 1440,
# então o que passa da vista rola para o lado. Na vertical ela só rola em tela larga, onde o
# cartão encolhe e a faixa fica mais baixa que os 598 px da era mais alta.
var _rolo_tec: ScrollContainer
# O grafo da tela de tecnologia: um Control que desenha a árvore e guarda os nós.
var _fluxo_tec: Control
# O último estado da simulação que chegou em atualizar(). A tela de tecnologia precisa do
# "requer" de cada nó para desenhar as linhas, e o dicionário de tecnologias da simulação é
# a única fonte desse dado: a tela lê o mesmo objeto em vez de abrir o arquivo por conta.
var _jogo = null
var _lbl_tec_titulo: Label
var _lbl_tec_status: Label
var _lbl_tec_aviso: Label
var _lbl_tec_teclas: Label
var _lbl_tec_rodape: Label
var _btn_tec_fechar: Button
# O botão de cancelar só existe no rodapé quando há pesquisa em andamento: sem pesquisa não há
# o que cancelar, e um botão morto na tela ensina o jogador a clicar no que não faz nada.
var _btn_tec_cancelar: Button
var _botoes_tec := {}
var _estados_tec := {}
# O que cada nó desenha e se ele pode virar ordem: a prova lê daqui o que a tela oferece.
var _detalhes_tec := {}
var _nomes_tec := {}
var _escolhiveis_tec := {}
var captura := false
var _tec_aberto := false
var _tec_eras_desenhadas := 0

var _painel_dip: Panel
var _cartao_dip: Panel
var _corpo_dip_motivos: Control
var _linhas_dos_motivos := 1
var _lbl_dip_titulo: Label
var _lbl_dip_nome: Label
var _lbl_dip_lider: Label
# O número da opinião, o "/100" ao lado dele e a palavra da faixa à direita são três
# rótulos porque são três tamanhos e três cores. A frase inteira que a cena lê sai de
# texto_da_opiniao(), montada dos mesmos dois valores que a tela desenhou.
var _lbl_dip_nota: Label
var _lbl_dip_nota_de: Label
var _lbl_dip_faixa: Label
var _opiniao_dip := 50
var _faixa_dip := ""
# A guerra é o que decide o rosto da placa antes da faixa: um líder em guerra com você aparece
# de raiva mesmo com a opinião ainda em 20, que é o valor que a declaração deixa.
var _guerra_dip := false
var _trilho_dip: Panel
var _barra_dip: Panel
# Os três títulos do dossiê falam do líder em terceira pessoa, então o texto deles depende do
# gênero do personagem: "POR QUE ELE PENSA ISSO" na Roma e "POR QUE ELA PENSA ISSO" no Egito.
# Nascem no masculino, que é o padrão do dado antigo, e são reescritos a cada abertura.
var _lbl_dip_opiniao: Label
var _lbl_dip_motivos: Label
var _lbl_dip_pede: Label
var _lbl_dip_promessa: Label
var _lbl_dip_promessa_rotulo: Label
var _lbl_dip_promessa_texto: Label
var _lbl_dip_tratado_rotulo: Label
var _lbl_dip_tratado: Label
var _lbl_dip_segredo: Label
var _lbl_dip_aviso: Label
var _separador_dip: Panel
var _btn_dip_fechar: Button
var _placa_dip: Panel
# A placa do líder: papel, retrato, faixa e nome do povo. `_lider_dip` guarda a identidade
# que veio junto da visão de diplomacia, para a prova de tela responder o que está desenhado
# sem perguntar de novo à simulação.
var _cartao_do_lider: Panel
var _tela_do_lider: Control
var _faixa_do_lider: Panel
var _lbl_do_lider: Label
var _lider_dip := {}
# A placa do jogador é o espelho da outra, do lado direito do dossiê: mesmo papel, mesma
# medida, mesmo retrato. O dossiê mostrava a cara de quem fala com você e deixava a sua de
# fora, então a conversa era entre duas pessoas com uma foto só. `_lider_eu` guarda a
# identidade que veio junto da visão, do mesmo jeito que `_lider_dip`.
var _cartao_do_jogador: Panel
var _tela_do_jogador: Control
var _faixa_do_jogador: Panel
var _lbl_do_jogador: Label
var _lider_eu := {}
# Linha de cada ação: o layout precisa esconder e reposicionar a linha inteira, não só o
# botão, para a placa encolher junto com o que saiu.
var _linhas_dip := {}
var _botoes_dip := {}
var _custos_dip := {}
var _motivos_dip := {}
var _estados_dip := {}
var _motivos_dip_texto: Array[String] = []
var _dip_aberto := false

# Tela de escolhas em lista: as políticas sociais e as doutrinas abrem o mesmo desenho, e o
# conteúdo chega no dicionário de abrir_escolhas. `_botoes_esc` guarda só os itens, na ordem em
# que aparecem, porque é essa lista que diz o que a tela oferece; o botão do pé não entra nela.
var _painel_esc: Panel
var _cartao_esc: Panel
var _lbl_esc_titulo: Label
var _lbl_esc_resumo: Label
var _lbl_esc_saldo: Label
var _lbl_esc_rodape: Label
var _btn_esc_fechar: Button
var _rolo_esc: ScrollContainer
var _lista_esc: VBoxContainer
var _botoes_esc: Array = []
var _modo_esc := ""
var _dados_esc: Dictionary = {}


# Coluna de avisos: 360 de largura, 16 px de margem da borda direita e topo em 72, a mesma faixa
# do painel da cidade e do cartão de pesquisa.
const AVISOS_LARGURA := 360.0
const AVISOS_ALTURA := 300.0
const AVISOS_Y := 72.0


# Medidas do cartão da unidade, tiradas dos tokens: a linha de ações reflui quando um
# botão some, então a altura do cartão muda com ela e nada pode ser pixel solto por botão.
# Cartão único de 360 px no canto inferior direito (nota 96, seção 4). A largura é a mesma
# da coluna de avisos e do painel da cidade, então a borda direita da tela fecha uma coluna
# só; o botão do turno e o minimapa passaram para o canto esquerdo para o cartão ficar
# realmente no canto, com o pé na margem de 16, em qualquer altura de tela.
const UNIDADE_LARGURA := 360.0
const UNIDADE_X := LARGURA - UNIDADE_LARGURA - T.MARGEM_TELA
const UNIDADE_INTERNA := UNIDADE_LARGURA - 2.0 * T.MARGEM_CARTAO
# A fileira passou a ser uma grade de três colunas quando cada tipo de unidade ganhou as ações
# dele: cinco ações (batedor) cabem em duas fileiras de três, sem botão cortado nem cartão
# mais largo que a coluna do mapa.
const UNIDADE_COLUNAS_DA_ACAO := 3
const UNIDADE_LARGURA_DA_GRADE := (UNIDADE_INTERNA - 2.0 * float(T.ESPACO_2)) / 3.0
const UNIDADE_ALTURA_DA_ACAO := T.ALTURA_ACAO_PADRAO
# Passo vertical da grade: a fileira de baixo começa uma altura de botão mais o respiro abaixo
# da de cima, e a ajuda (e o cartão) nascem depois da última fileira que a unidade tem.
const UNIDADE_PASSO_DA_FILEIRA := T.ALTURA_ACAO_PADRAO + T.ESPACO_2
# A prévia de combate mora dentro do mesmo cartão, entre o detalhe e a grade de ações: o
# número que decide o ataque fica na mesma peça visual dos botões que o aplicam, sem um
# segundo cartão ao lado. O cartão cresce para cima, e os botões continuam visíveis e
# clicáveis enquanto a prévia está aberta.
const UNIDADE_PREVIA_Y := 80.0
const UNIDADE_PREVIA_ALTURA := 88.0
const UNIDADE_PREVIA_VAO := 12.0
const UNIDADE_Y_DAS_ACOES := 78.0
const UNIDADE_Y_DA_AJUDA := UNIDADE_Y_DAS_ACOES + UNIDADE_PASSO_DA_FILEIRA
const UNIDADE_ALTURA_DA_AJUDA := 20.0
const UNIDADE_ALTURA := UNIDADE_Y_DA_AJUDA + UNIDADE_ALTURA_DA_AJUDA + T.ESPACO_2
# O pé fica na margem de baixo, e o topo sobe quando a prévia entra: os botões continuam no
# mesmo lugar e o cartão cresce para cima, então a prévia não empurra nem cobre a grade.
const UNIDADE_Y := ALTURA - T.MARGEM_TELA - UNIDADE_ALTURA
# A placa da promoção para em cima do cartão da unidade, na mesma coluna de 360 px: 250 deixa a
# lista inteira (até duas opções e o Fechar) acima do topo do cartão, que cresce para cima.
# Ela é aberta pelo botão Promover e fica logo acima de quem a abriu, não no canto oposto.
# A posição vertical é calculada em _abrir_promocao(); o y fixo é só o valor de nascimento.
const PROMOCAO_X := UNIDADE_X
const PROMOCAO_Y := 250.0
const PROMOCAO_LARGURA := UNIDADE_LARGURA
const PROMOCAO_INTERNA := PROMOCAO_LARGURA - 2.0 * float(T.MARGEM_CARTAO)
const PROMOCAO_ALTURA_MINIMA := 74.0

# Medida única do botão que fecha tela: 128 x 36, o mesmo tamanho e o mesmo canto nas quatro
# telas (cidade, casa, tecnologia, diplomacia), com a tecla escrita no rótulo.
const LARGURA_DO_FECHAR := 8.0 * T.ESPACO_4
const ALTURA_DO_FECHAR := T.ALTURA_ACAO_PADRAO
# O botão de cancelar a pesquisa fica no rodapé do cartão de tecnologia, à esquerda da dica, que
# começa em 312: com 176 px ele termina em 200 e sobra folga até a dica. O texto é mais longo que
# o do fechar, então ele é mais largo, e é o único botão do rodapé que só aparece às vezes.
const LARGURA_DO_CANCELAR := 11.0 * T.ESPACO_4

# Veredito da unidade de agora, calculado na hora a partir do modelo: a linha de ações só
# desenha o que já foi julgado. O que é condição de classe (unidade sem força não ataca,
# civil não funda) não vira botão apagado: vira frase neutra na ajuda.
var _unidade_tem_rota := false
var _unidade_pode_atacar := false
var _unidade_motivo_do_ataque := ""
var _unidade_alvo_do_ataque := Vector2i(-1, -1)
var _unidade_pode_fundar := false
var _unidade_motivo_do_fundar := ""
var _unidade_pode_melhorar := false
var _unidade_motivo_da_melhoria := ""
# Melhoria que o cartão do trabalhador oferece, como {"id", "nome", "turnos"}: é dela que a
# cena tira o id da obra, então a tela e a simulação não podem ter opiniões diferentes.
var _unidade_melhoria := {}
var _unidade_ataca := false
var _unidade_funda := false
var _unidade_classe := ""
# Tipo da unidade em exibição: a nota da ajuda é do tipo, não da classe.
var _unidade_tipo := ""
# A fileira do cartão é a lista que veio da tabela de ações, com o veredito de cada uma já
# julgado pela simulação. A tela não recalcula nada: mostra a lista e apaga o que está recusado.
var _acoes_da_unidade: Array = []
var _btn_melhorar: Button
var _btn_explorar: Button
var _btn_fortificar: Button
var _btn_promover: Button
var _btn_dormir: Button
var _btn_desbandar: Button
var _faixa_unidade: Panel
var _faixa_promocao: Panel
# Lista de promoção aberta: o cartão pede, esta placa desenha as opções livres que vieram no
# retrato da unidade. Ela é separada do cartão porque escolher promoção é uma decisão, não um
# botão de postura, e a lista pode ter duas linhas de texto.
var _painel_promocao: Panel
var _lbl_promocao_titulo: Label
var _botoes_da_promocao: Array = []
var _promocao_do_cartao: Dictionary = {}


# ------------------------------------------------------------------ atalhos (F1)
#
# A legenda morava em duas linhas dentro da fita, com fonte que encolhia até 12 px para caber:
# é o que o dono leu como "muito verboso e muita informação condensada" na ressalva 1. O F1
# passou a abrir um cartão de leitura com a mesma lista em duas colunas, tecla e frase. A fita
# não escreve mais atalho nenhum no estado normal. O texto corrido continua montado em
# `_lbl_dica`, escondido, porque é dele que saem as medidas geométricas da barra.
#
# São vinte e sete atalhos e não os treze da legenda antiga: os que moram em botão (B, C, N,
# A) também entram, porque aqui há espaço para dizer o que cada um faz. A ordem é a do uso, não
# a do alfabeto: primeiro o que se faz no mapa e na unidade, depois o que abre tela.
#
# Frente 12 do doc 100: as setas e o WASD voltaram a mover a câmera, e entram no cartão como
# dois atalhos de mapa. A linha do WASD diz que A e D só movem a câmera quando ficam seguradas:
# um toque curto de A ataca e de D abre a diplomacia, porque essas teclas já eram comando.
# Sem essa linha o cartão esconderia um gesto que o jogador não descobre sozinho.
#
# Fatia 5 do doc 96: do trigésimo primeiro atalho em diante o mesmo cartão ganha campo de busca,
# contador e uma terceira coluna. Com os 27 de hoje ele não mostra campo nem busca; o estado de
# busca existe para quando a lista crescer e a prova o mede com uma lista de 36.
const ATALHOS_DE_MAPA := [
	{"tecla": "Meio", "acao": "Arrasta o mapa"},
	{"tecla": "Direito", "acao": "Move a unidade para a casa"},
	{"tecla": "Setas", "acao": "Move a câmera"},
	{"tecla": "WASD", "acao": "Move a câmera (A/D)"},
	{"tecla": "G", "acao": "Grade de leitura do mapa"},
	{"tecla": "A", "acao": "Ataca o alvo do cartão"},
	{"tecla": "P", "acao": "Para a rota da unidade"},
	{"tecla": "E", "acao": "Explora"},
	{"tecla": "F", "acao": "Fortifica"},
	{"tecla": "Z", "acao": "Dorme até acordar"},
	{"tecla": "V", "acao": "Promoção da unidade"},
	{"tecla": "M", "acao": "Melhoria do trabalhador"},
	{"tecla": "X", "acao": "Desbanda a unidade"},
	{"tecla": "I", "acao": "Painel da casa"},
	{"tecla": "B", "acao": "Funda cidade"},
	{"tecla": "C", "acao": "Abre a cidade"},
]

const ATALHOS_DE_TELA := [
	{"tecla": "T", "acao": "Tecnologia"},
	{"tecla": "D", "acao": "Diplomacia"},
	{"tecla": "K", "acao": "Grandes pessoas"},
	{"tecla": "N", "acao": "Próximo turno"},
	{"tecla": "F2", "acao": "Renomeia a cidade"},
	{"tecla": "F5", "acao": "Salva a partida"},
	{"tecla": "F9", "acao": "Carrega a partida"},
	{"tecla": "F10", "acao": "Menu inicial"},
	{"tecla": "R", "acao": "Recomeça"},
	{"tecla": "Esc", "acao": "Fecha o painel aberto"},
	{"tecla": "F1", "acao": "Abre e fecha os atalhos"},
]

const ATALHOS_LARGURA := 672.0
const ATALHOS_ALTURA := 420.0
const ATALHOS_COLUNA := 300.0
const ATALHOS_TECLA := 62.0
const ATALHOS_LINHA := 22.0
const ATALHOS_TOPO := 86.0

# A busca: o cartão ganha campo e contador quando a lista passa de trinta atalhos. Com a busca o
# cartão alarga para três colunas e perde os dois cabeçalhos de grupo, porque o filtro mistura
# mapa e tela numa lista só. O limite de 30 é o combinado da fatia 5, não um número medido: hoje
# são 27, e é por isso que a prova monta uma lista de 36 para medir o estado dormente.
const ATALHOS_SEM_BUSCA := 30
const ATALHOS_COLUNAS_COM_BUSCA := 3
const ATALHOS_LARGURA_COM_BUSCA := 980.0
const ATALHOS_BUSCA_Y := 52.0
const ATALHOS_BUSCA_ALTURA := 30.0
const ATALHOS_TOPO_COM_BUSCA := 118.0
const ATALHOS_BUSCA_VAO := 128.0

# Para a busca não depender de acento nem de caixa: "promocao" acha "Promoção da unidade".
const LETRAS_SEM_ACENTO := {
	"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a",
	"é": "e", "è": "e", "ê": "e", "ë": "e",
	"í": "i", "ì": "i", "î": "i", "ï": "i",
	"ó": "o", "ò": "o", "ô": "o", "õ": "o", "ö": "o",
	"ú": "u", "ù": "u", "û": "u", "ü": "u", "ç": "c",
}


# Famílias do resumo de ocultos da lista de produção: chave interna, singular e plural. O
# número vem na frente, então o rótulo precisa concordar com ele ("3 sem costa", "1 já
# construído"). Um rótulo sem plural é invariável e repete o singular.
const GRUPOS_DE_BLOQUEIO := {
	"tecnologia": ["sem tecnologia", "sem tecnologia"],
	"construido": ["já construído", "já construídos"],
	"costa": ["sem costa", "sem costa"],
	"casa": ["sem casa livre", "sem casa livre"],
}


# Cabeçalho de cada bloco da lista de produção, na ordem em que os blocos aparecem. Maravilha
# é assunto próprio e vem depois dos edifícios: entre vinte edifícios a obra sumia, e a obra
# que a cidade ergue uma vez no mundo inteiro não se procura no meio de um muro de granjas.
const GRUPOS_DA_LISTA := ["UNIDADES", "EDIFÍCIOS", "MARAVILHAS"]
# Altura da faixa clicável do cabeçalho. 32 px é o alvo mínimo que o teste de acessibilidade
# do projeto exige (teste_acessibilidade.gd), e a faixa inteira é o alvo: não é o rótulo que
# se clica, é a linha do bloco.
const ALTURA_DO_CABECALHO := 32.0


# A tela lógica do viewport, medida agora: é o que a barra, as cortinas e os painéis de borda
# têm de acompanhar. Com a queda para a base quando não há viewport (HUD montado fora da árvore,
# como as provas que só desenham e medem) toda conta daqui para baixo dá o mesmo resultado de
# antes em 1600x900.
func largura_da_tela() -> float:
	var tela := _tela_logica()
	return tela.x if tela.x > 0.0 else LARGURA


func altura_da_tela() -> float:
	var tela := _tela_logica()
	return tela.y if tela.y > 0.0 else ALTURA


func _tela_logica() -> Vector2:
	var vp := get_viewport()
	if vp == null:
		return Vector2.ZERO
	return vp.get_visible_rect().size


# Ancorar em vez de fixar x: o controle passa a seguir a borda da tela quando o jogador
# redimensiona a janela, e na base 1600x900 cai no mesmo pixel em que o número fixo caía.
func _ancorar_a_direita(c: Control, margem: float) -> void:
	var largura := c.size.x
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.offset_left = -largura - margem
	c.offset_right = -margem


func _ancorar_a_esquerda_e_embaixo(c: Control, margem: float) -> void:
	var altura := c.size.y
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_top = -altura - margem
	c.offset_bottom = -margem


func _ancorar_ao_centro_horizontal(c: Control) -> void:
	var largura := c.size.x
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.offset_left = -largura * 0.5
	c.offset_right = largura * 0.5


func _ancorar_ao_centro(c: Control) -> void:
	var altura := c.size.y
	_ancorar_ao_centro_horizontal(c)
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_top = -altura * 0.5
	c.offset_bottom = altura * 0.5


# ------------------------------------------------------------------ montagem

func _barra_superior(raiz: Control) -> void:
	var barra := _painel(FUNDO, 0.0, 0.0, largura_da_tela(), BARRA_ALTURA, 0, T.SEM_BORDA)
	# A fita tem a borda de baixo marcada e nada nas outras três: é essa linha de 1 px que
	# separa o HUD do mapa. Antes a barra tinha contorno nos quatro lados, então ela flutuava
	# como uma caixa em vez de encostar no topo da tela.
	var fita := StyleBoxFlat.new()
	fita.bg_color = FUNDO
	fita.border_color = _tinta_com_alfa(T.TINTA_FRACA_DO_TOPO, 0.28)
	fita.border_width_bottom = 1
	barra.add_theme_stylebox_override("panel", fita)
	# A barra cobre a largura inteira, e não os 1600 da base: em 3166x1323 a largura lógica é
	# 2153, e a barra de 1600 deixava 553 unidades de mapa sem barra em cima, com o resumo do
	# adversário parado no meio da tela em vez de no canto.
	barra.anchor_right = 1.0
	barra.offset_right = 0.0
	raiz.add_child(barra)
	_barra_topo = barra

	# Placa do turno: um degrau de fundo acima da fita e uma borda só à direita. O turno vale
	# para todo mundo; os quatro números ao lado são do jogador. A placa diz essa diferença
	# sem gastar uma palavra, e é o primeiro lugar da tela onde o olho pousa.
	var placa := _painel(FUNDO.lightened(0.09), 0.0, 0.0, BARRA_PLACA, BARRA_ALTURA, 0, T.SEM_BORDA)
	var placa_fundo := StyleBoxFlat.new()
	placa_fundo.bg_color = FUNDO.lightened(0.09)
	placa_fundo.border_color = _tinta_com_alfa(T.TINTA_FRACA_DO_TOPO, 0.28)
	placa_fundo.border_width_right = 1
	placa.add_theme_stylebox_override("panel", placa_fundo)
	barra.add_child(placa)

	_lbl_turno_legenda = _rotulo("TURNO", T.TEXTO_1, T.TINTA_FRACA_DO_TOPO)
	_lbl_turno_legenda.position = Vector2(T.MARGEM_CARTAO, 5.0)
	placa.add_child(_lbl_turno_legenda)

	# O número do turno é o único texto em serifa da barra (o tema escolhe Source Serif 4 a
	# partir de TEXTO_TITULO). Ele marca o pulso da partida, e a serifa diz "documento" onde
	# os outros quatro números dizem "medidor".
	_lbl_turno = _rotulo("1", T.TEXTO_5, T.TINTA_DO_TOPO)
	_lbl_turno.position = Vector2(T.MARGEM_CARTAO, 18.0)
	placa.add_child(_lbl_turno)

	# O teto da partida na mesma placa, no pé da linha do número e em tinta fraca: o número
	# grande é o turno de agora, e o teto é a régua contra a qual ele corre. A posição x sai da
	# largura medida do próprio número, senão "9 /300" encostava e "120 /300" vazava da placa.
	_lbl_turno_limite = _rotulo("", T.TEXTO_1, T.TINTA_FRACA_DO_TOPO)
	_lbl_turno_limite.position = Vector2(T.MARGEM_CARTAO, 33.0)
	placa.add_child(_lbl_turno_limite)

	# A era fica entre a placa do turno e o primeiro número, em caixa alta pequena: ela é o
	# nome do período em que a partida está, e muda uma vez a cada tantos turnos. Antes o
	# jogador só descobria a era na tela de tecnologia; na faixa ela responde "em que época eu
	# estou" sem clique, e não gasta um grupo de número porque não tem conta a fazer.
	_lbl_era = _rotulo("", T.TEXTO_1, T.TINTA_FRACA_DO_TOPO)
	_lbl_era.mouse_filter = Control.MOUSE_FILTER_PASS
	_lbl_era.position = Vector2(BARRA_PLACA + float(T.ESPACO_3), 21.0)
	barra.add_child(_lbl_era)

	# Os números da faixa ficam em fluxo, não em x fixo: cada um é um grupo de três peças
	# (glifo, valor, extra) e a largura do grupo é a do par valor + extra, medida na fonte do
	# tema. O valor do ouro cresce quando ele vira dívida e, com x fixo, passava por baixo da
	# ciência. O que muda de tamanho agora é o grupo, não o texto solto.
	#
	# Quatro números, e só os que o jogador confere a cada turno: ouro, ciência, cultura e
	# felicidade. Cidades e pesquisa saíram da faixa na fatia 1 do rework: cidade é consulta
	# (o cartão da cidade diz tudo) e pesquisa tem cartão próprio, com nome, fração e trilho.
	# Repetir aqui era o mesmo número em dois níveis, que é o que a regra da HUD proíbe.
	var especificacoes := [
		{"glifo": "moeda", "dica": DICA_DO_OURO,
			"tinta": T.OURO_DO_TOPO},
		{"glifo": "ciencia", "dica": "Ciência que entra por turno",
			"tinta": T.CIENCIA_DO_TOPO},
		{"glifo": "cultura", "dica": "Cultura e o andamento da corrida cultural",
			"tinta": T.CULTURA_DO_TOPO},
		{"glifo": "felicidade",
			"dica": "Felicidade do império: abaixo de zero a cidade para de crescer",
			"tinta": T.FELICIDADE_DO_TOPO},
	]
	_grupos.clear()
	_recursos = []
	for espec in especificacoes:
		var icone := ICONES.novo(String(espec["glifo"]), BARRA_ICONE, espec["tinta"])
		barra.add_child(icone)
		var valor := _rotulo("0", T.TEXTO_4, espec["tinta"])
		valor.position.y = BARRA_VALOR_Y
		valor.tooltip_text = String(espec["dica"])
		# Dica so abre para quem recebe o ponteiro: _rotulo nasce com IGNORE, e aqui o
		# numero da faixa precisa do hover. PASS entrega a dica e deixa o clique seguir.
		valor.mouse_filter = Control.MOUSE_FILTER_PASS
		barra.add_child(valor)
		var extra := _rotulo("", T.TEXTO_1, T.TINTA_FRACA_DO_TOPO)
		extra.position.y = BARRA_EXTRA_Y
		extra.tooltip_text = String(espec["dica"])
		extra.mouse_filter = Control.MOUSE_FILTER_PASS
		barra.add_child(extra)
		# Régua entre grupos: 1 x 26 na tinta fraca. É o que faz quatro grupos parecerem
		# quatro colunas de um mesmo mostrador em vez de uma frase comprida.
		var risco := _painel(_tinta_com_alfa(T.TINTA_FRACA_DO_TOPO, 0.22),
			0.0, 15.0, 1.0, 26.0, 0, T.SEM_BORDA)
		risco.visible = false
		barra.add_child(risco)
		_grupos.append({"icone": icone, "valor": valor, "extra": extra,
			"risco": risco, "tinta": espec["tinta"]})
		_recursos.append(valor)
	# Os três atalhos de sempre continuam existindo: são eles que o resto da HUD lê para
	# pintar e para responder "quanto de cultura a barra mostra" (texto_da_cultura).
	_lbl_ouro = _grupos[0]["valor"]
	_lbl_ciencia = _grupos[1]["valor"]
	_lbl_cultura = _grupos[2]["valor"]

	# Canto direito da barra: só as fichas do turno. O resumo "1 cidade · 1 unidade" morava
	# aqui e, depois que cada povo ganhou ficha, ele virava uma legenda solta à esquerda da
	# ficha de quem nem era o dono da conta. O número não se perdeu: ele está na dica de cada
	# ficha (tooltip) e na tela de diplomacia, onde o assunto é o outro povo.
	_montar_fichas(barra)

	# Duas linhas porque a barra não comporta tudo numa. A dica anuncia o que não está
	# escrito em botão nenhum: B, C e N saíram daqui porque Fundar, Fechar e Próximo turno
	# já carregam a tecla no próprio rótulo, e repetir criava uma parede de atalhos que
	# ninguém lia. Ficam as doze teclas sem controle visível e os dois gestos de mouse.
	# O Esc é a exceção conhecida: o botão Fechar o escreve, mas a prova da cena (main.gd)
	# exige a promessa na dica, então ele fica até a cena abrir mão dela.
	#
	# A quebra é medida, não escolhida no olho: a linha 1 mede 476 px e a linha 2 mede 462 px
	# na Inter 13 do tema, contra os 502 px que sobram entre o último número e o resumo do
	# outro povo. A divisão antiga (6 itens e 7 itens) levava a segunda linha a 516 px, o
	# autowrap quebrava em três e a terceira saía do fundo da barra de 56 px.
	#
	# A dica nasce escondida: 150 caracteres no meio da barra em toda partida eram ruído, e
	# o dono pediu que o meio da barra pare de ser desenhado no estado normal. O rótulo
	# continua criado, com texto, tamanho e fonte medidos, porque é ele que sustenta as
	# provas de teclado (linhas_da_dica, largura_das_linhas_da_dica, retangulo_da_dica e
	# altura_minima_da_dica) e o F1 que a mostra. Quem liga e desliga é alternar_legenda().
	#
	# O Label impõe altura mínima de 33 px para duas linhas de fonte 13 em Inter (a linha mede
	# 16 px e o par mede 32), então 38 px de altura deixam 5 px de folga no fundo de 56 px, e a
	# dica começa em y 9: 9 + 33 = 42, com 14 px livres até a borda de baixo. A largura sai do
	# último número do topo até antes do resumo do outro povo, e cada linha tem de caber nela
	# sem quebrar: quem confere isso é a prova geométrica da dica.
	_lbl_dica = _rotulo("", T.TEXTO_LEGENDA, T.TINTA_FRACA_DO_TOPO)
	_lbl_dica.position = Vector2(DICA_X, 9.0)
	_lbl_dica.size = Vector2(520.0, 38.0)
	_lbl_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A dica nasce fora da tela e nunca volta a ela: desde a ressalva 1 ela é só a fonte medida
	# do resumo de duas linhas, e quem mostra os atalhos é o cartão do F1.
	_lbl_dica.visible = false
	barra.add_child(_lbl_dica)
	_reflow_da_barra()


# Monta as fichas do turno, todas escondidas: quem aparece e o que cada uma diz sai de
# _atualizar_fichas(), que só roda quando existe partida. A ficha é uma placa da cor da fita um
# degrau acima, com o filete de baixo marcando quem age agora, o glifo de bandeira do povo, o
# nome e o feito do último turno.
func _montar_fichas(barra: Control) -> void:
	_fichas.clear()
	for i in FICHAS_MAX:
		var placa := _painel(FUNDO.lightened(0.06), 0.0, FICHA_TOPO, FICHA_LARGURA_MINIMA,
			FICHA_ALTURA, 0, T.SEM_BORDA)
		placa.visible = false
		placa.mouse_filter = Control.MOUSE_FILTER_PASS
		barra.add_child(placa)
		# Régua de 1 px no pé da ficha: é ela que separa um povo do outro. Vai como peça própria
		# e não como borda da placa, porque o StyleBoxFlat tem uma cor de borda só, e o filete de
		# ouro de quem age não pode pintar a régua junto.
		var regua := _painel(_tinta_com_alfa(T.TINTA_FRACA_DO_TOPO, 0.28), 0.0, 0.0, 1.0,
			FICHA_ALTURA, 0, T.SEM_BORDA)
		regua.mouse_filter = Control.MOUSE_FILTER_IGNORE
		placa.add_child(regua)
		var glifo := ICONES.novo("povo", FICHA_GLIFO, T.TINTA_SECUNDARIA_DO_TOPO)
		glifo.position = Vector2(FICHA_MARGEM, roundf((FICHA_ALTURA - FICHA_GLIFO) * 0.5))
		glifo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		placa.add_child(glifo)
		var texto_x := FICHA_MARGEM + FICHA_GLIFO + FICHA_RECUO
		var nome := _rotulo("", T.TEXTO_1, T.TINTA_DO_TOPO)
		nome.position = Vector2(texto_x, FICHA_NOME_Y)
		nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		placa.add_child(nome)
		var feito := _rotulo("", T.TEXTO_1, T.TINTA_FRACA_DO_TOPO)
		feito.position = Vector2(texto_x, FICHA_FEITO_Y)
		feito.mouse_filter = Control.MOUSE_FILTER_IGNORE
		placa.add_child(feito)
		_pintar_ficha(placa, false)
		_fichas.append({"placa": placa, "glifo": glifo, "nome": nome, "feito": feito,
			"dono": i})


# Filete e degrau de fundo da ficha: a que age agora sobe um degrau na fita e ganha 2 px de ouro
# na base. Duas diferenças, não cinco: o resto do cartão continua igual para a fita não virar
# semáforo.
func _pintar_ficha(placa: Panel, ativo: bool) -> void:
	if placa == null:
		return
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = FUNDO.lightened(0.12 if ativo else 0.04)
	fundo.border_color = T.OURO_DO_TOPO if ativo else _tinta_com_alfa(T.TINTA_FRACA_DO_TOPO, 0.28)
	fundo.border_width_bottom = 2 if ativo else 1
	placa.add_theme_stylebox_override("panel", fundo)


# Conteúdo das fichas: nome do povo e o que ele fez no último avanço de turno. Quem age agora é
# o jogador da vez (dono 0), porque quem fecha a roda é ele: os outros povos jogam dentro do
# Próximo turno, e o que sobrou deles na fita é o registro do que fizeram, não um estado vivo.
func _atualizar_fichas(jogo) -> void:
	if _fichas.is_empty() or jogo == null:
		return
	_ultimo_jogo = jogo
	var total := 1
	if jogo.jogadores != null:
		total = mini(int(jogo.jogadores.size()), FICHAS_MAX)
	for i in _fichas.size():
		var ficha: Dictionary = _fichas[i]
		var placa: Panel = ficha["placa"]
		var dono := int(ficha["dono"])
		var conhecido := true
		if dono > 0 and jogo.has_method("conhece"):
			conhecido = bool(jogo.conhece(dono))
		placa.visible = i < total and conhecido and not legenda_aberta
		if not placa.visible:
			continue
		var nome: Label = ficha["nome"]
		var feito: Label = ficha["feito"]
		nome.text = _nome_do_povo(jogo, dono)
		var ativo := dono == 0
		feito.text = "sua vez" if ativo else _feito_do_povo(jogo, dono)
		_pintar_texto(nome, T.OURO_DO_TOPO if ativo else T.TINTA_DO_TOPO)
		_pintar_texto(feito, T.TINTA_SECUNDARIA_DO_TOPO if ativo else T.TINTA_FRACA_DO_TOPO)
		_pintar_ficha(placa, ativo)
		placa.tooltip_text = _dica_da_ficha(jogo, dono, ativo)


func _nome_do_povo(jogo, dono: int) -> String:
	if jogo == null:
		return ""
	var j: Dictionary = jogo.jogador(dono)
	if j.is_empty():
		return ""
	return String(j.get("nome", ""))


# Texto do feito: os verbos do turno no particípio, na ordem em que interessam ao jogador
# (ataque primeiro). Três verbos é o teto da linha: com cinco a ficha passaria de 300 px e
# comeria a largura que a dica usa quando abre. O que não couber fica na dica da ficha.
func _feito_do_povo(jogo, dono: int) -> String:
	if jogo == null or jogo.passos_do_turno == null:
		return "ainda não agiu"
	var ultimo := {}
	for passo in jogo.passos_do_turno:
		if typeof(passo) == TYPE_DICTIONARY and int(passo.get("dono", -1)) == dono:
			ultimo = passo
	if ultimo.is_empty():
		return "ainda não agiu"
	var acoes: Dictionary = ultimo.get("acoes", {})
	var verbos := {"atacar": "atacou", "fundar": "fundou", "produzir": "produziu",
		"pesquisar": "pesquisou", "mover": "moveu"}
	var partes := PackedStringArray()
	for tipo in ["atacar", "fundar", "produzir", "pesquisar", "mover"]:
		if partes.size() >= 3:
			break
		if acoes.has(tipo):
			partes.append("%s %d" % [String(verbos[tipo]), int(acoes[tipo])])
	if partes.is_empty():
		return "não agiu nada"
	return ", ".join(partes)


# Dica da ficha: o que a linha não cabe, com o turno em que aconteceu. O número do turno na
# dica importa porque a ficha guarda o último avanço até o próximo, e sem ele o jogador não
# sabe se aquilo foi agora ou três turnos atrás.
func _dica_da_ficha(jogo, dono: int, ativo: bool) -> String:
	if ativo:
		return "Turno %d: é a sua vez. Você age agora e fecha o turno." % int(jogo.turno)
	var partes := PackedStringArray()
	var ultimo := {}
	for passo in jogo.passos_do_turno:
		if typeof(passo) == TYPE_DICTIONARY and int(passo.get("dono", -1)) == dono:
			ultimo = passo
	var acoes: Dictionary = ultimo.get("acoes", {})
	var verbos := {"atacar": "atacou", "fundar": "fundou", "produzir": "produziu",
		"pesquisar": "pesquisou", "mover": "moveu"}
	for tipo in ["atacar", "fundar", "produzir", "pesquisar", "mover"]:
		if acoes.has(tipo):
			partes.append("%s %d" % [String(verbos[tipo]), int(acoes[tipo])])
	var resumo := "nada" if partes.is_empty() else ", ".join(partes)
	var cidades := _contar_do_dono(jogo.cidades, dono)
	var unidades := _contar_do_dono(jogo.unidades, dono)
	return "%s no turno %d: %s. Hoje tem %d %s e %d %s." % [
		_nome_do_povo(jogo, dono), maxi(int(jogo.turno) - 1, 1), resumo,
		cidades, _plural(cidades, "cidade", "cidades"),
		unidades, _plural(unidades, "unidade", "unidades")]


# Escreve o par valor + extra de um grupo do topo. O valor é o número grande e colorido; o
# extra é a conta miúda na mesma linha (o "+6" do ouro, o "/turno" da ciência). Antes os dois
# eram a mesma frase, então o número que o jogador lê de relance tinha o mesmo peso da
# prestação de contas que ninguém lê.
func _texto_do_grupo(indice: int, valor: String, extra: String) -> void:
	if indice < 0 or indice >= _grupos.size():
		return
	var rotulo: Label = _grupos[indice]["valor"]
	if rotulo.text != valor:
		rotulo.text = valor
	var miudo: Label = _grupos[indice]["extra"]
	if miudo.text != extra:
		miudo.text = extra


# Posição de cada grupo do topo, medida depois que o texto foi escrito: o valor muda de
# largura a cada turno e um grupo não pode invadir o outro. A régua de cada grupo é o que se
# move, e a largura do grupo é a da peça mais larga entre a legenda e o par valor + extra.
func _reflow_da_barra() -> void:
	if _barra_topo == null or _grupos.is_empty():
		return
	# A régua de partida é o fim da era, não a borda da placa: a era ocupa o canto esquerdo da
	# fita logo depois do turno e o primeiro número entra depois dela, com a mesma folga que
	# separa dois grupos.
	var x: float = BARRA_PLACA
	if _lbl_era != null:
		x = _lbl_era.position.x + _largura_do_texto(_lbl_era)
	var primeiro := true
	for grupo in _grupos:
		var icone: Control = grupo["icone"]
		var valor: Label = grupo["valor"]
		var extra: Label = grupo["extra"]
		var risco: Panel = grupo["risco"]
		x += float(T.ESPACO_4)
		# Régua entre grupos: some na primeira, porque quem já separa o primeiro grupo do
		# turno é a borda direita da placa.
		risco.visible = not primeiro
		if not primeiro:
			risco.position.x = x - float(T.ESPACO_4) * 0.5
		primeiro = false
		var texto_x := x + BARRA_ICONE + float(T.ESPACO_2)
		icone.position = Vector2(x, roundf((BARRA_ALTURA - BARRA_ICONE) * 0.5))
		valor.position.x = texto_x
		var largura_do_valor := _largura_do_texto(valor)
		var largura_do_extra := _largura_do_texto(extra)
		extra.position.x = texto_x + largura_do_valor + float(T.ESPACO_1)
		x += BARRA_ICONE + float(T.ESPACO_2) + largura_do_valor + float(T.ESPACO_1) \
			+ largura_do_extra
	# Fichas do turno: entram da esquerda para a direita e a última encosta na borda direita da
	# fita, do mesmo jeito que a placa do turno encosta na esquerda. A ordem é a dos donos (você
	# primeiro, depois os outros povos), então a fita lê como uma lista e não como um empilhado
	# ao contrário. A largura sai do texto maior das duas linhas, então ficha de povo de nome
	# curto não fica com a mesma caixa da de nome comprido.
	var larguras: Array[float] = []
	var total_das_fichas := 0.0
	for i in _fichas.size():
		var placa: Panel = _fichas[i]["placa"]
		if placa == null or not placa.visible:
			larguras.append(0.0)
			continue
		var conteudo: float = maxf(_minimo_do_rotulo(_fichas[i]["nome"]),
			_minimo_do_rotulo(_fichas[i]["feito"]))
		var largura: float = float(FICHA_MARGEM) * 2.0 + FICHA_GLIFO + FICHA_RECUO + conteudo
		largura = maxf(roundf(largura), FICHA_LARGURA_MINIMA)
		larguras.append(largura)
		total_das_fichas += largura
	var cursor: float = largura_da_tela() - total_das_fichas
	var esquerda_das_fichas: float = cursor
	var fichas_visiveis := 0
	for i in _fichas.size():
		if larguras[i] <= 0.0:
			continue
		var placa: Panel = _fichas[i]["placa"]
		placa.size = Vector2(larguras[i], FICHA_ALTURA)
		placa.position = Vector2(cursor, FICHA_TOPO)
		cursor += larguras[i] + FICHA_ESPACO
		fichas_visiveis += 1
	if fichas_visiveis > 0:
		esquerda_das_fichas = largura_da_tela() - total_das_fichas
	if _lbl_dica == null:
		return
	var inicio: float = maxf(DICA_X, x + float(T.ESPACO_2))
	var limite: float = largura_da_tela() - float(T.ESPACO_4)
	# A dica tem a largura que sobra até a peça mais à esquerda do canto direito, que agora só
	# pode ser a faixa das fichas: antes do primeiro contato a faixa é só a sua, e com a
	# legenda aberta ela sai de cena (F1 é modo de leitura da fita) e a dica volta a ter a
	# fita inteira para ela.
	if fichas_visiveis > 0:
		limite = esquerda_das_fichas - float(T.ESPACO_2)
	_lbl_dica.position.x = inicio
	_lbl_dica.size.x = maxf(limite - inicio, 0.0)
	_ajustar_fonte_da_dica()
	# A altura do rótulo segue a quebra do texto, e o Control não encolhe sozinho quando a
	# largura aumenta: a altura da largura antiga ficava grudada e a caixa passava do fundo da
	# barra (86 px numa barra de 56). Recalcular depois da largura devolve as duas linhas.
	_lbl_dica.size.y = _lbl_dica.get_combined_minimum_size().y


# A dica cabe na largura que sobra encolhendo a fonte antes de encolher a caixa. A régua de
# 1600 px não cresce e os números do topo (ouro, produção, ciência, cultura) ficam mais largos
# conforme a partida avança, então o espaço à direita da fita varia; com a fonte presa em 13 px
# o texto quebrava em quatro linhas e a caixa passava do fundo da barra. A fonte desce de um em
# um até 12 px, que é o último tamanho legível de legenda neste projeto: se nem em 12 couber, a
# prova geométrica da dica fica vermelha de propósito e alguém decide entre cortar atalho da
# dica ou redesenhar a barra.
func _ajustar_fonte_da_dica() -> void:
	if _lbl_dica == null:
		return
	var piso: int = int(T.TEXTO_1) - 1
	var tamanho: int = int(T.TEXTO_LEGENDA)
	while true:
		_lbl_dica.add_theme_font_size_override("font_size", tamanho)
		if _linhas_cabem_na_dica() or tamanho <= piso:
			return
		tamanho -= 1


func _linhas_cabem_na_dica() -> bool:
	if _lbl_dica == null:
		return false
	for largura in largura_das_linhas_da_dica():
		if largura > _lbl_dica.size.x - 4.0:
			return false
	return true


# Alfa sobre uma cor dos tokens sem inventar cor nova: a régua e a borda de baixo da fita são
# a mesma tinta fraca, só que translúcida. Guardar o alfa aqui evita que cada chamada invente
# o seu "cinza para risco", que é como uma paleta de quatro cores vira oito.
func _tinta_com_alfa(cor: Color, alfa: float) -> Color:
	var saida := cor
	saida.a = clampf(alfa, 0.0, 1.0)
	return saida


# Largura mínima que o próprio Label pede para o texto que tem. É a medida que o desenho usa,
# já com a fonte e o tamanho que o rótulo herdou do tema, então a ficha não precisa repetir a
# conta de fonte: ela pergunta ao Label quanto ele ocupa. Cai na medida por fonte só quando o
# Label ainda não tem mínimo (fora da árvore, caso das provas isoladas).
func _minimo_do_rotulo(rotulo: Label) -> float:
	if rotulo == null:
		return 0.0
	var minimo: float = rotulo.get_minimum_size().x
	if minimo > 0.0:
		return minimo
	return _largura_do_texto(rotulo)


# Largura do texto na fonte que o rótulo de fato desenha: a mesma que a prova geométrica da
# dica usa, para a barra não medir com uma fonte e a prova com outra.
func _largura_do_texto(rotulo: Label) -> float:
	var fonte: Font = rotulo.get_theme_font("font")
	var tamanho: int = rotulo.get_theme_font_size("font_size")
	if fonte == ThemeDB.fallback_font:
		# Rótulo sem tema aplicado (prova isolada da HUD): o jogo desenha a fonte do tema, então a
		# medida usa a mesma família e o mesmo peso que a cena real usaria. Inter 16 mede 4 px
		# mais que Open Sans 16 em "Ouro  20   (+2)".
		fonte = TemaScript.fonte_para(tamanho)
		if fonte == null:
			fonte = ThemeDB.fallback_font
			tamanho = T.TEXTO_CORPO
	return fonte.get_string_size(String(rotulo.text), HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x


# Largura de um botão pela largura do próprio rótulo: o botão de tinta do cartão de pesquisa
# não é uma caixa de largura fixa. Com 176 px para um texto de 130 o retângulo sobrava à
# direita e lia como campo de formulário, que é o defeito que fazia o cartão parecer página
# web. Medido na fonte do tema, ele passa a ter a largura do texto mais o recheio dos dois
# lados, e continua crescendo quando o rótulo muda de "Escolher" para "Trocar".
func _ajustar_largura_do_botao(botao: Button) -> void:
	if botao == null:
		return
	var fonte: Font = botao.get_theme_font("font")
	var tamanho: int = botao.get_theme_font_size("font_size")
	if fonte == null or fonte == ThemeDB.fallback_font:
		fonte = TemaScript.fonte_para(tamanho)
		if fonte == null:
			return
	botao.size.x = roundf(fonte.get_string_size(String(botao.text), HORIZONTAL_ALIGNMENT_LEFT,
		-1, tamanho).x + 2.0 * float(T.PADDING_ACAO))


func _cartao_pesquisa(raiz: Control) -> void:
	# A altura cresceu junto com as folgas: o Label impõe altura mínima pela fonte, então
	# as três linhas precisam de mais espaço do que o texto ocupa para não encostarem.
	var cartao := _painel(CARTAO, 16.0, 72.0, 360.0, 140.0, T.RAIO_CARTAO, BORDA, true)
	raiz.add_child(cartao)
	# Faixa âmbar na lombada: o cartão se identifica como pesquisa pela cor antes de a
	# legenda ser lida. A legenda continua existindo porque cor nunca vai sozinha.
	_faixa_do_cartao(cartao, AMBAR, 140.0)

	var glifo := ICONES.novo("ciencia", BARRA_ICONE, AMBAR)
	glifo.position = Vector2(16.0, 9.0)
	cartao.add_child(glifo)

	_lbl_pesq_rotulo = _rotulo("PESQUISA", T.TEXTO_1, FRACO)
	_lbl_pesq_rotulo.position = Vector2(39.0, 8.0)
	_lbl_pesq_rotulo.size = Vector2(305.0, 20.0)
	cartao.add_child(_lbl_pesq_rotulo)

	# Nome e conta em duas linhas próprias: antes o nome sem largura crescia por cima da
	# conta alinhada à direita e os dois textos se sobrepunham.
	_lbl_pesq_nome = _rotulo("Nenhuma pesquisa escolhida", T.TEXTO_DESTAQUE, TEXTO)
	_lbl_pesq_nome.position = Vector2(16.0, 32.0)
	_lbl_pesq_nome.size = Vector2(328.0, 26.0)
	_lbl_pesq_nome.clip_text = true
	_lbl_pesq_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cartao.add_child(_lbl_pesq_nome)
	_por_texto(_lbl_pesq_nome, "Nenhuma pesquisa escolhida")

	# Sem pesquisa escolhida, o cartão diz duas coisas e oferece uma: o estado ("nenhuma
	# pesquisa escolhida") e a consequência que o jogador precisa saber ("o turno não acumula
	# ciência"). A terceira linha antiga, "Aperte T para escolher", repetia o botão logo abaixo.
	_lbl_pesq_valor = _rotulo("Sem pesquisa, a ciência não se acumula.", T.TEXTO_1, SECUNDARIO)
	_lbl_pesq_valor.position = Vector2(16.0, 60.0)
	_lbl_pesq_valor.size = Vector2(328.0, 20.0)
	cartao.add_child(_lbl_pesq_valor)

	# O trilho tan sumia no papel (1,60:1) e o âmbar sobre ele media 1,81:1. O trilho
	# claro com borda deixa o vazio desenhado e o preenchimento volta a medir 5,96:1.
	# Seis pixels de altura, não quatro: com 0% de progresso sobrava uma linha de 2 px de
	# recheio e o trilho lia como régua horizontal, não como medidor vazio.
	_trilho_pesquisa = _painel(T.CARTAO_ALTO, 16.0, 86.0, 328.0, 6.0, T.RAIO_BARRA, BORDA)
	cartao.add_child(_trilho_pesquisa)

	_barra_pesquisa = _painel(AMBAR, 16.0, 86.0, 0.0, 6.0, T.RAIO_BARRA, T.SEM_BORDA)
	cartao.add_child(_barra_pesquisa)
	# A partida nasce sem pesquisa escolhida: o medidor entra escondido e só aparece no
	# primeiro turno com pesquisa em andamento.
	_trilho_pesquisa.visible = false
	_barra_pesquisa.visible = false

	# O cartão também é porta de entrada da escolha: quem nunca apertou T descobre aqui.
	# O botão é de tinta, não de fundo: preenchido e com a largura do cartão ele lê como
	# barra de formulário, que é o que fazia a tela parecer página web em vez de jogo.
	_btn_pesquisa = _botao_fantasma("Escolher pesquisa  T", AMBAR)
	_btn_pesquisa.position = Vector2(16.0, 98.0)
	_btn_pesquisa.size = Vector2(176.0, 32.0)
	_ajustar_largura_do_botao(_btn_pesquisa)
	_btn_pesquisa.pressed.connect(func() -> void: pedido_abrir_tecnologia.emit())
	cartao.add_child(_btn_pesquisa)


func retangulos_da_pesquisa() -> Array[Rect2]:
	# Retângulos dos textos do cartão de pesquisa, para a prova de que eles não se
	# sobrepõem: o defeito antigo era o nome passar por baixo da conta.
	var saida: Array[Rect2] = []
	if _lbl_pesq_rotulo != null:
		saida.append(Rect2(_lbl_pesq_rotulo.position, _lbl_pesq_rotulo.size))
	if _lbl_pesq_nome != null:
		saida.append(Rect2(_lbl_pesq_nome.position, _lbl_pesq_nome.size))
	if _lbl_pesq_valor != null:
		saida.append(Rect2(_lbl_pesq_valor.position, _lbl_pesq_valor.size))
	return saida


# Onde a coluna de avisos nasce, em unidade lógica, para uma largura de tela qualquer: encostada
# na borda direita (16 de margem), ou 16 px à esquerda do painel da cidade quando ele está aberto,
# porque o painel ocupa justo a faixa onde os avisos nascem. Em 1600 dá 1224 fechada e 828 aberta.
# A conta sai da largura do momento, e não de um número fixo: 1040 era o valor de quando a coluna
# tinha 544 px de largura, e depois de abrir e fechar a cidade numa tela que não é 1600 ela voltava
# 184 px para a esquerda da margem.
func x_dos_avisos(largura: float, cidade_aberta: bool) -> float:
	var recuo := T.MARGEM_TELA + AVISOS_LARGURA
	if cidade_aberta:
		# Painel da cidade: 380 de largura, 16 de margem da borda e 16 de vão até a coluna.
		recuo += LARGURA_CIDADE + T.MARGEM_TELA
	return largura - recuo


# Põe a coluna de avisos no lugar dela. A âncora é a direita (offset_right = -16), então
# redimensionar a janela com a coluna no canto já a mantém no canto; o position só é escrito aqui
# para o caso de a coluna estar deslocada para a esquerda do painel da cidade.
func _posicionar_avisos(cidade_aberta: bool) -> void:
	if _coluna_avisos == null:
		return
	var largura := largura_da_tela()
	var x := x_dos_avisos(largura, cidade_aberta)
	_coluna_avisos.position = Vector2(x, AVISOS_Y)


func _area_avisos(raiz: Control) -> void:
	# 360 de largura, não 544: o aviso é uma nota, não uma faixa de sistema. Nessa largura ele
	# cabe numa linha ou duas sem virar um bloco que cobre meio mapa, e a coluna encosta na
	# mesma margem do canto de baixo (o botão do turno e o cartão de pesquisa também têm 360).
	# A posição sai de x_dos_avisos(): 1224 em 1600, que é 1600 - 360 - 16.
	#
	# A coluna é um VBox com dois lugares: a pilha de cartões e o contador «+N» embaixo dela. O
	# contador é filho da caixa, e não um nó solto que alguém reposiciona na mão: quem arruma a
	# posição é o próprio VBox, no mesmo quadro em que o cartão entra ou sai. Medir o pé do
	# último cartão à mão só funciona depois de a caixa ter arrumado os filhos, e o cartão que
	# chega no fim do quadro lia a posição velha.
	_coluna_avisos = VBoxContainer.new()
	_coluna_avisos.position = Vector2(x_dos_avisos(largura_da_tela(), false), AVISOS_Y)
	_coluna_avisos.size = Vector2(AVISOS_LARGURA, AVISOS_ALTURA)
	# Aviso nasce no canto superior direito da tela, não da base.
	_ancorar_a_direita(_coluna_avisos, T.MARGEM_TELA)
	_coluna_avisos.alignment = BoxContainer.ALIGNMENT_BEGIN
	_coluna_avisos.add_theme_constant_override("separation", 8)
	_coluna_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_coluna_avisos)

	_pilha_avisos = VBoxContainer.new()
	_pilha_avisos.alignment = BoxContainer.ALIGNMENT_BEGIN
	_pilha_avisos.add_theme_constant_override("separation", 8)
	_pilha_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coluna_avisos.add_child(_pilha_avisos)

	# Contador dos avisos que esperam. Nasce escondido: sem fila ele não diz nada, e um «+0»
	# permanente na tela seria decoração. A tinta é a de ação porque o número é o que promete
	# que o resto do turno ainda vem.
	_lbl_mais_avisos = _rotulo("", T.TEXTO_NOTA, AMBAR)
	_lbl_mais_avisos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_mais_avisos.visible = false
	_lbl_mais_avisos.mouse_filter = Control.MOUSE_FILTER_PASS
	_coluna_avisos.add_child(_lbl_mais_avisos)


func _botao_turno(raiz: Control) -> void:
	_btn_turno = _botao("Próximo turno  N", true)
	# O botão e o minimapa formam a pilha do canto inferior esquerdo. O canto direito é do
	# cartão único de 360 px, que precisa do pé da tela para a prévia de combate caber dentro
	# dele; a pilha à esquerda já tem o painel do progresso acima, na mesma coluna.
	_btn_turno.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	# 280x52 em vez dos 204 de antes: o rótulo de repouso ganhou o aviso de quantas unidades
	# ainda podem agir, e "2 podem agir  ·  Próximo turno  N" mede 219 px na fonte de ação
	# (o pior caso de três algarismos, "999 podem agir  ·  Próximo turno  N", mede 236).
	# Com 32 px de recheio à esquerda (a seta termina em 29) e 10 à direita, 280 deixa 238 px
	# de texto. O rótulo antigo dizia "sem ordem", o que era falso para unidade com rota longa
	# (frente 4 do doc 100): a conta agora ignora quem tem rota e a palavra diz o que a conta
	# mede.
	# O minimapa tem a mesma largura do botão (280) e fica 8 px abaixo dele, alinhado pela
	# borda esquerda: em 1600 o botão ocupa x 20..300 e y 630..682, e o mapa, x 20..300 e
	# y 690..880. As âncoras seguem a tela, então a pilha inteira acompanha a margem.
	_btn_turno.offset_left = 20.0
	_btn_turno.offset_top = -270.0
	_btn_turno.offset_right = 300.0
	_btn_turno.offset_bottom = -218.0
	var caixa := _btn_turno.get_theme_stylebox("normal")
	if caixa is StyleBoxFlat:
		# O rótulo começa depois da seta: 36 px de recheio à esquerda abrem o espaço dela, e
		# os quatro estados recebem o mesmo recheio para o texto não pular no cursor.
		for estado in ["normal", "hover", "pressed"]:
			var estilo := _btn_turno.get_theme_stylebox(estado)
			if estilo is StyleBoxFlat:
				var roupa: StyleBoxFlat = estilo.duplicate()
				roupa.content_margin_left = 32.0
				roupa.content_margin_right = 10.0
				_btn_turno.add_theme_stylebox_override(estado, roupa)
	_sombra_dura(_btn_turno, 3.0)
	var seta := ICONES.novo("avancar", 15.0, T.TINTA_SOBRE_COR)
	seta.position = Vector2(14.0, 18.0)
	_btn_turno.add_child(seta)
	_btn_turno.pressed.connect(func(): pedido_turno.emit())
	raiz.add_child(_btn_turno)


# O minimapa e o botão do turno andam juntos no canto de baixo, então a bateria de prova
# confere a altura de um contra o outro por aqui.
func botao_do_turno() -> Button:
	return _btn_turno


# O indicador de quem está jogando (ressalva 4 do dono). No Civ V o centro de baixo responde
# "de quem é a vez" enquanto a IA pensa. Aqui o turno do jogador já é fatiado, um dono da IA por
# quadro, e sem esta placa a tela ficava parada durante a espera: nada dizia se o jogo estava
# pensando ou travado. A placa acende o nome do povo e a cor dele e some quando a vez volta.
func _placa_da_vez(raiz: Control) -> void:
	_caixa_da_vez = Control.new()
	_caixa_da_vez.name = "PlacaDaVez"
	_caixa_da_vez.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	# A placa fica nos 40 px de baixo do centro: com o topo em -88 ela passa por baixo do cartão
	# de ocupação, que termina perto de 807. Em -104 a placa encostava no canto do cartão e as duas
	# caixas se cruzavam na tela de 1600x900.
	_caixa_da_vez.offset_left = -160.0
	_caixa_da_vez.offset_top = -88.0
	_caixa_da_vez.offset_right = 160.0
	_caixa_da_vez.offset_bottom = -40.0
	_caixa_da_vez.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caixa_da_vez.visible = false
	raiz.add_child(_caixa_da_vez)

	# `_painel` já deu tamanho explícito ao fundo (320x48). Só trocar as âncoras deixaria os
	# deslocamentos antigos de pé (direita 320, baixo 48) e o cartão sairia com o dobro do tamanho:
	# era o que fazia a placa da vez aparecer como um retângulo grande com o texto pequeno no canto.
	var fundo := _painel(T.CARTAO_ALTO, 0.0, 0.0, 320.0, 48.0, T.RAIO_CARTAO, BORDA, true)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caixa_da_vez.add_child(fundo)

	# A faixa da esquerda é a cor do dono da vez: a mesma cor que pinta a unidade dele no mapa,
	# então o jogador reconhece de quem é o turno sem ler o nome.
	_faixa_da_vez = _painel(AMBAR, 10.0, 10.0, 4.0, 28.0, T.RAIO_BARRA, T.SEM_BORDA)
	_caixa_da_vez.add_child(_faixa_da_vez)

	_lbl_da_vez = _rotulo("", T.TEXTO_2, TEXTO)
	_lbl_da_vez.position = Vector2(24.0, 13.0)
	_lbl_da_vez.size = Vector2(286.0, 22.0)
	_lbl_da_vez.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_caixa_da_vez.add_child(_lbl_da_vez)


# Acende a placa com o texto e a cor de quem está jogando. `cor` é a cor do dono no mapa.
func mostrar_vez(texto: String, cor: Color) -> void:
	if _caixa_da_vez == null or _lbl_da_vez == null:
		return
	_lbl_da_vez.text = texto
	if _faixa_da_vez != null:
		var estilo := _faixa_da_vez.get_theme_stylebox("panel")
		if estilo is StyleBoxFlat:
			var roupa: StyleBoxFlat = estilo.duplicate()
			roupa.bg_color = cor
			_faixa_da_vez.add_theme_stylebox_override("panel", roupa)
	_caixa_da_vez.visible = true


func esconder_vez() -> void:
	if _caixa_da_vez != null:
		_caixa_da_vez.visible = false


# O que a placa está dizendo agora, ou vazio quando ela está apagada. É o que a bateria de prova
# lê para conferir o indicador sem depender de desenho na tela.
func vez_em_exibicao() -> String:
	if _caixa_da_vez == null or not _caixa_da_vez.visible or _lbl_da_vez == null:
		return ""
	return String(_lbl_da_vez.text)


func _painel_do_minimapa(raiz: Control) -> void:
	# Montagem só: quem dá o mapa e a vista é o main, que é o único que conhece a simulação e
	# a câmera. Nasce aqui, entre o botão do turno e os painéis, pela ordem de desenho.
	minimapa = MINIMAPA_SCRIPT.new()
	minimapa.name = "Minimapa"
	raiz.add_child(minimapa)


# O botão do turno é o clique mais repetido da tela e o único que gasta o turno inteiro. Com
# unidade ainda com movimento ele arma em vez de virar: o rótulo diz quantas esperam ordem e a
# tinta do âmbar desce para o tom escuro, que é o mesmo estado do botão pressionado. A letra
# não troca de cor porque sobre o âmbar o vermelho media 2,1:1, e o tamanho não muda, então a
# seta e o rodapé ficam parados no lugar.
func armar_turno(quantas: int) -> void:
	if _btn_turno == null:
		return
	_turno_armado = true
	_btn_turno.text = "Virar mesmo?  %d" % maxi(quantas, 1)
	_pintar_turno(true)


func desarmar_turno() -> void:
	if _btn_turno == null:
		return
	_turno_armado = false
	_btn_turno.text = _texto_de_repouso()
	_pintar_turno(false)


# Quantas unidades do jogador ainda podem agir. O botão do turno é o único controle que
# gasta o turno inteiro, e descobrir depois de clicar que uma unidade ficou parada custa uma
# rodada: o número vai no rótulo de repouso, antes do clique, e não só no rótulo de confirmação.
# A conta chega aqui sem as unidades que já têm rota longa (ver `_unidades_sem_ordem` no main),
# então "podem agir" é verdade: a unidade com rota já tem ordem e não entra na conta.
func mostrar_pendentes(quantas: int) -> void:
	_pendentes = maxi(quantas, 0)
	if _btn_turno == null or _turno_armado:
		return
	_btn_turno.text = _texto_de_repouso()


func _texto_de_repouso() -> String:
	if _pendentes <= 0:
		return "Próximo turno  N"
	return "%d podem agir  ·  Próximo turno  N" % _pendentes


func turno_armado() -> bool:
	return _turno_armado


func texto_do_turno() -> String:
	return String(_btn_turno.text) if _btn_turno != null else ""


# Três tons de âmbar, nunca uma cor nova: cheio é "o clique vira o turno", escuro é "o clique
# pede confirmação". Os recheios de 36 e 20 px vêm da roupa que já estava no botão, então a
# seta da esquerda não anda quando o tom muda.
func _pintar_turno(armado: bool) -> void:
	if _btn_turno == null:
		return
	var tons := {
		"normal": AMBAR.darkened(0.30) if armado else AMBAR,
		"hover": AMBAR.darkened(0.24) if armado else AMBAR.lightened(0.05),
		"pressed": AMBAR.darkened(0.38) if armado else AMBAR.darkened(0.14),
	}
	for estado in tons.keys():
		var estilo := _btn_turno.get_theme_stylebox(estado)
		if estilo is StyleBoxFlat:
			var roupa: StyleBoxFlat = estilo.duplicate()
			roupa.bg_color = tons[estado]
			roupa.border_color = T.TINTA_SOBRE_COR
			_btn_turno.add_theme_stylebox_override(estado, roupa)


# Sombra dura embaixo de um botão, do mesmo jeito que nos cartões: o controle pousa na tela
# em vez de ser impresso nela. Só o contorno de baixo aparece, então o botão não vira um
# retângulo com halo, que é a sombra difusa de interface web.
func _sombra_dura(botao: Button, dy: float) -> void:
	# O anel de foco fica de fora: ele já é um contorno expandido, e sombra nele viraria uma
	# segunda sombra solta em volta do botão.
	for estado in ["normal", "hover", "pressed"]:
		var caixa := botao.get_theme_stylebox(estado)
		if caixa is StyleBoxFlat:
			var copia: StyleBoxFlat = caixa.duplicate()
			copia.shadow_color = _tinta_com_alfa(Color(0.0, 0.0, 0.0), 0.35)
			copia.shadow_size = 1
			copia.shadow_offset = Vector2(0.0, dy)
			botao.add_theme_stylebox_override(estado, copia)


func traduzir_motivo(motivo: String) -> String:
	# A simulação grava o motivo em ASCII, sem acento, e é ela que manda no texto da regra.
	# A tela traduz o que mostra: frase lida pelo jogador é português acentuado.
	match motivo:
		"sem movimento":
			return "Sem movimento neste turno"
		"unidade civil nao ataca":
			return "Esta unidade não ataca: força 0"
		"alvo invalido":
			return "Alvo inválido"
		"alvo fora de alcance":
			return "Alvo fora de alcance"
		"unidade inexistente":
			return "A unidade não existe mais"
		"Ja construido":
			return "Já construído"
	return motivo


func _atualizar_dica(jogo) -> void:
	# A dica da barra é o único lugar onde as teclas de salvar aparecem, então ela
	# muda com o estado da partida em vez de ficar sempre igual. O texto é sempre escrito,
	# mesmo com a legenda escondida: é ele que as provas de teclado medem.
	if _lbl_dica == null:
		return
	var fase := String(jogo.estado_partida().get("fase", "jogando"))
	if fase != "jogando":
		_lbl_dica.text = "Partida encerrada   ·   Nova partida no painel   ·   R recomeça"
		_pintar_texto(_lbl_dica, AMBAR)
		_lbl_dica.visible = false
		return
	# Duas linhas fixas, quebradas aqui e não pelo autowrap: na primeira o que o jogador
	# faz no mapa e abre a pesquisa, na segunda o que abre tela ou mexe na partida. A dica
	# reúne só tecla que não tem botão visível, mais os dois gestos de mouse: B, C, N e P
	# saíram porque Fundar, Fechar, Próximo turno e Parar já mostram a tecla no rótulo. A
	# tecla A também não entra: Atacar nasce com botão no cartão da unidade. Esc fica, porque
	# a tela do mapa não tem botão de fechar. São 13 itens, e as duas linhas têm de caber na
	# largura que a barra reserva para elas.
	_lbl_dica.text = "Meio arrasta · Direito move · I casa · G grade · T pesquisa · Esc fecha · F1 dica\nD diplomacia · F2 renomeia · F5 salva · F9 carrega · F10 menu · R recomeça"
	_pintar_texto(_lbl_dica, FRACO)
	_lbl_dica.visible = false


# Retângulos da barra superior em coordenadas do HUD: a prova de encaixe mede a dica
# contra o fundo da barra e contra o resumo do adversário sem depender de olhar a tela.
func retangulo_da_barra() -> Rect2:
	if _barra_topo == null:
		return Rect2()
	return Rect2(_barra_topo.position, _barra_topo.size)


func retangulo_da_dica() -> Rect2:
	if _barra_topo == null or _lbl_dica == null:
		return Rect2()
	return Rect2(_barra_topo.position + _lbl_dica.position, _lbl_dica.size)


# A era escrita na faixa, do jeito que está na tela. A prova compara com o nome que o modelo
# dá para a era do dono, então a faixa não pode inventar um nome próprio.
func texto_da_era() -> String:
	return "" if _lbl_era == null else _lbl_era.text


# As caixas dos números da faixa, na ordem em que aparecem: glifo, valor e extra de cada grupo.
# A prova usa isto para dizer que a faixa ficou numa linha só, na ordem ouro > ciência > cultura >
# felicidade, e que nenhum número saiu da fita nem passou por baixo das fichas do turno.
func caixas_da_faixa() -> Array:
	var caixas: Array = []
	if _barra_topo == null:
		return caixas
	for i in _grupos.size():
		var icone: Control = _grupos[i]["icone"]
		var valor: Label = _grupos[i]["valor"]
		var extra: Label = _grupos[i]["extra"]
		caixas.append({
			"indice": i,
			"texto": valor.text,
			"extra": extra.text,
			"cor": valor.get_theme_color("font_color"),
			"icone": Rect2(_barra_topo.position + icone.position, icone.size),
			"valor": Rect2(_barra_topo.position + valor.position,
				Vector2(_largura_do_texto(valor), valor.size.y)),
			"extra_caixa": Rect2(_barra_topo.position + extra.position,
				Vector2(_largura_do_texto(extra), extra.size.y)),
		})
	return caixas


func retangulo_do_rival() -> Rect2:
	# O resumo solto saiu da fita em 05/12/2026: o lugar do outro povo agora é a ficha dele, e
	# é essa caixa que a prova de sobreposição precisa ver.
	if _barra_topo == null or _fichas.size() < 2:
		return Rect2()
	var placa: Panel = _fichas[1]["placa"]
	if placa == null or not placa.visible:
		return Rect2()
	return Rect2(_barra_topo.position + placa.position, placa.size)


# Retrato medido das fichas do turno: o que cada uma diz, se aparece, qual filete tem na base e
# onde está, tudo em coordenadas do HUD. É por aqui que a prova de encaixe mede a fita sem
# depender de olhar a tela, e é o mesmo dado que a captura do exe confere depois.
# Quantas fichas a fita constrói: o teto de FICHAS_MAX, não o número de povos em jogo. A prova
# compara as duas coisas, então o número precisa ter nome.
func fichas_construidas() -> int:
	return _fichas.size()


func fichas_do_turno() -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	for ficha in _fichas:
		var placa: Panel = ficha["placa"]
		if placa == null:
			continue
		var nome: Label = ficha["nome"]
		var feito: Label = ficha["feito"]
		var fundo := placa.get_theme_stylebox("panel")
		var filete := 0
		var cor_do_filete := Color(0, 0, 0, 0)
		if fundo is StyleBoxFlat:
			filete = (fundo as StyleBoxFlat).border_width_bottom
			cor_do_filete = (fundo as StyleBoxFlat).border_color
		saida.append({
			"dono": int(ficha["dono"]),
			"visivel": placa.visible,
			"nome": String(nome.text),
			"feito": String(feito.text),
			"filete": filete,
			"cor_do_filete": cor_do_filete,
			"rect": Rect2(placa.position, placa.size),
		})
	return saida


func rival_em_exibicao() -> bool:
	# Antes do primeiro contato a ficha do outro povo não existe na fita, e aí a dica da barra
	# pode usar a largura toda: não há ficha de rival para ela respeitar.
	if _fichas.size() < 2:
		return false
	var placa: Panel = _fichas[1]["placa"]
	return placa != null and placa.visible


func texto_do_rival() -> String:
	# O que a fita diz do outro povo: o nome na ficha dele e o que ele fez no último avanço.
	# Vazio enquanto a ficha está escondida, e é essa diferença que a prova do primeiro contato
	# cobra, para o outro povo não sumir da fita sem ninguém notar.
	if not rival_em_exibicao():
		return ""
	var nome := String((_fichas[1]["nome"] as Label).text)
	var feito := String((_fichas[1]["feito"] as Label).text)
	if feito == "":
		return nome
	return "%s: %s" % [nome, feito]


# Texto e medida da dica: quantas linhas o texto pede, quanta altura a fonte exige para
# desenhá-las e a largura de cada linha na fonte do tema.
func linhas_da_dica() -> PackedStringArray:
	if _lbl_dica == null:
		return PackedStringArray()
	return String(_lbl_dica.text).split("\n")


func altura_minima_da_dica() -> float:
	if _lbl_dica == null:
		return 0.0
	return _lbl_dica.get_minimum_size().y


func largura_das_linhas_da_dica() -> PackedFloat32Array:
	var larguras := PackedFloat32Array()
	if _lbl_dica == null:
		return larguras
	var fonte: Font = _lbl_dica.get_theme_font("font")
	var tamanho := _lbl_dica.get_theme_font_size("font_size")
	for linha in linhas_da_dica():
		larguras.append(fonte.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x)
	return larguras


func _contar_do_dono(lista: Array, dono: int) -> int:
	var total := 0
	for bruta in lista:
		if not (bruta is Dictionary):
			continue
		var item: Dictionary = bruta
		if int(item.get("dono", -1)) == dono:
			total += 1
	return total


func _plural(quantidade: int, singular: String, plural: String) -> String:
	return singular if quantidade == 1 else plural


func avisar(texto: String, cor := TEXTO, casa := Vector2i(-1, -1)) -> void:
	if _pilha_avisos == null:
		return
	# Aviso igual ao que já está no topo da coluna atualiza o cartão de lá com a contagem, em
	# vez de empilhar uma cópia. Vale mesmo com fila: o topo da coluna é sempre a última nota
	# que chegou, porque é ela que entra na tela e a mais antiga é que vai esperar.
	var topo: Control = null
	if _pilha_avisos.get_child_count() > 0:
		topo = _pilha_avisos.get_child(_pilha_avisos.get_child_count() - 1) as Control
	var mesmo_aviso: bool = texto == _aviso_repetido and _aviso_repeticoes > 0 \
		and _aviso_cartao != null and is_instance_valid(_aviso_cartao) \
		and _aviso_rotulo != null and is_instance_valid(_aviso_rotulo) and topo == _aviso_cartao
	if mesmo_aviso:
		_aviso_repeticoes += 1
		texto = "%s (%dx)" % [_aviso_repetido, _aviso_repeticoes]
		_aviso_rotulo.text = texto
		_pintar_texto(_aviso_rotulo, TEXTO)
		_marcar_alvo(_aviso_cartao, casa)
	else:
		# A coluna cheia não engole a nota que acabou de chegar: o cartão mais antigo é que sai
		# da tela e espera na fila. O aviso é a resposta da última ação do jogador, e resposta
		# que fica na fila não é resposta; o «+N» embaixo da coluna promete o resto.
		if _pilha_avisos.get_child_count() >= TETO_DE_AVISOS:
			_guardar_aviso_mais_antigo()
		var cartao := _novo_cartao_de_aviso(texto, cor, casa)
		_pilha_avisos.add_child(cartao)
		_aviso_repetido = texto
		_aviso_repeticoes = 1
		_aviso_cartao = cartao
		_aviso_rotulo = _rotulo_do_aviso(cartao)
		_atualizar_contador_de_avisos()
	if _tec_aberto and _lbl_tec_aviso != null:
		# A tela de tecnologia cobre a coluna: a mesma frase aparece dentro dela.
		_lbl_tec_aviso.text = texto
		_pintar_texto(_lbl_tec_aviso, cor)
	if _dip_aberto and _lbl_dip_aviso != null:
		# Mesma regra da tecnologia: a resposta de um clique tem que aparecer na tela
		# que recebeu o clique, e não atrás dela.
		_lbl_dip_aviso.text = texto
		_pintar_texto(_lbl_dip_aviso, cor)


func avisar_em(texto: String, casa: Vector2i) -> void:
	# Aviso que já nasce sabendo onde aconteceu: o mesmo cartão de avisar(), na tinta de leitura.
	# Existe para quem tem a casa na mão não precisar repetir a cor padrão do HUD na chamada.
	avisar(texto, TEXTO, casa)


func _marcar_alvo(cartao: Control, casa: Vector2i) -> void:
	# A casa guardada no cartão é o que separa recado de atalho: sem ela o cartão continua sendo
	# só texto e o clique esquerdo segue sem fazer nada. Com ela, o cartão avisa no cursor que dá
	# para clicar, senão o jogador nunca descobre que o aviso leva a algum lugar.
	if cartao == null or not is_instance_valid(cartao):
		return
	if casa.x < 0 or casa.y < 0:
		if cartao.has_meta("casa"):
			cartao.remove_meta("casa")
		cartao.mouse_default_cursor_shape = Control.CURSOR_ARROW
		cartao.tooltip_text = ""
		return
	cartao.set_meta("casa", casa)
	cartao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cartao.tooltip_text = "Clique para ir até o lugar"


func _ao_clicar_aviso(evento: InputEvent, cartao: PanelContainer) -> void:
	# O botão direito remove o cartão na hora. O esquerdo leva a câmera ao lugar que originou a
	# notificação (ressalva 7 do dono), e só quando o cartão sabe qual é esse lugar: aviso sem
	# alvo continua sem fazer nada no clique esquerdo, para não virar botão sem rótulo no mapa.
	var clique := evento as InputEventMouseButton
	if clique == null or not clique.pressed:
		return
	if clique.button_index == MOUSE_BUTTON_RIGHT:
		cartao.accept_event()
		_remover_aviso(cartao)
		return
	if clique.button_index != MOUSE_BUTTON_LEFT or not cartao.has_meta("casa"):
		return
	var casa: Vector2i = cartao.get_meta("casa")
	cartao.accept_event()
	pedido_centro.emit(Vector2(casa))


func _remover_aviso(cartao: PanelContainer) -> void:
	if cartao == null or not is_instance_valid(cartao) or _pilha_avisos == null:
		return
	if cartao.get_parent() != _pilha_avisos:
		return
	_esquecer_repeticao_do_cartao(cartao)
	_pilha_avisos.remove_child(cartao)
	cartao.queue_free()
	# Saiu um cartão, entra o próximo da fila: a coluna fica com três enquanto houver quem
	# esperar, e o contador desce um. É assim que o aviso que sobrou da enxurrada aparece
	# sem o jogador ter de clicar em nada.
	_preencher_avisos()


func _esquecer_repeticao_do_cartao(cartao: Control) -> void:
	# O cartão que sai era a memória da repetição: sem ele, a próxima frase igual precisa
	# nascer como cartão novo, em vez de reescrever um nó que saiu da árvore.
	if cartao == null or cartao != _aviso_cartao:
		return
	_aviso_repetido = ""
	_aviso_repeticoes = 0
	_aviso_cartao = null
	_aviso_rotulo = null


func _guardar_aviso_mais_antigo() -> void:
	# A coluna está cheia e chegou nota nova: sai o cartão mais antigo, com o texto como o
	# jogador o viu (a contagem de repetição vai junto), a cor da lombada e a casa. Ele entra no
	# fim da fila e volta para o pé da coluna quando um dos três expirar, então nada se perde.
	if _pilha_avisos == null or _pilha_avisos.get_child_count() == 0:
		return
	var antigo := _pilha_avisos.get_child(0) as PanelContainer
	if antigo == null:
		return
	var rotulo_do_antigo := _rotulo_do_aviso(antigo)
	var casa_do_antigo := Vector2i(-1, -1)
	if antigo.has_meta("casa"):
		casa_do_antigo = antigo.get_meta("casa")
	_fila_avisos.append({
		"texto": rotulo_do_antigo.text if rotulo_do_antigo != null else "",
		"cor": antigo.get_meta("aviso_cor", TEXTO),
		"casa": casa_do_antigo,
	})
	_esquecer_repeticao_do_cartao(antigo)
	_pilha_avisos.remove_child(antigo)
	antigo.queue_free()


func _novo_cartao_de_aviso(texto: String, cor: Color, casa: Vector2i) -> PanelContainer:
	# O cartão de aviso nasce aqui e só aqui: o mesmo desenho para a nota da hora, para a que
	# volta da fila e para a que a prova monta. O rótulo é o primeiro filho (índice 0) e o
	# relógio do tempo de leitura é o segundo.
	var cartao := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CARTAO
	# A barra de 3 px na borda esquerda é o que diz o tom do aviso, e é o mesmo gesto
	# gráfico da lombada do cartão de pesquisa. O texto fica em tinta de leitura: antes
	# ele vinha na cor do aviso, então uma frase inteira em vermelho gritava com o mesmo
	# peso em toda linha e não havia hierarquia nenhuma dentro da nota.
	estilo.border_color = cor
	estilo.border_width_left = 3
	estilo.set_corner_radius_all(T.RAIO_CONTROLE)
	# Sombra dura, como nos cartões: a nota pousa sobre o mapa em vez de flutuar nele.
	estilo.shadow_color = _tinta_com_alfa(Color(0.0, 0.0, 0.0), 0.30)
	estilo.shadow_size = 1
	estilo.shadow_offset = Vector2(0.0, 2.0)
	estilo.content_margin_left = T.ESPACO_3
	estilo.content_margin_right = T.ESPACO_3
	estilo.content_margin_top = T.ESPACO_2
	estilo.content_margin_bottom = T.ESPACO_2
	cartao.add_theme_stylebox_override("panel", estilo)
	# A coluna inteira continua atravessável: só o retângulo de cada cartão recebe o
	# clique direito que o remove, e o resto do mapa segue clicável por baixo dela.
	cartao.mouse_filter = Control.MOUSE_FILTER_STOP
	cartao.gui_input.connect(_ao_clicar_aviso.bind(cartao))

	var l: Label = _rotulo("", T.TEXTO_NOTA, TEXTO)
	_por_texto(l, texto, LINHAS_DA_NOTA)
	cartao.add_child(l)
	_marcar_alvo(cartao, casa)
	cartao.set_meta("aviso_cor", cor)

	# A nota do turno é do momento: some sozinha depois de alguns segundos (§2 do documento
	# 96). Quem espera na fila não tem relógio, então nada se perde antes de chegar à tela.
	var relogio := Timer.new()
	relogio.wait_time = segundos_do_aviso
	relogio.one_shot = true
	relogio.autostart = true
	relogio.timeout.connect(_expirar_aviso.bind(cartao))
	cartao.add_child(relogio)
	return cartao


func _rotulo_do_aviso(cartao: Control) -> Label:
	if cartao == null or not is_instance_valid(cartao) or cartao.get_child_count() == 0:
		return null
	return cartao.get_child(0) as Label


func _expirar_aviso(cartao: PanelContainer) -> void:
	# Estourou o tempo de leitura: o cartão sai pelo mesmo caminho do clique direito, e o que
	# estava na fila toma o lugar dele.
	_remover_aviso(cartao)


func _preencher_avisos() -> void:
	if _pilha_avisos == null:
		return
	while _pilha_avisos.get_child_count() < TETO_DE_AVISOS and not _fila_avisos.is_empty():
		var item: Dictionary = _fila_avisos.pop_front()
		var texto_do_item: String = String(item.get("texto", ""))
		var cor_do_item: Color = item.get("cor", TEXTO)
		var casa_do_item: Vector2i = item.get("casa", Vector2i(-1, -1))
		_pilha_avisos.add_child(_novo_cartao_de_aviso(texto_do_item, cor_do_item, casa_do_item))
	_atualizar_contador_de_avisos()


func _atualizar_contador_de_avisos() -> void:
	# O «+N» não é decoração: sem ele a quarta nota do turno sumia calada e o jogador jurava
	# que o jogo não avisou. Com a fila, o número é a promessa de que o resto vem.
	if _lbl_mais_avisos == null or not is_instance_valid(_lbl_mais_avisos):
		return
	var esperando := _fila_avisos.size()
	if esperando <= 0:
		_lbl_mais_avisos.visible = false
		_lbl_mais_avisos.text = ""
		_lbl_mais_avisos.tooltip_text = ""
		return
	_lbl_mais_avisos.text = "+%d" % esperando
	_lbl_mais_avisos.tooltip_text = "%d aviso%s esperando" % [esperando, "" if esperando == 1 else "s"]
	_lbl_mais_avisos.visible = true


func limpar_avisos() -> void:
	# Zera a coluna e a fila de uma vez. Existe para a prova e para o começo de partida: limpar
	# só os cartões visíveis deixaria a fila antiga ressuscitando no lugar deles.
	if _pilha_avisos == null:
		return
	while _pilha_avisos.get_child_count() > 0:
		var filho := _pilha_avisos.get_child(0)
		_pilha_avisos.remove_child(filho)
		filho.queue_free()
	_fila_avisos.clear()
	_aviso_repetido = ""
	_aviso_repeticoes = 0
	_aviso_cartao = null
	_aviso_rotulo = null
	_atualizar_contador_de_avisos()


func avisos_na_tela() -> int:
	return _pilha_avisos.get_child_count() if _pilha_avisos != null else 0


func avisos_na_fila() -> int:
	return _fila_avisos.size()


func texto_do_contador_de_avisos() -> String:
	if _lbl_mais_avisos == null or not is_instance_valid(_lbl_mais_avisos):
		return ""
	return _lbl_mais_avisos.text if _lbl_mais_avisos.visible else ""


func expirar_aviso_do_topo() -> void:
	# Vence o relógio do aviso mais antigo sem esperar os segundos passarem: é o que a prova
	# usa para medir a fila andando, e o que o main pode chamar se um dia ganhar a tecla de
	# pular aviso.
	if _pilha_avisos == null or _pilha_avisos.get_child_count() == 0:
		return
	_remover_aviso(_pilha_avisos.get_child(0) as PanelContainer)


# ------------------------------------------------------------------ peças

func _painel(cor: Color, x: float, y: float, w: float, h: float, raio: int, borda: Color,
		sombra := false) -> Panel:
	var p := Panel.new()
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.border_color = borda
	if borda.a > 0.0:
		estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(raio)
	if sombra:
		# Sombra dura: deslocamento sem desfoque. Papel sobre tabuleiro não projeta sombra
		# difusa, projeta a borda escura da própria espessura. É isso que dá contato ao
		# cartão; sem sombra nenhuma o papel flutua sobre o 3D e a tela inteira parece
		# colagem, que é o defeito que o dono leu como "jogo mobile de baixo custo".
		estilo.shadow_color = _tinta_com_alfa(Color(0.0, 0.0, 0.0), 0.30)
		estilo.shadow_size = 1
		estilo.shadow_offset = Vector2(0.0, 3.0)
	p.add_theme_stylebox_override("panel", estilo)
	return p


# Faixa de identificação do cartão: 3 px na borda esquerda, 10 px para dentro do topo e do
# pé para não brigar com o canto arredondado. É ela que diz de que família o cartão é antes de
# qualquer palavra, e é o mesmo gesto gráfico nas três famílias que existem: pesquisa (âmbar),
# unidade (verde) e prévia de combate (vermelho). Recados, tutorial, vitória e painel da cidade
# não são família de lombada: os recados levam a cor do próprio aviso numa faixa montada por
# eles, e o tutorial, a vitória e a cidade se identificam por sombra dura e texto. Não existe
# quinta cor livre na paleta para inventar uma quarta família.
func _faixa_do_cartao(cartao: Panel, cor: Color, altura: float) -> Panel:
	var faixa := _painel(cor, 1.0, 10.0, 3.0, maxf(altura - 20.0, 8.0), 0, T.SEM_BORDA)
	cartao.add_child(faixa)
	# Devolver a faixa deixa o cartão que muda de altura (o da unidade) esticar a lombada junto
	# em vez de desenhar uma segunda por cima.
	return faixa


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _por_texto(rotulo: Label, texto: String, linhas: int = 1) -> void:
	# Um lugar so para a regra da fatia 4: o texto que nao cabe ganha reticencias em vez de
	# crescer, e a dica do ponteiro guarda a frase inteira. A dica vai sempre, mesmo quando
	# o texto cabe; e o jeito barato de ela nunca faltar justamente quando ha corte.
	# Em duas linhas ou mais o Label mede a propria altura pelo teto (minimo de duas linhas),
	# entao nao precisa de clip_text e nenhum conteiner colapsa; em uma linha o clip_text o
	# obriga a caber na largura que o cartao deu.
	rotulo.text = texto
	rotulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if linhas > 1:
		rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rotulo.max_lines_visible = linhas
		rotulo.clip_text = false
	else:
		rotulo.autowrap_mode = TextServer.AUTOWRAP_OFF
		rotulo.max_lines_visible = -1
		rotulo.clip_text = true
	# A dica do Godot abre so para o controle que esta sob o ponteiro: um Label com
	# MOUSE_FILTER_IGNORE nunca recebe o hover, e a dica morre calada. Em rotulo solto,
	# PASS entrega a dica e deixa o clique seguir para o cartao que esta atras.
	# Dentro de um botao (as linhas de opcao do cartao da cidade) quem recebe a dica e o
	# botao: o rotulo segue IGNORE, entao o realce e o cursor de mao continuam valendo na
	# linha inteira, inclusive em cima do texto. O botao junta as linhas que carrega.
	rotulo.tooltip_text = texto
	var botao := _botao_que_contem(rotulo)
	if botao == null:
		rotulo.mouse_filter = Control.MOUSE_FILTER_PASS
	else:
		rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var antes := String(botao.tooltip_text)
		botao.tooltip_text = texto if antes == "" else antes + "\n" + texto


func _botao_que_contem(rotulo: Label) -> BaseButton:
	# Sobe a arvore ate o botao dono do rotulo. O cartao e o painel sao Panel, que nao e
	# BaseButton: rotulo de cartao cai no caso solto da _por_texto.
	var pai := rotulo.get_parent()
	while pai != null:
		if pai is BaseButton:
			return pai
		pai = pai.get_parent()
	return null


func _pintar_texto(rotulo: Label, cor: Color) -> void:
	# Label não tem stylebox: a cor da frase vai no override de fonte.
	rotulo.add_theme_color_override("font_color", cor)


func _campo_de_texto(placeholder: String, limite: int) -> LineEdit:
	# Campo de texto próprio: o tema padrão do Godot não conversa com a paleta da tela, e o
	# foco de teclado precisa do mesmo contorno claro que os botões têm. A semente de partida
	# nova deixou de usar este campo (a tela de escolha monta o dela em escolha_de_partida.gd),
	# mas o nome da cidade continua usando.
	var campo := LineEdit.new()
	campo.max_length = limite
	campo.placeholder_text = placeholder
	campo.focus_mode = Control.FOCUS_ALL
	campo.add_theme_font_size_override("font_size", T.TEXTO_CORPO)
	campo.add_theme_color_override("font_color", TEXTO)
	campo.add_theme_color_override("font_placeholder_color", FRACO)
	campo.add_theme_color_override("caret_color", AMBAR)
	campo.add_theme_color_override("selection_color", CONTROLE)

	var base := StyleBoxFlat.new()
	base.bg_color = CONTROLE
	base.border_color = BORDA
	base.set_border_width_all(1)
	base.set_corner_radius_all(T.RAIO_CARTAO)
	base.content_margin_left = 12.0
	base.content_margin_right = 12.0

	var foco := base.duplicate()
	foco.border_color = TEXTO
	foco.set_border_width_all(2)

	campo.add_theme_stylebox_override("normal", base)
	campo.add_theme_stylebox_override("focus", foco)
	return campo


func _botao(texto: String, primario: bool, perigo := false) -> Button:
	# Três roupas: primária (âmbar, a ação que a tela quer que o jogador faça), comum (cinza)
	# e perigo (vermelho a FUNDO_DE_PERIGO, texto vermelho). Perigo é uma só no jogo inteiro,
	# Declarar guerra, e nunca é âmbar: âmbar recomenda, e guerra não é recomendação.
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", T.TEXTO_ACAO)
	var tinta := T.TINTA_SOBRE_COR if primario else TEXTO
	if perigo:
		tinta = VERMELHO
	b.add_theme_color_override("font_color", tinta)
	b.add_theme_color_override("font_hover_color", tinta)
	b.add_theme_color_override("font_pressed_color", tinta)
	b.add_theme_color_override("font_focus_color", tinta)
	b.add_theme_color_override("font_disabled_color", FRACO)

	var fundo_de_perigo := Color(VERMELHO.r, VERMELHO.g, VERMELHO.b, T.FUNDO_DE_PERIGO)
	var fundo_de_perigo_sobre := Color(VERMELHO.r, VERMELHO.g, VERMELHO.b, T.FUNDO_DE_PERIGO_SOBRE)

	var base := StyleBoxFlat.new()
	base.set_corner_radius_all(T.RAIO_ACAO)
	base.bg_color = AMBAR if primario else CONTROLE
	# A borda de traço escuro sumia no âmbar: 1,83:1, abaixo do mínimo de 3,0 para forma.
	# O traço passa a ser tinta de texto, que separa o botão do fundo em ambos os casos.
	base.border_color = T.TINTA_SOBRE_COR if primario else T.TEXTO_SECUNDARIO
	base.set_border_width_all(1)
	base.content_margin_left = T.PADDING_ACAO
	base.content_margin_right = T.PADDING_ACAO

	var sobre := base.duplicate()
	# Multiplicar Color por número também multiplica o alfa, então `AMBAR * 1.08` não era
	# um âmbar mais claro: era um âmbar translúcido, e o papel por baixo clareava ainda
	# mais o fundo. `lightened` mexe só na tinta e mantém o botão opaco; a tinta de papel
	# fica em 4,94:1 no hover do primário. O secundário usa o tan alto do token, 6,44:1.
	sobre.bg_color = AMBAR.lightened(0.05) if primario else T.CONTROLE_ALTO
	sobre.border_color = T.TINTA_SOBRE_COR if primario else TEXTO

	var pressionado := base.duplicate()
	# O tan a 0,75 derrubava a tinta escura para 3,10:1, e `AMBAR * 0.86` deixava o fundo
	# translúcido. O escurecimento opaco mantém 6,81:1 no primário; o secundário mantém o
	# tan de repouso e marca o afundamento só na borda, que é o que o olho lê.
	pressionado.bg_color = AMBAR.darkened(0.14) if primario else CONTROLE
	pressionado.border_color = T.TINTA_SOBRE_COR if primario else TEXTO

	if perigo:
		# A borda do perigo é o próprio vermelho, e o fundo sobe de 10% para 20% no cursor:
		# o botão continua sendo cinza por dentro, só tingido, para a fileira da diplomacia
		# não virar um bloco vermelho.
		base.bg_color = fundo_de_perigo
		# A borda a 20% media 1,37:1 sobre a placa clara, abaixo do mínimo de 3,0 para
		# forma. O vermelho cheio mede 5,91:1 sobre a placa no cartão alto e 5,51:1 no
		# cartão; o fundo continua tingido de leve, então a fileira não vira bloco vermelho.
		base.border_color = VERMELHO
		sobre.bg_color = fundo_de_perigo_sobre
		sobre.border_color = VERMELHO
		pressionado.bg_color = fundo_de_perigo
		pressionado.border_color = VERMELHO

	var desabilitado := base.duplicate()
	# O desabilitado tem que apagar em cima de papel claro e em cima da cortina escura, e o
	# CARTAO_ALTO cheio fazia o contrário no menu: um retângulo quase branco no meio de barras
	# marrons, que o olho lia como a ação principal da tela. Tinta de texto a 6% com contorno
	# a 18% some nas duas superfícies sem trocar de cor.
	desabilitado.bg_color = _tinta_com_alfa(T.TEXTO, 0.06)
	desabilitado.border_color = _tinta_com_alfa(T.TEXTO, 0.18)
	desabilitado.set_border_width_all(1)

	# O foco de teclado tem que ser visível: anel de ANEL_DE_FOCO (3 px) desenhado com margem
	# de expansão, para o anel aparecer fora do retângulo em vez de encostar na borda. A tinta
	# do anel é cheia: a 50% ela caía para 2,28:1 quando o botão estava sobre o tan, e o anel
	# precisa passar em 3,0 sobre papel, tan e cortina escura.
	var foco := StyleBoxFlat.new()
	foco.bg_color = T.SEM_FUNDO
	foco.border_color = TEXTO
	foco.set_border_width_all(int(T.ANEL_DE_FOCO))
	foco.set_corner_radius_all(T.RAIO_ACAO)
	foco.set_expand_margin_all(T.ESPACO_2 * 0.25)

	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)
	b.add_theme_stylebox_override("disabled", desabilitado)
	b.add_theme_stylebox_override("focus", foco)
	b.pressed.connect(func() -> void: pedido_som.emit("clique"))
	return b


func _botao_fantasma(texto: String, cor: Color) -> Button:
	# Ação de tinta: fundo transparente, borda de 1 px na cor e o rótulo na mesma cor. Sobre
	# papel isso lê como carimbo; um botão de fundo cheio ocupando a largura do cartão lê como
	# barra de formulário, e era exatamente o que o cartão de pesquisa parecia. O anel de
	# foco continua sendo o do _botao, porque foco de teclado não é decoração.
	var b := _botao(texto, false)
	b.add_theme_color_override("font_color", cor)
	b.add_theme_color_override("font_hover_color", cor)
	b.add_theme_color_override("font_pressed_color", cor)
	b.add_theme_color_override("font_focus_color", cor)
	var base := StyleBoxFlat.new()
	base.bg_color = T.SEM_FUNDO
	base.border_color = cor
	base.set_border_width_all(1)
	base.set_corner_radius_all(T.RAIO_ACAO)
	base.content_margin_left = T.PADDING_ACAO
	base.content_margin_right = T.PADDING_ACAO
	var sobre := base.duplicate()
	sobre.bg_color = _tinta_com_alfa(cor, 0.10)
	var pressionado := base.duplicate()
	pressionado.bg_color = _tinta_com_alfa(cor, 0.18)
	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)
	return b


func _apagar_controle(botao: Button, desabilitado: bool) -> void:
	# Desabilitado nunca é o controle inteiro em 50% de opacidade: modulate apaga o rótulo
	# junto com o fundo e levava a tinta a 2,41:1 sobre o cartão, metade do mínimo de
	# leitura. A tinta do apagado não é a tinta do ligado com menos opacidade, é uma tinta
	# própria, FRACO, que passa em 5,29:1 sobre CARTAO_ALTO. Quem diz "aqui não clica" é o
	# fundo chapado sem borda (borda é sinal de alvo), a falta de foco e a falta de clique:
	# o rótulo continua legível, e o motivo do que falta fica escrito fora do botão.
	botao.disabled = desabilitado
	botao.focus_mode = Control.FOCUS_NONE if desabilitado else Control.FOCUS_ALL
	botao.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if desabilitado:
		botao.add_theme_stylebox_override("disabled", _caixa_apagada(botao))


func _caixa_apagada(botao: Button) -> StyleBoxFlat:
	# A caixa do apagado nasce da caixa normal do próprio controle: mesmo raio e mesmos
	# recheios, para o rótulo não pular de lugar quando ele desabilita. Só o que o olho lê
	# como "aqui tem alvo" muda: o fundo vira chapado e a borda some.
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = T.CARTAO_ALTO
	caixa.border_color = T.SEM_BORDA
	caixa.set_corner_radius_all(T.RAIO_ACAO)
	caixa.content_margin_left = T.PADDING_ACAO
	caixa.content_margin_right = T.PADDING_ACAO
	var normal := botao.get_theme_stylebox("normal")
	if normal is StyleBoxFlat:
		var base: StyleBoxFlat = normal
		caixa.corner_radius_top_left = base.corner_radius_top_left
		caixa.corner_radius_top_right = base.corner_radius_top_right
		caixa.corner_radius_bottom_left = base.corner_radius_bottom_left
		caixa.corner_radius_bottom_right = base.corner_radius_bottom_right
		caixa.content_margin_left = base.content_margin_left
		caixa.content_margin_right = base.content_margin_right
		caixa.content_margin_top = base.content_margin_top
		caixa.content_margin_bottom = base.content_margin_bottom
	return caixa


func _recheio_do_botao(botao: Button, recheio: float) -> void:
	# O texto da ação encosta a 12 px da borda e o preço ocupa o resto da faixa: o recheio
	# entra em todas as roupas do botão para o rótulo não pular quando o cursor entra.
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var estilo := botao.get_theme_stylebox(estado)
		if estilo is StyleBoxFlat:
			var caixa: StyleBoxFlat = estilo
			caixa.content_margin_left = recheio
			caixa.content_margin_right = recheio


func _botao_linha() -> Button:
	# Linha de lista: sem fundo parado, realce no cursor e separador de 1 px na base,
	# para a lista não virar uma pilha de botões cinza.
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", T.TEXTO_ACAO)
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_color_override("font_hover_color", TEXTO)
	b.add_theme_color_override("font_pressed_color", TEXTO)
	b.add_theme_color_override("font_focus_color", TEXTO)
	b.add_theme_color_override("font_disabled_color", FRACO)

	var parado := StyleBoxFlat.new()
	parado.bg_color = T.SEM_FUNDO
	parado.border_color = BORDA
	parado.border_width_bottom = 1
	parado.set_corner_radius_all(T.RAIO_CONTROLE)
	parado.content_margin_left = T.ESPACO_3
	parado.content_margin_right = T.ESPACO_3

	var sobre := parado.duplicate()
	sobre.bg_color = CONTROLE
	# A borda de BORDA some sobre o tan do hover: 2,64:1. A tinta secundária mede 4,60:1
	# e mantém o separador legível quando a linha acende.
	sobre.border_color = T.TEXTO_SECUNDARIO

	var pressionado := parado.duplicate()
	# `CONTROLE * 0.95` também reduzia o alfa e deixava o papel aparecer; o escurecimento
	# opaco marca o afundamento e mantém a tinta escura em 4,60:1.
	pressionado.bg_color = CONTROLE.darkened(0.05)
	pressionado.border_color = T.TEXTO

	var desabilitado := parado.duplicate()
	desabilitado.bg_color = T.SEM_FUNDO

	b.add_theme_stylebox_override("normal", parado)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)
	b.add_theme_stylebox_override("disabled", desabilitado)
	b.add_theme_stylebox_override("focus", sobre)
	return b


# Texto curto da faixa de felicidade para o painel da cidade. A porcentagem sai do próprio
# multiplicador, então mudar a constante muda o que o jogador lê.
func _texto_da_faixa(faixa: String, multiplicador: float) -> String:
	if faixa == "":
		return ""
	var pct := roundi((multiplicador - 1.0) * 100.0)
	if pct > 0:
		return "(contente, +%d%% produção)" % pct
	if pct < 0:
		return "(infeliz, %d%% produção)" % pct
	return "(neutra)"
