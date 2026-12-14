extends CanvasLayer
# Interface do jogo: barra de recursos, cartão de pesquisa, avisos, cartão da unidade,
# prévia de ataque, painel da cidade, tela de tecnologia e painel de fim de partida.
# Só desenha o que a simulação informa; nenhuma regra mora aqui.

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

var _cartao_previa: Panel
# Qual cartão do momento está na tela: "unidade", "previa", "cidade", "casa" ou vazio. A
# fatia 2 da nota 96 promete um cartão por vez, e esta é a resposta que a prova e o main leem
# em vez de adivinhar por visibilidade de nó.
var _cartao_ativo: String = ""
# A prévia do ataque não é um segundo cartão: é uma faixa colada no lado do cartão da unidade.
# Este sinalizador lembra se a faixa estava na tela, para ela voltar junto com o cartão quando
# um painel de leitura (cidade, casa) fechar.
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


func montar() -> void:
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_barra_superior(raiz)
	_cartao_pesquisa(raiz)
	_area_avisos(raiz)
	_cartao_da_unidade(raiz)
	_cartao_da_previa(raiz)
	# A lista de promoção fica acima da prévia na ordem de desenho: aberta, ela cobre o mapa e
	# não some atrás de outro cartão.
	_painel_das_promocoes(raiz)
	_botao_turno(raiz)
	_painel_do_minimapa(raiz)
	# A placa da vez entra depois do botão do turno e do minimapa, mas antes dos painéis: ela
	# mora no centro de baixo, onde nada mais encosta, e não deve cobrir sobreposição nenhuma.
	_placa_da_vez(raiz)
	_painel_da_cidade(raiz)
	_painel_da_casa(raiz)
	_painel_do_progresso(raiz)
	_painel_do_fim(raiz)
	# A tela de tecnologia é a última da árvore: fica por cima de tudo e a abertura
	# dela fecha o painel da cidade, para nunca haver duas sobreposições abertas.
	_tela_da_tecnologia(raiz)
	# A diplomacia entra depois, e por isso cobre até a tela de tecnologia: quem abre
	# uma fecha a outra, mas a ordem de desenho tem que bater com essa promessa.
	_tela_da_diplomacia(raiz)
	# A escolha em lista entra por último entre as sobreposições, então fica por cima da
	# tecnologia e da diplomacia. Quem fecha as outras é o main, no mesmo gesto que abre esta.
	_tela_das_escolhas(raiz)
	# Os atalhos do F1 entram por cima de tudo que é do jogo, e por baixo só do menu e da tela
	# de partida nova: aberto, ele cobre até a tecnologia e a diplomacia, porque quem aperta F1
	# quer ler a lista, não conviver com dois cartões.
	_painel_de_atalhos(raiz)
	# O menu sai numa camada própria, acima de tudo: aberto, ele apaga o HUD inteiro em vez de
	# deixar a barra do turno, os avisos e o cartão da unidade aparecendo atrás da cortina.
	var camada_do_menu := Control.new()
	camada_do_menu.name = "CamadaDoMenu"
	camada_do_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada_do_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(camada_do_menu)
	_raiz_do_hud = raiz
	# Duas peças do HUD dependem do tamanho do quadro lógico: a coluna de avisos, que encosta na
	# borda direita, e o cartão de tecnologia, que encolhe em tela mais larga que 16:9. Ancorar
	# resolve a largura da coluna; o cartão precisa de conta, e a conta é refeita aqui.
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_ao_mudar_a_tela):
		vp.size_changed.connect(_ao_mudar_a_tela)
	_painel_do_menu(camada_do_menu)
	# A partida nova é montada por último e em CanvasLayer próprio: ela é a primeira coisa
	# que o jogador vê antes de existir partida, e nada do HUD pode aparecer atrás dela.
	_tela_da_partida_nova()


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


# Coluna de avisos: 360 de largura, 16 px de margem da borda direita e topo em 72, a mesma faixa
# do painel da cidade e do cartão de pesquisa.
const AVISOS_LARGURA := 360.0
const AVISOS_ALTURA := 300.0
const AVISOS_Y := 72.0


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


# Medidas do cartão da unidade, tiradas dos tokens: a linha de ações reflui quando um
# botão some, então a altura do cartão muda com ela e nada pode ser pixel solto por botão.
const UNIDADE_X := T.MARGEM_TELA
const UNIDADE_LARGURA := 380.0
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
const UNIDADE_Y_DAS_ACOES := 78.0
const UNIDADE_Y_DA_AJUDA := UNIDADE_Y_DAS_ACOES + UNIDADE_PASSO_DA_FILEIRA
const UNIDADE_ALTURA_DA_AJUDA := 20.0
const UNIDADE_ALTURA := UNIDADE_Y_DA_AJUDA + UNIDADE_ALTURA_DA_AJUDA + T.ESPACO_2
# O topo fica na linha de base do cartão da prévia: encolher só a altura mantém os dois
# cartões alinhados em cima, que é como eles se leem juntos.
const UNIDADE_Y := ALTURA - T.MARGEM_TELA - UNIDADE_ALTURA
# A placa da promoção para em cima do cartão da unidade, à esquerda como ele: 250 deixa a lista
# inteira (até duas opções e o Fechar) acima do topo do cartão, que cresce para cima.
const PROMOCAO_X := T.MARGEM_TELA
const PROMOCAO_Y := 250.0
const PROMOCAO_LARGURA := 380.0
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


func _cartao_da_unidade(raiz: Control) -> void:
	# O cartão tem duas linhas de conteúdo antes das ações: nome com vida e detalhe. A
	# linha de ações fica no fluxo abaixo delas, e a ajuda fecha o cartão. Cartão sem ação
	# encolhe até a ajuda, em vez de guardar um vão vazio no rodapé.
	_cartao_unidade = _painel(CARTAO, UNIDADE_X, UNIDADE_Y, UNIDADE_LARGURA, UNIDADE_ALTURA,
		T.RAIO_CARTAO, BORDA, true)
	# Preso no rodapé esquerdo: em tela mais alta que 16:9 (1280x960 dá 1200 de altura lógica)
	# o cartão desce junto com o canto em vez de ficar boiando 300 unidades acima dele.
	_ancorar_a_esquerda_e_embaixo(_cartao_unidade, T.MARGEM_TELA)
	_cartao_unidade.visible = false
	raiz.add_child(_cartao_unidade)
	# Verde de unidade na lombada: o mesmo gesto de identificação do cartão de pesquisa, para
	# a família do cartão ser dita pela cor antes do texto.
	_faixa_unidade = _faixa_do_cartao(_cartao_unidade, VERDE, UNIDADE_ALTURA)

	_lbl_unid_nome = _rotulo("Colono", T.TEXTO_CORPO, TEXTO)
	_lbl_unid_nome.position = Vector2(16.0, 10.0)
	_lbl_unid_nome.size = Vector2(200.0, 24.0)
	_lbl_unid_nome.clip_text = true
	_lbl_unid_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_unidade.add_child(_lbl_unid_nome)

	_lbl_unid_vida = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_unid_vida.position = Vector2(216.0, 13.0)
	_lbl_unid_vida.size = Vector2(148.0, 20.0)
	_lbl_unid_vida.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cartao_unidade.add_child(_lbl_unid_vida)

	# Barra de vida: trilho fixo e preenchimento proporcional a VIDA_CHEIA.
	_trilho_unidade = _painel(T.CARTAO_ALTO, 16.0, 40.0, 348.0, 4.0, T.RAIO_BARRA, BORDA)
	_cartao_unidade.add_child(_trilho_unidade)

	_barra_unidade = _painel(VERDE, 16.0, 40.0, 0.0, 4.0, T.RAIO_BARRA, T.SEM_BORDA)
	_cartao_unidade.add_child(_barra_unidade)

	_lbl_unid_detalhe = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_unid_detalhe.position = Vector2(16.0, 52.0)
	_lbl_unid_detalhe.size = Vector2(348.0, 20.0)
	_lbl_unid_detalhe.clip_text = true
	_lbl_unid_detalhe.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_unidade.add_child(_lbl_unid_detalhe)

	# A grade comporta oito ações, e a fileira de uma unidade nunca passa de cinco: cada botão
	# nasce com o rótulo e a tecla da tabela, sem uma segunda cópia do texto aqui. Só o
	# trabalhador carrega o Construir, então oito slots cobrem todas as combinações.
	_btn_atacar = _acao(ACOES.ROTULOS[ACOES.ATACAR], false)
	_btn_atacar.pressed.connect(_pedir_atacar)
	_btn_atacar.visible = false
	_apagar_controle(_btn_atacar, true)
	_cartao_unidade.add_child(_btn_atacar)

	_btn_fundar = _acao(ACOES.ROTULOS[ACOES.FUNDAR], true)
	_btn_fundar.pressed.connect(func(): pedido_fundar.emit())
	_cartao_unidade.add_child(_btn_fundar)

	# Construir é a ação do trabalhador: ele ergue a melhoria que o cartão julgou possível na
	# casa onde está. A ordem leva o id da melhoria, não um "constrói o que der".
	_btn_melhorar = _acao(ACOES.ROTULOS[ACOES.MELHORAR], false)
	_btn_melhorar.pressed.connect(_pedir_acao.bind(ACOES.MELHORAR))
	_cartao_unidade.add_child(_btn_melhorar)

	# Parar a rota é ordem do jogador: o botão só entra na linha quando a unidade tem rota
	# agendada, porque sem rota não existe o que parar.
	_btn_parar = _acao(ACOES.ROTULOS[ACOES.PARAR], false)
	_btn_parar.pressed.connect(_pedir_parar)
	_cartao_unidade.add_child(_btn_parar)

	# As ações que cada tipo de unidade tem nascem todas aqui e só aparecem quando a tabela
	# manda: assim a fileira não depende de quem chegou por último nem de ordem de criação.
	_btn_explorar = _acao(ACOES.ROTULOS[ACOES.EXPLORAR], false)
	_btn_explorar.pressed.connect(_pedir_acao.bind(ACOES.EXPLORAR))
	_cartao_unidade.add_child(_btn_explorar)

	_btn_fortificar = _acao(ACOES.ROTULOS[ACOES.FORTIFICAR], false)
	_btn_fortificar.pressed.connect(_pedir_acao.bind(ACOES.FORTIFICAR))
	_cartao_unidade.add_child(_btn_fortificar)

	# Promover não manda ordem como as outras: abre a lista, porque a promoção precisa de nome.
	_btn_promover = _acao(ACOES.ROTULOS[ACOES.PROMOVER], false)
	_btn_promover.pressed.connect(_abrir_promocao)
	_cartao_unidade.add_child(_btn_promover)

	_btn_dormir = _acao(ACOES.ROTULOS[ACOES.DORMIR], false)
	_btn_dormir.pressed.connect(_pedir_acao.bind(ACOES.DORMIR))
	_cartao_unidade.add_child(_btn_dormir)

	_btn_desbandar = _acao(ACOES.ROTULOS[ACOES.DESBANDAR], false)
	_btn_desbandar.pressed.connect(_pedir_acao.bind(ACOES.DESBANDAR))
	_cartao_unidade.add_child(_btn_desbandar)

	_lbl_unid_ajuda = _rotulo("Botão direito move", T.TEXTO_NOTA, SECUNDARIO)
	_lbl_unid_ajuda.position = Vector2(float(T.MARGEM_CARTAO), UNIDADE_Y_DA_AJUDA)
	_lbl_unid_ajuda.size = Vector2(UNIDADE_INTERNA, UNIDADE_ALTURA_DA_AJUDA)
	_cartao_unidade.add_child(_lbl_unid_ajuda)

	_linha_de_acoes()


func _acao(texto: String, primaria: bool) -> Button:
	# Botão de ação do cartão: herda cor, borda, raio e os quatro estados do botão comum, e
	# o que muda vem dos tokens, não de número solto. A tipografia é a de ação (13 px), o
	# respiro interno é ESPACO_3 e a medida é a coluna fixa do fluxo: toda ação tem o mesmo
	# tamanho, então nenhuma fica maior ou menor por causa do texto que carrega.
	var botao := _botao(texto, primaria)
	botao.add_theme_font_size_override("font_size", T.TEXTO_ACAO)
	for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
		var caixa: StyleBox = botao.get_theme_stylebox(estado)
		if caixa is StyleBoxFlat:
			var estilo: StyleBoxFlat = caixa
			estilo.content_margin_left = float(T.ESPACO_3)
			estilo.content_margin_right = float(T.ESPACO_3)
	botao.custom_minimum_size = Vector2(UNIDADE_LARGURA_DA_GRADE, UNIDADE_ALTURA_DA_ACAO)
	botao.size = botao.custom_minimum_size
	return botao


func _linha_de_acoes() -> void:
	# Fluxo da esquerda para a direita: o botão que não vale para a unidade sai da linha e o
	# seguinte encosta no primeiro, sem buraco no meio. Entra a ação de classe (Atacar de quem
	# tem força, Fundar do colono) e o Parar de quem tem rota. Ação de classe sem possibilidade
	# fica apagada e escreve o motivo na ajuda; classe que não tem a ação não ganha botão
	# nenhum, porque condição normal da classe não é erro do jogador. Sem ação nenhuma a ajuda
	# sobe para a linha dos botões com a frase do estado vazio, e o cartão encolhe sem vão.
	if _cartao_unidade == null:
		return
	var botoes := _botoes_das_acoes()
	for chave in botoes.keys():
		var escondido: Button = botoes[chave]
		if escondido != null:
			escondido.visible = false
	var acoes := []
	for item in _acoes_da_unidade:
		var botao: Button = botoes.get(String(item.get("id", "")), null)
		if botao == null:
			continue
		botao.visible = true
		# O rótulo vem da tabela a cada atualização: o Construir do trabalhador leva o nome da
		# obra que ele vai erguer, então o texto do botão não pode ficar preso ao da criação.
		botao.text = String(item.get("rotulo", botao.text))
		_apagar_controle(botao, not bool(item.get("disponivel", false)))
		acoes.append({"botao": botao, "colunas": maxi(1, int(item.get("colunas", 1)))})
	# Grade de três colunas, da esquerda para a direita e de cima para baixo, na ordem da
	# tabela de ações: cinco ações cabem em duas fileiras e o cartão cresce para cima (ele é
	# ancorado no rodapé), nunca para fora da tela. O item pode pedir mais de uma coluna: é o
	# caso do Construir do trabalhador, que escreve o nome da obra no rótulo.
	var colunas := UNIDADE_COLUNAS_DA_ACAO
	var fileira := 0
	var usadas := 0
	var altura_das_fileiras := 0
	for acao in acoes:
		var botao: Button = acao["botao"]
		var vao := mini(int(acao["colunas"]), colunas)
		if usadas + vao > colunas:
			fileira += 1
			usadas = 0
		var largura := float(vao) * UNIDADE_LARGURA_DA_GRADE + float(vao - 1) * float(T.ESPACO_2)
		botao.custom_minimum_size = Vector2(largura, UNIDADE_ALTURA_DA_ACAO)
		botao.size = botao.custom_minimum_size
		botao.position = Vector2(
			float(T.MARGEM_CARTAO) + float(usadas) * (UNIDADE_LARGURA_DA_GRADE + float(T.ESPACO_2)),
			UNIDADE_Y_DAS_ACOES + float(fileira) * UNIDADE_PASSO_DA_FILEIRA)
		usadas += vao
	var fileiras := 0 if acoes.is_empty() else fileira + 1
	var altura_dos_botoes := UNIDADE_Y_DAS_ACOES + float(fileiras) * UNIDADE_PASSO_DA_FILEIRA
	var altura := altura_dos_botoes + UNIDADE_ALTURA_DA_AJUDA + T.ESPACO_2
	if _lbl_unid_ajuda != null:
		_lbl_unid_ajuda.position.y = altura_dos_botoes
		_lbl_unid_ajuda.text = _texto_da_ajuda()
		# O motivo do botão apagado é leitura neutra: vermelho é de recusa depois que o
		# jogador agiu, e uma condição normal da classe nunca foi erro dele.
		_pintar_texto(_lbl_unid_ajuda, SECUNDARIO)
	_cartao_unidade.size.y = altura
	# Ancorado pelo rodapé: com a segunda fileira o cartão cresce para cima e continua inteiro
	# dentro da tela. Mexer só na altura deixaria a base 28 px fora do canto inferior direito.
	_ancorar_a_esquerda_e_embaixo(_cartao_unidade, T.MARGEM_TELA)
	# A lombada acompanha o cartão: ela é o que fecha a peça visualmente e não pode parar no
	# meio quando a unidade ganha a segunda fileira de ações.
	if _faixa_unidade != null:
		_faixa_unidade.size.y = maxf(altura - 20.0, 8.0)


func _texto_da_ajuda() -> String:
	# Ajuda do cartão: o motivo do primeiro botão apagado, na ordem da fileira, que é a ordem em
	# que o jogador os vê. Com tudo aceso, o trabalhador diz o que vai erguer e em quantos turnos
	# (o clique precisa ter nome e preço na tela), depois a nota do tipo e, para quem não tem
	# nota, a frase de movimento. Nenhuma das frases acusa o jogador.
	for item in _acoes_da_unidade:
		if bool(item.get("disponivel", true)):
			continue
		var motivo := String(item.get("motivo", ""))
		if motivo != "":
			return motivo
	if _unidade_pode_melhorar and not _unidade_melhoria.is_empty():
		return _frase_da_obra()
	var nota := ACOES.nota(_unidade_tipo)
	if nota != "":
		return nota
	return "Botão direito move"


func _frase_da_obra() -> String:
	# Nome e turnos da melhoria oferecida: "Fazenda: 4 turnos de obra". Singular só para a obra
	# de um turno, que é o piso de melhorias.gd.
	var nome := String(_unidade_melhoria.get("nome", ""))
	var turnos := int(_unidade_melhoria.get("turnos", 0))
	if nome.is_empty() or turnos <= 0:
		return "Botão direito move"
	return "%s: %d %s de obra" % [nome, turnos, "turno" if turnos == 1 else "turnos"]


func _botoes_das_acoes() -> Dictionary:
	# O nome de cada ação é o mesmo da tabela da simulação: é o que liga o item julgado ao
	# botão que já existe, sem o painel guardar uma segunda cópia da lista.
	return {
		ACOES.ATACAR: _btn_atacar,
		ACOES.FUNDAR: _btn_fundar,
		ACOES.MELHORAR: _btn_melhorar,
		ACOES.EXPLORAR: _btn_explorar,
		ACOES.FORTIFICAR: _btn_fortificar,
		ACOES.PROMOVER: _btn_promover,
		ACOES.DORMIR: _btn_dormir,
		ACOES.PARAR: _btn_parar,
		ACOES.DESBANDAR: _btn_desbandar,
	}


func _painel_das_promocoes(raiz: Control) -> void:
	# Placa própria, encostada acima do cartão da unidade: escolher promoção é decisão, e a
	# lista tem nome e efeito, o que não cabe na grade de três colunas dos botões de postura.
	_painel_promocao = _painel(CARTAO, PROMOCAO_X, PROMOCAO_Y, PROMOCAO_LARGURA,
		PROMOCAO_ALTURA_MINIMA, T.RAIO_CARTAO, BORDA, true)
	_faixa_promocao = _faixa_do_cartao(_painel_promocao, VERDE, PROMOCAO_ALTURA_MINIMA)
	_lbl_promocao_titulo = _rotulo("Promoções", T.TEXTO_1, SECUNDARIO)
	_lbl_promocao_titulo.position = Vector2(float(T.MARGEM_CARTAO), 9.0)
	_lbl_promocao_titulo.size = Vector2(PROMOCAO_INTERNA, 18.0)
	_lbl_promocao_titulo.clip_text = true
	_lbl_promocao_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_promocao.add_child(_lbl_promocao_titulo)
	_painel_promocao.visible = false
	raiz.add_child(_painel_promocao)


func promocao_aberta() -> bool:
	return _painel_promocao != null and _painel_promocao.visible


func abrir_promocao() -> void:
	# Porta pública para o atalho V do main: teclado e botão abrem a mesma placa.
	_abrir_promocao()


func opcoes_da_promocao() -> int:
	# Conta só as opções, sem o Fechar: é o número que a prova de tela confere.
	return maxi(0, _botoes_da_promocao.size() - 1)


func _abrir_promocao() -> void:
	if _painel_promocao == null:
		return
	if not bool(_promocao_do_cartao.get("pode", false)):
		# Botão apagado já escreve o motivo na ajuda do cartão; abrir uma placa vazia seria
		# prometer escolha que a regra não dá.
		return
	_desenhar_promocao()
	_painel_promocao.visible = true


func fechar_promocao() -> void:
	for antigo in _botoes_da_promocao:
		if is_instance_valid(antigo):
			antigo.queue_free()
	_botoes_da_promocao = []
	if _painel_promocao != null:
		_painel_promocao.visible = false


func _escolher_promocao(promocao: String) -> void:
	var unidade := _unidade_em_exibicao
	fechar_promocao()
	if unidade >= 0 and promocao != "":
		pedido_promocao.emit(unidade, promocao)


func _desenhar_promocao() -> void:
	for antigo in _botoes_da_promocao:
		if is_instance_valid(antigo):
			antigo.queue_free()
	_botoes_da_promocao = []
	var xp := int(_promocao_do_cartao.get("xp", 0))
	var nivel := int(_promocao_do_cartao.get("nivel", 0))
	var marco := int(_promocao_do_cartao.get("proximo_marco", -1))
	var titulo := "Promoção  ·  nível %d  ·  %d de experiência" % [nivel, xp]
	if marco > 0:
		titulo = "%s  ·  próxima em %d" % [titulo, marco]
	_lbl_promocao_titulo.text = titulo
	var y := 30.0
	for bruto in _promocao_do_cartao.get("opcoes", []):
		var opcao: Dictionary = bruto
		var botao := _acao("%s  ·  %s" % [String(opcao.get("nome", "")),
			String(opcao.get("efeito", ""))], true)
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.clip_text = true
		botao.custom_minimum_size = Vector2(PROMOCAO_INTERNA, UNIDADE_ALTURA_DA_ACAO)
		botao.size = botao.custom_minimum_size
		botao.position = Vector2(float(T.MARGEM_CARTAO), y)
		botao.pressed.connect(_escolher_promocao.bind(String(opcao.get("id", ""))))
		_painel_promocao.add_child(botao)
		_botoes_da_promocao.append(botao)
		y += UNIDADE_ALTURA_DA_ACAO + float(T.ESPACO_2)
	var fechar := _acao("Fechar", false)
	fechar.custom_minimum_size = Vector2(PROMOCAO_INTERNA, UNIDADE_ALTURA_DA_ACAO)
	fechar.size = fechar.custom_minimum_size
	fechar.position = Vector2(float(T.MARGEM_CARTAO), y)
	fechar.pressed.connect(fechar_promocao)
	_painel_promocao.add_child(fechar)
	_botoes_da_promocao.append(fechar)
	y += UNIDADE_ALTURA_DA_ACAO + 12.0
	_painel_promocao.size.y = y
	if _faixa_promocao != null:
		_faixa_promocao.size.y = maxf(y - 20.0, 8.0)


func _cartao_da_previa(raiz: Control) -> void:
	# A prévia do combate não é um segundo cartão: é uma faixa de 380 x 150 com o mesmo pé do
	# cartão da unidade, e quem diz o x e o y é _por_a_previa_ao_lado_do_cartao(), a cada vez que
	# ela aparece. Nasce aqui no lugar do cartão só para ter tamanho e estilo iguais aos dele.
	_cartao_previa = _painel(CARTAO, UNIDADE_X, UNIDADE_Y, UNIDADE_LARGURA, UNIDADE_ALTURA,
		T.RAIO_CARTAO, BORDA, true)
	# Mesmo rodapé do cartão da unidade: em 900 a base fica em 734, e a âncora mantém a linha
	# de base igual em qualquer altura de tela.
	_ancorar_a_esquerda_e_embaixo(_cartao_previa, T.MARGEM_TELA)
	_cartao_previa.visible = false
	raiz.add_child(_cartao_previa)
	# Vermelho na lombada: prévia de ataque é a família do combate, e é a única cor da tela
	# que anuncia consequência antes de o jogador clicar.
	_faixa_do_cartao(_cartao_previa, VERMELHO, 150.0)

	var rotulo := _rotulo("PRÉVIA DO ATAQUE", T.TEXTO_1, FRACO)
	rotulo.position = Vector2(16.0, 10.0)
	_cartao_previa.add_child(rotulo)

	_lbl_prev_mata = _rotulo("mata", T.TEXTO_1, VERMELHO)
	_lbl_prev_mata.position = Vector2(304.0, 10.0)
	_lbl_prev_mata.size = Vector2(60.0, 18.0)
	_lbl_prev_mata.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cartao_previa.add_child(_lbl_prev_mata)

	_lbl_prev_alvo = _rotulo("", T.TEXTO_2, TEXTO)
	_lbl_prev_alvo.position = Vector2(16.0, 32.0)
	_lbl_prev_alvo.size = Vector2(348.0, 22.0)
	_cartao_previa.add_child(_lbl_prev_alvo)

	_lbl_prev_volta = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_prev_volta.position = Vector2(16.0, 58.0)
	_lbl_prev_volta.size = Vector2(348.0, 20.0)
	_cartao_previa.add_child(_lbl_prev_volta)

	# O preço do ataque em movimento, na mesma linguagem do cartão da unidade: o número que
	# o combate desconta aparece antes do clique, e não só depois, quando já não há volta.
	_lbl_prev_custo = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_prev_custo.position = Vector2(16.0, 82.0)
	_lbl_prev_custo.size = Vector2(348.0, 20.0)
	_cartao_previa.add_child(_lbl_prev_custo)

	# Com a previsão recusada, o motivo ocupa o lugar dos números, em texto apagado.
	_lbl_prev_motivo = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_prev_motivo.position = Vector2(16.0, 32.0)
	_lbl_prev_motivo.size = Vector2(348.0, 76.0)
	_lbl_prev_motivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cartao_previa.add_child(_lbl_prev_motivo)


func _botao_turno(raiz: Control) -> void:
	_btn_turno = _botao("Próximo turno  N", true)
	_btn_turno.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	# 280x52 em vez dos 204 de antes: o rótulo de repouso ganhou o aviso de quantas unidades
	# ainda esperam ordem, e "2 sem ordem  ·  Próximo turno  N" mede 218 px na fonte de ação.
	# Com 36 px de recheio à esquerda (a seta) e 20 à direita, 280 deixa 224 px de texto.
	_btn_turno.offset_left = -300.0
	# O botão subiu 164 px em 10/12/2026 para o minimapa ocupar o canto e mais 34 px no mesmo
	# dia, quando o dono pediu o minimapa com a mesma largura do botão: a caixa do mapa passou a
	# 280x190 e vai de 20 a 210 px da borda de baixo, então o botão pousa 8 px acima dela, com a
	# mesma borda direita e a mesma altura de 52.
	_btn_turno.offset_top = -270.0
	_btn_turno.offset_right = -20.0
	_btn_turno.offset_bottom = -218.0
	var caixa := _btn_turno.get_theme_stylebox("normal")
	if caixa is StyleBoxFlat:
		# O rótulo começa depois da seta: 36 px de recheio à esquerda abrem o espaço dela, e
		# os quatro estados recebem o mesmo recheio para o texto não pular no cursor.
		for estado in ["normal", "hover", "pressed"]:
			var estilo := _btn_turno.get_theme_stylebox(estado)
			if estilo is StyleBoxFlat:
				var roupa: StyleBoxFlat = estilo.duplicate()
				roupa.content_margin_left = 36.0
				roupa.content_margin_right = 20.0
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


# ------------------------------------------------------------------ atalhos (F1)
#
# A legenda morava em duas linhas dentro da fita, com fonte que encolhia até 12 px para caber:
# é o que o dono leu como "muito verboso e muita informação condensada" na ressalva 1. O F1
# passou a abrir um cartão de leitura com a mesma lista em duas colunas, tecla e frase. A fita
# não escreve mais atalho nenhum no estado normal. O texto corrido continua montado em
# `_lbl_dica`, escondido, porque é dele que saem as medidas geométricas da barra.
#
# São vinte e cinco atalhos e não os treze da legenda antiga: os que moram em botão (B, C, N,
# A) também entram, porque aqui há espaço para dizer o que cada um faz. A ordem é a do uso, não
# a do alfabeto: primeiro o que se faz no mapa e na unidade, depois o que abre tela.
#
# Fatia 5 do doc 96: do trigésimo primeiro atalho em diante o mesmo cartão ganha campo de busca,
# contador e uma terceira coluna. Com os 25 de hoje ele não muda de tamanho nem de desenho; o
# estado de busca existe para quando a lista crescer e a prova o mede com uma lista de 36.
const ATALHOS_DE_MAPA := [
	{"tecla": "Meio", "acao": "Arrasta o mapa"},
	{"tecla": "Direito", "acao": "Move a unidade para a casa"},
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
# são 25, e é por isso que a prova monta uma lista de 36 para medir o estado dormente.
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


func _painel_de_atalhos(raiz: Control) -> void:
	# A cortina escurece o mapa atrás e para o clique: o painel é de leitura, e com ele aberto
	# nenhum clique chega ao tabuleiro por engano.
	_capa_atalhos = _painel(_tinta_com_alfa(Color(0.0, 0.0, 0.0), 0.45), 0.0, 0.0, largura_da_tela(),
		altura_da_tela(), 0, T.SEM_BORDA)
	_capa_atalhos.name = "CapaDosAtalhos"
	_capa_atalhos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capa_atalhos.mouse_filter = Control.MOUSE_FILTER_STOP
	_capa_atalhos.visible = false
	raiz.add_child(_capa_atalhos)

	_cartao_atalhos = _painel(T.CARTAO, 0.0, 0.0, ATALHOS_LARGURA, ATALHOS_ALTURA, T.RAIO_TELA,
		BORDA, true)
	_cartao_atalhos.set_anchors_preset(Control.PRESET_CENTER)
	_cartao_atalhos.offset_left = -ATALHOS_LARGURA * 0.5
	_cartao_atalhos.offset_top = -ATALHOS_ALTURA * 0.5
	_cartao_atalhos.offset_right = ATALHOS_LARGURA * 0.5
	_cartao_atalhos.offset_bottom = ATALHOS_ALTURA * 0.5
	_cartao_atalhos.mouse_filter = Control.MOUSE_FILTER_STOP
	_capa_atalhos.add_child(_cartao_atalhos)

	var titulo := _rotulo("ATALHOS DE TECLADO", T.TEXTO_3, TEXTO)
	titulo.position = Vector2(T.MARGEM_CARTAO, 18.0)
	_cartao_atalhos.add_child(titulo)
	_lbl_atalhos_fecha = _rotulo("F1 ou Esc fecha", T.TEXTO_1, T.FRACO)
	_lbl_atalhos_fecha.name = "FechaOsAtalhos"
	_lbl_atalhos_fecha.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cartao_atalhos.add_child(_lbl_atalhos_fecha)

	# Campo, contador e aviso de vazio nascem escondidos: quem os mostra é o modo busca.
	_busca_atalhos = _campo_de_texto("Buscar por tecla ou ação", 40)
	_busca_atalhos.name = "BuscaDosAtalhos"
	_busca_atalhos.visible = false
	_busca_atalhos.text_changed.connect(_ao_mudar_busca)
	_busca_atalhos.gui_input.connect(_tecla_da_busca)
	_cartao_atalhos.add_child(_busca_atalhos)
	_lbl_atalhos_conta = _rotulo("", T.TEXTO_1, T.FRACO)
	_lbl_atalhos_conta.name = "ContaDosAtalhos"
	_lbl_atalhos_conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_atalhos_conta.visible = false
	_cartao_atalhos.add_child(_lbl_atalhos_conta)
	_lbl_atalhos_vazio = _rotulo("Nenhum atalho com esse texto", T.TEXTO_1, T.FRACO)
	_lbl_atalhos_vazio.name = "VazioDosAtalhos"
	_lbl_atalhos_vazio.visible = false
	_cartao_atalhos.add_child(_lbl_atalhos_vazio)

	montar_atalhos(atalhos_do_catalogo())


# A lista do catálogo, na ordem do cartão: primeiro mapa e unidade, depois tela e partida.
func atalhos_do_catalogo() -> Array:
	var lista: Array = []
	for grupo in [ATALHOS_DE_MAPA, ATALHOS_DE_TELA]:
		for item in grupo:
			lista.append({"tecla": String(item["tecla"]), "acao": String(item["acao"])})
	return lista


# Recria as linhas do cartão para a lista recebida. O cartão de hoje chama com os 25 atalhos do
# catálogo; a prova chama com 36 para medir o modo busca, que o catálogo ainda não alcança.
func montar_atalhos(itens: Array) -> void:
	if _cartao_atalhos == null:
		return
	_atalhos_lista.clear()
	for item in itens:
		_atalhos_lista.append({"tecla": String(item["tecla"]), "acao": String(item["acao"])})
	_atalhos_com_busca = _atalhos_lista.size() > ATALHOS_SEM_BUSCA
	_limpar_atalhos_desenhados()
	_busca_atalhos.visible = _atalhos_com_busca
	_lbl_atalhos_conta.visible = _atalhos_com_busca
	if _atalhos_com_busca:
		var x := float(T.MARGEM_CARTAO)
		_busca_atalhos.position = Vector2(x, ATALHOS_BUSCA_Y)
		_busca_atalhos.size = Vector2(
			ATALHOS_LARGURA_COM_BUSCA - 2.0 * x - ATALHOS_BUSCA_VAO, ATALHOS_BUSCA_ALTURA)
		_lbl_atalhos_conta.position = Vector2(
			ATALHOS_LARGURA_COM_BUSCA - x - 120.0, ATALHOS_BUSCA_Y + 6.0)
		_lbl_atalhos_conta.size = Vector2(120.0, 20.0)
		_lbl_atalhos_vazio.position = Vector2(x, ATALHOS_TOPO_COM_BUSCA)
		_lbl_atalhos_vazio.size = Vector2(ATALHOS_LARGURA_COM_BUSCA - 2.0 * x, 20.0)
		for i in _atalhos_lista.size():
			_linha_de_atalho(0.0, 0.0, String(_atalhos_lista[i]["tecla"]),
				String(_atalhos_lista[i]["acao"]))
		_busca_atalhos.text = ""
		_aplicar_busca("")
		return
	# Sem busca: duas colunas com cabeçalho de grupo, exatamente o desenho que o dono aprovou.
	# A divisão é a do catálogo de 25 (14 de mapa e 11 de tela); a lista curta é aparada no
	# tamanho dela para a coluna da direita não pedir índice que não existe.
	var divisao := mini(ATALHOS_DE_MAPA.size(), _atalhos_lista.size())
	var colunas := [
		{"x": float(T.MARGEM_CARTAO), "titulo": "MAPA E UNIDADE", "de": 0,
			"ate": divisao},
		{"x": float(T.MARGEM_CARTAO) + ATALHOS_COLUNA + 24.0, "titulo": "TELAS E PARTIDA",
			"de": divisao, "ate": _atalhos_lista.size()},
	]
	var linhas_da_coluna := 0
	for coluna in colunas:
		var x: float = float(coluna["x"])
		var cabecalho := _rotulo(String(coluna["titulo"]), T.TEXTO_1, T.FRACO)
		cabecalho.position = Vector2(x, 62.0)
		_cartao_atalhos.add_child(cabecalho)
		_cabecalhos_atalhos.append(cabecalho)
		var y := ATALHOS_TOPO
		for i in range(int(coluna["de"]), int(coluna["ate"])):
			_linha_de_atalho(x, y, String(_atalhos_lista[i]["tecla"]),
				String(_atalhos_lista[i]["acao"]))
			y += ATALHOS_LINHA
		linhas_da_coluna = maxi(linhas_da_coluna, int(coluna["ate"]) - int(coluna["de"]))
	_lbl_atalhos_vazio.visible = false
	# O cartão de 25 cabe em 420; a partir da 16ª linha de uma coluna (30 itens, 14 numa e 16
	# na outra) ele cresce o necessário para a última linha não cair fora. Acima de 30 quem
	# assume é o modo busca, então este crescimento tem teto: 454 px de altura no máximo.
	_dimensionar_cartao_de_atalhos(maxf(ATALHOS_ALTURA,
		ATALHOS_TOPO + float(linhas_da_coluna) * ATALHOS_LINHA + 16.0))


# Apaga as linhas e os cabeçalhos desenhados, para o cartão poder ser remontado do zero.
func _limpar_atalhos_desenhados() -> void:
	for linha in _linhas_atalhos:
		for chave in ["caixa", "rotulo"]:
			var no: Control = linha[chave]
			if no != null:
				_cartao_atalhos.remove_child(no)
				no.free()
	_linhas_atalhos.clear()
	for cabecalho in _cabecalhos_atalhos:
		var rotulo: Control = cabecalho
		if rotulo != null:
			_cartao_atalhos.remove_child(rotulo)
			rotulo.free()
	_cabecalhos_atalhos.clear()


# Centraliza o cartão no tamanho pedido. A largura vem do modo (672 sem busca, 980 com busca) e
# o rótulo do canto anda com ela; a altura cresce com as fileiras quando a lista é longa.
func _dimensionar_cartao_de_atalhos(altura: float) -> void:
	var largura := ATALHOS_LARGURA_COM_BUSCA if _atalhos_com_busca else ATALHOS_LARGURA
	_cartao_atalhos.set_anchors_preset(Control.PRESET_CENTER)
	_cartao_atalhos.offset_left = -largura * 0.5
	_cartao_atalhos.offset_top = -altura * 0.5
	_cartao_atalhos.offset_right = largura * 0.5
	_cartao_atalhos.offset_bottom = altura * 0.5
	if _lbl_atalhos_fecha != null:
		_lbl_atalhos_fecha.position = Vector2(largura - float(T.MARGEM_CARTAO) - 120.0, 22.0)
		_lbl_atalhos_fecha.size = Vector2(120.0, 20.0)


# Esc com o cursor na busca fecha o cartão aqui mesmo, como já faz o campo do renomeio: o
# LineEdit consome o cancelamento antes de o evento chegar ao main, então o Esc que fecha o
# cartão pelo caminho de sempre não rodava com o campo focado (medido no autoteste em
# 14/12/2026). Fechar por aqui também devolve o foco ao jogo, que é o que `alternar_legenda`
# faz ao fechar.
func _tecla_da_busca(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo \
			and evento.keycode == KEY_ESCAPE:
		alternar_legenda()
		_busca_atalhos.accept_event()


func _ao_mudar_busca(texto: String) -> void:
	_aplicar_busca(texto)


# Aplica o filtro ao cartão em modo busca: quem não casa some, quem casa se ajeita em três
# colunas, o contador diz quantos sobraram e a lista vazia tem frase própria. A conta do
# encontro é por trecho, sem acento e sem caixa, na tecla e na frase.
func _aplicar_busca(texto: String) -> void:
	if not _atalhos_com_busca or _busca_atalhos == null:
		return
	var alvo := _sem_acento(texto).strip_edges()
	var visiveis: Array = []
	for linha in _linhas_atalhos:
		var tecla := _sem_acento(String(linha["tecla"]))
		var acao := _sem_acento(String(linha["acao"]))
		if alvo.is_empty() or tecla.contains(alvo) or acao.contains(alvo):
			visiveis.append(linha)
	for linha in _linhas_atalhos:
		var mostrar: bool = visiveis.has(linha)
		var caixa: Control = linha["caixa"]
		var rotulo: Label = linha["rotulo"]
		if caixa != null:
			caixa.visible = mostrar
		if rotulo != null:
			rotulo.visible = mostrar
	for i in visiveis.size():
		var linha: Dictionary = visiveis[i]
		var coluna := i % ATALHOS_COLUNAS_COM_BUSCA
		var fileira := floori(float(i) / float(ATALHOS_COLUNAS_COM_BUSCA))
		var x := float(T.MARGEM_CARTAO) + float(coluna) * (ATALHOS_COLUNA + 24.0)
		var y := ATALHOS_TOPO_COM_BUSCA + float(fileira) * ATALHOS_LINHA
		var caixa: Control = linha["caixa"]
		var rotulo: Label = linha["rotulo"]
		if caixa != null:
			caixa.position = Vector2(x, y)
		if rotulo != null:
			rotulo.position = Vector2(x + ATALHOS_TECLA + 10.0, y)
	_lbl_atalhos_vazio.visible = visiveis.is_empty()
	_lbl_atalhos_conta.text = "%d de %d" % [visiveis.size(), _atalhos_lista.size()]
	var fileiras := ceili(float(visiveis.size()) / float(ATALHOS_COLUNAS_COM_BUSCA))
	var altura: float = maxf(ATALHOS_ALTURA,
		ATALHOS_TOPO_COM_BUSCA + float(fileiras) * ATALHOS_LINHA + 16.0)
	_dimensionar_cartao_de_atalhos(altura)


# Caixa baixa e sem acento, para "promocao" achar "Promoção da unidade".
func _sem_acento(texto: String) -> String:
	var saida := texto.to_lower()
	for letra in LETRAS_SEM_ACENTO:
		saida = saida.replace(letra, String(LETRAS_SEM_ACENTO[letra]))
	return saida


# Uma linha do painel: a tecla num quadrado e a frase ao lado. A tecla é papel escuro sobre o
# cartão claro, o mesmo desenho de tecla que a HUD usa nos botões, para o painel não inventar um
# segundo desenho para a mesma coisa.
func _linha_de_atalho(x: float, y: float, tecla: String, acao: String) -> void:
	var caixa := _painel(T.FUNDO, x, y, ATALHOS_TECLA, 18.0, T.RAIO_TECLA, T.BORDA_FORTE)
	_cartao_atalhos.add_child(caixa)
	var nome := _rotulo(tecla, T.TEXTO_TECLA, T.BORDA_DO_TOPO)
	nome.position = Vector2(0.0, 1.0)
	nome.size = Vector2(ATALHOS_TECLA, 16.0)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(nome)
	var frase := _rotulo(acao, T.TEXTO_1, T.TEXTO_SECUNDARIO)
	frase.position = Vector2(x + ATALHOS_TECLA + 10.0, y)
	frase.size = Vector2(ATALHOS_COLUNA - ATALHOS_TECLA - 10.0, 18.0)
	frase.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_atalhos.add_child(frase)
	_linhas_atalhos.append({"tecla": tecla, "acao": acao, "caixa": caixa, "rotulo": frase})


# A lista que o painel está mostrando, na ordem em que ele desenha. A bateria de prova lê a
# lista e as caixas daqui em vez de reprocessar as constantes.
func atalhos_do_painel() -> Array:
	var saida: Array = []
	for linha in _linhas_atalhos:
		saida.append({"tecla": String(linha["tecla"]), "acao": String(linha["acao"])})
	return saida


func caixa_de_cada_atalho(so_visiveis := false) -> Array:
	var saida: Array = []
	for linha in _linhas_atalhos:
		var caixa: Control = linha["caixa"]
		if caixa != null and (not so_visiveis or caixa.visible):
			saida.append(caixa.get_global_rect())
	return saida


# O que o cartão está mostrando agora, na ordem em que desenha: só as linhas visíveis.
func atalhos_visiveis() -> Array:
	var saida: Array = []
	for linha in _linhas_atalhos:
		var caixa: Control = linha["caixa"]
		if caixa != null and caixa.visible:
			saida.append({"tecla": String(linha["tecla"]), "acao": String(linha["acao"])})
	return saida


# Leitores do modo busca, para as provas: se o campo está na tela, o que ele tem escrito, o
# contador, a frase de lista vazia e a caixa do campo.
func busca_em_exibicao() -> bool:
	return _busca_atalhos != null and _busca_atalhos.visible


func texto_da_busca() -> String:
	if _busca_atalhos == null:
		return ""
	return String(_busca_atalhos.text)


func contador_da_busca() -> String:
	if _lbl_atalhos_conta == null or not _lbl_atalhos_conta.visible:
		return ""
	return String(_lbl_atalhos_conta.text)


func mensagem_dos_atalhos() -> String:
	if _lbl_atalhos_vazio == null or not _lbl_atalhos_vazio.visible:
		return ""
	return String(_lbl_atalhos_vazio.text)


func caixa_da_busca() -> Rect2:
	if _busca_atalhos == null or not _busca_atalhos.visible:
		return Rect2()
	return _busca_atalhos.get_global_rect()


func buscar_atalhos(texto: String) -> void:
	if _busca_atalhos == null:
		return
	_busca_atalhos.text = texto
	_aplicar_busca(texto)


func retangulo_do_cartao_de_atalhos() -> Rect2:
	if _cartao_atalhos == null:
		return Rect2()
	return _cartao_atalhos.get_global_rect()


func painel_de_atalhos_em_exibicao() -> bool:
	return _capa_atalhos != null and _capa_atalhos.visible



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


# Quantas unidades do jogador ainda têm movimento. O botão do turno é o único controle que
# gasta o turno inteiro, e descobrir depois de clicar que uma unidade ficou parada custa uma
# rodada: o número vai no rótulo de repouso, antes do clique, e não só no rótulo de confirmação.
func mostrar_pendentes(quantas: int) -> void:
	_pendentes = maxi(quantas, 0)
	if _btn_turno == null or _turno_armado:
		return
	_btn_turno.text = _texto_de_repouso()


func _texto_de_repouso() -> String:
	if _pendentes <= 0:
		return "Próximo turno  N"
	return "%d sem ordem  ·  Próximo turno  N" % _pendentes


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


func _painel_do_fim(raiz: Control) -> void:
	# Sobreposição única do jogo: escurece a tela e consome o clique para o mapa e os
	# botões de trás não reagirem debaixo dela. A cortina é o FUNDO da barra com a
	# opacidade de tela do token, para não entrar cor nova na paleta.
	var cortina: Color = T.FUNDO
	cortina.a = T.CORTINA_DA_TELA
	_painel_fim = _painel(cortina, 0.0, 0.0, largura_da_tela(), altura_da_tela(), 0, T.SEM_BORDA)
	_painel_fim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel_fim.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_fim.visible = false
	raiz.add_child(_painel_fim)

	var cartao := _painel(CARTAO, FIM_X, FIM_Y, FIM_LARGURA, FIM_ALTURA, T.RAIO_CARTAO, BORDA)
	# Cartão centrado na cortina, que agora é a tela inteira: o centro acompanha a janela.
	_ancorar_ao_centro(cartao)
	cartao.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_fim.add_child(cartao)

	_lbl_fim_titulo = _rotulo("", T.TEXTO_5, TEXTO)
	_lbl_fim_titulo.position = Vector2(24.0, 24.0)
	_lbl_fim_titulo.size = Vector2(FIM_LARGURA - 48.0, 30.0)
	_lbl_fim_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartao.add_child(_lbl_fim_titulo)

	_lbl_fim_motivo = _rotulo("", T.TEXTO_2, SECUNDARIO)
	_lbl_fim_motivo.position = Vector2(32.0, 78.0)
	_lbl_fim_motivo.size = Vector2(FIM_LARGURA - 64.0, 148.0)
	_lbl_fim_motivo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_fim_motivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cartao.add_child(_lbl_fim_motivo)

	_btn_nova_partida = _botao("Nova partida", true)
	_btn_nova_partida.position = Vector2((FIM_LARGURA - 200.0) * 0.5, 264.0)
	_btn_nova_partida.size = Vector2(200.0, 44.0)
	_btn_nova_partida.pressed.connect(_pedir_nova_partida)
	cartao.add_child(_btn_nova_partida)


func _painel_do_progresso(raiz: Control) -> void:
	# Um cartão só para as duas leituras do canto inferior esquerdo: o passo do tutorial
	# enquanto ele corre e, depois dele, o caminho da vitória com os números da partida.
	# Ele é papel solto sobre o mapa como as três fichas da coluna, então leva a mesma sombra
	# dura: sem ela era a única superfície da tela que flutuava, e a falta de contato lia como
	# cartão inacabado ao lado dos outros (medido em capturas/fichas.png: as fichas medem 3 px
	# de 29,32,37 sob o papel e este ia da borda direto ao mapa).
	_painel_prog = _painel(CARTAO, PROG_X, PROG_Y, PROG_LARGURA, PROG_ALTURA, T.RAIO_CARTAO, BORDA, true)
	_painel_prog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel_prog.visible = false
	raiz.add_child(_painel_prog)

	# Legenda e rodapé na menor medida da escala (TEXTO_1, 13 px), não em 12 px soltos: os dois
	# são a mesma voz das legendas de grupo do resto da tela, e o degrau de fora da escala era
	# o único texto de 12 px que sobrou no HUD.
	_lbl_prog_titulo = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_prog_titulo.position = Vector2(16.0, 10.0)
	_lbl_prog_titulo.size = Vector2(PROG_LARGURA - 32.0, 16.0)
	_painel_prog.add_child(_lbl_prog_titulo)

	_lbl_prog_texto = _rotulo("", T.TEXTO_1, TEXTO)
	_lbl_prog_texto.position = Vector2(16.0, 30.0)
	_lbl_prog_texto.size = Vector2(PROG_LARGURA - 32.0, PROG_ALTURA - 60.0)
	_lbl_prog_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_painel_prog.add_child(_lbl_prog_texto)

	_lbl_prog_rodape = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_prog_rodape.position = Vector2(16.0, PROG_ALTURA - 26.0)
	_lbl_prog_rodape.size = Vector2(PROG_LARGURA - 32.0, 16.0)
	_painel_prog.add_child(_lbl_prog_rodape)


# O cartão mede o texto que está dentro dele. O tutorial cabe em 104 (duas linhas), a lista da
# vitória não (três linhas, 54 px), e antes de medir era o rodapé que subia por cima do texto.
# A folga entre texto e rodapé é ESPACO_1, e o cartão cresce para baixo a partir de PROG_Y.
func _ajustar_cartao_progresso() -> void:
	if _painel_prog == null or _lbl_prog_texto == null or _lbl_prog_rodape == null:
		return
	var fonte := _lbl_prog_texto.get_theme_font("font")
	if fonte == null:
		return
	var tamanho := _lbl_prog_texto.get_theme_font_size("font_size")
	var medida: float = ceilf(fonte.get_multiline_string_size(String(_lbl_prog_texto.text),
		HORIZONTAL_ALIGNMENT_LEFT, PROG_LARGURA - 32.0, tamanho, LINHAS_DO_PROGRESSO).y)
	var altura: float = maxf(PROG_ALTURA, 30.0 + medida + float(T.ESPACO_1) + 26.0)
	_painel_prog.size = Vector2(PROG_LARGURA, altura)
	_lbl_prog_texto.size = Vector2(PROG_LARGURA - 32.0, altura - 60.0)
	_lbl_prog_rodape.position.y = altura - 26.0


func _painel_da_cidade(raiz: Control) -> void:
	# A cidade é papel solto sobre o mapa como as fichas, então leva a mesma sombra dura. Ela
	# não leva lombada: são 680 px de altura, 5,2 vezes a maior lombada de hoje (130 px), o que
	# viraria régua em vez de marca; quem diz "isto é uma folha" aqui é o título de 17 px mais
	# o fio de 1 px de cada seção.
	_painel_cidade = _painel(CARTAO, CIDADE_X, CIDADE_Y, LARGURA_CIDADE, CIDADE_ALTURA,
		T.RAIO_CARTAO, BORDA, true)
	# Sobreposição da direita: ancorada na borda, ela encosta no canto em qualquer largura.
	_ancorar_a_direita(_painel_cidade, T.MARGEM_TELA)
	# O painel consome o clique para o mapa não reagir atrás dele.
	_painel_cidade.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_cidade.visible = false
	raiz.add_child(_painel_cidade)

	_lbl_cid_nome = _rotulo("Cidade", T.TEXTO_CORPO, TEXTO)
	_lbl_cid_nome.position = Vector2(CIDADE_MARGEM, 10.0)
	_lbl_cid_nome.size = Vector2(244.0, 24.0)
	_lbl_cid_nome.clip_text = true
	_lbl_cid_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_cidade.add_child(_lbl_cid_nome)

	# A cidade tem um fechar só, o do rodapé: o do topo era um segundo caminho para a mesma
	# tela, com outro tamanho e outro canto, e sem a tecla escrita.

	# Enquanto o nome é editado, esta linha deixa de mostrar população e felicidade e
	# passa a explicar a recusa, sem fechar o painel nem perder o que foi digitado.
	_lbl_cid_aviso = _rotulo("", T.TEXTO_1, VERMELHO)
	_lbl_cid_aviso.position = Vector2(CIDADE_MARGEM, 38.0)
	_lbl_cid_aviso.size = Vector2(CIDADE_INTERNA, 20.0)
	_lbl_cid_aviso.clip_text = true
	_lbl_cid_aviso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_cid_aviso.visible = false
	_painel_cidade.add_child(_lbl_cid_aviso)

	_lbl_cid_info = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_cid_info.position = Vector2(CIDADE_MARGEM, 38.0)
	_lbl_cid_info.size = Vector2(CIDADE_INTERNA, 20.0)
	_lbl_cid_info.clip_text = true
	_lbl_cid_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_cid_info.mouse_filter = Control.MOUSE_FILTER_PASS
	_painel_cidade.add_child(_lbl_cid_info)

	_painel_cidade.add_child(_painel(BORDA, CIDADE_MARGEM, 64.0, CIDADE_INTERNA, 1.0, 0, T.SEM_BORDA))

	_lbl_cid_fila_rotulo = _rotulo("EM PRODUÇÃO", T.TEXTO_1, FRACO)
	_lbl_cid_fila_rotulo.position = Vector2(CIDADE_MARGEM, 76.0)
	_painel_cidade.add_child(_lbl_cid_fila_rotulo)

	_lbl_cid_fila_nome = _rotulo("", T.TEXTO_CORPO, TEXTO)
	_lbl_cid_fila_nome.position = Vector2(CIDADE_MARGEM, 94.0)
	_lbl_cid_fila_nome.size = Vector2(200.0, 22.0)
	_lbl_cid_fila_nome.clip_text = true
	_lbl_cid_fila_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_cidade.add_child(_lbl_cid_fila_nome)

	_lbl_cid_fila_turnos = _rotulo("", T.TEXTO_2, AMBAR)
	_lbl_cid_fila_turnos.position = Vector2(CIDADE_MARGEM + 200.0, 95.0)
	_lbl_cid_fila_turnos.size = Vector2(CIDADE_INTERNA - 200.0, 22.0)
	_lbl_cid_fila_turnos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_painel_cidade.add_child(_lbl_cid_fila_turnos)

	_trilho_cidade = _painel(T.CARTAO_ALTO, CIDADE_MARGEM, 124.0, CIDADE_INTERNA, 4.0,
		T.RAIO_BARRA, BORDA)
	_painel_cidade.add_child(_trilho_cidade)

	_barra_cidade = _painel(AMBAR, CIDADE_MARGEM, 124.0, 0.0, 4.0, T.RAIO_BARRA, T.SEM_BORDA)
	_painel_cidade.add_child(_barra_cidade)

	# A conta da produção fica sozinha na linha do acumulado: quando o aviso do acumulado
	# dividia essa linha, o número ficava por baixo do texto do aviso e ninguém lia quanto
	# já tinha. O aviso subiu para a linha do título, alinhado à direita.
	_lbl_cid_fila_progresso = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_cid_fila_progresso.position = Vector2(CIDADE_MARGEM, 132.0)
	_lbl_cid_fila_progresso.size = Vector2(CIDADE_INTERNA, 18.0)
	_lbl_cid_fila_progresso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_painel_cidade.add_child(_lbl_cid_fila_progresso)

	# O aviso de perder o acumulado aparece uma vez só, aqui, e não em toda linha da lista.
	_lbl_cid_dica_fila = _rotulo("Trocar a fila perde o acumulado", T.TEXTO_1, FRACO)
	_lbl_cid_dica_fila.position = Vector2(CIDADE_MARGEM + 116.0, 76.0)
	_lbl_cid_dica_fila.size = Vector2(CIDADE_INTERNA - 116.0, 18.0)
	_lbl_cid_dica_fila.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_cid_dica_fila.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_cidade.add_child(_lbl_cid_dica_fila)

	_lbl_cid_vazio = _rotulo("", T.TEXTO_1, AMBAR)
	_lbl_cid_vazio.position = Vector2(CIDADE_MARGEM, 96.0)
	_lbl_cid_vazio.size = Vector2(CIDADE_INTERNA, 40.0)
	_por_texto(_lbl_cid_vazio, "Nada em produção. Escolha uma unidade ou um edifício.", LINHAS_DO_TETO)
	_lbl_cid_vazio.visible = false
	_painel_cidade.add_child(_lbl_cid_vazio)

	_painel_cidade.add_child(_painel(BORDA, CIDADE_MARGEM, 160.0, CIDADE_INTERNA, 1.0, 0, T.SEM_BORDA))

	# Legenda do topo do bloco: mais clara que os cabeçalhos de grupo, porque ela nomeia o
	# painel inteiro e não um assunto dentro dele. 12 px em SECUNDARIO ainda mede contraste
	# de sobra sobre o papel; o que saiu foi o FRACO, que a deixava sumir antes do H1.
	var rotulo_lista := _rotulo("PRODUÇÃO DISPONÍVEL", T.TEXTO_1, SECUNDARIO)
	rotulo_lista.position = Vector2(CIDADE_MARGEM, 172.0)
	_painel_cidade.add_child(rotulo_lista)

	_rolo_cidade = ScrollContainer.new()
	_rolo_cidade.position = Vector2(CIDADE_MARGEM - 8.0, 192.0)
	_rolo_cidade.size = Vector2(CIDADE_INTERNA + 8.0, 440.0)
	_rolo_cidade.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolo_cidade.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_cidade.add_child(_rolo_cidade)

	_lista_cidade = VBoxContainer.new()
	_lista_cidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_cidade.add_theme_constant_override("separation", 0)
	_rolo_cidade.add_child(_lista_cidade)

	_painel_cidade.add_child(_painel(BORDA, CIDADE_MARGEM, 644.0, CIDADE_INTERNA, 1.0, 0, T.SEM_BORDA))

	# A dica de fechar saiu daqui: ela era cortada pelo botão Fechar e a mesma
	# informação cabe no próprio botão e na barra de cima.
	# O rodapé da cidade divide 348 px entre três botões: o Cancelar da fila, o Renomear e o
	# Fechar de 128 no canto direito, que começa em 236. Com o Cancelar armado o Renomear
	# sai e o Cancelar ocupa os 204 px livres: o rótulo armado carrega o número do que se
	# perde ("Cancela 12 de 20") e não cabe nos 84 px do estado de repouso.
	# Desistir da fila é clique, não tecla escondida, e some quando não há fila.
	_btn_cancelar_fila = _botao("Cancelar", false)
	_btn_cancelar_fila.position = Vector2(CIDADE_MARGEM, 652.0)
	_btn_cancelar_fila.size = Vector2(CIDADE_LARGURA_DO_CANCELAR, 36.0)
	_btn_cancelar_fila.visible = false
	_btn_cancelar_fila.pressed.connect(_pedir_cancelar)
	_painel_cidade.add_child(_btn_cancelar_fila)

	# Renomear é decisão do jogador: o painel da cidade é onde o nome aparece, então é
	# aqui que ele pode ser trocado, sem tecla escondida nem outra tela.
	_btn_renomear = _botao("Renomear  F2", false)
	_btn_renomear.position = Vector2(CIDADE_MARGEM + 96.0, 652.0)
	_btn_renomear.size = Vector2(112.0, 36.0)
	_btn_renomear.pressed.connect(_abrir_renomeio_da_cidade)
	_painel_cidade.add_child(_btn_renomear)

	_btn_fechar_rodape = _botao("Fechar  Esc  C", false)
	_btn_fechar_rodape.position = Vector2(LARGURA_CIDADE - CIDADE_MARGEM - LARGURA_DO_FECHAR, 652.0)
	_btn_fechar_rodape.size = Vector2(LARGURA_DO_FECHAR, ALTURA_DO_FECHAR)
	_btn_fechar_rodape.pressed.connect(esconder_cidade)
	_painel_cidade.add_child(_btn_fechar_rodape)

	# Linha do renomeio: o campo e os dois botões tomam o rodapé inteiro enquanto dura. O
	# campo não tem teto de tamanho aqui de propósito: quem recusa nome longo é a simulação,
	# e o HUD não pode repetir um limite que mora no modelo.
	_campo_nome = _campo_de_texto("Nome da cidade", 0)
	_campo_nome.position = Vector2(CIDADE_MARGEM, 652.0)
	_campo_nome.size = Vector2(172.0, 36.0)
	_campo_nome.visible = false
	_campo_nome.text_submitted.connect(func(_texto: String) -> void: _pedir_renomear())
	_campo_nome.gui_input.connect(_tecla_do_campo_nome)
	_painel_cidade.add_child(_campo_nome)

	_btn_salvar_nome = _botao("OK", true)
	_btn_salvar_nome.position = Vector2(CIDADE_MARGEM + 180.0, 652.0)
	_btn_salvar_nome.size = Vector2(64.0, 36.0)
	_btn_salvar_nome.visible = false
	_btn_salvar_nome.pressed.connect(_pedir_renomear)
	_painel_cidade.add_child(_btn_salvar_nome)

	_btn_cancelar_nome = _botao("Cancelar", false)
	_btn_cancelar_nome.position = Vector2(CIDADE_MARGEM + 252.0, 652.0)
	_btn_cancelar_nome.size = Vector2(96.0, 36.0)
	_btn_cancelar_nome.visible = false
	_btn_cancelar_nome.pressed.connect(fechar_renomeio)
	_painel_cidade.add_child(_btn_cancelar_nome)


# ------------------------------------------------------------------ renomeio da cidade

func _abrir_renomeio_da_cidade() -> void:
	# O botão abre o campo com o nome de hoje: quem sabe o nome é o painel, então o campo
	# nasce preenchido sem a cena ter de mandar o texto de volta.
	if _cidade_id < 0 or _renomeando:
		return
	abrir_renomeio(_nome_cidade)


func abrir_renomeio(nome_atual: String) -> void:
	# O campo abre com o nome de hoje: renomear não pode obrigar a redigitar tudo.
	if _campo_nome == null:
		return
	_renomeando = true
	_por_texto(_lbl_cid_nome, "Renomear cidade")
	_lbl_cid_info.visible = false
	_lbl_cid_aviso.visible = true
	_por_texto(_lbl_cid_aviso, "Enter confirma, Esc cancela")
	_pintar_texto(_lbl_cid_aviso, SECUNDARIO)
	_campo_nome.text = nome_atual
	_campo_nome.caret_column = nome_atual.length()
	_campo_nome.visible = true
	_btn_salvar_nome.visible = true
	_btn_cancelar_nome.visible = true
	_btn_renomear.visible = false
	_btn_cancelar_fila.visible = false
	_btn_fechar_rodape.visible = false
	_campo_nome.grab_focus()
	_campo_nome.select_all()


func renomeando() -> bool:
	return _renomeando


func fechar_renomeio() -> void:
	# Voltar ao estado normal do painel: população e felicidade de volta, rodapé de volta.
	_renomeando = false
	if _campo_nome == null:
		return
	_campo_nome.visible = false
	_campo_nome.release_focus()
	_btn_salvar_nome.visible = false
	_btn_cancelar_nome.visible = false
	_lbl_cid_aviso.visible = false
	_por_texto(_lbl_cid_aviso, "")
	_lbl_cid_info.visible = true
	_btn_renomear.visible = _cidade_id >= 0
	_btn_fechar_rodape.visible = true
	# O título volta a ser o nome da cidade em vez de "Renomear cidade": cancelar não pode
	# deixar o painel com o rótulo do modo que acabou.
	if _cidade_id >= 0 and _lbl_cid_nome != null and _nome_cidade != "":
		_por_texto(_lbl_cid_nome, _nome_cidade)
	# O Cancelar da fila é decisão de _desenhar_fila; devolver a linha ao estado de antes.
	_btn_cancelar_fila.visible = String(_lbl_cid_fila_nome.text).strip_edges() != ""


func recusar_renomeio(motivo: String) -> void:
	# A recusa aparece na linha do painel e o campo continua aberto com o texto digitado.
	if _lbl_cid_aviso == null:
		return
	_lbl_cid_aviso.visible = true
	_por_texto(_lbl_cid_aviso, motivo)
	_pintar_texto(_lbl_cid_aviso, VERMELHO)
	if _campo_nome != null and _campo_nome.visible:
		# O Enter recusado fecha o modo de edição do LineEdit depois que o handler da tecla
		# termina: reabrir a edição aqui na hora seria desfeito, então fica para o frame
		# seguinte. Sem isso o jogador continua com o campo em foco e nenhuma tecla entra.
		_campo_nome.call_deferred("grab_focus")
		_campo_nome.call_deferred("edit")


func _pedir_renomear() -> void:
	if not _renomeando or _cidade_id < 0 or _campo_nome == null:
		return
	pedido_renomear.emit(_cidade_id, _campo_nome.text)


func _tecla_do_campo_nome(evento: InputEvent) -> void:
	# Esc cancela sem fechar o painel e sem apagar o nome que está lá.
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_ESCAPE:
		fechar_renomeio()
		_campo_nome.accept_event()


# ------------------------------------------------------------------ atualização

func atualizar(jogo, selecionada: Dictionary) -> void:
	if _lbl_turno == null:
		return
	# Guarda o estado da simulação: a tela de tecnologia lê daqui o catálogo de
	# pré-requisitos, em vez de uma cópia própria que divergiria do jogo.
	_jogo = jogo
	var j: Dictionary = jogo.jogador(0)
	var r: Dictionary = jogo.rendimento(0)
	_lbl_turno.text = str(int(jogo.turno))
	# O teto vem da simulação, não de uma cópia na tela: mudar TURNO_LIMITE muda a placa junto.
	# O x anda com a largura do número para o sufixo não encostar nele em turno de dois dígitos.
	_lbl_turno_limite.text = "/%d" % int(jogo.TURNO_LIMITE)
	_lbl_turno_limite.position.x = T.MARGEM_CARTAO + _largura_do_texto(_lbl_turno) + 3.0
	# O ouro da barra é o que sobra depois da manutenção, não o rendimento bruto: é esse
	# número que o jogador gasta. Em dívida o valor fica vermelho e o extra mostra o saldo
	# negativo, que antes vinha dentro de um parêntese do tamanho do número.
	var manutencao: int = int(jogo.manutencao_do_dono(0))
	var liquido: int = int(r.ouro) - manutencao
	var sinal := "+" if liquido >= 0 else ""
	_texto_do_grupo(0, str(int(j.get("ouro", 0))), sinal + str(liquido))
	_texto_do_grupo(1, str(int(r.ciencia)), "/turno")
	# A barra mostra o progresso da corrida cultural, que muda de modelo. No de 900 é o placar
	# acumulado contra a meta, porque é ele que fecha a vitória; no de influência é quantos
	# rivais o dono domina contra quantos precisa dominar, e o resto (o percentual de cada
	# rival e a Utopia) mora na dica, porque não cabe em 13 px. O saldo do jogador não aparece
	# em nenhum dos dois porque a expansão de território o gasta e ele não serve de progresso.
	var placar_cultura := int(j.get("cultura_total", j.get("cultura", 0)))
	var estado_de_vitoria: Dictionary = jogo.estado_para_vitoria()
	var conta_da_cultura := _linha_da_cultura(estado_de_vitoria, placar_cultura, int(r.cultura))
	_texto_do_grupo(2, String(conta_da_cultura["valor"]), String(conta_da_cultura["extra"]))
	var dica_da_cultura := _dica_da_cultura(jogo, String(conta_da_cultura["dica"]))
	_lbl_cultura.tooltip_text = dica_da_cultura
	_grupos[2]["extra"].tooltip_text = dica_da_cultura
	# A era entra na faixa em caixa alta, sem glifo e sem número: ela é o nome do período em que
	# a partida está. Antes disso o jogador só via a era na tela de tecnologia, e a faixa
	# responde "em que época eu estou" sem clique.
	var era := String(jogo.era_do_dono(0))
	var nome_da_era := Tecnologias.nome_da_era(era)
	_lbl_era.text = nome_da_era.to_upper()
	_lbl_era.tooltip_text = "Era %s. Ela avança quando você fecha a última tecnologia dela." % nome_da_era
	# Felicidade: o modelo conta por cidade, então a faixa soma o império e diz, no extra, quantas
	# cidades estão infelizes, que é a parte que dói. O número de cada cidade mora no painel dela.
	var felicidade := _linha_da_felicidade(jogo)
	_texto_do_grupo(3, String(felicidade["valor"]), String(felicidade["extra"]))
	_pintar_texto(_grupos[3]["valor"],
		VERMELHO if int(felicidade["infelizes"]) > 0 else T.FELICIDADE_DO_TOPO)
	_grupos[3]["valor"].tooltip_text = String(felicidade["dica"])
	_grupos[3]["extra"].tooltip_text = String(felicidade["dica"])
	_pintar_texto(_grupos[3]["extra"],
		VERMELHO if int(felicidade["infelizes"]) > 0 else T.TINTA_FRACA_DO_TOPO)
	# A manutenção só aparece na barra quando ela morde: o extra do ouro vira a conta inteira
	# e o número fica vermelho, porque um ouro que não sobe é a informação que importa.
	var ouro_em_divida := liquido < 0
	_pintar_texto(_lbl_ouro, VERMELHO if ouro_em_divida else T.OURO_DO_TOPO)
	var extra_do_ouro: Label = _grupos[0]["extra"]
	_pintar_texto(extra_do_ouro, VERMELHO if ouro_em_divida else T.TINTA_FRACA_DO_TOPO)
	if ouro_em_divida:
		extra_do_ouro.text = "%s%d  man. %d" % [sinal, liquido, manutencao]
		# A frase inteira não cabe em 13 px ao lado do número, então a conta por extenso mora
		# na dica do grupo: "man. 20" sozinho é abreviação, e abreviação sem explicação é o
		# mesmo que esconder. Antes de 05/12/2026 a barra era só texto e a frase cabia nela.
		var explicacao := "Manutenção de %d por turno: sobram %d de ouro." % [manutencao, liquido]
		_lbl_ouro.tooltip_text = explicacao
		extra_do_ouro.tooltip_text = explicacao
	else:
		# Em dia, a dica volta a ser a frase do grupo: o numero sozinho nao diz que o
		# segundo valor e o saldo por turno. Antes o else zerava as duas e o ouro, o
		# unico grupo que todo turno se confere, ficava sem dica nenhuma.
		_lbl_ouro.tooltip_text = DICA_DO_OURO
		extra_do_ouro.tooltip_text = DICA_DO_OURO
	# Antes do encontro o outro povo não tem ficha: o nome dele é o que o mapa entrega. A
	# ficha entra sozinha, sem texto de canto, quando o mapa entrega o primeiro contato.
	_atualizar_fichas(jogo)

	var p: Dictionary = jogo.estado_pesquisa(0)
	var atual := String(p.get("atual", ""))
	_atualizar_dica(jogo)
	if atual == "":
		# Sem pesquisa escolhida a decisão é do jogador: o cartão diz o estado, diz o preço
		# de não decidir e oferece a tela de escolha. O medidor some, porque um trilho de
		# 328 px em 0% não mede nada.
		_lbl_pesq_rotulo.text = "PESQUISA"
		_por_texto(_lbl_pesq_nome, "Nenhuma pesquisa escolhida")
		_pintar_texto(_lbl_pesq_nome, TEXTO)
		_lbl_pesq_valor.text = "Sem pesquisa, a ciência não se acumula."
		_pintar_texto(_lbl_pesq_valor, SECUNDARIO)
		_barra_pesquisa.size.x = 0.0
		_trilho_pesquisa.visible = false
		_barra_pesquisa.visible = false
		# A faixa não repete a pesquisa: o cartão dela mostra nome, fração e trilho, e o
		# percentual na faixa era o mesmo número em dois níveis da HUD.
		if _btn_pesquisa != null:
			_btn_pesquisa.text = "Escolher pesquisa  T"
			_ajustar_largura_do_botao(_btn_pesquisa)
	else:
		var tec: Dictionary = jogo.tecnologias.get(atual, {})
		var custo: int = jogo.custo_pesquisa(atual)
		var acumulado: int = int(p.get("acumulado", 0))
		_lbl_pesq_rotulo.text = "PESQUISANDO"
		_por_texto(_lbl_pesq_nome, String(tec.get("nome", atual)))
		_pintar_texto(_lbl_pesq_nome, TEXTO)
		_lbl_pesq_valor.text = "%d / %d   ·   %d %s" % [acumulado, custo, p.get("concluidas", []).size(),
			"pronta" if p.get("concluidas", []).size() == 1 else "prontas"]
		_pintar_texto(_lbl_pesq_valor, SECUNDARIO)
		_trilho_pesquisa.visible = true
		_barra_pesquisa.visible = true
		if _btn_pesquisa != null:
			_btn_pesquisa.text = "Trocar pesquisa  T"
			_ajustar_largura_do_botao(_btn_pesquisa)
		var pct := 0.0 if custo <= 0 else clampf(float(acumulado) / float(custo), 0.0, 1.0)
		_barra_pesquisa.size.x = roundf(328.0 * pct)
	# A barra se reposiciona depois de todos os textos do turno estarem escritos, inclusive o
	# percentual da pesquisa: com o reflow antes, o grupo novo entrava com a largura do turno
	# anterior e a régua do vizinho mudava de lugar um turno depois.
	_reflow_da_barra()

	if selecionada.is_empty():
		esconder_unidade()
	else:
		# O cartão sai daqui numa chamada só: a cena não repete mostrar_unidade depois, então a
		# linha de ações não depende de quem chegou por último. Os vereditos de atacar e de
		# fundar vêm do modelo agora, e não de um disabled pintado pela cena depois.
		mostrar_unidade(_dados_da_unidade(jogo, selecionada))


func _dados_da_unidade(jogo, u: Dictionary) -> Dictionary:
	# Retrato da unidade de agora, com os vereditos que o cartão precisa para desenhar a linha
	# de ações. Quem julga ataque e fundação é a simulação; o HUD só pergunta e escreve.
	var tipo := String(u.get("tipo", ""))
	var id := int(u.get("id", -1))
	var casa: Vector2i = u.get("tile", Vector2i(-1, -1))
	var catalogo: Dictionary = {}
	if jogo.catalogo_unidades.has(tipo):
		catalogo = jogo.catalogo_unidades[tipo]
	var dados := {
		"id": id,
		"tipo": tipo,
		"classe": String(catalogo.get("classe", "")),
		# O número do id saiu do cartão: "Guerreiro 2" não diz nada ao jogador (o "2" é o
		# índice interno da unidade, não o segundo guerreiro de um exército) e poluía o
		# título. O id continua no dicionário, que é de onde o cartão tira as ordens.
		"nome": tipo.capitalize(),
		"vida": int(u.get("vida", 0)),
		"forca": int(u.get("forca", 0)),
		"movimentos": int(u.get("movimentos", 0)),
		"movimentos_max": int(u.get("movimentos_max", 0)),
		"casa": casa,
		"tem_rota": not jogo.rota_da_unidade(id).is_empty(),
		# Dano que a unidade faria num alvo de força igual: a linha de detalhe escreve do lado
		# da força, para o número não ficar sem consequência na tela.
		"dano": jogo.dano_de_referencia(id) if jogo.has_method("dano_de_referencia") else 0,
	}
	var pode_fundar: bool = tipo == "colono" and jogo.cidade_no_tile(casa).is_empty()
	dados["pode_fundar"] = pode_fundar
	dados["motivo_do_fundar"] = "Já existe cidade aqui" if tipo == "colono" and not pode_fundar else ""
	var alvos := _alvos_do_ataque(jogo, u)
	dados["pode_atacar"] = alvos.size() == 1
	dados["alvo_do_ataque"] = alvos[0] if alvos.size() == 1 else Vector2i(-1, -1)
	dados["motivo_do_ataque"] = _motivo_do_ataque(jogo, u, alvos)
	# O Construir do trabalhador: o cartão pergunta a melhorias.gd onde a obra cabe e leva o
	# veredito pronto, para o botão nascer apagado já com o motivo escrito.
	var melhoria := _veredito_da_melhoria(jogo, u, tipo)
	dados["pode_melhorar"] = bool(melhoria.get("pode", false))
	dados["motivo_da_melhoria"] = String(melhoria.get("motivo", ""))
	dados["melhoria_sugerida"] = melhoria.get("sugerida", {})
	# Promoção: o cartão pergunta à simulação o que está livre agora e recebe a lista pronta,
	# com o motivo em português quando não há nada para comprar. Unidade civil não tem XP de
	# combate, então nem pergunta.
	var promocao := {}
	if int(dados["forca"]) > 0:
		promocao = jogo.promocao_do_cartao(id)
	dados["promocao"] = promocao
	dados["pode_promover"] = bool(promocao.get("pode", false))
	dados["motivo_da_promocao"] = String(promocao.get("motivo", ""))
	# A fileira do cartão vem pronta da tabela de ações: a mesma lista que a prova automática
	# confere por tipo. Só a exploração é cara de julgar (busca em largura no mapa), então ela
	# só é perguntada para quem tem a ação.
	var tem_escuro := false
	if tipo == "batedor" or String(dados["classe"]) == "naval":
		tem_escuro = jogo.exploracao_possivel(u)
	dados["acoes"] = ACOES.da_unidade({
		"tipo": tipo,
		"classe": String(dados["classe"]),
		"forca": int(dados["forca"]),
		"movimentos": int(dados["movimentos"]),
		"pode_atacar": bool(dados["pode_atacar"]),
		"motivo_do_ataque": String(dados["motivo_do_ataque"]),
		"pode_fundar": pode_fundar,
		"motivo_do_fundar": String(dados["motivo_do_fundar"]),
		"pode_melhorar": bool(dados["pode_melhorar"]),
		"motivo_da_melhoria": String(dados["motivo_da_melhoria"]),
		# O nome da obra vai junto porque o botão Construir passa a dizer o que ergue.
		"melhoria_sugerida": dados["melhoria_sugerida"],
		"pode_promover": bool(dados["pode_promover"]),
		"motivo_da_promocao": String(dados["motivo_da_promocao"]),
		"tem_rota": bool(dados["tem_rota"]),
		"fortificado": bool(u.get("fortificado", false)),
		"dormindo": bool(u.get("dormindo", false)),
		"tem_escuro": tem_escuro,
	})
	return dados


func _veredito_da_melhoria(jogo, u: Dictionary, tipo: String) -> Dictionary:
	# O que o Construir do trabalhador pode erguer na casa em que ele está. A ordem das
	# perguntas é a da ordem `melhorar` de jogo.gd, para o painel não escrever um motivo que a
	# simulação não daria: obra em andamento, centro da cidade, casa fora do território e, por
	# último, a regra de melhorias.pode_construir (terreno, obra existente e tecnologia).
	# Devolve {"pode", "motivo", "sugerida": {"id", "nome", "turnos"}}.
	var sem := {"pode": false, "motivo": "", "sugerida": {}}
	if tipo != "trabalhador" or not jogo.has_method("melhoria_da_casa"):
		return sem
	var casa: Vector2i = u.get("tile", Vector2i(-1, -1))
	var obra := String(u.get("obra_id", ""))
	if not obra.is_empty():
		var faltam := int(u.get("obra_turnos", 0))
		return {"pode": false,
			"motivo": _frase("obra de %s em andamento: faltam %d %s" % [
				MELHORIAS.nome(jogo.catalogo_melhorias, obra), faltam,
				"turno" if faltam == 1 else "turnos"]),
			"sugerida": {}}
	if not jogo.cidade_no_tile(casa).is_empty():
		return {"pode": false, "motivo": _frase("não se constrói no centro da cidade"),
			"sugerida": {}}
	if jogo.dono_do_tile(casa) != int(u.get("dono", 0)):
		return {"pode": false, "motivo": _frase("a casa está fora do território"), "sugerida": {}}
	var catalogo: Dictionary = jogo.catalogo_melhorias
	if catalogo.is_empty():
		return {"pode": false, "motivo": _frase("catálogo de melhorias ausente"), "sugerida": {}}
	var tipo_do_tile := String(jogo.mapa.tipo(casa))
	var concluidas: Array = jogo.tecnologias_concluidas(int(u.get("dono", 0)))
	var da_casa := String(jogo.melhoria_da_casa(casa))
	var encosta := bool(jogo.encosta_na_agua(casa)) if jogo.has_method("encosta_na_agua") else false
	var motivo := ""
	for melhoria_id_variante in MELHORIAS.da_casa(catalogo, tipo_do_tile):
		var melhoria_id := String(melhoria_id_variante)
		var veredito: Dictionary = MELHORIAS.pode_construir(catalogo, melhoria_id, tipo_do_tile,
			concluidas, da_casa, encosta)
		if bool(veredito.get("pode", false)):
			return {"pode": true, "motivo": "", "sugerida": {
				"id": melhoria_id,
				"nome": MELHORIAS.nome(catalogo, melhoria_id),
				"turnos": MELHORIAS.turnos(catalogo, melhoria_id),
			}}
		if motivo.is_empty():
			motivo = String(veredito.get("motivo", ""))
	if motivo.is_empty():
		# Nenhuma melhoria da tabela cabe neste terreno: o motivo do terreno é o da regra, e a
		# primeira melhoria do catálogo serve de cobaia para ela responder (montanha, água).
		motivo = String(MELHORIAS.pode_construir(catalogo, String(MELHORIAS.ids(catalogo)[0]),
			tipo_do_tile, concluidas, da_casa).get("motivo", ""))
	return {"pode": false, "motivo": _frase(motivo), "sugerida": {}}


static func _frase(motivo: String) -> String:
	# A regra escreve o motivo no meio de frases ("exige a tecnologia agricultura"): na linha
	# de ajuda a frase começa em maiúscula, e só a primeira letra muda.
	if motivo.is_empty():
		return ""
	return motivo.substr(0, 1).to_upper() + motivo.substr(1)


func _alvos_do_ataque(jogo, u: Dictionary) -> Array:
	# Casas com inimigo que a simulação aceita como alvo desta unidade. O botão do cartão leva
	# um alvo só quando existe um só: com dois ou nenhum, ele nasce apagado e o motivo é
	# escrito na ajuda, em vez de o jogador apertar A e o jogo adivinhar por ele.
	var alvos := []
	if int(u.get("forca", 0)) <= 0:
		return alvos
	var id := int(u.get("id", -1))
	var dono := int(u.get("dono", 0))
	var vistas := {}
	for bruta in jogo.unidades:
		var outra: Dictionary = bruta
		if outra.is_empty() or int(outra.get("dono", -1)) == dono:
			continue
		_alvo_na_casa(jogo, id, outra.get("tile", Vector2i(-1, -1)), vistas, alvos)
	for bruta in jogo.cidades:
		var cidade: Dictionary = bruta
		if cidade.is_empty() or int(cidade.get("dono", -1)) == dono:
			continue
		_alvo_na_casa(jogo, id, cidade.get("tile", Vector2i(-1, -1)), vistas, alvos)
	return alvos


func _alvo_na_casa(jogo, id: int, casa: Vector2i, vistas: Dictionary, alvos: Array) -> void:
	# Casa coberta não vira alvo de botão: o motivo escrito denunciaria a peça do adversário que o
	# jogador ainda não vê, do mesmo jeito que a prévia do ponteiro já evita.
	if vistas.has(casa):
		return
	vistas[casa] = true
	if not jogo.visivel_para(0, casa):
		return
	if bool(jogo.previsao_ataque(id, casa).get("ok", false)):
		alvos.append(casa)


func _motivo_do_ataque(jogo, u: Dictionary, alvos: Array) -> String:
	# Motivo escrito do Atacar apagado, na ordem em que o jogador esbarra nele. Classe sem força
	# não ataca e não ganha botão: a frase dela é a do estado vazio.
	if int(u.get("forca", 0)) <= 0:
		return ""
	if int(u.get("movimentos", 0)) <= 0:
		return traduzir_motivo("sem movimento")
	if alvos.is_empty():
		return "Nenhum alvo ao alcance"
	if alvos.size() > 1:
		return "Vários alvos: clique no inimigo"
	var previa: Dictionary = jogo.previsao_ataque(int(u.get("id", -1)), alvos[0])
	if bool(previa.get("ok", false)):
		return ""
	return traduzir_motivo(String(previa.get("motivo", "")))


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


# Liga e desliga os atalhos do F1. Quem chama é o F1 do main.gd; o retorno é o estado novo, que
# o aviso da HUD repete. O F1 abre o cartão de leitura, não a dica da fita: a fita fica como
# está, e o texto de duas linhas continua escrito na dica escondida para as provas geométricas.
func alternar_legenda() -> bool:
	legenda_aberta = not legenda_aberta
	if _capa_atalhos != null:
		_capa_atalhos.visible = legenda_aberta
	# As fichas do turno saem enquanto os atalhos estão abertos: elas ficam atrás da cortina e,
	# sem esta linha, continuariam clicáveis por um quadro. Voltam com o conteúdo do turno
	# corrente quando o cartão fecha, sem passar por um atualizar.
	for ficha in _fichas:
		var placa: Panel = ficha["placa"]
		if placa != null:
			placa.visible = false
	if not legenda_aberta and _ultimo_jogo != null:
		_atualizar_fichas(_ultimo_jogo)
	# F1 com busca: abrir já deixa o campo com o cursor e vazio, para digitar sem clicar; fechar
	# devolve o foco ao jogo, senão as letras continuariam indo para um campo que ninguém vê.
	if _busca_atalhos != null and _busca_atalhos.visible:
		if legenda_aberta:
			_busca_atalhos.text = ""
			_aplicar_busca("")
			_busca_atalhos.grab_focus()
		else:
			_busca_atalhos.release_focus()
	_reflow_da_barra()
	return legenda_aberta


func legenda_em_exibicao() -> bool:
	if _capa_atalhos != null:
		return _capa_atalhos.visible
	return false


# O main precisa saber se o F1 está aberto para o Esc fechar primeiro os atalhos. É o mesmo
# estado de `legenda_em_exibicao`, com o nome do que a tecla faz hoje.
func atalhos_em_exibicao() -> bool:
	return legenda_em_exibicao()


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


# ------------------------------------------------------------------ unidade e prévia

func texto_do_detalhe_da_unidade() -> String:
	# Linha de força, dano e movimentos do cartão aberto: a prova de cena lê por aqui em vez de
	# alcançar o rótulo por dentro.
	if _lbl_unid_detalhe == null:
		return ""
	return _lbl_unid_detalhe.text


func mostrar_unidade(dados: Dictionary) -> void:
	# A cena entrega vida, força e movimentos prontos; o cartão só vira barra e texto.
	if _cartao_unidade == null:
		return
	var id: int = int(dados.get("id", -1))
	var nome := String(dados.get("nome", "")).strip_edges()
	if nome == "":
		if id >= 0:
			nome = "Unidade %d" % id
		else:
			nome = "Unidade"
	_por_texto(_lbl_unid_nome, nome)

	var vida: int = int(dados.get("vida", 0))
	var pct := clampf(float(vida) / float(VIDA_CHEIA), 0.0, 1.0)
	_lbl_unid_vida.text = "Vida  %d / %d" % [vida, VIDA_CHEIA]
	_barra_unidade.size.x = roundf(348.0 * pct)
	_pintar_barra(_barra_unidade, _cor_da_vida(pct))

	var forca_da_unidade: int = int(dados.get("forca", 0))
	var detalhe := "Força  %d  ·  %d de %d movimentos" % [
		forca_da_unidade,
		int(dados.get("movimentos", 0)),
		int(dados.get("movimentos_max", 0)),
	]
	# Força sem consequência é número solto: com força o cartão escreve o dano que a unidade
	# faria num alvo de força igual, e quem ataca vê a diferença no número antes de escolher.
	var dano: int = int(dados.get("dano", 0))
	if forca_da_unidade > 0 and dano > 0:
		detalhe = "Força  %d  ·  dano %d  ·  %d de %d movimentos" % [
			forca_da_unidade, dano,
			int(dados.get("movimentos", 0)),
			int(dados.get("movimentos_max", 0)),
		]
	# "casa" é opcional: só o retrato de atualizar manda o tile, a cena não precisa. Ela saiu da
	# linha de detalhe para a dica do cartão: com o dano escrito, o par de coordenadas empurrava
	# o texto para fora dos 348 pixels e o fim da linha virava reticências.
	_cartao_unidade.tooltip_text = ""
	if dados.get("casa") is Vector2i:
		var casa: Vector2i = dados["casa"]
		_cartao_unidade.tooltip_text = "Casa %d, %d" % [casa.x, casa.y]
	_por_texto(_lbl_unid_detalhe, detalhe)

	# Trocar de unidade invalida a prévia anterior: número de um ataque antigo ao lado
	# de outra unidade é leitura errada. A cena pode chamar mostrar_previsao de novo.
	if _unidade_em_exibicao != id:
		esconder_previsao()
	_unidade_em_exibicao = id

	# A linha de ações lê o veredito que veio junto do retrato: classe que tem a ação ganha o
	# botão (apagado ou não) e classe que não tem não ganha botão nenhum, porque condição normal
	# da classe não é erro do jogador. Quem não manda veredito é tratado como "não pode", nunca
	# como "pode".
	_unidade_tem_rota = bool(dados.get("tem_rota", false))
	_unidade_ataca = int(dados.get("forca", 0)) > 0
	_unidade_pode_atacar = bool(dados.get("pode_atacar", false))
	_unidade_motivo_do_ataque = String(dados.get("motivo_do_ataque", ""))
	var alvo = dados.get("alvo_do_ataque", Vector2i(-1, -1))
	_unidade_alvo_do_ataque = alvo if alvo is Vector2i else Vector2i(-1, -1)
	_unidade_tipo = String(dados.get("tipo", ""))
	_unidade_classe = String(dados.get("classe", ""))
	_unidade_funda = _unidade_tipo == "colono"
	_unidade_pode_fundar = bool(dados.get("pode_fundar", false))
	_unidade_motivo_do_fundar = String(dados.get("motivo_do_fundar", ""))
	_unidade_pode_melhorar = bool(dados.get("pode_melhorar", false))
	_unidade_motivo_da_melhoria = String(dados.get("motivo_da_melhoria", ""))
	var melhoria = dados.get("melhoria_sugerida", {})
	_unidade_melhoria = melhoria if melhoria is Dictionary else {}
	# A lista de promoção aberta é do retrato anterior: qualquer atualização do cartão fecha a
	# placa em vez de deixá-la oferecendo opção que o último combate ou a compra já mudou.
	var promocao = dados.get("promocao", {})
	_promocao_do_cartao = promocao if promocao is Dictionary else {}
	fechar_promocao()
	# A lista vem pronta de `_dados_da_unidade`. Quem monta um retrato à mão (as provas de tela)
	# não precisa repetir a tabela: o cartão a reconstrói com os campos que recebeu.
	if dados.has("acoes"):
		_acoes_da_unidade = dados["acoes"]
	else:
		_acoes_da_unidade = ACOES.da_unidade({
			"tipo": _unidade_tipo,
			"classe": _unidade_classe,
			"forca": int(dados.get("forca", 0)),
			"movimentos": int(dados.get("movimentos", 0)),
			"pode_atacar": _unidade_pode_atacar,
			"motivo_do_ataque": _unidade_motivo_do_ataque,
			"pode_fundar": _unidade_pode_fundar,
			"motivo_do_fundar": _unidade_motivo_do_fundar,
			"pode_melhorar": _unidade_pode_melhorar,
			"motivo_da_melhoria": _unidade_motivo_da_melhoria,
			"melhoria_sugerida": _unidade_melhoria,
			"pode_promover": bool(_promocao_do_cartao.get("pode", false)),
			"motivo_da_promocao": String(_promocao_do_cartao.get("motivo", "")),
			"tem_rota": _unidade_tem_rota,
			"fortificado": bool(dados.get("fortificado", false)),
			"dormindo": bool(dados.get("dormindo", false)),
			"tem_escuro": bool(dados.get("tem_escuro", false)),
		})
	_linha_de_acoes()

	# Um cartão por vez: com a cidade ou a casa abertas, o cartão fica pronto por baixo e
	# aparece quando elas fecharem. A prévia do ataque não é um segundo cartão, é uma faixa
	# colada no topo deste, então ela não tira o cartão da tela nem os botões dele.
	if _cartao_ativo == "":
		_cartao_ativo = "unidade"
	_aplicar_cartoes()


func esconder_unidade() -> void:
	_unidade_em_exibicao = -1
	if _cartao_unidade == null:
		return
	_cartao_unidade.visible = false
	_unidade_tem_rota = false
	_unidade_ataca = false
	_unidade_funda = false
	_unidade_pode_atacar = false
	_unidade_pode_fundar = false
	_unidade_pode_melhorar = false
	_unidade_motivo_do_ataque = ""
	_unidade_motivo_do_fundar = ""
	_unidade_motivo_da_melhoria = ""
	_unidade_melhoria = {}
	_promocao_do_cartao = {}
	fechar_promocao()
	_unidade_alvo_do_ataque = Vector2i(-1, -1)
	_unidade_tipo = ""
	_acoes_da_unidade = []
	_linha_de_acoes()
	# Sem unidade selecionada não existe ataque para pré-visualizar.
	esconder_previsao()
	if _cartao_ativo == "unidade" or _cartao_ativo == "previa":
		_cartao_ativo = ""
	_aplicar_cartoes()


func _pedir_atacar() -> void:
	# A tecla A faz o mesmo caminho do botão: quem decide se o alvo vale é a cena, e o HUD só
	# entrega o alvo que a simulação já aceitou para a unidade do cartão.
	if _unidade_alvo_do_ataque.x < 0:
		return
	pedido_atacar.emit(_unidade_alvo_do_ataque)


func _pedir_acao(id: String) -> void:
	# Uma porta só para as ordens de postura: o cartão manda o id da tabela de ações e a cena
	# executa. Quem não está exibido não tem ordem para dar.
	if _unidade_em_exibicao < 0:
		return
	pedido_acao.emit(id)


func unidade_do_cartao() -> int:
	# Id da unidade que o cartão está mostrando, para a cena montar a ordem sem adivinhar.
	return _unidade_em_exibicao


func alvo_do_ataque() -> Vector2i:
	# Alvo único do botão, para a tecla A atacar o mesmo que o clique no botão atacaria.
	return _unidade_alvo_do_ataque


func pode_atacar() -> bool:
	return _unidade_pode_atacar


func melhoria_do_cartao() -> String:
	# Id da melhoria que o cartão está oferecendo, para a cena montar a ordem de obra. Vazio
	# quer dizer que o trabalhador do cartão não tem obra possível agora.
	return String(_unidade_melhoria.get("id", ""))


func pode_melhorar() -> bool:
	return _unidade_pode_melhorar


func _pedir_parar() -> void:
	# A ordem leva o id da unidade do cartão: quem decide se há rota é a simulação.
	if _unidade_em_exibicao < 0:
		return
	pedido_parar.emit(_unidade_em_exibicao)


func _cor_da_vida(pct: float) -> Color:
	# Faixa de leitura da barra, sem regra de jogo: cheia é verde, apertada é âmbar,
	# perto de zero é vermelha.
	if pct >= 0.6:
		return VERDE
	if pct >= 0.3:
		return AMBAR
	return VERMELHO


func mostrar_previsao(dados: Dictionary) -> void:
	# O número vem da mesma função que aplica o ataque; aqui ele só é desenhado.
	if _cartao_previa == null:
		return
	# Com a cidade ou a casa abertas não há cartão do momento na tela, e a prévia não é
	# exceção: passar o mouse no mapa com a cidade aberta não abre um segundo cartão.
	if _cartao_ativo == "cidade" or _cartao_ativo == "casa":
		return
	var ok: bool = bool(dados.get("ok", false))
	var mata: bool = bool(dados.get("mata", false))
	# A prévia é uma faixa ao lado do cartão da unidade, e não um painel que o substitui: o
	# cartão continua na tela com os botões dele, porque a prévia fica aberta enquanto o jogador
	# pensa, e os botões são justamente o que ele vai usar depois de ler o número.
	_previa_aberta = true
	_cartao_ativo = "previa"
	_aplicar_cartoes()
	_lbl_prev_alvo.visible = ok
	_lbl_prev_volta.visible = ok
	_lbl_prev_mata.visible = ok and mata
	_lbl_prev_custo.visible = ok
	_lbl_prev_motivo.visible = not ok

	if not ok:
		# O motivo vem da simulação em ASCII: a tela traduz antes de escrever, senão a prévia
		# do ataque mostra "unidade civil nao ataca" para o jogador.
		var motivo := traduzir_motivo(String(dados.get("motivo", "")).strip_edges())
		if motivo == "":
			motivo = "Este ataque não pode ser feito agora."
		_por_texto(_lbl_prev_motivo, motivo, LINHAS_DO_TETO)
		_lbl_prev_alvo.text = ""
		_lbl_prev_volta.text = ""
		_lbl_prev_custo.text = ""
		return

	var dano_alvo: int = int(dados.get("dano_no_alvo", 0))
	var dano_volta: int = int(dados.get("dano_no_atacante", 0))
	_lbl_prev_alvo.text = "Alvo perde %d de vida" % dano_alvo
	# O custo vem da simulação junto com o resto da prévia: "1 de 2 movimentos" é o mesmo
	# número que o ataque desconta e o mesmo que o cartão da unidade mostra por extenso.
	var custo: int = int(dados.get("custo", 1))
	var movimentos: int = int(dados.get("movimentos", 0))
	if custo > 0 and movimentos > 0:
		# Um movimento no total pede singular: "Custa 1 de 1 movimento" é o que cabe na boca,
		# e a linha já aparece com a unidade certa desde o primeiro turno.
		var unidade := "movimento" if movimentos == 1 else "movimentos"
		_lbl_prev_custo.text = "Custa %d de %d %s" % [custo, movimentos, unidade]
		_lbl_prev_custo.visible = true
	else:
		_lbl_prev_custo.text = ""
		_lbl_prev_custo.visible = false
	if dano_volta > 0:
		_lbl_prev_volta.text = "Sua unidade perde %d de vida" % dano_volta
		_lbl_prev_volta.add_theme_color_override("font_color", VERMELHO)
	else:
		_lbl_prev_volta.text = "Sua unidade não é atingida"
		_lbl_prev_volta.add_theme_color_override("font_color", FRACO)


func esconder_previsao() -> void:
	if _cartao_previa == null:
		return
	_previa_aberta = false
	_cartao_previa.visible = false
	# A faixa sai e o cartão da unidade continua onde estava: a unidade segue selecionada, e
	# quem abriu um painel de leitura não pode ser surpreendido por ele reaberto aqui.
	if _cartao_ativo == "previa":
		_cartao_ativo = "unidade" if _unidade_em_exibicao >= 0 else ""


# ------------------------------------------------------------------ um cartão por vez

# A fatia 2 da nota 96: cidade, casa, unidade e prévia do combate disputam o mesmo espaço e
# nunca aparecem juntas. Quem abre um painel de leitura fecha o cartão do momento; quem fecha o
# painel devolve o cartão da unidade selecionada. O main atualiza o cartão e o painel no mesmo
# quadro, então quem manda é o painel de leitura: com a cidade aberta, o cartão fica pronto por
# baixo e só aparece quando ela fechar.

func cartao_em_exibicao() -> String:
	# "unidade", "previa", "cidade", "casa" ou vazio. É a resposta que a prova lê, em vez de
	# adivinhar por visibilidade de nó.
	return _cartao_ativo


func _fechar_o_cartao_do_momento() -> void:
	if _cartao_unidade != null:
		_cartao_unidade.visible = false
	if _cartao_previa != null:
		_cartao_previa.visible = false


func _devolver_o_cartao_do_momento() -> bool:
	# Sem unidade selecionada não há o que devolver: o cartão do momento fica vazio.
	if _unidade_em_exibicao < 0 or _cartao_unidade == null:
		_cartao_ativo = ""
		return false
	_cartao_ativo = "previa" if _previa_aberta else "unidade"
	_aplicar_cartoes()
	return true


func _aplicar_cartoes() -> void:
	# Porta única da visibilidade do cartão do momento e da faixa da prévia. Com um painel de
	# leitura aberto nada disso aparece; fora dele, o cartão segue a unidade em exibição e a
	# faixa segue a prévia, sempre colada no lado do cartão.
	var leitura := _cartao_ativo == "cidade" or _cartao_ativo == "casa"
	var tem_unidade := _unidade_em_exibicao >= 0
	if _cartao_unidade != null:
		_cartao_unidade.visible = tem_unidade and not leitura
	if _cartao_previa != null:
		_cartao_previa.visible = tem_unidade and _previa_aberta and not leitura
		if _cartao_previa.visible:
			_por_a_previa_ao_lado_do_cartao()


func _por_a_previa_ao_lado_do_cartao() -> void:
	# A faixa mora ao lado do cartão, encostada no mesmo pé da tela e com os 16 px de respiro que
	# separam um cartão do outro. Acima do cartão não cabe: a coluna da esquerda, de 468 a 579, é do
	# painel do progresso, e uma faixa de 150 px bateria nele. Ao lado, ela fica na mesma linha de
	# leitura do cartão: o número do combate e os botões que o aplicam, na mesma altura de olho.
	_ancorar_a_esquerda_e_embaixo(_cartao_previa, T.MARGEM_TELA)
	_cartao_previa.position.x = UNIDADE_X + UNIDADE_LARGURA + T.ESPACO_4


# ------------------------------------------------------------------ painel da cidade

func mostrar_cidade(detalhe: Dictionary) -> void:
	# O chamador entrega o que jogo.cidade_detalhe devolveu; o painel só desenha.
	if _painel_cidade == null:
		return
	# Duas sobreposições nunca ficam abertas juntas: abrir a cidade fecha a diplomacia,
	# a tecnologia, o painel da casa e o cartão do momento (unidade ou prévia).
	esconder_diplomacia()
	esconder_tecnologia()
	esconder_casa()
	var id := int(detalhe.get("id", -1))
	if id < 0:
		esconder_cidade()
		return
	_fechar_o_cartao_do_momento()
	_cartao_ativo = "cidade"
	_aplicar_cartoes()
	_cidade_id = id
	# Painel redesenhado é painel sem renomeio pendente: o campo não pode reaparecer
	# aberto com o texto de uma cidade que nem é mais a exibida.
	fechar_renomeio()
	# E é também painel sem cancelamento armado: o número do rótulo é de um item que pode
	# ter mudado de acumulado, e confirmar um cancelamento com número velho é pior do que
	# pedir o primeiro clique de novo.
	_cancelar_armado = false
	_painel_cidade.visible = true
	# O painel ocupa a faixa onde os avisos nascem. Antes a pilha inteira desaparecia com
	# o painel aberto, e era justo onde nascem "Produção recusada" e "Produção cancelada".
	# Agora ela se muda para a esquerda do painel e continua visível.
	if _coluna_avisos != null:
		_posicionar_avisos(true)
		_coluna_avisos.visible = true

	var rival := int(detalhe.get("dono", 0)) != 0
	var producao := int(detalhe.get("producao", 0))
	_nome_cidade = String(detalhe.get("nome", "Cidade"))
	_por_texto(_lbl_cid_nome, _nome_cidade)
	var info := "População %d   ·   Felicidade %d %s" % [
		int(detalhe.get("pop", 0)),
		int(detalhe.get("felicidade", 0)),
		_texto_da_faixa(String(detalhe.get("faixa_felicidade", "")), float(detalhe.get("multiplicador_producao", 1.0))),
	]
	if rival:
		# O nome do povo dono no lugar de "Rival": a cidade é do Egito, não de um rótulo.
		var povo := String(detalhe.get("dono_nome", ""))
		info += "   ·   %s, só leitura" % (povo if povo != "" else "outro povo")
	_lbl_cid_info.text = info
	# A conta da felicidade inteira vai na dica da linha: as quatro parcelas não cabem nos 378 px
	# do painel, e um número que ninguém consegue abrir é pior do que número com conta atrás.
	# A dica diz de onde vem cada ponto, inclusive os luxos que a cidade alcança (fatia A1) e as
	# maravilhas erguidas (fatia A2). A quinta parcela só entra quando existe: cidade sem
	# maravilha não ganha "maravilhas 0", que só faria a conta parecer maior do que é.
	var conta_da_felicidade := "Felicidade: base %d, população %d, edifícios %d, luxos %d" % [
		int(detalhe.get("felicidade_base", 0)),
		int(detalhe.get("felicidade_populacao", 0)),
		int(detalhe.get("felicidade_edificios", 0)),
		int(detalhe.get("felicidade_luxos", 0)),
	]
	var de_maravilhas := int(detalhe.get("felicidade_maravilhas", 0))
	if de_maravilhas != 0:
		conta_da_felicidade += ", maravilhas %d" % de_maravilhas
	_lbl_cid_info.tooltip_text = conta_da_felicidade
	# Cidade de outro povo é leitura: o botão de renomear some em vez de abrir um campo
	# que a simulação recusaria.
	if _btn_renomear != null:
		_btn_renomear.visible = not rival

	_desenhar_fila(detalhe, rival)
	_desenhar_opcoes(detalhe, rival)
	# A lista de produção é refeita a cada abertura, então os rótulos que acabaram de nascer
	# ficam na fonte do motor. Aplicar aqui só pinta o que existe agora e é idempotente
	# (TemaScript.aplicar em tema.gd): abrir o painel de novo não acumula override.
	TemaScript.aplicar(self)


func esconder_cidade() -> void:
	_cidade_id = -1
	fechar_renomeio()
	if _painel_cidade != null:
		_painel_cidade.visible = false
	# A coluna volta para a margem direita com a conta da largura do momento: é o mesmo lugar de
	# quando o HUD montou, e não o de quando a coluna tinha 544 px.
	if _coluna_avisos != null:
		_posicionar_avisos(false)
		_coluna_avisos.visible = true
	# Fechar o painel devolve o cartão do momento: a unidade selecionada continua selecionada,
	# e o jogador volta a ter os botões dela sem ter clicado de novo.
	if _cartao_ativo == "cidade":
		_cartao_ativo = ""
		_devolver_o_cartao_do_momento()


func cidade_em_exibicao() -> int:
	return _cidade_id


func _painel_da_casa(raiz: Control) -> void:
	_painel_casa = _painel(CARTAO, CASA_X, CASA_Y, LARGURA_CASA, CASA_ALTURA, T.RAIO_CARTAO, BORDA)
	_painel_casa.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_casa.visible = false
	raiz.add_child(_painel_casa)

	_lbl_casa_titulo = _rotulo("Casa", T.TEXTO_CORPO, TEXTO)
	_lbl_casa_titulo.position = Vector2(CASA_MARGEM, 10.0)
	_lbl_casa_titulo.size = Vector2(200.0, 24.0)
	_lbl_casa_titulo.clip_text = true
	_lbl_casa_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_casa.add_child(_lbl_casa_titulo)

	# O fechar da casa mora no rodapé, junto do Comprar: 128 x 36, com a tecla escrita. Era
	# 84 x 32 no topo, sem tecla, e um segundo caminho para a mesma tela.

	_lbl_casa_terreno = _rotulo("", T.TEXTO_2, AMBAR)
	_lbl_casa_terreno.position = Vector2(CASA_MARGEM, 40.0)
	_lbl_casa_terreno.size = Vector2(CASA_INTERNA, 22.0)
	_painel_casa.add_child(_lbl_casa_terreno)

	_painel_casa.add_child(_painel(BORDA, CASA_MARGEM, 68.0, CASA_INTERNA, 1.0, 0, T.SEM_BORDA))

	var rotulo_renda := _rotulo("RENDIMENTO DA CASA", T.TEXTO_1, FRACO)
	rotulo_renda.position = Vector2(CASA_MARGEM, 78.0)
	_painel_casa.add_child(rotulo_renda)

	# Cinco linhas fixas, na mesma ordem de TERRITORIO.CHAVES: a casa mostra zero onde
	# não rende em vez de esconder a linha e deixar o jogador adivinhando o que falta.
	var nomes := ["Comida", "Produção", "Ouro", "Ciência", "Cultura"]
	var cores := [VERDE, AMBAR, AMBAR, T.AZUL, T.ROXO]
	for i in range(5):
		var nome := _rotulo(nomes[i], T.TEXTO_2, cores[i])
		nome.position = Vector2(CASA_MARGEM, 98.0 + CASA_LINHA * float(i))
		nome.size = Vector2(CASA_INTERNA - 60.0, 20.0)
		_painel_casa.add_child(nome)
		var valor := _rotulo("+0", T.TEXTO_2, TEXTO)
		valor.position = Vector2(CASA_MARGEM + CASA_INTERNA - 60.0, 98.0 + CASA_LINHA * float(i))
		valor.size = Vector2(60.0, 20.0)
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_painel_casa.add_child(valor)
		_lbl_casa_renda.append(valor)

	_painel_casa.add_child(_painel(BORDA, CASA_MARGEM, 224.0, CASA_INTERNA, 1.0, 0, T.SEM_BORDA))

	var rotulo_dono := _rotulo("DONO", T.TEXTO_1, FRACO)
	rotulo_dono.position = Vector2(CASA_MARGEM, 234.0)
	_painel_casa.add_child(rotulo_dono)

	_lbl_casa_dono = _rotulo("", T.TEXTO_2, SECUNDARIO)
	_lbl_casa_dono.position = Vector2(CASA_MARGEM, 252.0)
	_lbl_casa_dono.size = Vector2(CASA_INTERNA, 40.0)
	_por_texto(_lbl_casa_dono, "Sem dono", LINHAS_DO_TETO)
	_painel_casa.add_child(_lbl_casa_dono)

	_painel_casa.add_child(_painel(BORDA, CASA_MARGEM, 300.0, CASA_INTERNA, 1.0, 0, T.SEM_BORDA))

	_btn_comprar_casa = _botao("Comprar casa", true)
	_btn_comprar_casa.position = Vector2(CASA_MARGEM, 312.0)
	# O rodapé é uma linha só: comprar à esquerda, fechar à direita, os dois com a mesma
	# altura e o mesmo canto. A casa tinha o fechar no topo, 84 x 32 e sem tecla escrita.
	_btn_comprar_casa.size = Vector2(CASA_INTERNA - LARGURA_DO_FECHAR - float(T.ESPACO_3), ALTURA_DO_FECHAR)
	_btn_comprar_casa.pressed.connect(_pedir_compra_da_casa)
	_painel_casa.add_child(_btn_comprar_casa)

	var fechar_casa := _botao("Fechar  Esc  I", false)
	fechar_casa.position = Vector2(LARGURA_CASA - CASA_MARGEM - LARGURA_DO_FECHAR, 312.0)
	fechar_casa.size = Vector2(LARGURA_DO_FECHAR, ALTURA_DO_FECHAR)
	fechar_casa.pressed.connect(esconder_casa)
	_painel_casa.add_child(fechar_casa)
	_btn_casa_fechar = fechar_casa

	# O motivo fica no lugar do preço quando a compra não passa: esconder o botão faria
	# o jogador achar que a casa não é comprável nunca.
	_lbl_casa_motivo = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_casa_motivo.position = Vector2(CASA_MARGEM, 354.0)
	_lbl_casa_motivo.size = Vector2(CASA_INTERNA, 22.0)
	_lbl_casa_motivo.clip_text = true
	_lbl_casa_motivo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_casa.add_child(_lbl_casa_motivo)


# ------------------------------------------------------------------ casa selecionada

func mostrar_casa(dados: Dictionary) -> void:
	if _painel_casa == null:
		return
	# Uma sobreposição por vez: abrir a casa fecha a cidade, a diplomacia, a tecnologia e o
	# cartão do momento (unidade ou prévia).
	esconder_cidade()
	esconder_diplomacia()
	esconder_tecnologia()
	var alvo := Vector2i(-1, -1)
	var bruto: Variant = dados.get("alvo", null)
	if bruto is Vector2i:
		alvo = bruto
	if not bool(dados.get("existe", false)) or alvo.x < 0:
		esconder_casa()
		return
	_fechar_o_cartao_do_momento()
	_cartao_ativo = "casa"
	_aplicar_cartoes()
	_casa_em_exibicao = alvo
	_painel_casa.visible = true

	_por_texto(_lbl_casa_titulo, "Casa %d, %d" % [alvo.x, alvo.y])
	_lbl_casa_terreno.text = _nome_do_terreno(String(dados.get("terreno", "")))
	var renda: Dictionary = dados.get("rendimento", {})
	var chaves := ["comida", "producao", "ouro", "ciencia", "cultura"]
	for i in range(_lbl_casa_renda.size()):
		var valor := 0
		if i < chaves.size():
			valor = int(renda.get(chaves[i], 0))
		_lbl_casa_renda[i].text = "+%d" % valor
		_lbl_casa_renda[i].add_theme_color_override("font_color", TEXTO if valor > 0 else FRACO)

	var cidade := String(dados.get("cidade_nome", ""))
	_casa_cidade = int(dados.get("cidade", -1))
	if int(dados.get("dono", -1)) >= 0:
		var dono := String(dados.get("dono_nome", ""))
		if dono == "":
			_por_texto(_lbl_casa_dono, cidade, LINHAS_DO_TETO)
		else:
			_por_texto(_lbl_casa_dono, "%s, de %s" % [cidade, dono], LINHAS_DO_TETO)
	else:
		_por_texto(_lbl_casa_dono, "Sem dono", LINHAS_DO_TETO)

	var preco := int(dados.get("preco", 0))
	var pode := bool(dados.get("pode_comprar", false))
	_btn_comprar_casa.visible = int(dados.get("dono", -1)) < 0
	_apagar_controle(_btn_comprar_casa, not pode)
	if preco > 0:
		_btn_comprar_casa.text = "Comprar por %d de ouro" % preco
	else:
		_btn_comprar_casa.text = "Comprar casa"
	var motivo := String(dados.get("motivo", "")).strip_edges()
	if _btn_comprar_casa.visible and pode and cidade != "":
		_por_texto(_lbl_casa_motivo, "Entra no território de %s." % cidade)
	else:
		_por_texto(_lbl_casa_motivo, motivo)


func esconder_casa() -> void:
	_casa_em_exibicao = Vector2i(-1, -1)
	_casa_cidade = -1
	if _painel_casa != null:
		_painel_casa.visible = false
	# Fechar a casa devolve o cartão do momento, igual ao painel da cidade.
	if _cartao_ativo == "casa":
		_cartao_ativo = ""
		_devolver_o_cartao_do_momento()


func casa_em_exibicao() -> Vector2i:
	return _casa_em_exibicao


func _pedir_compra_da_casa() -> void:
	# O botão não decide nada: quem cobra e anexa é jogo.comprar_tile, pela simulação.
	var cidade := -1
	if _painel_casa != null:
		cidade = _casa_cidade
	if cidade < 0:
		return
	pedido_comprar_tile.emit(cidade, _casa_em_exibicao)


func _nome_do_terreno(tipo: String) -> String:
	match tipo:
		"agua":
			return "Água"
		"planicie":
			return "Planície"
		"campo":
			return "Campo"
		"floresta":
			return "Floresta"
		"colina":
			return "Colina"
		"montanha":
			return "Montanha"
	return tipo.capitalize() if tipo != "" else "Terreno"


# ------------------------------------------------------------------ tela de tecnologia

# Altura do cartão de tecnologia: TEC_ALTURA é o teto, e o cartão nunca passa do pé do quadro
# lógico menos a margem de baixo. Em 1600x900 sobram 900 - 60 - 16 = 824, então vale o teto de
# 780. Em tela mais larga que 16:9 o quadro lógico fica mais baixo que os 856 que o cartão pede
# (789,8 em 3166x1323 e em 3440x1440 de tela cheia), e o cartão encolhe para 713,8 em vez de sair
# pela borda. O piso de 1 px é só para tamanho nunca ficar negativo num quadro degenerado.
func altura_do_cartao_tec() -> float:
	var teto := altura_da_tela() - TEC_Y - T.MARGEM_TELA
	return maxf(minf(TEC_ALTURA, teto), 1.0)


# As três medidas do cartão que andam com o pé, todas derivadas da altura: em 780 devolvem
# exatamente TEC_DIVISOR_Y (700), TEC_RODAPE_Y (722) e 612 de faixa, os números da base, e em
# 713,8 devolvem 633,8, 655,8 e 545,8.
func _medidas_da_tecnologia(altura: float) -> Dictionary:
	var divisor := altura - (TEC_ALTURA - TEC_DIVISOR_Y)
	return {
		"altura": altura,
		"divisor": divisor,
		"rodape": altura - (TEC_ALTURA - TEC_RODAPE_Y),
		"faixa": divisor - TEC_ERA_Y,
	}


# Reposiciona o cartão de tecnologia pronto, sem remontar a tela: é o que o redimensionamento da
# janela pede e é o que a prova de tela larga chama com a altura do quadro lógico de 3166x1323,
# 713,8. A faixa do grafo encurta e a rolagem vertical do _rolo_tec passa a existir quando o
# conteúdo (598 na era mais alta) não cabe nela.
func ajustar_a_tecnologia(altura: float) -> void:
	if _cartao_tec == null or _corpo_tec == null or _rolo_tec == null:
		return
	var medidas := _medidas_da_tecnologia(altura)
	_cartao_tec.size = Vector2(_cartao_tec.size.x, altura)
	_corpo_tec.size = Vector2(_corpo_tec.size.x, float(medidas["divisor"]))
	_rolo_tec.size = Vector2(_rolo_tec.size.x, float(medidas["faixa"]))
	if _divisor_tec != null:
		_divisor_tec.position.y = float(medidas["divisor"])
	if _btn_tec_fechar != null:
		_btn_tec_fechar.position.y = float(medidas["rodape"])
	if _btn_tec_cancelar != null:
		_btn_tec_cancelar.position.y = float(medidas["rodape"])
	if _lbl_tec_teclas != null:
		_lbl_tec_teclas.position.y = float(medidas["rodape"]) + 9.0
	if _lbl_tec_rodape != null:
		_lbl_tec_rodape.position.y = float(medidas["rodape"]) + 9.0


# Recalcula o cartão a partir do quadro lógico do momento. Roda a cada abertura da tela e quando a
# janela muda de tamanho: o fator da interface é aplicado depois do evento de redimensionamento,
# então a primeira conta pode sair com a escala antiga e a abertura acerta em cima.
func _reajustar_a_tecnologia() -> void:
	ajustar_a_tecnologia(altura_do_cartao_tec())


# O que a tela precisa refazer quando a janela muda de tamanho: a coluna de avisos volta para a
# borda direita (ou para a esquerda do painel da cidade, se ele está aberto) e o cartão de
# tecnologia se ajusta à altura nova. Nada mais no HUD depende de tamanho: o resto é ancorado.
func _ao_mudar_a_tela() -> void:
	_posicionar_avisos(_cidade_id >= 0)
	_reajustar_a_tecnologia()


func _tela_da_tecnologia(raiz: Control) -> void:
	# Cortina escura sobre o mapa: com a tela aberta o clique não chega ao mundo 3D e o
	# HUD do jogo não fica aparecendo pelas beiradas do cartão.
	var cortina: Color = T.FUNDO
	cortina.a = T.CORTINA_DA_TELA
	_painel_tec = _painel(cortina, 0.0, 0.0, largura_da_tela(), altura_da_tela(), 0, T.SEM_BORDA)
	_painel_tec.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel_tec.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_tec.visible = false
	raiz.add_child(_painel_tec)

	# A altura do cartão sai da tela, não do const: em 1600x900 dá os 780 de TEC_ALTURA, e em
	# quadro lógico mais baixo que 856 encolhe para o pé do cartão nunca passar da borda.
	var altura := altura_do_cartao_tec()
	var medidas := _medidas_da_tecnologia(altura)
	_cartao_tec = _painel(CARTAO, TEC_X, TEC_Y, TEC_LARGURA, altura, T.RAIO_CARTAO, BORDA)
	# Centrado na largura da tela: o cartão é o mesmo (1440), o que muda é onde ele encosta.
	_ancorar_ao_centro_horizontal(_cartao_tec)
	_cartao_tec.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_tec.add_child(_cartao_tec)

	_lbl_tec_titulo = _rotulo("Tecnologia", T.TEXTO_5, TEXTO)
	_lbl_tec_titulo.position = Vector2(TEC_MARGEM, 14.0)
	_cartao_tec.add_child(_lbl_tec_titulo)

	_lbl_tec_status = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_tec_status.position = Vector2(TEC_MARGEM, 46.0)
	_lbl_tec_status.size = Vector2(TEC_LARGURA - 2.0 * TEC_MARGEM, 20.0)
	_lbl_tec_status.clip_text = true
	_lbl_tec_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_tec.add_child(_lbl_tec_status)

	# Cópia do último aviso: a pilha de avisos nasce atrás deste cartão, e a resposta
	# de um clique precisa aparecer na tela que recebeu o clique.
	_lbl_tec_aviso = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_tec_aviso.position = Vector2(TEC_MARGEM, 66.0)
	_lbl_tec_aviso.size = Vector2(TEC_LARGURA - 2.0 * TEC_MARGEM, 18.0)
	_lbl_tec_aviso.clip_text = true
	_lbl_tec_aviso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_tec.add_child(_lbl_tec_aviso)

	_cartao_tec.add_child(_painel(BORDA, TEC_MARGEM, 86.0, TEC_LARGURA - 2.0 * TEC_MARGEM,
		1.0, 0, T.SEM_BORDA))

	_corpo_tec = Control.new()
	_corpo_tec.position = Vector2.ZERO
	_corpo_tec.size = Vector2(TEC_LARGURA, float(medidas["divisor"]))
	_corpo_tec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_tec.add_child(_corpo_tec)

	# O corpo do painel é o fluxograma inteiro: cabeçalhos e nós são Labels reais e a caixa
	# e as linhas saem do _draw() do grafo. A faixa do grafo começa onde a primeira era
	# começava (88) e termina na linha do divisor, que na base fica em 700, para nada se mover
	# no painel de 1600x900. Com as 8 eras o grafo mede 2270 px e a faixa só mostra 1440: a
	# faixa vira uma janela de rolagem horizontal. A vertical fica em AUTO porque a faixa muda
	# de altura com a tela: em 1600x900 ela mede 612 e a era mais alta, de 6 nós, mede 598, então
	# não há o que rolar; em 3166x1323 o cartão encolhe para 713,8, a faixa para 545,8 e a era
	# mais alta passa a rolar, que é o que deixa a última era alcançável em tela larga. O
	# follow_focus fica desligado de propósito: ele mostra o filho focado, que é o grafo
	# inteiro, e mediu 830 px de salto para o fim da árvore quando o grafo pegava o foco. Quem
	# rola até o nó do teclado é o próprio grafo, que chama ensure_control_visible no botão do
	# nó selecionado (_trazer_para_a_vista).
	_rolo_tec = ScrollContainer.new()
	_rolo_tec.position = Vector2(0.0, TEC_ERA_Y)
	_rolo_tec.size = Vector2(TEC_LARGURA, float(medidas["faixa"]))
	_rolo_tec.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_rolo_tec.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_rolo_tec.mouse_filter = Control.MOUSE_FILTER_STOP
	_corpo_tec.add_child(_rolo_tec)
	_estilizar_a_rolagem_da_tecnologia()

	_fluxo_tec = FLUXO_PESQUISA.new()
	# O grafo nasce com a largura do conteúdo, não com a da faixa: é o tamanho mínimo que ele
	# pede em _medir(), e é o que faz a barra horizontal existir em vez de a coluna encolher.
	_rolo_tec.add_child(_fluxo_tec)
	# Toda escolha, pelo mouse ou pelo teclado, passa pela mesma porta: a simulação confere
	# de novo e o nó bloqueado só explica o motivo.
	_fluxo_tec.escolhida.connect(func(tec_id: String) -> void:
		_ao_clicar_no_no(tec_id, tecnologia_escolhivel(tec_id)))

	# O divisor anda com o pé do cartão: na base ele fica em 700, e em quadro lógico baixo sobe
	# junto com o rodapé, senão sobraria um vão morto entre a linha e os botões.
	_divisor_tec = _painel(BORDA, TEC_MARGEM, float(medidas["divisor"]),
		TEC_LARGURA - 2.0 * TEC_MARGEM, 1.0, 0, T.SEM_BORDA)
	_cartao_tec.add_child(_divisor_tec)

	_btn_tec_fechar = _botao("Fechar  Esc  T", false)
	_btn_tec_fechar.position = Vector2(TEC_LARGURA - TEC_MARGEM - LARGURA_DO_FECHAR, float(medidas["rodape"]))
	_btn_tec_fechar.size = Vector2(LARGURA_DO_FECHAR, ALTURA_DO_FECHAR)
	_btn_tec_fechar.pressed.connect(esconder_tecnologia)
	_cartao_tec.add_child(_btn_tec_fechar)

	# Cancelar para de investir sem perder o que já rendeu: o acumulado fica guardado no nó, e a
	# simulação é quem guarda. A tela só pede, com o mesmo caminho de sinal da escolha.
	_btn_tec_cancelar = _botao("Cancelar pesquisa", false)
	_btn_tec_cancelar.position = Vector2(TEC_MARGEM, float(medidas["rodape"]))
	_btn_tec_cancelar.size = Vector2(LARGURA_DO_CANCELAR, ALTURA_DO_FECHAR)
	_btn_tec_cancelar.pressed.connect(func() -> void: pedido_cancelar_pesquisa.emit())
	_btn_tec_cancelar.visible = false
	_cartao_tec.add_child(_btn_tec_cancelar)

	# A dica do rodapé ensina os dois caminhos, porque o grafo aceita teclado desde que
	# virou fluxograma: sem isso o jogador só descobre a seta por acaso.
	_lbl_tec_teclas = _rotulo("Clique numa tecnologia ou use as setas e o Enter   ·   N vira o turno",
		12, FRACO)
	_lbl_tec_teclas.position = Vector2(312.0, float(medidas["rodape"]) + 9.0)
	# O rodapé da tecnologia tem três peças na mesma linha, e nenhuma pode passar por baixo da
	# outra: a dica, o "N de M concluídas" e o fechar, que agora tem 128 px e a tecla escrita.
	var teclas_ate := TEC_LARGURA - TEC_MARGEM - LARGURA_DO_FECHAR - float(T.ESPACO_3) - 320.0
	_lbl_tec_teclas.size = Vector2(teclas_ate - float(T.ESPACO_3) - 312.0, 18.0)
	_lbl_tec_teclas.clip_text = true
	_lbl_tec_teclas.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_tec.add_child(_lbl_tec_teclas)

	_lbl_tec_rodape = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_tec_rodape.position = Vector2(teclas_ate, float(medidas["rodape"]) + 9.0)
	_lbl_tec_rodape.size = Vector2(320.0, 18.0)
	_lbl_tec_rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cartao_tec.add_child(_lbl_tec_rodape)


func mostrar_tecnologia(dados: Dictionary) -> void:
	# A cena entrega eras e nós prontos; esta tela só escolhe cor, texto e posição.
	if _painel_tec == null:
		return
	# Duas sobreposições nunca ficam abertas juntas: abrir tecnologia fecha a cidade,
	# o painel da casa e a diplomacia.
	esconder_cidade()
	esconder_casa()
	esconder_diplomacia()
	# Só a abertura põe o foco no primeiro nó: a tela é redesenhada a cada turno com ela
	# aberta, e recolocar o foco jogaria a seleção do jogador para o começo.
	var abrindo := not _tec_aberto
	_tec_aberto = true
	_painel_tec.visible = true
	# A faixa do grafo tem de estar no tamanho de agora antes de o grafo se medir: ele lê a
	# altura da vista em _medir(), e com a faixa velha a era mais alta sairia fora da conta.
	_reajustar_a_tecnologia()
	_desenhar_tecnologia(dados)
	# Cada abertura remonta os nós do grafo: pintar depois do desenho pega os rótulos
	# novos (TemaScript.aplicar em tema.gd). Idempotente, então reabrir não muda nada.
	TemaScript.aplicar(self)
	if abrindo and _fluxo_tec != null:
		_fluxo_tec.focar_primeira()


func esconder_tecnologia() -> void:
	_tec_aberto = false
	_botoes_tec.clear()
	_estados_tec.clear()
	_detalhes_tec.clear()
	_nomes_tec.clear()
	_escolhiveis_tec.clear()
	_tec_eras_desenhadas = 0
	if _painel_tec != null:
		_painel_tec.visible = false
	# O grafo não pode ficar com o foco escondido atrás do mapa: ele consome seta e Enter,
	# e o mapa usa as setas para andar.
	if _fluxo_tec != null:
		_fluxo_tec.release_focus()
	if _lbl_tec_aviso != null:
		_lbl_tec_aviso.text = ""


func tecnologia_em_exibicao() -> bool:
	return _tec_aberto


func estado_do_no(tec_id: String) -> String:
	return String(_estados_tec.get(tec_id, ""))


func texto_do_no(tec_id: String) -> String:
	# Junta o que o nó está desenhando: serve para o teste ler a tela, como o painel
	# da cidade já faz com a lista de produção.
	var bruto = _botoes_tec.get(tec_id)
	if bruto == null or not (bruto is Button):
		return ""
	var botao: Button = bruto
	var texto := ""
	for filho in botao.get_children():
		var rotulo := filho as Label
		if rotulo != null:
			texto += rotulo.text + " "
	return texto


func _estilizar_a_rolagem_da_tecnologia() -> void:
	# As duas barras do grafo usam os mesmos tokens do tema e a mesma medida de 10 px, para não
	# parecer peça de outra tela: peça de rolagem repetida com aparência diferente na mesma
	# janela ensina o jogador a não confiar na barra. A horizontal é a pista de que existem eras
	# fora da vista, sem ela o jogador vê oito colunas cortadas na beirada e não sabe que o resto
	# está ali. A vertical só aparece em tela larga, onde a faixa encolhe e a era mais alta não
	# cabe nela.
	if _rolo_tec == null:
		return
	var barra_h := _rolo_tec.get_h_scroll_bar()
	if barra_h != null:
		barra_h.custom_minimum_size = Vector2(0.0, 10.0)
		_pintar_a_barra(barra_h)
	var barra_v := _rolo_tec.get_v_scroll_bar()
	if barra_v != null:
		# 10 de largura: a barra vertical rouba 10 px da faixa, e o grafo tem 2270 contra 1440
		# de vista, então o que ela come não muda a rolagem horizontal.
		barra_v.custom_minimum_size = Vector2(10.0, 0.0)
		_pintar_a_barra(barra_v)


# Pinta uma barra de rolagem com os tokens do tema em vez do cinza do motor: trilho no
# CARTAO_ALTO com o raio do controle, polegar no CONTROLE, que é a tinta de repouso de tudo o
# que se arrasta, e um degrau acima no ponteiro. O polegar ocupa a altura inteira do trilho
# porque o ScrollBar ignora as margens do estilo; medido na captura, polegar #a38358 (CINZA_4)
# contra trilho #f9f7f1 (CINZA_3), 3,31:1, que passa o piso de 3:1 de peça de interface.
func _pintar_a_barra(barra: ScrollBar) -> void:
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = T.CARTAO_ALTO
	trilho.set_corner_radius_all(T.RAIO_CONTROLE)
	barra.add_theme_stylebox_override("scroll", trilho)
	var polegar := StyleBoxFlat.new()
	polegar.bg_color = T.CONTROLE
	polegar.set_corner_radius_all(T.RAIO_CONTROLE)
	barra.add_theme_stylebox_override("grabber", polegar)
	var aceso := polegar.duplicate() as StyleBoxFlat
	aceso.bg_color = T.CONTROLE_ALTO
	barra.add_theme_stylebox_override("grabber_highlight", aceso)
	barra.add_theme_stylebox_override("grabber_pressed", aceso)


func _desenhar_tecnologia(dados: Dictionary) -> void:
	if _corpo_tec == null or _fluxo_tec == null:
		return
	_botoes_tec.clear()
	_estados_tec.clear()
	_detalhes_tec.clear()
	_nomes_tec.clear()
	_escolhiveis_tec.clear()
	_tec_eras_desenhadas = 0

	var bruto_atual = dados.get("atual", {})
	var atual: Dictionary = bruto_atual if bruto_atual is Dictionary else {}
	# A lista de disponíveis vem da simulação: é ela que diz o que o jogador pode escolher.
	# A tela não recalcula pré-requisito nenhum.
	var bruto_disponiveis = dados.get("disponiveis", [])
	var disponiveis: Array = bruto_disponiveis if bruto_disponiveis is Array else []
	var estado_pesquisa: Dictionary = _texto_da_pesquisa(atual, disponiveis.size())
	_lbl_tec_status.text = String(estado_pesquisa.get("texto", ""))
	var cor_status: Color = estado_pesquisa.get("cor", SECUNDARIO)
	_pintar_texto(_lbl_tec_status, cor_status)

	# O grafo recebe as eras e os nós que a cena montou e o catálogo da simulação, que é
	# quem sabe de qual tecnologia cada uma depende. Nenhuma linha é desenhada por conta
	# própria: o pré-requisito vem do mesmo dicionário que a simulação consulta.
	_fluxo_tec.definir_tecnologias(dados, _catalogo_de_tecnologias())
	# O HUD continua sendo a porta de leitura da tela: a prova pergunta ao HUD o estado e o
	# texto de cada nó, e o HUD responde com o que o grafo está desenhando.
	_botoes_tec = _fluxo_tec.botoes()
	_estados_tec = _fluxo_tec.estados()
	_detalhes_tec = _fluxo_tec.detalhes()
	_nomes_tec = _fluxo_tec.nomes()
	_escolhiveis_tec = _fluxo_tec.escolhiveis()
	_tec_eras_desenhadas = _fluxo_tec.colunas()
	_lbl_tec_rodape.text = "%d de %d concluídas" % [_fluxo_tec.concluidas(), _fluxo_tec.total_de_nos()]
	# O botão de cancelar só existe quando há pesquisa em andamento: ele lê o mesmo "atual" que
	# o cabeçalho escreve, então botão e status nunca discordam.
	if _btn_tec_cancelar != null:
		_btn_tec_cancelar.visible = String(atual.get("id", "")) != ""


func cancelar_pesquisa_em_exibicao() -> bool:
	# Porta de leitura da prova: o botão só vale como parte da tela se ele está visível e dentro
	# do cartão, e quem responde isso é o próprio HUD.
	if _btn_tec_cancelar == null or _cartao_tec == null:
		return false
	return _btn_tec_cancelar.visible and _cartao_tec.get_global_rect().encloses(
		_btn_tec_cancelar.get_global_rect())


func _catalogo_de_tecnologias() -> Dictionary:
	# O catálogo é o dicionário da própria simulação: cada tecnologia já chega com o
	# "requer" e o "desbloqueia" que o jogo carregou do arquivo. Abrir o arquivo de novo
	# aqui seria uma segunda cópia do mesmo dado, livre para divergir do jogo.
	if _jogo != null and is_instance_valid(_jogo):
		var bruto = _jogo.tecnologias
		if bruto is Dictionary:
			return bruto
	return {}


func _texto_da_pesquisa(atual: Dictionary, quantas_disponiveis: int) -> Dictionary:
	# Mesma conta da simulação para os turnos restantes: falta dividida pela ciência
	# do turno, arredondada para cima. Sem pesquisa, a escolha é do jogador e a tela diz
	# quantas tecnologias ele pode escolher agora.
	var tec_id := String(atual.get("id", ""))
	if tec_id == "":
		return {"texto": "Nenhuma pesquisa escolhida   ·   %d disponíveis para escolher: clique numa" % quantas_disponiveis,
			"cor": AMBAR}
	var nome := String(atual.get("nome", tec_id))
	var acumulado := int(atual.get("acumulado", 0))
	var custo := int(atual.get("custo", 0))
	var turnos := int(atual.get("turnos", 0))
	var falta := ""
	if turnos <= 0:
		falta = "conclui neste turno"
	elif turnos == 1:
		falta = "falta 1 turno"
	else:
		falta = "faltam %d turnos" % turnos
	return {"texto": "Em pesquisa: %s   ·   %d de %d acumulados   ·   %s" % [nome, acumulado, custo, falta],
		"cor": AMBAR}


func _ao_clicar_no_no(tec_id: String, escolhivel: bool) -> void:
	# O nó é a porta da ordem de pesquisa e nada mais: a simulação confere de novo e a
	# cena é quem decide se a escolha vale.
	if escolhivel:
		pedido_pesquisar.emit(tec_id)
		return
	# Nó fora da lista da simulação não vira pedido: o clique só explica o motivo na
	# própria tela, porque a ordem seria recusada e o jogador ficaria sem saber por quê.
	var nome := String(_nomes_tec.get(tec_id, tec_id))
	var motivo := String(_detalhes_tec.get(tec_id, ""))
	if motivo == "":
		motivo = "A simulação não oferece esta tecnologia agora"
	avisar("%s não está disponível: %s." % [nome, motivo], VERMELHO)


func tecnologia_escolhivel(tec_id: String) -> bool:
	# Lido pelo teste: a tela só oferece o que a simulação listou como disponível.
	return bool(_escolhiveis_tec.get(tec_id, false))


# ------------------------------------------------------------------ diplomacia

func _tela_da_diplomacia(raiz: Control) -> void:
	var cortina: Color = T.FUNDO
	cortina.a = T.CORTINA_DA_TELA
	_painel_dip = _painel(cortina, 0.0, 0.0, largura_da_tela(), altura_da_tela(), 0, T.SEM_BORDA)
	_painel_dip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel_dip.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_dip.visible = false
	raiz.add_child(_painel_dip)

	_cartao_dip = _painel(CARTAO, DIP_X, DIP_Y, DIP_LARGURA, DIP_ALTURA, T.RAIO_CARTAO, BORDA)
	_ancorar_ao_centro_horizontal(_cartao_dip)
	_cartao_dip.mouse_filter = Control.MOUSE_FILTER_STOP
	# O foco abre no cartão, não numa ação: o anel de 3 px em "Propor tratado" lia como
	# botão já escolhido. O Tab desce do cartão para a primeira ação na ordem da tela.
	_cartao_dip.focus_mode = Control.FOCUS_ALL
	_painel_dip.add_child(_cartao_dip)

	# A placa do líder nasce antes do texto do dossiê: ela ocupa a cortina à esquerda do
	# cartão e não empurra nenhuma linha de dentro dele. Sombra dura porque papel sobre o
	# tabuleiro projeta a borda da própria espessura, não desfoque.
	# Ela é irmã do cartão, não filha: o teste de acessibilidade exige que todo painel caiba
	# na tela lendo a posição local, e filha com x negativo (à esquerda do cartão) reprovava
	# essa prova por um painel que está visível na tela. O y segue o cartão em
	# _posicionar_rodape_dip, que é onde o cartão se centra pela altura que o texto pediu.
	_cartao_do_lider = _painel(CARTAO, 0.0, DIP_Y,
		DIP_LIDER_LARGURA, DIP_LIDER_ALTURA, T.RAIO_CARTAO, BORDA, true)
	_cartao_do_lider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_do_lider.visible = false
	# Ancorada à esquerda do cartão pelo centro da tela, não por um x fixo: em tela mais
	# larga que 1600 o cartão continua centrado e a placa continua encostada nele.
	_cartao_do_lider.anchor_left = 0.5
	_cartao_do_lider.anchor_right = 0.5
	_cartao_do_lider.offset_left = -(DIP_LARGURA * 0.5 + DIP_LIDER_GAP + DIP_LIDER_LARGURA)
	_cartao_do_lider.offset_right = -(DIP_LARGURA * 0.5 + DIP_LIDER_GAP)
	_painel_dip.add_child(_cartao_do_lider)

	# Um só controle desenha o retrato e o emblema da base: são duas coisas de tinta na mesma
	# folha e separá-las em dois nós só criaria dois donos do mesmo desenho.
	_tela_do_lider = Control.new()
	_tela_do_lider.size = Vector2(DIP_LIDER_LARGURA, DIP_LIDER_ALTURA)
	_tela_do_lider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_do_lider.draw.connect(_pintar_placa_do_lider)
	_cartao_do_lider.add_child(_tela_do_lider)

	_faixa_do_lider = _painel(TEXTO, DIP_LIDER_RECUO, DIP_LIDER_FAIXA_Y,
		DIP_LIDER_RETRATO, DIP_LIDER_FAIXA_A, 2, T.SEM_BORDA)
	_cartao_do_lider.add_child(_faixa_do_lider)

	_lbl_do_lider = _rotulo("", T.TEXTO_1, TEXTO)
	_lbl_do_lider.position = Vector2(DIP_LIDER_NOME_X, DIP_LIDER_NOME_Y)
	_lbl_do_lider.size = Vector2(DIP_LIDER_RETRATO - DIP_LIDER_NOME_X + DIP_LIDER_RECUO, 18.0)
	_lbl_do_lider.clip_text = true
	_lbl_do_lider.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_do_lider.add_child(_lbl_do_lider)

	# O espelho: a placa do jogador nasce do outro lado do cartão, com a mesma medida e o mesmo
	# retrato, para a tela ter as duas caras da conversa. Ela é irmã do cartão pelo mesmo motivo
	# da outra: a prova de acessibilidade lê a posição local de todo painel, e o x desta passa de
	# meia tela, então filha do cartão daria um painel fora da tela por construção. O y segue o
	# cartão em _posicionar_rodape_dip, como o da placa do outro povo.
	_cartao_do_jogador = _painel(CARTAO, 0.0, DIP_Y,
		DIP_LIDER_LARGURA, DIP_LIDER_ALTURA, T.RAIO_CARTAO, BORDA, true)
	_cartao_do_jogador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_do_jogador.visible = false
	_cartao_do_jogador.anchor_left = 0.5
	_cartao_do_jogador.anchor_right = 0.5
	_cartao_do_jogador.offset_left = DIP_LARGURA * 0.5 + DIP_LIDER_GAP
	_cartao_do_jogador.offset_right = DIP_LARGURA * 0.5 + DIP_LIDER_GAP + DIP_LIDER_LARGURA
	_painel_dip.add_child(_cartao_do_jogador)

	# Um controle só desenha retrato e emblema, igual ao da placa do outro povo: duas coisas de
	# tinta na mesma folha não precisam de dois donos.
	_tela_do_jogador = Control.new()
	_tela_do_jogador.size = Vector2(DIP_LIDER_LARGURA, DIP_LIDER_ALTURA)
	_tela_do_jogador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_do_jogador.draw.connect(_pintar_placa_do_jogador)
	_cartao_do_jogador.add_child(_tela_do_jogador)

	_faixa_do_jogador = _painel(TEXTO, DIP_LIDER_RECUO, DIP_LIDER_FAIXA_Y,
		DIP_LIDER_RETRATO, DIP_LIDER_FAIXA_A, 2, T.SEM_BORDA)
	_cartao_do_jogador.add_child(_faixa_do_jogador)

	_lbl_do_jogador = _rotulo("", T.TEXTO_1, TEXTO)
	_lbl_do_jogador.position = Vector2(DIP_LIDER_NOME_X, DIP_LIDER_NOME_Y)
	_lbl_do_jogador.size = Vector2(DIP_LIDER_RETRATO - DIP_LIDER_NOME_X + DIP_LIDER_RECUO, 18.0)
	_lbl_do_jogador.clip_text = true
	_lbl_do_jogador.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_do_jogador.add_child(_lbl_do_jogador)

	# ------------------------------------------------------------------- quem ele é
	_lbl_dip_titulo = _rotulo("DIPLOMACIA", T.TEXTO_1, FRACO)
	_lbl_dip_titulo.position = Vector2(DIP_MARGEM, 22.0)
	_lbl_dip_titulo.size = Vector2(DIP_COLUNA, 16.0)
	_cartao_dip.add_child(_lbl_dip_titulo)

	# O nome da civilização é o assunto do dossiê; o título do líder vem abaixo, menor,
	# porque é a mesma pessoa e não uma segunda linha de título.
	_lbl_dip_nome = _rotulo("", T.TEXTO_5, TEXTO)
	_lbl_dip_nome.position = Vector2(DIP_MARGEM, 40.0)
	_lbl_dip_nome.size = Vector2(DIP_COLUNA, 32.0)
	_lbl_dip_nome.clip_text = true
	_lbl_dip_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_dip.add_child(_lbl_dip_nome)

	_lbl_dip_lider = _rotulo("", T.TEXTO_2, SECUNDARIO)
	_lbl_dip_lider.position = Vector2(DIP_MARGEM, 70.0)
	_lbl_dip_lider.size = Vector2(DIP_COLUNA, 20.0)
	_lbl_dip_lider.clip_text = true
	_lbl_dip_lider.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_dip.add_child(_lbl_dip_lider)

	_lbl_dip_opiniao = _rotulo("OPINIÃO DELE SOBRE VOCÊ", T.TEXTO_1, FRACO)
	_lbl_dip_opiniao.position = Vector2(DIP_MARGEM, 100.0)
	_lbl_dip_opiniao.size = Vector2(DIP_COLUNA, 16.0)
	_cartao_dip.add_child(_lbl_dip_opiniao)

	# Número grande, "/100" pequeno e a palavra da faixa à direita: o número é o dado, a
	# palavra é a leitura, e as duas ficam na mesma linha porque uma explica a outra.
	_lbl_dip_nota = _rotulo("", T.TEXTO_6, TEXTO)
	_lbl_dip_nota.position = Vector2(DIP_MARGEM, 110.0)
	_lbl_dip_nota.size = Vector2(96.0, 36.0)
	_cartao_dip.add_child(_lbl_dip_nota)

	_lbl_dip_nota_de = _rotulo("/100", T.TEXTO_2, FRACO)
	_lbl_dip_nota_de.position = Vector2(DIP_MARGEM + 96.0, 124.0)
	_lbl_dip_nota_de.size = Vector2(60.0, 18.0)
	_cartao_dip.add_child(_lbl_dip_nota_de)

	_lbl_dip_faixa = _rotulo("", T.TEXTO_2, SECUNDARIO)
	_lbl_dip_faixa.position = Vector2(DIP_MARGEM, 124.0)
	_lbl_dip_faixa.size = Vector2(DIP_COLUNA, 18.0)
	_lbl_dip_faixa.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cartao_dip.add_child(_lbl_dip_faixa)

	# O trilho escuro com fill quase preto deixava a fronteira do progresso em 2,13:1.
	# O trilho claro com borda preserva a escala e sobe o fill para 15,16:1.
	_trilho_dip = _painel(T.CARTAO_ALTO, DIP_MARGEM, 158.0, DIP_COLUNA, 6.0, T.RAIO_BARRA,
		BORDA)
	_cartao_dip.add_child(_trilho_dip)
	# Três marcas fixas na escala: sem elas a barra é um borrão colorido e o jogador não
	# sabe se 62 está perto do meio ou do fim. Elas entram antes do preenchimento e só
	# aparecem no trilho vazio, onde FRACO mede 5,29:1; o fill escuro as cobre.
	for marca in [0.25, 0.5, 0.75]:
		_cartao_dip.add_child(_painel(FRACO, DIP_MARGEM + DIP_COLUNA * float(marca), 158.0,
			1.0, 6.0, 0, T.SEM_BORDA))
	_barra_dip = _painel(SECUNDARIO, DIP_MARGEM, 158.0, 0.0, 6.0, T.RAIO_BARRA, T.SEM_BORDA)
	_cartao_dip.add_child(_barra_dip)

	_cartao_dip.add_child(_painel(BORDA, DIP_MARGEM, 180.0, DIP_COLUNA, 1.0, 0, T.SEM_BORDA))

	_lbl_dip_motivos = _rotulo("POR QUE ELE PENSA ISSO", T.TEXTO_1, FRACO)
	_lbl_dip_motivos.position = Vector2(DIP_MARGEM, 194.0)
	_lbl_dip_motivos.size = Vector2(DIP_COLUNA, 16.0)
	_cartao_dip.add_child(_lbl_dip_motivos)

	# Os motivos ficam num Control próprio: redesenhar a tela troca a lista inteira
	# sem tocar no resto do cartão.
	_corpo_dip_motivos = Control.new()
	_corpo_dip_motivos.position = Vector2(DIP_MARGEM, DIP_MOTIVOS_Y)
	_corpo_dip_motivos.size = Vector2(DIP_COLUNA, 8.0 * DIP_MOTIVO_LINHA)
	_corpo_dip_motivos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_dip.add_child(_corpo_dip_motivos)

	# Promessa e tratado não têm y fixo: quem diz onde eles começam é o fim da lista de
	# motivos, que muda de tamanho a cada abertura. Fixar aqui era o que deixava 120 px de
	# vazio morto quando ele tinha dois motivos e amontoava tudo quando tinha oito.
	_lbl_dip_pede = _rotulo("O QUE ELE PEDE", T.TEXTO_1, FRACO)
	_lbl_dip_pede.size = Vector2(DIP_COLUNA, 16.0)
	_cartao_dip.add_child(_lbl_dip_pede)

	_lbl_dip_promessa = _rotulo("", T.TEXTO_2, TEXTO)
	_lbl_dip_promessa.size = Vector2(DIP_COLUNA, 20.0)
	_por_texto(_lbl_dip_promessa, "", LINHAS_DO_TETO)
	_cartao_dip.add_child(_lbl_dip_promessa)

	# O estado da promessa é assunto próprio, com rótulo: colado embaixo da frase do pedido
	# ele lia como continuação dela, e o jogador não sabia onde acabava o pedido.
	_lbl_dip_promessa_rotulo = _rotulo("PROMESSA", T.TEXTO_1, FRACO)
	_lbl_dip_promessa_rotulo.size = Vector2(DIP_COLUNA, 16.0)
	_cartao_dip.add_child(_lbl_dip_promessa_rotulo)

	_lbl_dip_promessa_texto = _rotulo("", T.TEXTO_2, SECUNDARIO)
	_lbl_dip_promessa_texto.size = Vector2(DIP_COLUNA, 20.0)
	_lbl_dip_promessa_texto.clip_text = true
	_lbl_dip_promessa_texto.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_dip.add_child(_lbl_dip_promessa_texto)

	_lbl_dip_tratado_rotulo = _rotulo("TRATADO", T.TEXTO_1, FRACO)
	_lbl_dip_tratado_rotulo.size = Vector2(DIP_COLUNA, 16.0)
	_cartao_dip.add_child(_lbl_dip_tratado_rotulo)

	_lbl_dip_tratado = _rotulo("", T.TEXTO_2, TEXTO)
	_lbl_dip_tratado.size = Vector2(DIP_COLUNA, 20.0)
	_lbl_dip_tratado.clip_text = true
	_lbl_dip_tratado.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_dip.add_child(_lbl_dip_tratado)

	_lbl_dip_segredo = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_dip_segredo.size = Vector2(DIP_COLUNA, 18.0)
	_lbl_dip_segredo.clip_text = true
	_lbl_dip_segredo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_dip.add_child(_lbl_dip_segredo)

	# Placa de ações: o que o jogador pode fazer, separado do retrato para não misturar
	# leitura com comando. A altura nasce no pior caso e é remedida a cada desenho: com
	# recusar e denunciar escondidas a placa encolhe (ver _layout_das_acoes).
	_placa_dip = _painel(T.CARTAO_ALTO, DIP_ACOES_X, DIP_ACOES_Y, DIP_ACOES_LARGURA,
		DIP_ACOES_ALTURA, T.RAIO_CARTAO, T.SEM_BORDA)
	_cartao_dip.add_child(_placa_dip)
	var placa := _placa_dip

	var rotulo_acoes := _rotulo("O QUE VOCÊ PODE FAZER", T.TEXTO_1, FRACO)
	rotulo_acoes.position = Vector2(DIP_PLACA, 12.0)
	rotulo_acoes.size = Vector2(DIP_ACOES_LARGURA - 2.0 * DIP_PLACA, 16.0)
	placa.add_child(rotulo_acoes)

	var largura_da_acao := DIP_ACOES_LARGURA - 2.0 * DIP_PLACA
	var ordem := _ordem_das_acoes()
	for i in ordem.size():
		var acao := String(ordem[i])
		# Cada ação é uma linha de 52 px: botão de 34, o porquê em 16 e o separador no pé.
		# O botão fica sozinho dentro da linha para o motivo poder ser lido sem hover.
		var linha := Control.new()
		# A posição vertical sai do _layout_das_acoes no fim da montagem: aqui a linha só
		# existe com a largura certa, porque quem sabe quantas ações aparecem é o desenho.
		linha.position = Vector2(DIP_PLACA, 0.0)
		linha.size = Vector2(largura_da_acao, DIP_LINHA_DA_ACAO)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		placa.add_child(linha)

		var b := _botao(_nome_da_acao(acao), false, acao == DIPLOMACIA.GUERRA)
		b.size = Vector2(largura_da_acao, DIP_ALTURA_DA_ACAO)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_recheio_do_botao(b, DIP_PLACA)
		b.pressed.connect(_pedir_diplomacia.bind(acao))
		linha.add_child(b)
		_botoes_dip[acao] = b
		_linhas_dip[acao] = linha

		# O custo divide a faixa do botão com o nome da ação: o preço fica no mesmo olhar,
		# sem uma linha a mais por ação. A tinta é SECUNDARIO e não FRACO porque FRACO sobre
		# o fundo do botão ligado mede 4,46:1, abaixo do mínimo de leitura; o rótulo só
		# recebe texto quando a ação está liberada, então essa é a única combinação que existe.
		var custo := _rotulo("", T.TEXTO_1, SECUNDARIO)
		custo.size = Vector2(largura_da_acao - DIP_PLACA, DIP_ALTURA_DA_ACAO)
		custo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		custo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		linha.add_child(custo)
		_custos_dip[acao] = custo

		# O motivo do sim e do não fica embaixo do botão, na mesma coluna: é ele que
		# substitui o botão apagado sem explicação.
		var motivo := _rotulo("", T.TEXTO_1, FRACO)
		motivo.mouse_filter = Control.MOUSE_FILTER_PASS
		motivo.position = Vector2(DIP_PLACA, DIP_ALTURA_DA_ACAO + 1.0)
		motivo.size = Vector2(largura_da_acao - DIP_PLACA, 16.0)
		motivo.clip_text = true
		motivo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		linha.add_child(motivo)
		_motivos_dip[acao] = motivo

		linha.add_child(_painel(BORDA, 0.0, DIP_LINHA_DA_ACAO - 1.0, largura_da_acao, 1.0, 0,
			T.SEM_BORDA))

	# Montagem fechada com o pior caso: as seis ações na placa de 382 px. O primeiro desenho
	# remede com o que a simulação liberou, e é aí que a placa encolhe.
	_placa_dip.size.y = _layout_das_acoes(_ordem_das_acoes())

	# O rodapé inteiro é reposicionado no desenho por _posicionar_rodape_dip: aqui ele só
	# nasce com a posição do pior caso para o cartão ter um rodapé válido antes do primeiro
	# desenho.
	_separador_dip = _painel(BORDA, DIP_MARGEM, DIP_ALTURA - DIP_RODAPE_CONSTRUCAO, DIP_INTERNA,
		1.0, 0, T.SEM_BORDA)
	_cartao_dip.add_child(_separador_dip)

	_btn_dip_fechar = _botao("Fechar  Esc  D", false)
	_btn_dip_fechar.position = Vector2(DIP_LARGURA - DIP_MARGEM - LARGURA_DO_FECHAR,
		DIP_ALTURA - DIP_RODAPE_CONSTRUCAO + 16.0)
	_btn_dip_fechar.size = Vector2(LARGURA_DO_FECHAR, ALTURA_DO_FECHAR)
	_btn_dip_fechar.pressed.connect(_pedir_fechar_diplomacia)
	_cartao_dip.add_child(_btn_dip_fechar)

	# O rodapé tem duas peças: o Fechar, que já escreve a tecla Esc no próprio rótulo, e o
	# aviso. A dica "Esc também fecha" saiu em 05/12/2026 por dizer a mesma coisa duas vezes.
	_lbl_dip_aviso = _rotulo("", T.TEXTO_2, FRACO)
	_lbl_dip_aviso.position = Vector2(DIP_MARGEM, DIP_ALTURA - DIP_RODAPE_CONSTRUCAO + 18.0)
	_lbl_dip_aviso.size = Vector2(DIP_INTERNA - LARGURA_DO_FECHAR - 16.0, 20.0)
	_lbl_dip_aviso.clip_text = true
	_lbl_dip_aviso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_dip.add_child(_lbl_dip_aviso)


func _ordem_das_acoes() -> Array:
	# Pedir paz vem primeiro porque só aparece em guerra, e em guerra ela é a saída que o jogador
	# procura (ressalva 10 do dono: ele não achava o pedido de paz em lugar nenhum). As quatro que
	# cooperam vêm antes das duas que hostilizam: quem abre o cartão lê a saída antes da ruptura.
	# Dentro do grupo, a ordem vai do gesto mais aberto ao mais fechado, e declarar guerra fecha a
	# lista em todos os sentidos.
	return [DIPLOMACIA.PAZ, DIPLOMACIA.TRATADO, DIPLOMACIA.PROMETER, DIPLOMACIA.TRIBUTO,
		DIPLOMACIA.RECUSAR, DIPLOMACIA.DENUNCIA, DIPLOMACIA.GUERRA]


func _acao_aparece(acao: String, liberado: bool) -> bool:
	# Recusar promessa e denunciar tratado são respostas a uma coisa que existe: sem promessa
	# pendente e sem tratado em pé, elas não têm o que fazer e a simulação só sabe explicar
	# isso negando. Em vez de duas linhas de "não há nada", a linha inteira sai da placa.
	# Pedir paz é a mesma ideia pelo outro lado: em paz, a linha não tem o que fazer.
	if acao == DIPLOMACIA.RECUSAR or acao == DIPLOMACIA.DENUNCIA:
		return liberado
	if acao == DIPLOMACIA.PAZ:
		return _guerra_dip
	return true


func _layout_das_acoes(visiveis: Array) -> float:
	# Posições e altura da placa saem da mesma conta: 34 px de legenda, uma linha de 52 por
	# ação visível, DIP_GRUPO antes da primeira que hostiliza e DIP_PLACA de respiro embaixo.
	# Com as seis, a conta fecha nos 382 px de antes; com quatro, 278 px medidos.
	var y := 34.0
	var hostilizado := false
	for i in visiveis.size():
		var acao := String(visiveis[i])
		var hostil := acao == DIPLOMACIA.DENUNCIA or acao == DIPLOMACIA.GUERRA
		if hostil and not hostilizado and i > 0:
			y += DIP_GRUPO
		hostilizado = hostilizado or hostil
		var linha: Control = _linhas_dip.get(acao)
		if linha != null:
			linha.position.y = y
			linha.visible = true
		y += DIP_LINHA_DA_ACAO
	for acao in _ordem_das_acoes():
		if visiveis.has(acao):
			continue
		var escondida: Control = _linhas_dip.get(acao)
		if escondida != null:
			escondida.visible = false
	return y + DIP_PLACA


func _nome_da_acao(acao: String) -> String:
	match acao:
		DIPLOMACIA.TRATADO:
			return "Propor tratado"
		DIPLOMACIA.TRIBUTO:
			return "Pagar tributo"
		DIPLOMACIA.PROMETER:
			return "Aceitar promessa"
		DIPLOMACIA.RECUSAR:
			return "Recusar promessa"
		DIPLOMACIA.PAZ:
			return "Pedir paz"
		DIPLOMACIA.DENUNCIA:
			return "Denunciar tratado"
		DIPLOMACIA.GUERRA:
			return "Declarar guerra"
	return acao


func _cor_da_faixa(nome_da_faixa: String) -> Color:
	# A cor acompanha a palavra, nunca a substitui: quem não distingue cor lê o mesmo.
	match nome_da_faixa:
		DIPLOMACIA.HOSTIL:
			return VERMELHO
		DIPLOMACIA.CAUTELOSO:
			return AMBAR
		DIPLOMACIA.CORDIAL, DIPLOMACIA.ALIADO:
			return VERDE
	return SECUNDARIO


func _pedir_diplomacia(acao: String) -> void:
	pedido_diplomacia.emit(acao)


func _pedir_fechar_diplomacia() -> void:
	pedido_diplomacia.emit("")


func mostrar_diplomacia(dados: Dictionary) -> void:
	if _painel_dip == null:
		return
	# Como a tecnologia: abrir uma sobreposição fecha as outras, para o jogador nunca
	# ficar com dois cartões acesos e sem saber qual responde ao teclado.
	esconder_cidade()
	esconder_casa()
	esconder_tecnologia()
	_dip_aberto = true
	_painel_dip.visible = true
	_desenhar_diplomacia(dados)
	# Os motivos são recriados a cada abertura: os rótulos nascem depois do tema da HUD, então
	# levam a família aqui (TemaScript.aplicar em tema.gd). Idempotente.
	TemaScript.aplicar(self)


func esconder_diplomacia() -> void:
	_dip_aberto = false
	# Os botões e os rótulos de motivo são fixos do cartão: continuam existindo, então os
	# mapas que apontam para eles ficam como estão. Limpar aqui deixaria a tela sem botão
	# nenhum na segunda abertura.
	_estados_dip.clear()
	_motivos_dip_texto.clear()
	if _corpo_dip_motivos != null:
		for filho in _corpo_dip_motivos.get_children():
			_corpo_dip_motivos.remove_child(filho)
			filho.queue_free()
	if _painel_dip != null:
		_painel_dip.visible = false
	if _lbl_dip_aviso != null:
		_lbl_dip_aviso.text = ""


func diplomacia_em_exibicao() -> bool:
	return _dip_aberto


# O líder em terceira pessoa, para os títulos e as frases do dossiê. O gênero é dado do
# personagem e não do id: `senhora_das_estradas` é o Thomas Jefferson e `forjador_do_vale` é
# a Rainha Vitória, então o id engana nos dois sentidos. Sem o campo, fica o masculino, que é
# o que a tela escrevia antes de ele existir.
func _dip_feminino() -> bool:
	return String(_lider_dip.get("genero", "m")).to_lower().begins_with("f")


# "Ele" no começo da frase, "ele" no meio dela.
func _dip_ele(maiusculo := true) -> String:
	if _dip_feminino():
		return "Ela" if maiusculo else "ela"
	return "Ele" if maiusculo else "ele"


# Valor solto que a tela põe no começo de uma frase curta: "Neutro", "Custa 20 de ouro". A
# palavra vem do dado em minúscula, que é a forma que a simulação compara, e a tela capitaliza
# na hora de escrever em vez de guardar uma segunda cópia da palavra.
func maiuscula_inicial(texto: String) -> String:
	if texto.is_empty():
		return texto
	return texto.substr(0, 1).to_upper() + texto.substr(1)


func _desenhar_diplomacia(dados: Dictionary) -> void:
	# A identidade do líder chega como dicionário montado pela cena. A visão crua da simulação
	# usa a mesma chave `lider` para o id do líder, que é uma String: a HUD só aceita o
	# dicionário e cai na silhueta vetorial quando vem outra coisa, em vez de estourar no meio
	# do desenho e deixar o cartão pela metade.
	var identidade: Variant = dados.get("lider", {})
	_lider_dip = identidade if typeof(identidade) == TYPE_DICTIONARY else {}
	# A identidade do jogador vem pela mesma porta e com o mesmo filtro de tipo: a placa do
	# espelho não pode ser o único desenho da tela que estoura no meio.
	var eu: Variant = dados.get("lider_jogador", {})
	_lider_eu = eu if typeof(eu) == TYPE_DICTIONARY else {}
	# O título de cada bloco fala do líder, então ele se reescreve com o gênero da vez: um
	# dossiê da Rainha Hatshepsut não pode abrir com "OPINIÃO DELE SOBRE VOCÊ".
	var fem := _dip_feminino()
	_lbl_dip_opiniao.text = "OPINIÃO %s SOBRE VOCÊ" % ("DELA" if fem else "DELE")
	_lbl_dip_motivos.text = "POR QUE %s PENSA ISSO" % ("ELA" if fem else "ELE")
	_lbl_dip_pede.text = "O QUE %s PEDE" % ("ELA" if fem else "ELE")
	_lbl_dip_nome.text = String(dados.get("nome", "Outro povo"))
	_lbl_dip_lider.text = String(dados.get("titulo", ""))

	var opiniao := clampi(int(dados.get("opiniao", 50)), 0, 100)
	var faixa := String(dados.get("faixa", DIPLOMACIA.NEUTRO))
	_opiniao_dip = opiniao
	_faixa_dip = faixa
	_guerra_dip = bool(dados.get("guerra", false))
	_lbl_dip_nota.text = str(opiniao)
	# O "/100" encosta no número pelo tamanho real do texto: com "8" ou "100" o par fica
	# junto, sem um buraco fixo no meio.
	var fonte := _lbl_dip_nota.get_theme_font("font")
	var tamanho := _lbl_dip_nota.get_theme_font_size("font_size")
	var largura_do_numero := fonte.get_string_size(str(opiniao), HORIZONTAL_ALIGNMENT_LEFT,
		-1, tamanho).x
	_lbl_dip_nota_de.position.x = DIP_MARGEM + largura_do_numero + 3.0
	_lbl_dip_faixa.text = maiuscula_inicial(faixa)
	_pintar_texto(_lbl_dip_faixa, _cor_da_faixa(faixa))
	_barra_dip.size.x = roundf(DIP_COLUNA * float(opiniao) / 100.0)
	_pintar_barra(_barra_dip, _cor_da_faixa(faixa))

	_desenhar_motivos(dados.get("motivos", []))
	_desenhar_promessa(dados)
	_desenhar_tratado(dados)
	_preencher_placa_do_lider(dados)
	_preencher_placa_do_jogador()
	# Só depois de todos os textos escritos é que a coluna sabe onde cada bloco começa.
	_posicionar_blocos_dip()
	_desenhar_acoes(dados.get("acoes", {}))


# A placa do líder: quem fala, com a cor, o adorno, a silhueta e o emblema do povo. A
# identidade chega em `dados["lider"]`, montada na cena a partir do líder da partida; sem ela
# a placa cai na silhueta vetorial e o nome fica em branco, em vez de a tela abrir com um
# retângulo de papel vazio.
func _preencher_placa_do_lider(dados: Dictionary) -> void:
	if _cartao_do_lider == null:
		return
	# A identidade já veio filtrada no começo do desenho: aqui só se usa o que é dicionário.
	var lider: Dictionary = _lider_dip
	_pintar_barra(_faixa_do_lider, _cor_do_lider(lider.get("cor", "")))
	_lbl_do_lider.text = String(dados.get("nome", "")).to_upper()
	# Sem nome não há quem retratar: a placa some em vez de ficar um retângulo de papel em
	# branco ao lado do dossiê.
	_cartao_do_lider.visible = _lbl_do_lider.text != ""
	_tela_do_lider.queue_redraw()


# A placa espelho: a legenda dela não repete o nome do povo, que já está na fita do topo e no
# título do dossiê. Ela responde o que a outra placa responde (de quem é aquele rosto), e a
# resposta do seu lado é "VOCÊ". A faixa leva a cor do seu povo, então as duas placas se
# distinguem pela cor antes de qualquer palavra.
func _preencher_placa_do_jogador() -> void:
	if _cartao_do_jogador == null:
		return
	var lider: Dictionary = _lider_eu
	_pintar_barra(_faixa_do_jogador, _cor_do_lider(lider.get("cor", "")))
	_lbl_do_jogador.text = "VOCÊ" if not lider.is_empty() else ""
	# Sem identidade não há retrato: a placa some em vez de abrir um retângulo de papel em
	# branco do outro lado do dossiê.
	_cartao_do_jogador.visible = _lbl_do_jogador.text != ""
	_tela_do_jogador.queue_redraw()


func _cor_do_lider(bruto: Variant) -> Color:
	# A cor do povo vem do contrato como "#RRGGBB". Sem cor, a faixa usa o cinza de controle
	# em vez de inventar uma cor fora da paleta.
	var texto := String(bruto)
	if texto == "":
		return T.CONTROLE
	return Color.from_string(texto, T.CONTROLE)


func _pintar_placa_do_lider() -> void:
	# O rosto muda com o estado da relação: guerra declarada desce a faixa e o líder aparece de
	# raiva na próxima pintura, sem uma segunda regra de humor escrita aqui.
	_pintar_retrato_na_placa(_tela_do_lider, _lider_dip,
		RETRATO.humor_da_relacao(_faixa_dip, _guerra_dip))


func _pintar_placa_do_jogador() -> void:
	# O jogador não tem relação consigo mesmo, então a placa dele não tem humor: o rosto é o de
	# repouso mesmo depois de ele declarar guerra, porque a cara de quem declara não muda. Sem
	# esta linha a placa do espelho herdaria a faixa do outro povo e o seu retrato apareceria de
	# raiva por causa de uma briga entre ele e você.
	_pintar_retrato_na_placa(_tela_do_jogador, _lider_eu, "")


func _pintar_retrato_na_placa(tela: Control, identidade: Dictionary, humor: String) -> void:
	# Papel impresso, não miniatura de ícone: o retrato entra cru, sem a placa tingida e sem o
	# medalhão redondo do componente pequeno. A 176 px o medalhão cobria metade do rosto e o
	# tinte atrás do PNG virava um halo verde que não existe na paleta do papel. O emblema do
	# povo desce para a base, em tinta, do tamanho de um símbolo de impressão.
	if tela == null:
		return
	var dentro := Rect2(DIP_LIDER_RECUO, DIP_LIDER_RECUO, DIP_LIDER_RETRATO, DIP_LIDER_RETRATO)
	var textura: Texture2D = RETRATO.textura(String(identidade.get("id", "")), humor)
	if textura != null:
		var fonte := textura.get_size()
		var recorte := Rect2(Vector2.ZERO, fonte)
		# Sem campo de cor atrás do busto: o campo tingido transformava o estêncil num
		# negativo de foto, com a massa escura lendo como buraco no papel. A placa é a folha,
		# e a cor do povo fica na faixa e no emblema da base.
		tela.draw_texture_rect_region(textura, dentro, recorte)
	else:
		RETRATO.so_silhueta(tela, dentro.position, DIP_LIDER_RETRATO, TEXTO,
			String(identidade.get("adorno", "diadema")),
			String(identidade.get("silhueta", "ereto")))
	var emblema := String(identidade.get("emblema", ""))
	if EMBLEMA_SCRIPT.validar(emblema):
		var centro := Vector2(DIP_LIDER_RECUO + DIP_LIDER_EMBLEMA * 0.5,
			DIP_LIDER_NOME_Y + 9.0)
		EMBLEMA_SCRIPT.desenhar(tela, emblema, centro, DIP_LIDER_EMBLEMA * 0.36,
			TEXTO, 1.4)


## O que a placa do líder desenhou, do jeito que a prova de tela lê: o nome do povo escrito
## embaixo do retrato, a identidade que o retrato recebeu e se ele achou o PNG do líder.
func placa_do_lider() -> Dictionary:
	if _lbl_do_lider == null:
		return {}
	var saida := _lider_dip.duplicate(true)
	saida["povo_na_placa"] = _lbl_do_lider.text
	saida["visivel"] = _cartao_do_lider != null and _cartao_do_lider.visible
	# O humor do rosto vem da relação que a tela está mostrando, e o par de provas separa as
	# duas perguntas: o líder tem alguma chapa de rosto, e a chapa deste humor é própria.
	var humor := RETRATO.humor_da_relacao(_faixa_dip, _guerra_dip)
	var parada: Texture2D = RETRATO.textura(String(_lider_dip.get("id", "")))
	var do_humor: Texture2D = RETRATO.textura(String(_lider_dip.get("id", "")), humor)
	saida["humor"] = humor
	saida["tem_png"] = parada != null
	saida["chapa_do_humor"] = humor != "" and do_humor != null and do_humor != parada
	saida["lado_do_retrato"] = DIP_LIDER_RETRATO
	saida["nome_cabe"] = nome_cabe_na_placa(_lbl_do_lider.text)
	return saida


## O que a placa do jogador desenhou, do mesmo jeito que `placa_do_lider`: a legenda escrita,
## a identidade que o retrato recebeu, o humor usado e se o PNG do rosto foi achado. A prova de
## tela compara os dois lados por aqui em vez de perguntar à simulação de novo.
func placa_do_jogador() -> Dictionary:
	if _lbl_do_jogador == null:
		return {}
	var saida := _lider_eu.duplicate(true)
	saida["papel_na_placa"] = _lbl_do_jogador.text
	saida["visivel"] = _cartao_do_jogador != null and _cartao_do_jogador.visible
	# O rosto do espelho é sempre o de repouso: a placa do jogador não tem relação com ele
	# mesmo, e por isso não existe chapa de humor para provar deste lado.
	saida["humor"] = ""
	saida["tem_png"] = RETRATO.textura(String(_lider_eu.get("id", ""))) != null
	saida["lado_do_retrato"] = DIP_LIDER_RETRATO
	var caixa := Rect2()
	if _cartao_do_jogador != null:
		caixa = Rect2(_cartao_do_jogador.position, _cartao_do_jogador.size)
	saida["rect"] = caixa
	return saida


## Se o nome do povo cabe na legenda da placa, escrito do jeito que ela escreve (caixa alta).
## A prova usa isto para medir os dezesseis povos de uma vez, e não só o da partida aberta:
## um nome comprido demais sairia cortado no rodapé da placa e ninguém veria de quem é o rosto.
func nome_cabe_na_placa(nome: String) -> bool:
	if _lbl_do_lider == null:
		return false
	return largura_na_legenda(nome) <= _lbl_do_lider.size.x


## A largura que o nome ocupa na legenda da placa, em px. Separada da comparação para a prova
## poder imprimir o número em vez de só dizer que coube.
func largura_na_legenda(nome: String) -> float:
	if _lbl_do_lider == null:
		return 0.0
	var fonte: Font = _lbl_do_lider.get_theme_font("font")
	var tamanho: int = _lbl_do_lider.get_theme_font_size("font_size")
	return fonte.get_string_size(nome.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, tamanho).x


func _desenhar_motivos(brutos: Array) -> void:
	_motivos_dip_texto.clear()
	for filho in _corpo_dip_motivos.get_children():
		_corpo_dip_motivos.remove_child(filho)
		filho.queue_free()
	_linhas_dos_motivos = maxi(1, brutos.size())
	_corpo_dip_motivos.size.y = float(_linhas_dos_motivos) * DIP_MOTIVO_LINHA
	if brutos.is_empty():
		var vazio := _rotulo("Nada ainda: ele não tem motivo para gostar ou desgostar de você.",
			T.TEXTO_2, SECUNDARIO)
		vazio.position = Vector2.ZERO
		vazio.size = Vector2(DIP_COLUNA, DIP_MOTIVO_LINHA)
		vazio.clip_text = true
		vazio.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_corpo_dip_motivos.add_child(vazio)
		return
	var indice := 0
	for bruto in brutos:
		var motivo: Dictionary = bruto
		var turno := int(motivo.get("turno", 0))
		var delta := int(motivo.get("delta", 0))
		var frase := String(motivo.get("texto", ""))
		var sinal := ("+%d" % delta) if delta > 0 else str(delta)
		var y := float(indice) * DIP_MOTIVO_LINHA

		# A faixa do turno dá data ao motivo: a frase começa colada nela em vez de repetir
		# o número no meio do texto.
		var quando := _rotulo("T%d" % turno, T.TEXTO_1, FRACO)
		quando.position = Vector2(0.0, y + 3.0)
		quando.size = Vector2(DIP_FAIXA_DO_TURNO, 18.0)
		quando.clip_text = true
		quando.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_corpo_dip_motivos.add_child(quando)

		# A frase NUNCA muda de cor pelo sinal: quem carrega o sinal é o emblema à direita.
		# Antes a linha inteira ficava verde ou vermelha e o motivo virava decoração.
		var linha := _rotulo("", T.TEXTO_2, SECUNDARIO)
		linha.clip_text = true
		linha.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_corpo_dip_motivos.add_child(linha)
		linha.text = _encolher_texto(frase, linha.get_theme_font("font"),
			linha.get_theme_font_size("font_size"), DIP_TEXTO_DO_MOTIVO)
		linha.mouse_filter = Control.MOUSE_FILTER_PASS
		linha.position = Vector2(DIP_FAIXA_DO_TURNO + 4.0, y + 3.0)
		linha.size = Vector2(DIP_TEXTO_DO_MOTIVO, 18.0)
		if not captura:
			linha.tooltip_text = frase

		var cor := VERDE if delta > 0 else VERMELHO
		var emblema := _painel(Color(cor.r, cor.g, cor.b, 0.10),
			DIP_COLUNA - DIP_BADGE_L, y + 3.0, DIP_BADGE_L, DIP_BADGE_A, 4, T.SEM_BORDA)
		_corpo_dip_motivos.add_child(emblema)
		# O sinal mora no emblema: fundo na cor a 10% e o sinal escrito na mesma cor. No
		# negativo a cor pura sobre o próprio fundo mede 4,12:1, então a tinta do emblema
		# tem variante própria, medida em 4,89:1 (ver tokens.gd).
		var tinta := VERDE if delta > 0 else T.vermelho_do_emblema()
		var valor := _rotulo(sinal, T.TEXTO_1, tinta)
		valor.size = Vector2(DIP_BADGE_L, DIP_BADGE_A)
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		valor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		emblema.add_child(valor)

		# A leitura de teste continua sendo a frase inteira, com turno, como antes.
		_motivos_dip_texto.append("Turno %d · %s (%s)" % [turno, frase, sinal])
		indice += 1


func _encolher_texto(texto: String, fonte: Font, tamanho: int, largura: float) -> String:
	# O Label do Godot cresce até a largura do texto mesmo com clip_text ligado, e um motivo
	# comprido passava por cima do emblema do delta em vez de cortar. Aqui a frase é cortada
	# na medida do espaço, com reticências de verdade: o texto inteiro continua no ponteiro.
	if fonte == null or fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1,
			tamanho).x <= largura:
		return texto
	var corte := texto
	while corte.length() > 1 and fonte.get_string_size(corte + "…",
			HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura:
		corte = corte.substr(0, corte.length() - 1)
	return corte.rstrip(" ,.;:") + "…"


func _desenhar_promessa(dados: Dictionary) -> void:
	var proposta := String(dados.get("promessa_proposta", "")).strip_edges()
	_por_texto(_lbl_dip_promessa,
		"" if proposta == "" else "%s pede: %s" % [_dip_ele(), proposta], LINHAS_DO_TETO)
	_pintar_texto(_lbl_dip_promessa, TEXTO)

	var promessa: Dictionary = dados.get("promessa", {})
	var estado := String(promessa.get("estado", ""))
	var texto := ""
	var cor := SECUNDARIO
	match estado:
		"correndo":
			texto = "Promessa em curso: faltam %d turnos, até o turno %d." % [
				int(promessa.get("faltam", 0)), int(promessa.get("fim", 0))]
			cor = AMBAR
		"cumprida":
			texto = "Promessa cumprida: %s guardou a palavra dada." % _dip_ele(false)
			cor = VERDE
		"quebrada":
			texto = "Promessa quebrada no turno %d." % int(promessa.get("quebrada_em", 0))
			cor = VERMELHO
		_:
			texto = "Nenhuma promessa em curso."
	_lbl_dip_promessa_texto.text = texto
	_pintar_texto(_lbl_dip_promessa_texto, cor)


func _desenhar_tratado(dados: Dictionary) -> void:
	var turno := int(dados.get("turno", 0))
	var trava := int(dados.get("trava_ate", 0))
	if bool(dados.get("tratado_ativo", false)):
		_lbl_dip_tratado.text = "Tratado em vigor desde o turno %d." % int(dados.get("tratado_desde", 0))
		_pintar_texto(_lbl_dip_tratado, VERDE)
	elif trava > turno:
		_lbl_dip_tratado.text = "Sem tratado: %s não assina nada até o turno %d." % [
			_dip_ele(false), trava]
		_pintar_texto(_lbl_dip_tratado, AMBAR)
	else:
		_lbl_dip_tratado.text = "Sem tratado com %s." % _dip_ele(false)
		_pintar_texto(_lbl_dip_tratado, TEXTO)

	var partes := ["Em guerra." if bool(dados.get("guerra", false)) else "Em paz."]
	if bool(dados.get("segredo_revelado", false)):
		partes.append("Segredo revelado: " + String(dados.get("segredo", "")))
	else:
		partes.append("%s ainda guarda um segredo." % _dip_ele())
	_lbl_dip_segredo.text = "   ".join(partes)


func _posicionar_blocos_dip() -> void:
	# O fim da lista de motivos é o topo do resto da coluna. A conta usa o número real de
	# linhas (mínimo uma, a frase do estado vazio) e a altura real do texto da promessa:
	# constante aqui era o que abria 120 px de vazio morto com dois motivos e amontoava o
	# tratado em cima do texto com oito.
	var y := DIP_MOTIVOS_Y + float(maxi(1, _linhas_dos_motivos)) * DIP_MOTIVO_LINHA + 16.0
	_lbl_dip_pede.position = Vector2(DIP_MARGEM, y)

	y += 16.0
	_lbl_dip_promessa.position = Vector2(DIP_MARGEM, y)
	_lbl_dip_promessa.size = Vector2(DIP_COLUNA, _altura_do_texto_da_promessa())

	# Ritmo de 16 px entre os três blocos: pedido, estado da promessa e tratado. A conta sai
	# da altura que o rótulo aceitou, não da que foi pedida: o Label cresce até a altura da
	# fonte, e medir pela altura pedida comia 3 px do respiro.
	y += _lbl_dip_promessa.size.y + 16.0
	_lbl_dip_promessa_rotulo.position = Vector2(DIP_MARGEM, y)

	y += 16.0
	_lbl_dip_promessa_texto.position = Vector2(DIP_MARGEM, y)

	y += _lbl_dip_promessa_texto.size.y + 16.0
	_lbl_dip_tratado_rotulo.position = Vector2(DIP_MARGEM, y)

	y += 16.0
	_lbl_dip_tratado.position = Vector2(DIP_MARGEM, y)

	y += _lbl_dip_tratado.size.y
	_lbl_dip_segredo.position = Vector2(DIP_MARGEM, y)

	_posicionar_rodape_dip()


func _posicionar_rodape_dip() -> void:
	# O cartão mede o conteúdo, não o contrário: com três motivos a coluna da esquerda
	# acaba muito antes dos 700 px de antes e sobrava vazio entre o texto e o rodapé. A
	# altura sai da coluna mais alta (o texto ou a placa de ações) e o rodapé sobe junto.
	# A placa é lida no tamanho real porque ela encolhe quando recusar e denunciar somem.
	var fim := maxf(_lbl_dip_segredo.position.y + _lbl_dip_segredo.size.y,
		DIP_ACOES_Y + _placa_dip.size.y)
	var rodape := fim + DIP_RODAPE_GAP
	_separador_dip.position = Vector2(DIP_MARGEM, rodape)
	_btn_dip_fechar.position = Vector2(DIP_LARGURA - DIP_MARGEM - LARGURA_DO_FECHAR,
		rodape + 16.0)
	_lbl_dip_aviso.position = Vector2(DIP_MARGEM, rodape + 20.0)
	# A margem de baixo fecha em 24 px depois da última linha do rodapé, medida de verdade:
	# a altura de um rótulo não é a que se pede no construtor, é a que a fonte pede.
	var baixo := maxf(_lbl_dip_aviso.position.y + _lbl_dip_aviso.size.y,
		_btn_dip_fechar.position.y + _btn_dip_fechar.size.y)
	# O cartão reserva a altura do pior caso, DIP_ALTURA, e só cresce se o texto passar dela.
	# Presa ao conteúdo, a altura ia de 940 px na faixa neutra a 1.094 na guerra (captura de
	# 2560) e, como o cartão é centrado, o dossiê inteiro subia 77 px de um estado para o
	# outro levando a placa do líder junto. A sobra desce para a base, que é onde o construtor
	# já desenhava o separador antes do primeiro quadro, e o topo do cartão para de andar.
	var altura := baixo + DIP_RODAPE_MARGEM
	_cartao_dip.size = Vector2(DIP_LARGURA, altura)
	# O topo é o do dossiê mais curto que o jogo abre, já centrado: o de três motivos mede
	# 587 px e ficava em 156. Preso em DIP_Y o cartão curto deixava 250 px de tela vazia
	# embaixo e parecia cortado; daqui ele cresce para baixo, com a placa parada, e só sobe
	# quando o conteúdo passa da tela.
	var topo := minf(DIP_TOPO, altura_da_tela() - altura - DIP_RODAPE_MARGEM)
	_cartao_dip.position.y = maxf(DIP_Y, topo)
	# A placa não tem altura própria para centrar: ela encosta no topo do cartão seja qual
	# for a altura que o conteúdo pediu, e o x vem da âncora de centro.
	_cartao_do_lider.position.y = _cartao_dip.position.y + DIP_LIDER_TOPO
	# A placa do espelho anda na mesma linha da outra: as duas encostam no topo do cartão, e o
	# x das duas vem da âncora de centro. Sem esta linha ela ficaria no DIP_Y do construtor e
	# sairia do lugar sozinha em toda partida em que o cartão subisse.
	_cartao_do_jogador.position.y = _cartao_dip.position.y + DIP_LIDER_TOPO

func _altura_do_texto_da_promessa() -> float:
	# A proposta quebra em vez de cortar, mas para no teto de duas linhas: o tratado comeca
	# depois do texto inteiro (ate o teto), e o resto da frase fica na dica do ponteiro.
	var fonte := _lbl_dip_promessa.get_theme_font("font")
	var tamanho := _lbl_dip_promessa.get_theme_font_size("font_size")
	var medida := fonte.get_multiline_string_size(String(_lbl_dip_promessa.text),
		HORIZONTAL_ALIGNMENT_LEFT, DIP_COLUNA, tamanho, LINHAS_DO_TETO)
	return maxf(20.0, ceilf(medida.y))


func _desenhar_acoes(acoes: Dictionary) -> void:
	# Primeiro entra quem aparece: recusar promessa e denunciar tratado só existem quando há
	# o que recusar ou o que denunciar. As outras quatro ficam sempre, porque declarar guerra
	# é decisão que o jogador precisa ver disponível (ou apagada com o motivo) sempre.
	var permissoes := {}
	var visiveis: Array = []
	for acao in _ordem_das_acoes():
		var permissao: Dictionary = acoes.get(acao, {"ok": false, "motivo": "Sem resposta.",
			"custo": 0})
		permissoes[acao] = permissao
		if _acao_aparece(acao, bool(permissao.get("ok", false))):
			visiveis.append(acao)
	var altura := _layout_das_acoes(visiveis)
	if _placa_dip != null:
		_placa_dip.size.y = altura

	for acao in _ordem_das_acoes():
		var permissao: Dictionary = permissoes.get(acao, {})
		var botao: Button = _botoes_dip.get(acao)
		var motivo: Label = _motivos_dip.get(acao)
		var custo: Label = _custos_dip.get(acao)
		if botao == null or motivo == null or custo == null:
			continue
		if not visiveis.has(acao):
			# A linha escondida também não é lida: sem estado, o teste e o Tab param de
			# encontrá-la, e o motivo "não há tratado" some com ela em vez de ficar
			# ocupando meia placa para dizer que não há nada a fazer.
			_estados_dip[acao] = "oculta"
			continue
		var liberado := bool(permissao.get("ok", false))
		var preco := int(permissao.get("custo", 0))
		_apagar_controle(botao, not liberado)
		_estados_dip[acao] = "ok" if liberado else "recusada"
		# O preço fica na faixa do botão e o porquê embaixo dele: são duas informações
		# diferentes e antes as duas caíam na mesma linha torta.
		if not liberado:
			custo.text = ""
		else:
			custo.text = "Custa %d de ouro" % preco if preco > 0 else "Sem custo"
		motivo.text = String(permissao.get("motivo", ""))
		_pintar_texto(motivo, FRACO)
		if not captura:
			# A frase inteira também cabe no ponteiro: a linha corta em 12 px de fonte.
			botao.tooltip_text = motivo.text
			motivo.tooltip_text = motivo.text
	# O rodapé depende da altura da placa, então é a última coisa depois do desenho.
	_posicionar_rodape_dip()
	# O foco abre no próprio cartão: nenhuma ação nasce com o anel de 3 px, que na captura
	# lia como botão selecionado. O Tab entrega o foco à primeira ação na ordem da tela e
	# o Esc e o clique continuam valendo sem foco em botão nenhum.
	if _dip_aberto and _cartao_dip != null:
		_cartao_dip.grab_focus()


# Leituras da tela para o teste: o que está desenhado, sem recalcular nada.
func texto_da_opiniao() -> String:
	# A tela desenha o número, o "/100" e a palavra da faixa em três pedaços; a leitura
	# devolve a frase inteira, que é o contrato da cena e do teste.
	return "Opinião: %d de 100 (%s)" % [_opiniao_dip, maiuscula_inicial(_faixa_dip)]


func texto_do_lider() -> String:
	if _lbl_dip_nome == null or _lbl_dip_lider == null:
		return ""
	return _lbl_dip_nome.text + ", " + _lbl_dip_lider.text


func texto_da_promessa() -> String:
	if _lbl_dip_promessa == null:
		return ""
	return _lbl_dip_promessa.text + " " + _lbl_dip_promessa_texto.text


func texto_do_tratado() -> String:
	return _lbl_dip_tratado.text if _lbl_dip_tratado != null else ""


func texto_da_guerra() -> String:
	return _lbl_dip_segredo.text if _lbl_dip_segredo != null else ""


# Os três títulos do dossiê, na ordem em que a tela os desenha. A prova da cena confere por
# eles se o texto acompanhou o gênero do líder, em vez de ficar no masculino de sempre.
func titulos_da_diplomacia() -> Array[String]:
	if _lbl_dip_opiniao == null or _lbl_dip_motivos == null or _lbl_dip_pede == null:
		return []
	return [_lbl_dip_opiniao.text, _lbl_dip_motivos.text, _lbl_dip_pede.text]


func motivos_na_tela() -> int:
	return _motivos_dip_texto.size()


func texto_do_motivo(indice: int) -> String:
	if indice < 0 or indice >= _motivos_dip_texto.size():
		return ""
	return _motivos_dip_texto[indice]


func estado_do_botao_diplomacia(acao: String) -> String:
	return String(_estados_dip.get(acao, ""))


func texto_do_botao_diplomacia(acao: String) -> String:
	var botao: Button = _botoes_dip.get(acao)
	return botao.text if botao != null else ""


func motivo_do_botao_diplomacia(acao: String) -> String:
	var motivo: Label = _motivos_dip.get(acao)
	return motivo.text if motivo != null else ""


func custo_do_botao_diplomacia(acao: String) -> String:
	var custo: Label = _custos_dip.get(acao)
	return custo.text if custo != null else ""


func botao_diplomacia(acao: String) -> Button:
	return _botoes_dip.get(acao)


func texto_do_aviso_da_diplomacia() -> String:
	return _lbl_dip_aviso.text if _lbl_dip_aviso != null else ""


func repeticoes_do_ultimo_aviso() -> int:
	# Lido pelo teste: quantas vezes o texto que está no topo da pilha já se repetiu.
	return _aviso_repeticoes


# ------------------------------------------------------------------ tela de escolhas

func _tela_das_escolhas(raiz: Control) -> void:
	# Uma tela só para as duas escolhas em lista do jogo: o desenho é este e o que muda chega
	# no dicionário de abrir_escolhas. A cortina escura é a mesma das outras sobreposições,
	# para o clique não chegar ao mapa de trás.
	var cortina: Color = T.FUNDO
	cortina.a = T.CORTINA_DA_TELA
	_painel_esc = _painel(cortina, 0.0, 0.0, largura_da_tela(), altura_da_tela(), 0, T.SEM_BORDA)
	_painel_esc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel_esc.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_esc.visible = false
	raiz.add_child(_painel_esc)

	# Teto de 780 e piso de 1 px, a mesma conta do cartão de tecnologia: em quadro lógico mais
	# baixo que 866 o cartão encolhe, e a lista rola em vez de o pé dele passar da borda.
	var altura := maxf(minf(ESC_ALTURA, altura_da_tela() - ESC_Y - T.MARGEM_TELA), 1.0)
	_cartao_esc = _painel(CARTAO, ESC_X, ESC_Y, ESC_LARGURA, altura, T.RAIO_CARTAO, BORDA)
	# Centrado na largura da tela: o cartão é o mesmo (960), o que muda é onde ele encosta.
	_ancorar_ao_centro_horizontal(_cartao_esc)
	_cartao_esc.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_esc.add_child(_cartao_esc)

	_lbl_esc_titulo = _rotulo("", T.TEXTO_5, TEXTO)
	_lbl_esc_titulo.position = Vector2(ESC_MARGEM, 14.0)
	_cartao_esc.add_child(_lbl_esc_titulo)

	# Resumo e saldo são duas linhas de 20 px: a primeira diz o estado da lista ("6 de 18
	# adotadas") e a segunda, o recurso na mão ("40 de cultura"). O saldo fica em âmbar porque
	# é o número que o jogador confere antes de escolher, não uma legenda de estado.
	_lbl_esc_resumo = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_esc_resumo.position = Vector2(ESC_MARGEM, 48.0)
	_lbl_esc_resumo.size = Vector2(ESC_LARGURA - 2.0 * ESC_MARGEM, 20.0)
	_lbl_esc_resumo.clip_text = true
	_lbl_esc_resumo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_esc.add_child(_lbl_esc_resumo)

	_lbl_esc_saldo = _rotulo("", T.TEXTO_1, AMBAR)
	_lbl_esc_saldo.position = Vector2(ESC_MARGEM, 68.0)
	_lbl_esc_saldo.size = Vector2(ESC_LARGURA - 2.0 * ESC_MARGEM, 20.0)
	_lbl_esc_saldo.clip_text = true
	_lbl_esc_saldo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_esc.add_child(_lbl_esc_saldo)

	# O divisor do cabeçalho é a mesma linha de 1 px da tela de tecnologia: separa o que
	# identifica a tela do que a lista oferece.
	_cartao_esc.add_child(_painel(BORDA, ESC_MARGEM, 92.0,
		ESC_LARGURA - 2.0 * ESC_MARGEM, 1.0, 0, T.SEM_BORDA))

	# O pé do cartão tem o botão de 36 px e 20 px de respiro; a lista termina 12 px acima dele.
	var rodape_y := altura - 56.0
	var rolo_y := 102.0
	_rolo_esc = ScrollContainer.new()
	_rolo_esc.position = Vector2(ESC_MARGEM, rolo_y)
	_rolo_esc.size = Vector2(ESC_LARGURA - 2.0 * ESC_MARGEM, rodape_y - 12.0 - rolo_y)
	# Só a vertical rola: a linha do item tem a largura do cartão e o texto que passa dela
	# quebra no rótulo de efeito, embaixo.
	_rolo_esc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolo_esc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_rolo_esc.mouse_filter = Control.MOUSE_FILTER_STOP
	_cartao_esc.add_child(_rolo_esc)
	# A barra é a mesma peça da tela de tecnologia, pintada com os tokens do tema.
	var barra := _rolo_esc.get_v_scroll_bar()
	if barra != null:
		barra.custom_minimum_size = Vector2(10.0, 0.0)
		_pintar_a_barra(barra)

	_lista_esc = VBoxContainer.new()
	# 20 px a menos que a largura interna: é o que a barra de rolagem ocupa quando aparece.
	_lista_esc.custom_minimum_size = Vector2(ESC_LARGURA - 2.0 * ESC_MARGEM - 20.0, 0.0)
	_lista_esc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# T.MARGEM_CARTAO entre seções: dentro de cada seção o desenho usa T.ESPACO_2, que é o
	# respiro entre itens da mesma família.
	_lista_esc.add_theme_constant_override("separation", int(T.MARGEM_CARTAO))
	_rolo_esc.add_child(_lista_esc)

	_lbl_esc_rodape = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_esc_rodape.position = Vector2(ESC_MARGEM, rodape_y + 9.0)
	_lbl_esc_rodape.size = Vector2(ESC_LARGURA - 2.0 * ESC_MARGEM - LARGURA_DO_FECHAR
		- 2.0 * float(T.ESPACO_2), 18.0)
	_lbl_esc_rodape.clip_text = true
	_lbl_esc_rodape.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_esc.add_child(_lbl_esc_rodape)

	_btn_esc_fechar = _botao("Fechar", false)
	_btn_esc_fechar.position = Vector2(ESC_LARGURA - ESC_MARGEM - LARGURA_DO_FECHAR, rodape_y)
	_btn_esc_fechar.size = Vector2(LARGURA_DO_FECHAR, T.ALTURA_ACAO_PADRAO)
	_btn_esc_fechar.pressed.connect(fechar_escolhas)
	_cartao_esc.add_child(_btn_esc_fechar)


func _desenhar_escolhas() -> void:
	# Cada desenho refaz a lista do zero: o dado muda de um turno para o outro (uma política
	# que era livre vira adotada) e reaproveitar botão deixaria texto velho na tela.
	if _lista_esc == null:
		return
	for filho in _lista_esc.get_children():
		_lista_esc.remove_child(filho)
		filho.queue_free()
	for bruto in _botoes_esc:
		if not is_instance_valid(bruto):
			continue
		var botao_velho: Button = bruto
		botao_velho.queue_free()
	_botoes_esc.clear()

	if _lbl_esc_titulo != null:
		_lbl_esc_titulo.text = str(_dados_esc.get("titulo", ""))
	if _lbl_esc_resumo != null:
		_lbl_esc_resumo.text = str(_dados_esc.get("resumo", ""))
	if _lbl_esc_saldo != null:
		_lbl_esc_saldo.text = str(_dados_esc.get("saldo", ""))
	if _lbl_esc_rodape != null:
		_lbl_esc_rodape.text = str(_dados_esc.get("rodape", ""))
	if _btn_esc_fechar != null:
		_btn_esc_fechar.text = str(_dados_esc.get("fechar_texto", "Fechar"))

	# A largura do item fecha a conta do cartão: 960 - 2 x margem - 20, e os 20 são o lugar
	# da barra de rolagem para ela nunca cobrir a ponta do texto.
	var largura_do_item := ESC_LARGURA - 2.0 * ESC_MARGEM - 20.0
	var secoes_brutas = _dados_esc.get("secoes", [])
	var secoes: Array = secoes_brutas if secoes_brutas is Array else []
	for secao_bruta in secoes:
		var secao: Dictionary = secao_bruta if secao_bruta is Dictionary else {}
		# A seção é uma caixa própria só para o espaçamento: T.ESPACO_2 entre os itens dela, e
		# T.MARGEM_CARTAO entre ela e a próxima, que é a separation do _lista_esc.
		var bloco := VBoxContainer.new()
		bloco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bloco.add_theme_constant_override("separation", int(T.ESPACO_2))
		_lista_esc.add_child(bloco)

		bloco.add_child(_rotulo(str(secao.get("titulo", "")), T.TEXTO_3, AMBAR))

		var itens_brutos = secao.get("itens", [])
		var itens: Array = itens_brutos if itens_brutos is Array else []
		for item_bruto in itens:
			var item: Dictionary = item_bruto if item_bruto is Dictionary else {}
			var id := str(item.get("id", ""))
			var estado := str(item.get("estado", ""))
			var motivo := str(item.get("motivo", ""))
			var texto := "%s  ·  %s" % [str(item.get("nome", "")),
				str(item.get("custo_texto", ""))]
			# O estado viaja no próprio texto do botão: item apagado sem motivo escrito ensina
			# o jogador a achar que a tela quebrou.
			if estado != "livre":
				if estado == "adotada":
					texto += "  ·  adotada"
				elif not motivo.is_empty():
					texto += "  ·  " + motivo

			var botao := _botao(texto, false)
			botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
			botao.custom_minimum_size = Vector2(largura_do_item, T.ALTURA_ACAO_PADRAO)
			# Largura fixa e à esquerda: o rótulo do efeito embaixo usa a mesma medida, e os
			# 20 px livres à direita são o lugar da barra de rolagem.
			botao.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			if estado != "livre":
				botao.disabled = true
			else:
				botao.pressed.connect(func() -> void: pedido_escolha.emit(id))
			bloco.add_child(botao)
			_botoes_esc.append(botao)

			var efeito := _rotulo("", T.TEXTO_1, FRACO)
			_por_texto(efeito, str(item.get("efeito", "")), LINHAS_DO_TETO)
			efeito.custom_minimum_size = Vector2(largura_do_item, 0.0)
			efeito.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			# A largura chega antes de entrar na árvore porque o Label que quebra linha mede
			# a altura a partir dela: sem isso a primeira montagem conta letra por linha.
			efeito.size = Vector2(largura_do_item, 0.0)
			bloco.add_child(efeito)


func abrir_escolhas(modo: String, dados: Dictionary) -> void:
	if _painel_esc == null:
		return
	_modo_esc = modo
	_dados_esc = dados
	_desenhar_escolhas()
	_painel_esc.visible = true
	# Os rótulos e os botões nascem depois do tema da HUD, então cada abertura leva a família
	# de fonte e de cor de novo (TemaScript.aplicar em tema.gd). Idempotente.
	TemaScript.aplicar(self)
	# O foco começa no primeiro item livre: é a única escolha que o Enter pode tomar sem o
	# jogador andar até ela.
	for bruto in _botoes_esc:
		if not is_instance_valid(bruto):
			continue
		var livre: Button = bruto
		if not livre.disabled:
			livre.grab_focus()
			break


func atualizar_escolhas(dados: Dictionary) -> void:
	# O turno passa com a tela aberta: trocar o dado e redesenhar mantém texto e saldo em dia
	# sem fechar e reabrir a lista.
	_dados_esc = dados
	if escolhas_abertas():
		_desenhar_escolhas()


func fechar_escolhas() -> void:
	if _painel_esc != null:
		_painel_esc.visible = false
	# O foco não pode ficar num botão fora da vista: as setas voltam a ser do mapa, e um botão
	# escondido continuaria comendo tecla.
	for bruto in _botoes_esc:
		if not is_instance_valid(bruto):
			continue
		var botao_focado: Button = bruto
		if botao_focado.has_focus():
			botao_focado.release_focus()
	_botoes_esc.clear()
	_modo_esc = ""
	_dados_esc = {}


func escolhas_abertas() -> bool:
	return _painel_esc != null and _painel_esc.visible


func modo_das_escolhas() -> String:
	return _modo_esc


func itens_das_escolhas() -> int:
	# Só os itens da lista entram na conta: o botão do pé não é escolha.
	return _botoes_esc.size()


func botoes_das_escolhas() -> Array:
	# Cópia da ordem: quem lê não mexe na lista que o desenho usa.
	return _botoes_esc.duplicate()


func texto_do_saldo_das_escolhas() -> String:
	return _lbl_esc_saldo.text if _lbl_esc_saldo != null else ""


func texto_do_resumo_das_escolhas() -> String:
	return _lbl_esc_resumo.text if _lbl_esc_resumo != null else ""


# ------------------------------------------------------------------ menu inicial

func _painel_do_menu(raiz: Control) -> void:
	# Cobre a tela inteira: a partida já foi montada atrás, mas nada dela recebe clique
	# enquanto o menu estiver aberto (a cena barra a entrada).
	_painel_menu = Panel.new()
	_painel_menu.name = "Menu"
	_painel_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	var cortina := StyleBoxFlat.new()
	cortina.bg_color = MENU_CORTINA
	_painel_menu.add_theme_stylebox_override("panel", cortina)
	_painel_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_menu.visible = false
	raiz.add_child(_painel_menu)

	# A marca do jogo no alto, sozinha: é o mesmo símbolo da tela de título e do ícone do
	# executável. O nome escrito saiu em 04/12/2026, junto com a frase de venda, o rodapé de
	# atalhos e a versão: a abertura não escreve nada além dos itens.
	var marca := MARCA_SCRIPT.new()
	marca.name = "Marca"
	marca.modo = "marca"
	marca.cor = T.TINTA_DO_TOPO
	marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marca.position = MENU_MARCA.position
	marca.size = MENU_MARCA.size
	_painel_menu.add_child(marca)

	var y := MENU_ITEM.y
	var itens := [
		["Continuar", func() -> void: pedido_menu_continuar.emit()],
		["Salvar", func() -> void: pedido_menu_salvar.emit()],
		["Carregar jogo salvo", func() -> void: pedido_menu_carregar.emit()],
		["Configurações", func() -> void: abrir_configuracoes()],
		["Menu principal", func() -> void: pedido_menu_principal.emit()],
		["Sair", func() -> void: pedido_menu_sair.emit()],
	]
	_botoes_menu.clear()
	for item in itens:
		var botao := _botao_de_menu(String(item[0]))
		botao.position = Vector2(MENU_ITEM.x, y)
		botao.size = MENU_TAMANHO_DO_ITEM
		botao.pressed.connect(item[1])
		_painel_menu.add_child(botao)
		_botoes_menu.append(botao)
		if String(item[0]) == "Carregar jogo salvo":
			_btn_menu_carregar = botao
		if String(item[0]) == "Salvar":
			_btn_menu_salvar = botao
		y += MENU_PASSO
	# Teclado antes do mouse: seta para cima e para baixo andam pela lista, Enter aciona.
	# Sem vizinho explícito o Godot adivinha pela geometria e o salto entre botões fica errado.
	for i in range(_botoes_menu.size()):
		var atual: Button = _botoes_menu[i]
		var acima: Button = _botoes_menu[(i - 1 + _botoes_menu.size()) % _botoes_menu.size()]
		var abaixo: Button = _botoes_menu[(i + 1) % _botoes_menu.size()]
		atual.focus_neighbor_top = atual.get_path_to(acima)
		atual.focus_neighbor_bottom = atual.get_path_to(abaixo)
		atual.focus_next = atual.get_path_to(abaixo)
		atual.focus_previous = atual.get_path_to(acima)

	# A coluna termina aqui: sem rodapé de atalhos e sem número de versão na tela, pela mesma
	# decisão que tirou os dois da tela de título. O número continua em texto_da_versao(), que é
	# o que o relato de defeito precisa saber, sem virar enfeite na abertura do jogo.

	_montar_configuracoes(raiz)


func _montar_configuracoes(raiz: Control) -> void:
	# A tela de Configurações cobre a cortina do menu e é a única superfície de ajustes do
	# jogo: som, tela e gráficos em três colunas, tudo gravado em user://config.cfg. Antes
	# daqui havia um cartão de dois interruptores, que não era configuração de nada.
	_tela_config = CONFIGURACOES_SCRIPT.new()
	_tela_config.name = "Configuracoes"
	_tela_config.config = config
	_tela_config.alterado.connect(_ao_alterar_configuracao)
	_tela_config.pedido_fechar.connect(fechar_configuracoes)
	raiz.add_child(_tela_config)
	_tela_config.montar()


# O main é o dono do estado dos ajustes e entrega o objeto pronto antes de a tela nascer. Se a
# tela já existir, ela se atualiza: o main pode trocar o objeto depois de ler o arquivo.
func definir_config(novo) -> void:
	config = novo
	if _tela_config != null:
		_tela_config.config = novo
		_tela_config.atualizar()


func _ao_alterar_configuracao(chave: String, valor: Variant) -> void:
	# O clique soa com o volume novo porque o main aplica antes de tocar: o sinal sai daqui e
	# volta pelo main, que também grava o arquivo. Chave vazia é o "Restaurar padrões", que
	# reaplica tudo de uma vez e grava uma vez só.
	pedido_som.emit("clique")
	pedido_configuracao.emit(chave, valor)


func abrir_configuracoes() -> void:
	if _tela_config == null:
		return
	# A coluna do menu some: atrás da tela de configurações ela não precisa existir, e o Tab
	# não pode ter dois grupos de botões vivos na mesma tela.
	for botao in _botoes_menu:
		botao.visible = false
	_tela_config.abrir()


func fechar_configuracoes() -> void:
	if _tela_config == null:
		return
	_tela_config.visible = false
	for botao in _botoes_menu:
		botao.visible = true
	# O foco volta para o item que abriu a tela, não para o primeiro da coluna: quem saiu de
	# Configurações e apertou Esc de novo espera fechar o menu, não pular para "Continuar".
	for botao in _botoes_menu:
		if String(botao.text) == "Configurações":
			botao.grab_focus()
			return


func configuracoes_abertas() -> bool:
	return _tela_config != null and _tela_config.em_exibicao()


func tela_de_configuracoes():
	return _tela_config


func _botao_de_menu(texto: String) -> Button:
	# Cópia do botão de menu de scripts/ui/titulo.gd (_criar_botao): mesmo fundo de controle,
	# mesma borda fina, mesmo anel de foco de 3 px por fora e mesma fonte. As duas aberturas são
	# a mesma tela, então o botão não pode trocar de roupa de uma para a outra.
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", T.TEXTO_DESTAQUE)
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_color_override("font_hover_color", TEXTO)
	b.add_theme_color_override("font_pressed_color", TEXTO)
	b.add_theme_color_override("font_focus_color", TEXTO)
	b.add_theme_color_override("font_disabled_color", FRACO)

	var parado := StyleBoxFlat.new()
	parado.bg_color = T.CONTROLE
	parado.border_color = T.TEXTO_SECUNDARIO
	parado.set_border_width_all(1)
	parado.set_corner_radius_all(T.RAIO_ACAO)
	parado.content_margin_left = T.PADDING_ACAO + T.ESPACO_2
	parado.content_margin_right = T.PADDING_ACAO
	parado.content_margin_top = T.ESPACO_2
	parado.content_margin_bottom = T.ESPACO_2

	var sobre := parado.duplicate() as StyleBoxFlat
	sobre.bg_color = T.CONTROLE_ALTO
	sobre.border_color = T.TEXTO

	var pressionado := parado.duplicate() as StyleBoxFlat
	pressionado.border_color = T.TEXTO

	var apagado := parado.duplicate() as StyleBoxFlat
	apagado.bg_color = T.CARTAO
	apagado.border_color = T.SEM_BORDA
	apagado.set_border_width_all(0)

	var foco := StyleBoxFlat.new()
	foco.bg_color = T.SEM_FUNDO
	foco.border_color = T.TINTA_DO_TOPO
	foco.set_border_width_all(int(T.ANEL_DE_FOCO))
	foco.set_corner_radius_all(T.RAIO_ACAO)
	foco.set_expand_margin_all(T.ESPACO_1)

	b.add_theme_stylebox_override("normal", parado)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)
	b.add_theme_stylebox_override("disabled", apagado)
	b.add_theme_stylebox_override("focus", foco)
	b.pressed.connect(func() -> void: pedido_som.emit("clique"))
	return b


# Lê a versão do projeto e a data de compilação do próprio executável: o número sai do
# arquivo exportado, não de uma constante que envelhece sem ninguém notar.
func texto_da_versao() -> String:
	var versao := String(ProjectSettings.get_setting("application/config/version", "0"))
	var build := String(ProjectSettings.get_setting("application/config/build", ""))
	if build == "":
		build = Time.get_date_string_from_system()
	return "v%s  ·  build %s" % [versao, build]


func versao_em_exibicao() -> String:
	return texto_da_versao()


func mostrar_menu(tem_salvo: bool) -> void:
	if _painel_menu == null:
		return
	# O menu abre sempre na coluna, nunca na tela de configurações da vez anterior.
	if _tela_config != null:
		_tela_config.visible = false
	for botao in _botoes_menu:
		botao.visible = true
	_painel_menu.visible = true
	# O HUD inteiro some atrás do menu: a abertura não mostra barra de turno, aviso, cartão de
	# unidade nem botão de turno por baixo.
	if _raiz_do_hud != null:
		_raiz_do_hud.visible = false
	if _btn_menu_carregar != null:
		# O item não troca de texto quando falta save: "Sem jogo salvo" era a explicação
		# virando rótulo de botão. Agora o item fica apagado, com o motivo no tooltip, como na
		# tela de título.
		_btn_menu_carregar.tooltip_text = "" if tem_salvo else "sem partida salva"
		# Botão desabilitado sai da roda do teclado: sem isso a seta para nele e o jogador
		# aperta Enter num controle que não faz nada.
		_apagar_controle(_btn_menu_carregar, not tem_salvo)
	# Foco no "Continuar": Enter com o menu aberto continua a partida, que é o que a cena
	# já prometia antes de existir navegação por teclado.
	for i in range(_botoes_menu.size()):
		var botao: Button = _botoes_menu[i]
		if not botao.disabled and botao.text == "Continuar":
			botao.grab_focus()
			return
	if not _botoes_menu.is_empty():
		_botoes_menu[0].grab_focus()


func esconder_menu() -> void:
	if _painel_menu != null:
		_painel_menu.visible = false
	if _tela_config != null:
		_tela_config.visible = false
	for botao in _botoes_menu:
		botao.visible = true
	if _raiz_do_hud != null:
		_raiz_do_hud.visible = true
	var dono := get_viewport().gui_get_focus_owner()
	if dono != null:
		dono.release_focus()


func botao_do_menu_com_foco() -> String:
	var dono := get_viewport().gui_get_focus_owner()
	if dono == null or not menu_em_exibicao():
		return ""
	return String(dono.get("text")) if dono is Button else ""


func botoes_do_menu() -> int:
	return _botoes_menu.size()


# Os textos que o menu escreve na tela, em ordem de leitura. A prova usa isto para garantir que
# a abertura não escreve nada além dos itens: sem nome do jogo, sem frase, sem rodapé de
# atalhos e sem número de versão. É o desenho que o dono do projeto fechou em 04/12/2026.
# Ramo escondido não entra: o cartão de opções mora aqui dentro e nasce fechado.
func textos_do_menu() -> Array[String]:
	var textos: Array[String] = []
	if _painel_menu == null:
		return textos
	var fila: Array[Node] = [_painel_menu]
	while not fila.is_empty():
		var no: Node = fila.pop_front()
		if no != _painel_menu and no is CanvasItem and not (no as CanvasItem).visible:
			continue
		var texto := ""
		if no is Label:
			texto = (no as Label).text
		elif no is Button:
			texto = (no as Button).text
		texto = texto.strip_edges()
		if texto != "":
			textos.append(texto)
		for filho in no.get_children():
			fila.append(filho)
	return textos


func lista_do_menu() -> Array:
	return _botoes_menu


func menu_em_exibicao() -> bool:
	return _painel_menu != null and _painel_menu.visible


# Verdadeiro quando a camada do HUD está apagada porque o menu está por cima. A prova de
# acessibilidade usa isto para garantir que o HUD volta ao fechar.
func hud_escondido_pelo_menu() -> bool:
	return _raiz_do_hud != null and not _raiz_do_hud.visible


func menu_pode_carregar() -> bool:
	return _btn_menu_carregar != null and not _btn_menu_carregar.disabled


# ------------------------------------------------------------------ partida nova (T17)

# A tela em si mora em scripts/ui/escolha_de_partida.gd. O HUD guarda a capa, que é a
# barreira de clique, e repassa o estado; nenhuma medida de coluna ou de botão fica aqui
# para não haver duas versões do mesmo cartão.
func _tela_da_partida_nova() -> void:
	_capa_pn = CanvasLayer.new()
	_capa_pn.name = "CapaPartidaNova"
	_capa_pn.layer = 2
	_capa_pn.visible = false
	add_child(_capa_pn)

	# A cortina é opaca e cobre o quadro inteiro: o HUD do jogo não aparece atrás e o
	# clique não chega num cartão da partida por baixo. A tela nova é a única filha.
	var cortina: Color = T.FUNDO
	cortina.a = T.CORTINA_DO_MENU
	_painel_pn = _painel(cortina, 0.0, 0.0, largura_da_tela(), altura_da_tela(), 0,
		T.SEM_BORDA)
	_painel_pn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_painel_pn.mouse_filter = Control.MOUSE_FILTER_STOP
	_capa_pn.add_child(_painel_pn)

	_escolha_pn = ESCOLHA_DE_PARTIDA.new()
	_escolha_pn.name = "EscolhaDePartida"
	_escolha_pn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_escolha_pn.comecar.connect(_comecar_partida_nova)
	_escolha_pn.voltar.connect(_voltar_para_o_menu)
	_painel_pn.add_child(_escolha_pn)


func mostrar_partida_nova(povos: Array, semente: int) -> void:
	if _escolha_pn == null or _capa_pn == null:
		return
	_capa_pn.visible = true
	_escolha_pn.mostrar(povos, semente)


func esconder_partida_nova() -> void:
	if _escolha_pn != null:
		_escolha_pn.esconder()
	if _capa_pn != null:
		_capa_pn.visible = false


func _comecar_partida_nova(semente: int, largura: int, altura: int, povo: String,
		lider: String, oponentes: Array, opcoes: Dictionary) -> void:
	# A tela some antes do pedido para o jogo não nascer com a cortina por cima. Quem
	# escuta o sinal é a cena; aqui não se decide mapa, nação nem adversária.
	esconder_partida_nova()
	pedido_partida_nova.emit(semente, largura, altura, povo, lider, oponentes, opcoes)


func _voltar_para_o_menu() -> void:
	esconder_partida_nova()
	pedido_partida_nova_voltar.emit()


func partida_nova_em_exibicao() -> bool:
	return (_capa_pn != null and _capa_pn.visible and _escolha_pn != null
		and _escolha_pn.em_exibicao())


func tamanho_da_partida_nova() -> String:
	return "" if _escolha_pn == null else String(_escolha_pn.tamanho())


func semente_da_partida_nova() -> int:
	return 0 if _escolha_pn == null else int(_escolha_pn.semente())


func povo_da_partida_nova() -> String:
	return "" if _escolha_pn == null else String(_escolha_pn.povo())


func lider_da_partida_nova() -> String:
	return "" if _escolha_pn == null else String(_escolha_pn.lider())


func oponentes_da_partida_nova() -> Array:
	return [] if _escolha_pn == null else _escolha_pn.oponentes()


# Slot ativo da coluna de jogadores: 0 é você, 1 a 5 são as vagas de IA. A bateria de prova
# confere por aqui que clicar uma vaga aponta a coluna das nações para ela.
func slot_ativo_da_partida_nova() -> int:
	return 0 if _escolha_pn == null else int(_escolha_pn.slot_ativo())


# A nota da coluna de jogadores é onde a tela escreve por que a partida não começa.
func nota_das_adversarias_da_partida_nova() -> String:
	return "" if _escolha_pn == null else String(_escolha_pn.nota_das_adversarias())


func opcoes_da_partida_nova() -> Dictionary:
	return {} if _escolha_pn == null else _escolha_pn.opcoes()


func vitoria_por_construcao_da_partida_nova() -> bool:
	return _escolha_pn != null and bool(_escolha_pn.vitoria_por_construcao())


func botao_da_construcao_da_partida_nova() -> Button:
	return null if _escolha_pn == null else _escolha_pn.botao_da_construcao()


func nota_das_regras_da_partida_nova() -> String:
	return "" if _escolha_pn == null else String(_escolha_pn.nota_das_regras())


func campo_da_partida_nova() -> LineEdit:
	return null if _escolha_pn == null else _escolha_pn.campo()


func botao_do_tamanho(nome: String) -> Button:
	return null if _escolha_pn == null else _escolha_pn.botao_do_mapa(nome)


func botao_da_nacao(indice: int) -> Button:
	return null if _escolha_pn == null else _escolha_pn.botao_da_nacao(indice)


func botao_de_lider(indice: int) -> Button:
	return null if _escolha_pn == null else _escolha_pn.botao_do_lider(indice)


func botao_da_adversaria(indice: int) -> Button:
	return null if _escolha_pn == null else _escolha_pn.botao_da_adversaria(indice)


func botao_do_sorteio() -> Button:
	return null if _escolha_pn == null else _escolha_pn.botao_do_sorteio()


func botao_do_comecar() -> Button:
	return null if _escolha_pn == null else _escolha_pn.botao_do_comecar()


func botao_do_voltar() -> Button:
	return null if _escolha_pn == null else _escolha_pn.botao_do_voltar()


func foco_da_partida_nova() -> String:
	# Texto do controle com foco na tela de partida nova: a prova de teclado confere com
	# isso que o Tab anda pela tela e que o Enter age no controle marcado.
	if _capa_pn == null or not _capa_pn.visible or _escolha_pn == null:
		return ""
	return String(_escolha_pn.texto_do_foco())


func cortina_da_partida_nova() -> Panel:
	return _painel_pn


func resumo_da_partida_nova() -> String:
	return "" if _escolha_pn == null else String(_escolha_pn.resumo())


func resumo_cabe_na_linha() -> bool:
	# O resumo é uma linha só e não pode empurrar os botões para fora do cartão. A medida
	# usa a fonte e o tamanho que a própria tela usa, o mesmo critério da ferramenta de
	# acessibilidade, em vez de contar caracteres.
	return _escolha_pn != null and bool(_escolha_pn.resumo_cabe_na_linha())


func botao_do_menu_por_texto(texto: String) -> Button:
	for botao in _botoes_menu:
		if botao.text == texto:
			return botao
	return null


# ------------------------------------------------------------------ tutorial e vitória

# O tutorial vem inteiro da simulação (scripts/sim/tutorial.gd): o HUD só desenha título,
# texto e "N de 5" na mesma posição em que depois aparece o caminho da vitória.
func mostrar_tutorial(dados: Dictionary) -> void:
	if _painel_prog == null:
		return
	_prog_modo = "tutorial"
	_lbl_prog_titulo.text = "TUTORIAL   %s" % String(dados.get("progresso", ""))
	_pintar_texto(_lbl_prog_titulo, AMBAR)
	_por_texto(_lbl_prog_texto, String(dados.get("texto", "")), LINHAS_DO_PROGRESSO)
	_pintar_texto(_lbl_prog_texto, TEXTO)
	# O "outro povo" que era um cartão no turno 1 cabe aqui, em uma linha: o tutorial roda nos
	# primeiros passos, que é exatamente a janela em que o jogador precisa saber que não está
	# sozinho no mapa. O nome de quem é continua sendo descoberta, não aviso.
	_lbl_prog_rodape.text = "Outro povo no mapa   ·   F1 esconde a dica"
	_pintar_texto(_lbl_prog_rodape, SECUNDARIO)
	_ajustar_cartao_progresso()
	_painel_prog.visible = not _prog_escondido


func mostrar_meta(dados: Dictionary) -> void:
	# O cartão "RUMO À VITÓRIA" saiu da tela em 05/12/2026 a pedido do dono: a fita do topo já
	# mostra a cultura contra a meta, e o cartão repetia a mesma conta em três linhas no canto em
	# que o mapa importa. O texto continua sendo escrito porque é dele que sai o rodapé de legado
	# que a prova do tutorial confere; o que não acontece mais é ele aparecer.
	if _painel_prog == null:
		return
	_prog_modo = "meta"
	_lbl_prog_titulo.text = "RUMO À VITÓRIA"
	_pintar_texto(_lbl_prog_titulo, VERDE)
	var progresso: Dictionary = dados.get("progresso", {})
	var dom: Dictionary = progresso.get("dominacao", {})
	var cie: Dictionary = progresso.get("ciencia", {})
	var cul: Dictionary = progresso.get("cultura", {})
	# A linha da cultura muda de unidade com o modelo da partida: no de 900 ela mede pontos
	# acumulados, e no de influência mede rival dominado. Dizer só "0 de 1" sem a unidade
	# mentiria a conta, e a Utopia entra na mesma linha porque é ela que fecha a corrida.
	var linha_cultura := "Cultura   %d de %d" % [int(cul.get("tem", 0)), int(cul.get("tem", 0)) + int(cul.get("falta", 0))]
	if String(cul.get("modelo", "")) == VITORIA.MODELO_INFLUENCIA:
		var rivais_no_alvo := int(cul.get("tem", 0)) + int(cul.get("falta", 0))
		var utopia: Dictionary = cul.get("utopia", {})
		linha_cultura = "Cultura   %d de %d rival%s%s" % [int(cul.get("tem", 0)), rivais_no_alvo,
			"" if rivais_no_alvo == 1 else "s",
			"" if bool(utopia.get("concluida", false)) else ", falta a Utopia"]
	var linhas := [
		"Dominação   faltam %d do outro povo" % int(dom.get("falta", 0)),
		"Ciência   %d de %d%s" % [int(cie.get("tem", 0)), int(cie.get("tem", 0)) + int(cie.get("falta", 0)),
			" obras" if bool(cie.get("construcao", false)) else ""],
		linha_cultura,
	]
	_por_texto(_lbl_prog_texto, "\n".join(linhas), LINHAS_DO_PROGRESSO)
	_pintar_texto(_lbl_prog_texto, TEXTO)
	_lbl_prog_rodape.text = "Legado   você %d   ·   outro povo %d   ·   F1 esconde" % [
		int(dados.get("legado", 0)), int(dados.get("legado_rival", 0))]
	_pintar_texto(_lbl_prog_rodape, SECUNDARIO)
	_ajustar_cartao_progresso()
	_painel_prog.visible = false


func esconder_progresso() -> void:
	if _painel_prog != null:
		_painel_prog.visible = false


func progresso_em_exibicao() -> String:
	if _painel_prog == null or not _painel_prog.visible:
		return ""
	return _prog_modo


func alternar_progresso() -> bool:
	# F1 liga e desliga o cartão; o estado fica no HUD para a cena não precisar guardar.
	_prog_escondido = not _prog_escondido
	if _painel_prog != null:
		# F1 continua valendo para o cartão do tutorial, que é o único que ainda aparece.
		_painel_prog.visible = not _prog_escondido and _prog_modo != "" and _prog_modo != "meta"
	return not _prog_escondido


# ------------------------------------------------------------------ fim de partida

func mostrar_fim(fase: String, motivo: String, detalhe: Dictionary = {}) -> void:
	# A fase e o motivo vêm de jogo.estado_partida(); o HUD só escolhe título e cor.
	if _painel_fim == null:
		return
	var titulo := "Fim da partida"
	var cor := TEXTO
	if fase == "vitoria":
		titulo = "Vitória"
		cor = VERDE
	elif fase == "derrota":
		titulo = "Derrota"
		cor = VERMELHO
	_lbl_fim_titulo.text = titulo
	_lbl_fim_titulo.add_theme_color_override("font_color", cor)

	# A vitória é do jogador, e quem lê é ele: o motivo começa com o nome do povo dele na
	# simulação ("Brasil venceu por cultura") e aqui vira "Você venceu". Na derrota quem
	# venceu é outro povo e o nome dele fica: trocar por Você diria o contrário do placar.
	var texto := _texto_do_motivo(motivo, _nome_do_jogador(detalhe) if fase == "vitoria" else "")
	if texto == "":
		texto = "A partida terminou."
	var linhas := [texto]
	# O Legado é o desempate da leitura: quem venceu por condição ainda vê quanto construiu,
	# e quem perdeu no limite de turnos vê o que fez em 300 turnos.
	var legado: Dictionary = detalhe.get("legado", {})
	if not legado.is_empty():
		linhas.append("")
		linhas.append("Legado   você %d   ·   outro povo %d" % [
			int(legado.get(0, 0)), int(legado.get(1, 0))])
	var progresso: Dictionary = detalhe.get("progresso", {})
	if not progresso.is_empty():
		var ciencia: Dictionary = progresso.get("ciencia", {})
		var cultura: Dictionary = progresso.get("cultura", {})
		linhas.append("Ciência %d de %d%s   ·   Cultura %d de %d" % [
			int(ciencia.get("tem", 0)), int(ciencia.get("tem", 0)) + int(ciencia.get("falta", 0)),
			" obras" if bool(ciencia.get("construcao", false)) else "",
			int(cultura.get("tem", 0)), int(cultura.get("tem", 0)) + int(cultura.get("falta", 0))])
	_por_texto(_lbl_fim_motivo, "\n".join(linhas), LINHAS_DO_FIM)

	# Uma sobreposição por vez: os cartões transitórios saem antes da tela final.
	esconder_cidade()
	esconder_tecnologia()
	esconder_previsao()
	esconder_unidade()
	esconder_progresso()
	_painel_fim.visible = true
	if _btn_nova_partida != null:
		_btn_nova_partida.grab_focus()


func _nome_do_jogador(detalhe: Dictionary) -> String:
	# Nome do povo do dono 0 no estado da partida. É o mesmo que a simulação usa na frase do
	# motivo, então é ele que a tela troca por "Você".
	var lista = detalhe.get("jogadores", [])
	if not (lista is Array):
		return ""
	for bruto in lista:
		if bruto is Dictionary and int(bruto.get("id", -1)) == 0:
			return String(bruto.get("nome", ""))
	return ""


func _texto_do_motivo(motivo: String, nome_do_jogador := "") -> String:
	# A simulação chama o dono 0 pelo nome do povo, para não misturar apresentação com regra.
	# Na tela do fim ele vira "Você", que é como quem está lendo se chama. O nome antigo
	# "Jogador" continua coberto para o caminho de quem não tem povo definido.
	var texto := motivo.strip_edges()
	if texto.begins_with("Jogador "):
		# O nome de reserva tem número ("Jogador 0 venceu"): o corte começa no espaço depois
		# dele, senão a tela mostraria "Você 0 venceu".
		var resto := texto.substr(8)
		var corte := resto.find(" ")
		if corte > 0 and resto.substr(0, corte).is_valid_int():
			return "Você" + resto.substr(corte)
		return "Você" + texto.substr(7)
	if nome_do_jogador != "" and texto.begins_with(nome_do_jogador + " "):
		return "Você" + texto.substr(nome_do_jogador.length())
	return texto


func _pedir_nova_partida() -> void:
	# O painel se fecha antes do aviso: se a cena trocar de partida sem recriar o HUD,
	# a sobreposição não fica presa na tela.
	_painel_fim.visible = false
	pedido_nova_partida.emit()


func esconder_fim() -> void:
	if _painel_fim != null:
		_painel_fim.visible = false


# Leituras do painel de fim e do cartão do canto: a prova de cena confere o que o
# jogador vê sem alcançar variável solta do HUD.
func painel_fim_em_exibicao() -> bool:
	return _painel_fim != null and _painel_fim.visible


func titulo_do_fim() -> String:
	return "" if _lbl_fim_titulo == null else _lbl_fim_titulo.text


func texto_do_fim() -> String:
	return "" if _lbl_fim_motivo == null else _lbl_fim_motivo.text


func texto_do_progresso() -> String:
	return "" if _lbl_prog_texto == null else _lbl_prog_texto.text


func titulo_do_progresso() -> String:
	return "" if _lbl_prog_titulo == null else _lbl_prog_titulo.text


# A linha da felicidade na faixa. O modelo conta por cidade, e a faixa é do império: o número
# grande é a soma da felicidade das suas cidades e o extra só aparece quando há cidade infeliz,
# porque é aí que o número muda a partida (cidade infeliz produz 25% menos e para de crescer).
# Sem cidade fundada não há soma: a faixa diz "sem cidade" em vez de mostrar um zero que parece
# felicidade medida.
func _linha_da_felicidade(jogo) -> Dictionary:
	var soma := 0
	var contentes := 0
	var neutras := 0
	var infelizes := 0
	var cidades := 0
	for c in jogo.cidades:
		if int(c.get("dono", -1)) != 0:
			continue
		var id := int(c.get("id", -1))
		soma += int(jogo.felicidade_da_cidade(id))
		cidades += 1
		var faixa := String(jogo.faixa_da_felicidade(id))
		if faixa == "contente":
			contentes += 1
		elif faixa == "neutra":
			neutras += 1
		else:
			infelizes += 1
	if cidades == 0:
		return {"valor": "0", "extra": "sem cidade", "infelizes": 0,
			"dica": "Você ainda não fundou cidade, então não há felicidade a somar."}
	var extra := ""
	if infelizes > 0:
		extra = "%d %s" % [infelizes, "infeliz" if infelizes == 1 else "infelizes"]
	var dica := "Soma da felicidade das suas %d %s: %d. Content%s: %d, %s: %d, infeliz%s: %d." % [
		cidades, "cidade" if cidades == 1 else "cidades", soma,
		"e" if contentes == 1 else "es", contentes,
		"neutra" if neutras == 1 else "neutras", neutras,
		"e" if infelizes == 1 else "es", infelizes]
	if infelizes > 0:
		dica += " Cidade infeliz produz 25% menos e para de crescer."
	return {"valor": str(soma), "extra": extra, "infelizes": infelizes, "dica": dica}


# A linha da cultura na barra, em cada modelo: o número grande, a nota pequena que fica à
# direita dele e a dica. No de 900 o número é o placar acumulado contra a meta; no de influência
# é quantos rivais o dono domina contra quantos precisa dominar, e a dica carrega o percentual
# de cada rival e o estado da Utopia. Quem decide o modelo é a partida, não o HUD.
func _linha_da_cultura(estado: Dictionary, placar: int, do_turno: int) -> Dictionary:
	if String(VITORIA.modelo_ativo(estado)) != VITORIA.MODELO_INFLUENCIA:
		return {
			"valor": str(placar),
			"extra": "/%d  +%d" % [int(VITORIA.CULTURA_PARA_VITORIA), do_turno],
			"dica": "",
		}
	var dominados := int(VITORIA.rivais_dominados(estado, 0))
	var precisa: int = maxi(1, int(VITORIA.rivais_para_dominar(estado, 0)))
	return {
		"valor": "%d/%d" % [dominados, precisa],
		"extra": "  +%d" % do_turno,
		"dica": _dica_da_influencia(estado, dominados, precisa),
	}


# A dica da cultura junta o que muda a partida em turnos inteiros e não cabe na fileira de treze
# pixels: a influência dos rivais, a era dourada em curso e a grande pessoa na mão. O aviso de cada
# uma nasce no evento do turno, e a dica é a memória dele para quem chegou depois: sem ela, a era
# dourada só existiria no instante do aviso.
func _dica_da_cultura(jogo, base: String) -> String:
	var notas := PackedStringArray()
	if base != "":
		notas.append(base)
	var barra := ""
	if jogo != null and jogo.has_method("barra_da_dourada"):
		barra = String(jogo.barra_da_dourada(0))
	if barra != "":
		notas.append("Era dourada: %s, com vinte por cento a mais de ouro e de produção e mais um de cultura e de felicidade por cidade." % barra)
	var mao := ""
	if jogo != null and jogo.has_method("texto_das_grandes_pessoas"):
		mao = String(jogo.texto_das_grandes_pessoas(0))
	if mao != "":
		notas.append("%s na mão: K abre a tela das grandes pessoas." % mao.capitalize())
	return " ".join(notas)


# A dica da barra no modelo de influência: a cultura acumulada e a faixa contra cada rival, o
# que falta para dominar os rivais que a partida pede e em que pé está a Utopia. É a única
# superfície que mostra o percentual, porque ele muda de rival para rival e não cabe na barra.
func _dica_da_influencia(estado: Dictionary, dominados: int, precisa: int) -> String:
	var partes := []
	var pedacos := []
	for bruto in VITORIA.influencias(estado, 0):
		var rival: Dictionary = bruto
		pedacos.append("%s em %d por cento, %s (cultura %d contra %d)" % [
			String(rival.get("nome", "rival")), int(rival.get("por_cento", 0)),
			String(rival.get("faixa_nome", "")), int(rival.get("cultura", 0)),
			int(rival.get("cultura_do_rival", 0))])
	if not pedacos.is_empty():
		partes.append("Influência: " + ", ".join(pedacos) + ".")
	var faltam: int = precisa - dominados
	if faltam > 0:
		partes.append("Falta dominar %d rival%s." % [faltam, "" if faltam == 1 else "s"])
	var utopia: Dictionary = VITORIA.utopia_do_dono(estado, 0)
	if bool(utopia.get("concluida", false)):
		partes.append("Utopia erguida.")
	elif bool(utopia.get("requisito_cumprido", false)):
		partes.append("Utopia liberada: %d de produção." % int(utopia.get("custo", 0)))
	else:
		partes.append("Utopia exige %s." % String(utopia.get("requisito_texto", VITORIA.REQUISITO_DA_UTOPIA)))
	return " ".join(partes)


# Texto da barra de cultura, para a suíte provar que o progresso da vitória cultural aparece
# contra a régua: é o número que fecha a vitória e ele não pode viver só no painel do fim.
func texto_da_cultura() -> String:
	# A barra separa o número do que o acompanha em dois rótulos (valor grande e nota
	# pequena), mas quem lê o estado da barra lê a linha inteira: a prova de acessibilidade
	# cobra o progresso e a régua juntos, então a leitura junta os dois pedaços na mesma ordem
	# em que aparecem na tela.
	if _lbl_cultura == null:
		return ""
	var extra := ""
	if _grupos.size() > 2 and _grupos[2].has("extra") and _grupos[2]["extra"] != null:
		extra = String(_grupos[2]["extra"].text)
	return String(_lbl_cultura.text) + extra


# A dica da cultura: no modelo de influência é onde cabem o percentual de cada rival e o estado
# da Utopia, que não cabem na barra. A prova de acessibilidade lê por aqui.
func dica_da_cultura() -> String:
	return "" if _lbl_cultura == null else String(_lbl_cultura.tooltip_text)


func texto_do_ouro() -> String:
	# Mesma razão da cultura: o grupo do ouro é um par (saldo em corpo, conta do turno em
	# letra miúda) e a prova precisa da linha inteira, na ordem em que o jogador lê.
	if _lbl_ouro == null:
		return ""
	var extra := ""
	if not _grupos.is_empty() and _grupos[0].has("extra") and _grupos[0]["extra"] != null:
		extra = String(_grupos[0]["extra"].text)
	return (String(_lbl_ouro.text) + " " + extra).strip_edges()


func dica_do_ouro() -> String:
	return "" if _lbl_ouro == null else String(_lbl_ouro.tooltip_text)


func rodape_do_progresso() -> String:
	return "" if _lbl_prog_rodape == null else _lbl_prog_rodape.text


# Retângulos das duas linhas da fila, para a suíte de cena provar que a conta do acumulado e o
# aviso de perder o acumulado não se sobrepõem quando o rendimento efetivo difere da base.
func retangulos_da_fila() -> Array[Rect2]:
	var saida: Array[Rect2] = []
	if _lbl_cid_fila_progresso == null or _lbl_cid_dica_fila == null:
		return saida
	saida.append(Rect2(_lbl_cid_fila_progresso.global_position, _lbl_cid_fila_progresso.size))
	saida.append(Rect2(_lbl_cid_dica_fila.global_position, _lbl_cid_dica_fila.size))
	return saida


func _desenhar_fila(detalhe: Dictionary, rival: bool = false) -> void:
	var fila := _ler_fila(detalhe)
	var tem_fila := String(fila.get("id", "")) != ""
	_lbl_cid_fila_rotulo.visible = tem_fila
	_lbl_cid_fila_nome.visible = tem_fila
	_lbl_cid_fila_turnos.visible = tem_fila
	_trilho_cidade.visible = tem_fila
	_barra_cidade.visible = tem_fila
	_lbl_cid_fila_progresso.visible = tem_fila
	_lbl_cid_dica_fila.visible = tem_fila
	_lbl_cid_vazio.visible = not tem_fila
	if _btn_cancelar_fila != null:
		_btn_cancelar_fila.visible = tem_fila and not rival
	if not tem_fila:
		_barra_cidade.size.x = 0.0
		_cancelar_custo = 0
		_cancelar_progresso = 0
		_pintar_cancelar(rival)
		return

	var custo := int(detalhe.get("custo", 0))
	var progresso := int(detalhe.get("progresso", 0))
	var producao := int(detalhe.get("producao", 0))
	var restantes := int(detalhe.get("turnos_restantes", -1))
	if restantes < 0 and producao > 0:
		# Sem o número da simulação, o painel estima pelo que falta e pelo rendimento.
		restantes = int(ceil(float(maxi(custo - progresso, 0)) / float(producao)))
	_por_texto(_lbl_cid_fila_nome, String(fila.get("nome", "")))
	# A conta da produção fica na mesma linha do acumulado: quando a felicidade ou a dívida
	# mudam o rendimento, o número efetivo é outro e o painel mostra a base ao lado.
	var base := int(detalhe.get("producao_base", producao))
	if base != producao:
		_lbl_cid_fila_progresso.text = "%d / %d   ·   +%d por turno (base %d)" % [progresso, custo, producao, base]
	else:
		_lbl_cid_fila_progresso.text = "%d / %d   ·   +%d por turno" % [progresso, custo, producao]
	if bool(detalhe.get("travada", false)):
		# Item pronto esperando casa livre não pode prometer "Neste turno" para sempre:
		# o painel diz que travou e por quê.
		_lbl_cid_fila_turnos.text = "Travada"
		_pintar_texto(_lbl_cid_fila_turnos, VERMELHO)
		_dica_da_fila(String(detalhe.get("motivo_travada", "Sem casa livre")), VERMELHO)
	else:
		_lbl_cid_fila_turnos.text = _texto_turnos(restantes)
		_pintar_texto(_lbl_cid_fila_turnos, AMBAR)
		_dica_da_fila("Trocar a fila perde o acumulado", FRACO)
	var pct := 0.0 if custo <= 0 else clampf(float(progresso) / float(custo), 0.0, 1.0)
	_barra_cidade.size.x = roundf(CIDADE_INTERNA * pct)
	_pintar_barra(_barra_cidade, VERDE if (custo > 0 and progresso >= custo) else AMBAR)
	# O acumulado que o clique joga fora é o que o botão armado escreve. Guardar os números
	# aqui deixa o clique ler o mesmo valor que está na tela, sem perguntar de novo à
	# simulação entre o primeiro e o segundo clique.
	_cancelar_custo = custo
	_cancelar_progresso = progresso
	if _cancelar_armado and not rival:
		# A dica do rodapé repete a instrução que falta: o botão diz o que se perde, a
		# linha acima diz o que fazer para perder.
		_dica_da_fila("Clique de novo para cancelar", VERMELHO)
	_pintar_cancelar(rival)


func _dica_da_fila(texto: String, cor: Color) -> void:
	# A caixa da dica não é a coluna declarada no _montar_cidade: o Label pede a largura da
	# fonte do tema para o texto, e a caixa obedece ao mínimo. Alinhada à direita dentro de
	# uma caixa mais larga que a coluna, a frase terminava 14 px depois da margem interna, em
	# cima da borda do cartão. Aqui a caixa encolhe até o texto e é reancorada pela direita,
	# então o fim da dica coincide com o fim do trilho e da linha do acumulado em qualquer
	# frase, inclusive nas longas como "Clique de novo para cancelar".
	if _lbl_cid_dica_fila == null:
		return
	_lbl_cid_dica_fila.text = texto
	_pintar_texto(_lbl_cid_dica_fila, cor)
	var fonte: Font = _lbl_cid_dica_fila.get_theme_font("font")
	var tamanho: int = _lbl_cid_dica_fila.get_theme_font_size("font_size")
	var medido: float = fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var largura: float = minf(medido + 2.0, CIDADE_INTERNA)
	_lbl_cid_dica_fila.size = Vector2(largura, _lbl_cid_dica_fila.size.y)
	_lbl_cid_dica_fila.position.x = CIDADE_MARGEM + CIDADE_INTERNA - largura


func _pedir_cancelar() -> void:
	if _cidade_id < 0:
		return
	if not _cancelar_armado:
		# Primeiro clique: arma. Nada é cancelado e a fila continua acumulando enquanto o
		# jogador decide, porque a simulação só ouve o segundo clique.
		_cancelar_armado = true
		_pintar_cancelar(false)
		if _lbl_cid_dica_fila != null and _lbl_cid_dica_fila.visible:
			_dica_da_fila("Clique de novo para cancelar", VERMELHO)
		return
	_cancelar_armado = false
	_pintar_cancelar(false)
	pedido_cancelar.emit(_cidade_id)


# Roupas do Cancelar da fila: repouso (84 px, "Cancelar") e armado (204 px, "Cancela 12 de
# 20" em vermelho, Renomear fora do caminho). Uma função só porque o desenho do painel e o
# clique precisam do mesmo estado, e duas cópias divergiriam no primeiro ajuste.
func _pintar_cancelar(rival: bool) -> void:
	if _btn_cancelar_fila == null:
		return
	var tinta := VERMELHO if _cancelar_armado else TEXTO
	for papel in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_btn_cancelar_fila.add_theme_color_override(String(papel), tinta)
	if _cancelar_armado:
		# Sem acumulado não há perda para escrever: o rótulo nomeia a ação, e o vermelho
		# continua marcando que o segundo clique é definitivo.
		if _cancelar_progresso > 0:
			_btn_cancelar_fila.text = "Cancela %d de %d" % [_cancelar_progresso, _cancelar_custo]
		else:
			_btn_cancelar_fila.text = "Cancela a fila"
		_btn_cancelar_fila.size.x = CIDADE_LARGURA_DO_CANCELAR_ARMADO
	else:
		_btn_cancelar_fila.text = "Cancelar"
		_btn_cancelar_fila.size.x = CIDADE_LARGURA_DO_CANCELAR
	# Renomear não divide o rodapé com uma confirmação de perda: enquanto o cancelamento
	# está armado, o único botão da esquerda é o que confirma.
	if _btn_renomear != null:
		_btn_renomear.visible = not rival and not _cancelar_armado


# Estado do Cancelar da fila, para a suíte de cena provar os dois cliques e o que o rótulo
# armado escreve.
func cancelar_armado() -> bool:
	return _cancelar_armado


func texto_do_cancelar() -> String:
	return "" if _btn_cancelar_fila == null else String(_btn_cancelar_fila.text)


func cor_do_cancelar() -> Color:
	if _btn_cancelar_fila == null:
		return TEXTO
	return _btn_cancelar_fila.get_theme_color("font_color")


func texto_da_dica_da_fila() -> String:
	return "" if _lbl_cid_dica_fila == null else String(_lbl_cid_dica_fila.text)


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


func _desenhar_opcoes(detalhe: Dictionary, rival: bool) -> void:
	# A lista é refeita a cada ordem: Produzir e Cancelar remontam o painel, e sem guardar estas
	# duas coisas o foco do teclado e a rolagem voltavam para o topo no meio da escolha. O
	# jogador que estava na linha 15 de 20 era jogado de volta para a primeira linha.
	_ultimo_detalhe = detalhe
	_ultimo_rival = rival
	var rolagem_antes: int = _rolo_cidade.scroll_vertical if _rolo_cidade != null else 0
	var foco_item := ""
	var foco_papel := ""
	var foco_bloco := -1
	var focado := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focado != null and _lista_cidade.is_ancestor_of(focado):
		var alvo: Node = focado
		foco_papel = String(focado.get_meta("papel", ""))
		while alvo != null and not alvo.has_meta("item_id") and not alvo.has_meta("bloco"):
			alvo = alvo.get_parent()
		if alvo != null:
			if alvo.has_meta("bloco"):
				foco_bloco = int(alvo.get_meta("bloco"))
			else:
				foco_item = String(alvo.get_meta("item_id"))

	for filho in _lista_cidade.get_children():
		_lista_cidade.remove_child(filho)
		filho.queue_free()
	_nomes_opcoes.clear()

	var fila := _ler_fila(detalhe)
	var fila_id := String(fila.get("id", ""))
	var progresso := int(detalhe.get("progresso", 0))
	var producao := int(detalhe.get("producao", 0))
	var bruta = detalhe.get("opcoes", [])
	var opcoes: Array = bruta if bruta is Array else []
	var ocultos := {}
	# A simulação entrega uma lista só, ordenada por custo, com unidade, edifício e maravilha
	# intercalados: era isso que fazia "Batedor" encostar em "Monumento" sem o jogador ver
	# onde acabava um assunto e começava o outro. O painel separa em três blocos, unidade
	# primeiro, maravilha por último, e dentro do bloco mantém a ordem que veio (custo
	# crescente, desempate por id). O agrupamento é do painel, não da simulação: a IA continua
	# lendo a mesma lista.
	var blocos := [[], [], []]
	for item in opcoes:
		if not (item is Dictionary):
			continue
		var op: Dictionary = item
		# Opção travada não vira linha: o jogador não pode clicar no que a simulação já
		# recusou. Ela entra só no resumo do fim da lista, sem nome e sem clique.
		if _opcao_bloqueada(op):
			var grupo := _grupo_do_bloqueio(op)
			ocultos[grupo] = int(ocultos.get(grupo, 0)) + 1
			continue
		var tipo := String(op.get("tipo", ""))
		var bloco := 1
		if tipo == "unidade":
			bloco = 0
		elif tipo == "maravilha":
			bloco = 2
		blocos[bloco].append(op)
	var visiveis := 0
	for bloco in 3:
		var lista: Array = blocos[bloco]
		if lista.is_empty():
			continue
		# O cabeçalho é a única parte do bloco que nunca some: ele é o botão que traz as linhas
		# de volta, e continua mostrando quantas estão escondidas.
		_lista_cidade.add_child(_cabecalho_do_grupo(bloco, lista.size()))
		if _blocos_fechados[bloco]:
			continue
		for op in lista:
			_lista_cidade.add_child(_linha_da_opcao(op, fila_id, progresso, producao, rival))
			visiveis += 1
	if visiveis == 0 and blocos[0].is_empty() and blocos[1].is_empty() \
			and blocos[2].is_empty():
		_lista_cidade.add_child(_nota_da_lista("Nada disponível para produzir agora.", T.TEXTO_1, FRACO))
	# As maravilhas já erguidas são fato da cidade, não opção de produção: entram numa linha
	# discreta no fim, com os nomes, e não ganham cartão nem lista própria. Vêm depois do
	# resumo dos ocultos, que é o rodapé do assunto "o que dá para produzir".
	if not ocultos.is_empty():
		_lista_cidade.add_child(_nota_da_lista(_resumo_dos_ocultos(ocultos), T.TEXTO_1, FRACO))
	var erguidas := _texto_das_maravilhas_erguidas(detalhe)
	if erguidas != "":
		_lista_cidade.add_child(_nota_da_lista(erguidas, T.TEXTO_1, FRACO))
	# Devolve a rolagem e o foco para onde estavam. O foco era o que morria de verdade a cada
	# ordem, porque a linha antiga ia embora com o foco dentro. A rolagem costuma sobreviver
	# sozinha, já que a lista nova tem a mesma altura, mas repor é o que segura o caso de a
	# lista encolher. A rolagem vai adiada porque o tamanho do conteúdo só fecha no fim do quadro.
	if rolagem_antes > 0:
		_rolar_a_lista.call_deferred(rolagem_antes)
	if foco_item != "":
		_repor_foco_da_lista(foco_item, foco_papel)
	elif foco_bloco >= 0:
		_repor_foco_do_cabecalho(foco_bloco)



func _rolar_a_lista(valor: int) -> void:
	if _rolo_cidade == null or not is_instance_valid(_rolo_cidade):
		return
	_rolo_cidade.scroll_vertical = valor


func _repor_foco_da_lista(item_id: String, papel: String) -> void:
	# A linha é procurada pelo id que ela já carrega, e o foco volta para o mesmo lugar: a linha
	# inteira, ou o Comprar dela quando era o Comprar que estava focado.
	for filho in _lista_cidade.get_children():
		if not (filho is Button):
			continue
		var botao := filho as Button
		if String(botao.get_meta("item_id", "")) != item_id:
			continue
		if papel == "comprar":
			for neto in botao.get_children():
				if neto is Button and String((neto as Button).get_meta("papel", "")) == "comprar":
					(neto as Button).grab_focus()
					return
		if botao.focus_mode != Control.FOCUS_NONE and botao.is_visible_in_tree():
			botao.grab_focus()
		return


func _repor_foco_do_cabecalho(indice: int) -> void:
	# O cabeçalho é procurado pelo bloco que ele carrega. Depois de fechar ou abrir, o foco vai
	# para o mesmo cabeçalho: o botão antigo foi embora junto com a lista refeita, e devolver o
	# foco é o que permite fechar com Enter e abrir de novo com Enter sem tocar no mouse.
	for filho in _lista_cidade.get_children():
		if not (filho is Button):
			continue
		if int((filho as Button).get_meta("bloco", -1)) != indice:
			continue
		if (filho as Button).focus_mode != Control.FOCUS_NONE and (filho as Button).is_visible_in_tree():
			(filho as Button).grab_focus()
		return


func _alternar_bloco(indice: int) -> void:
	# Abre e fecha o bloco, e refaz a lista a partir do último detalhe conhecido: sem isso o
	# cabeçalho só reagiria no próximo turno, que é o mesmo que não reagir.
	if indice < 0 or indice >= _blocos_fechados.size():
		return
	_blocos_fechados[indice] = not _blocos_fechados[indice]
	if _ultimo_detalhe.is_empty():
		return
	_desenhar_opcoes(_ultimo_detalhe, _ultimo_rival)
	_repor_foco_do_cabecalho(indice)


func _estilo_do_cabecalho(fundo: Color) -> StyleBoxFlat:
	# O cabeçalho não tem chanfro nem margem de conteúdo: o desenho de dentro é do
	# MarginContainer filho, que é o que dá os 14/7/2 de recuo do título. O raio acompanha o
	# da linha para a faixa não brigar com o arredondamento dos itens logo abaixo.
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.set_corner_radius_all(T.RAIO_CONTROLE)
	return estilo


func _cabecalho_do_grupo(indice: int, quantos: int) -> Button:
	# H1 do painel da cidade, agora clicável: a faixa inteira abre e fecha as linhas do bloco.
	# Ele continua sendo cabeçalho e não item da lista: não tem texto próprio (o texto é o rótulo
	# filho), então não entra na conta das opções nem é lido como item da produção. A faixa tem
	# 32 px de altura, que é o alvo mínimo que o teste de acessibilidade exige, e alcança o
	# teclado como qualquer botão. Quando o bloco está fechado ele é a única coisa que sobra,
	# por isso carrega a contagem: é o que diz ao jogador quantos itens estão escondidos.
	var fechado := _blocos_fechados[indice]
	var botao := Button.new()
	botao.custom_minimum_size = Vector2(0.0, ALTURA_DO_CABECALHO)
	botao.focus_mode = Control.FOCUS_ALL
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	botao.set_meta("bloco", indice)
	botao.add_theme_stylebox_override("normal", _estilo_do_cabecalho(T.SEM_FUNDO))
	botao.add_theme_stylebox_override("hover", _estilo_do_cabecalho(_tinta_com_alfa(T.TEXTO, 0.06)))
	botao.add_theme_stylebox_override("pressed", _estilo_do_cabecalho(_tinta_com_alfa(T.TEXTO, 0.10)))
	# O foco usa a mesma tinta do cursor e ganha contorno de 1 px: sem isso a faixa focada não
	# se distingue da faixa sob o mouse, e o teclado não teria onde se ver.
	var foco := _estilo_do_cabecalho(_tinta_com_alfa(T.TEXTO, 0.06))
	foco.set_border_width_all(1)
	foco.border_color = T.TEXTO_SECUNDARIO
	botao.add_theme_stylebox_override("focus", foco)
	botao.pressed.connect(func() -> void: pedido_som.emit("clique"))
	botao.pressed.connect(_alternar_bloco.bind(indice))

	var caixa := MarginContainer.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_constant_override("margin_left", 14)
	caixa.add_theme_constant_override("margin_right", 14)
	caixa.add_theme_constant_override("margin_top", 7)
	caixa.add_theme_constant_override("margin_bottom", 2)
	# Button não é contêiner: o recuo não vem de graça, então a caixa de dentro ocupa a faixa
	# inteira por âncora. É o que mantém o título colado no mesmo 14 px da margem das linhas.
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	botao.add_child(caixa)

	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 8)
	caixa.add_child(linha)

	var seta := SETA.nova(not fechado, 12.0, TEXTO)
	seta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(seta)

	# T.TEXTO_CORPO (17 px) da escala: a tinta do cabeçalho mede 13 px de altura contra 11 px
	# do nome do item, então o título vence por tamanho, peso e espaço. Em 13 px ele media
	# 9 px, menos que o nome do item logo abaixo, e o bloco voltava a ser lido como legenda.
	var rotulo := _rotulo(GRUPOS_DA_LISTA[indice], T.TEXTO_CORPO, TEXTO)
	rotulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rotulo.set_meta("papel", "grupo")
	linha.add_child(rotulo)

	var fio := Panel.new()
	fio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fio.custom_minimum_size = Vector2(0.0, 1.0)
	fio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fio.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var estilo_do_fio := StyleBoxFlat.new()
	estilo_do_fio.bg_color = BORDA
	fio.add_theme_stylebox_override("panel", estilo_do_fio)
	linha.add_child(fio)

	var contagem := _rotulo(str(quantos), T.TEXTO_1, FRACO)
	contagem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	contagem.set_meta("papel", "contagem")
	linha.add_child(contagem)
	return botao


func _grupo_do_bloqueio(op: Dictionary) -> String:
	# O resumo agrupa por família de motivo, não pelo texto inteiro: dois itens que exigem
	# tecnologias diferentes continuam sendo a mesma frase curta para o jogador. A chave é a
	# família; o texto que vai para a tela sai de GRUPOS_DE_BLOQUEIO, com singular e plural.
	var motivo := _motivo_da_opcao(op)
	var minusculo := motivo.to_lower()
	if minusculo.contains("tecnologia"):
		return "tecnologia"
	if minusculo.contains("constru"):
		return "construido"
	if minusculo.contains("costeir") or minusculo.contains("costa") \
			or minusculo.contains("naval") or minusculo.contains("mar"):
		return "costa"
	if minusculo.contains("casa livre") or minusculo.contains("alojamento") \
			or minusculo.contains("moradia"):
		return "casa"
	return minusculo


func _comparar_ocultos(a: Dictionary, b: Dictionary) -> bool:
	if int(a.quantidade) != int(b.quantidade):
		return int(a.quantidade) > int(b.quantidade)
	return String(a.grupo) < String(b.grupo)


func _resumo_dos_ocultos(ocultos: Dictionary) -> String:
	var linhas: Array = []
	var total := 0
	for grupo in ocultos.keys():
		var quantidade := int(ocultos[grupo])
		total += quantidade
		linhas.append({"grupo": String(grupo), "quantidade": quantidade})
	linhas.sort_custom(_comparar_ocultos)
	var partes := PackedStringArray()
	for linha in linhas:
		var quantidade := int(linha.quantidade)
		var rotulos: Array = GRUPOS_DE_BLOQUEIO.get(String(linha.grupo), [])
		# Família sem rótulo próprio escreve o motivo cru, que já vem da simulação no plural
		# certo porque é frase inteira ("exige cidade costeira" só cai aqui se não for costa).
		var texto := String(linha.grupo)
		if rotulos.size() == 2:
			texto = String(_plural(quantidade, String(rotulos[0]), String(rotulos[1])))
		partes.append("%d %s" % [quantidade, texto])
	return "%d %s: %s" % [total, _plural(total, "oculto", "ocultos"),
		", ".join(partes)]


func _texto_das_maravilhas_erguidas(detalhe: Dictionary) -> String:
	# A simulação manda as maravilhas da cidade como {id, dono, cidade, turno}; o nome de cada
	# uma é o mesmo da linha da lista, e a lista de opções é a única fonte de nomes que o painel
	# tem (a obra já erguida continua nela, bloqueada). Obra sem nome cai no id escrito, que é o
	# que a fila faz quando não acha o nome. Lista vazia devolve vazio: cidade sem maravilha não
	# ganha linha nenhuma.
	var bruta = detalhe.get("maravilhas", [])
	if not (bruta is Array):
		return ""
	var nomes_das_opcoes := {}
	var opcoes_brutas = detalhe.get("opcoes", [])
	if opcoes_brutas is Array:
		for item in opcoes_brutas:
			if not (item is Dictionary):
				continue
			var op: Dictionary = item
			if String(op.get("tipo", "")) != "maravilha":
				continue
			nomes_das_opcoes[String(op.get("id", ""))] = String(op.get("nome", ""))
	var nomes := []
	for item in bruta:
		if not (item is Dictionary):
			continue
		var id := String((item as Dictionary).get("id", ""))
		if id == "":
			continue
		var nome := String(nomes_das_opcoes.get(id, ""))
		if nome == "":
			nome = id.capitalize()
		nomes.append(nome)
	if nomes.is_empty():
		return ""
	return "Erguidas nesta cidade: %s" % ", ".join(nomes)


func _nota_da_lista(texto: String, tamanho: int, cor: Color) -> MarginContainer:
	# O VBox não tem margem interna; a caixa dá o mesmo respiro de 12 px das linhas e
	# deixa o texto do resumo alinhado com o nome dos itens.
	var caixa := MarginContainer.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_constant_override("margin_left", 12)
	caixa.add_theme_constant_override("margin_right", 12)
	caixa.add_theme_constant_override("margin_top", 8)
	caixa.add_theme_constant_override("margin_bottom", 4)
	var rotulo := _rotulo("", tamanho, cor)
	_por_texto(rotulo, texto, LINHAS_DO_TETO)
	rotulo.custom_minimum_size = Vector2(0.0, 18.0)
	caixa.add_child(rotulo)
	return caixa


func _renda_da_maravilha(op: Dictionary) -> String:
	# O que a linha da maravilha carrega do rendimento é a parcela de felicidade: ouro, ciência,
	# cultura e produção ficam no catálogo da simulação, que o painel não lê. Texto pronto, se
	# um dia vier no campo "renda", manda mais do que a conta daqui. Sem felicidade a linha não
	# escreve nada: "sem rendimento" seria mentira para a obra que rende só ciência, e a linha
	# comum de custo já carrega os turnos que faltam.
	var pronto := String(op.get("renda", "")).strip_edges()
	if pronto != "":
		return pronto
	var felicidade := int(op.get("felicidade", 0))
	if felicidade == 0:
		return ""
	return "Felicidade +%d" % felicidade


func _linha_da_opcao(op: Dictionary, fila_id: String, progresso: int,
		producao: int, rival: bool) -> Button:
	# Toda linha visível tem a mesma altura. A linha de baixo é a conta que o jogador
	# precisa para decidir: tipo, custo e turnos, ou o que falta do item já enfileirado.
	var item_id := String(op.get("id", ""))
	var custo := int(op.get("custo", 0))
	var b := _botao_linha()
	b.custom_minimum_size = Vector2(0.0, CIDADE_LINHA)
	b.set_meta("item_id", item_id)
	# Cidade adversária é leitura: a linha fica desligada e não emite ordem nenhuma.
	_apagar_controle(b, rival)
	_nomes_opcoes[item_id] = String(op.get("nome", item_id))

	var nome := _rotulo("", T.TEXTO_2, FRACO if rival else TEXTO)
	nome.position = Vector2(12.0, 7.0)
	nome.size = Vector2(CIDADE_INTERNA - 24.0, 20.0)
	b.add_child(nome)
	_por_texto(nome, String(op.get("nome", item_id)))

	var na_fila := fila_id != "" and fila_id == item_id
	var eh_maravilha := String(op.get("tipo", "")) == "maravilha"
	var tipo := "Unidade" if String(op.get("tipo", "")) == "unidade" else "Edifício"
	# A maravilha já diz o assunto no cabeçalho do bloco: a linha dela gasta o espaço com
	# custo, turnos, rendimento e Legado, e o nome do tipo sairia caro no meio disso.
	var prefixo := "" if eh_maravilha else tipo + " · "
	var detalhe := ""
	if na_fila:
		var restante := maxi(custo - progresso, 0)
		if producao > 0:
			var turnos := int(ceil(float(restante) / float(producao)))
			detalhe = "faltam %d de %d · %s" % [restante, custo, _texto_turnos(turnos)]
		else:
			detalhe = "faltam %d de %d · sem produção" % [restante, custo]
	elif producao > 0:
		var turnos := int(ceil(float(custo) / float(producao)))
		detalhe = "%s%d produção · %s" % [prefixo, custo, _texto_turnos(turnos)]
	elif eh_maravilha:
		detalhe = "%d produção" % custo
	else:
		detalhe = "%s%d produção · sem produção" % [prefixo, custo]

	var preco := int(op.get("preco_ouro", 0))
	var tem_compra := not rival and preco > 0
	var d := _rotulo("", T.TEXTO_1, AMBAR if na_fila else FRACO)
	d.position = Vector2(12.0, 29.0)
	d.size = Vector2(CIDADE_INTERNA - 24.0 - (112.0 if tem_compra else 0.0), 18.0)
	d.set_meta("papel", "detalhe")
	b.add_child(d)
	_por_texto(d, detalhe)

	if eh_maravilha and not tem_compra:
		# Maravilha não tem preço em ouro, então a direita da linha está livre, e é onde os dois
		# números que decidem a obra cabem sem empurrar nome, custo e turnos: o Legado que ela
		# vale depois de erguida fica na linha do nome, e o que ela rende, na linha da conta.
		var legado := int(op.get("legado", 0))
		if legado > 0:
			var lbl_legado := _rotulo("Legado +%d" % legado, T.TEXTO_1,
				FRACO if rival else AMBAR)
			lbl_legado.position = Vector2(CIDADE_INTERNA - 12.0 - 80.0, 7.0)
			lbl_legado.size = Vector2(80.0, 20.0)
			lbl_legado.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lbl_legado.set_meta("papel", "legado")
			b.add_child(lbl_legado)
			nome.size = Vector2(CIDADE_INTERNA - 24.0 - 88.0, 20.0)
		var renda := _renda_da_maravilha(op)
		if renda != "":
			var lbl_renda := _rotulo(renda, T.TEXTO_1, FRACO)
			lbl_renda.position = Vector2(CIDADE_INTERNA - 12.0 - 96.0, 29.0)
			lbl_renda.size = Vector2(96.0, 18.0)
			lbl_renda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lbl_renda.clip_text = true
			lbl_renda.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			lbl_renda.set_meta("papel", "renda")
			b.add_child(lbl_renda)
			d.size = Vector2(CIDADE_INTERNA - 24.0 - 102.0, 18.0)

	if tem_compra:
		# Preço em ouro é opcional: sem o campo a simulação não oferece compra e nenhum
		# botão nasce. O botão pequeno não rouba o clique da linha.
		var id_da_cidade := _cidade_id
		var comprar := _botao("Comprar %d" % preco, false)
		comprar.add_theme_font_size_override("font_size", T.TEXTO_1)
		comprar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		comprar.offset_left = -104.0
		comprar.offset_right = -8.0
		comprar.offset_top = -30.0
		comprar.offset_bottom = -5.0
		comprar.set_meta("papel", "comprar")
		comprar.pressed.connect(func() -> void:
			pedido_comprar_producao.emit(id_da_cidade, item_id))
		b.add_child(comprar)

	if not rival:
		b.pressed.connect(func(): pedido_produzir.emit(_cidade_id, item_id))
	return b


func _avisar_bloqueio(item_id: String, motivo: String) -> void:
	# O clique numa linha indisponível não vira pedido de produção: a tela diz por que não
	# dá, com a frase que a própria linha já mostra.
	var nome := String(_nomes_opcoes.get(item_id, item_id))
	avisar("%s indisponível: %s." % [nome, motivo], VERMELHO)


func _ler_fila(detalhe: Dictionary) -> Dictionary:
	# A fila pode vir como id em texto ou como dicionário com id e nome.
	var saida := {"id": "", "nome": ""}
	var fila = detalhe.get("fila", "")
	if fila is Dictionary:
		var f: Dictionary = fila
		saida.id = String(f.get("id", ""))
		saida.nome = String(f.get("nome", ""))
	elif fila is String:
		saida.id = String(fila)
	if String(saida.id) != "" and String(saida.nome) == "":
		saida.nome = _nome_da_opcao(detalhe, String(saida.id))
	if String(saida.id) != "" and String(saida.nome) == "":
		saida.nome = String(saida.id).capitalize()
	return saida


func _nome_da_opcao(detalhe: Dictionary, item_id: String) -> String:
	for bruta in detalhe.get("opcoes", []):
		if not (bruta is Dictionary):
			continue
		var op: Dictionary = bruta
		if String(op.get("id", "")) == item_id:
			return String(op.get("nome", ""))
	return ""


func _texto_turnos(restantes: int) -> String:
	if restantes <= 0:
		return "Neste turno"
	if restantes == 1:
		return "1 turno"
	return "%d turnos" % restantes


func _opcao_bloqueada(op: Dictionary) -> bool:
	return _motivo_da_opcao(op) != ""


func _motivo_da_opcao(op: Dictionary) -> String:
	# O motivo vem em "motivo"; "bloqueio" é aceito como apelido. Item marcado como
	# bloqueado sem texto ganha uma frase para nunca ficar sem explicação na tela.
	var motivo := String(op.get("motivo", "")).strip_edges()
	if motivo == "":
		motivo = String(op.get("bloqueio", "")).strip_edges()
	if motivo == "" and bool(op.get("bloqueado", false)):
		motivo = "Indisponível no momento"
	return traduzir_motivo(motivo)


func _pintar_barra(barra: Panel, cor: Color) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(2)
	barra.add_theme_stylebox_override("panel", estilo)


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
