extends Control
# Minimapa do canto inferior esquerdo: o mapa inteiro numa caixa fixa de 280x190, com o botão de
# próximo turno logo acima dela (hud.gd). O canto direito é do cartão único de 360 px; a pilha
# do turno e do mapa passou para a esquerda para o cartão ficar no pé da tela.
#
# Uma casa por retângulo. O mapa é hexagonal de topo pontudo (mapa.gd), mas o minimapa desenha um
# retângulo por casa: 24x18, 34x24 e 44x30 cabem inteiros na caixa, sem sobra e sem corte. A conta
# é uma partição inteira da caixa (roundi(coluna * LARGURA / largura)), então o último pixel da
# direita é exatamente o 280 e o último de baixo é o 190. A casa não é exatamente quadrada: com
# 280/190 = 1,474, ela fica no máximo 9,5 por cento mais larga que alta no mapa pequeno (24x18),
# 3,9 por cento no normal (34x24) e 0,5 por cento no grande (44x30). A largura da caixa é a mesma
# do botão de turno, por pedido do dono do projeto. A altura 190 é a proporção do mapa grande
# arredondada (280 * 30 / 44 = 190,9) e, de quebra, é a altura que cabe entre o botão de turno, que
# pousa 8 px acima, e a margem de 20 px de baixo.
#
# O que entra no desenho, nesta ordem: fundo escuro, terreno casa a casa, tinta do dono no
# território possuído, camada de custo de movimento (casa caro escurece e casa intransponível ganha
# um traço na diagonal), névoa (casa nunca vista em ardósia, casa explorada fora de visão em meio
# tom), quadrado da cidade (âmbar com a fila vazia, cinza enquanto produz), ponto nas unidades do
# jogador, moldura de 1 px e o retângulo da vista atual.
#
# O minimapa não serve só para se localizar: ele existe para decidir. Por isso entram três camadas
# de decisão, e todas têm número, medido no mapa normal (34x24, 3 px de cidade e 2 px de unidade):
#   custo de movimento  custo 1 fica no tom puro; custo 2 (floresta e colina, mapa.gd) escurece 18
#                       por cento; custo 3 ou mais escurece 34 por cento (o modelo de hoje não
#                       gera, a regra fica pronta); custo 0 escurece 55 por cento. Casa
#                       intransponível ganha ainda um traço de 1 px na diagonal, porque casa que o
#                       exército não atravessa precisa se distinguir de casa só cara: 34 e 55 por
#                       cento da mesma tinta não diriam onde o caminho acaba, e o traço é a mesma
#                       ardósia da casa nunca vista. A camada vale para casa em visão e casa
#                       explorada, e nunca pinta por cima da ardósia de casa nunca vista. A água
#                       fica fora da camada e do traço: a cor do mar já é a marca, e escurecida ela
#                       era mais escura que a névoa e listrava mais de um terço da caixa.
#   cidade ociosa       quadrado em âmbar (tokens.gd) quando a fila da cidade está vazia, e não no
#                       cinza de sempre: cidade parada é turno perdido, e é o que o jogador
#                       precisa ver sem abrir painel. Cidade produzindo continua no cinza.
#   névoa desligável    sem névoa, nenhuma casa recebe ardósia de não vista nem meio tom de
#                       explorada: o mapa inteiro desenha território como se estivesse em visão,
#                       para decidir com o mapa todo à vista. A cor das cidades, dos pontos e a
#                       moldura continuam iguais, e a regra de visibilidade das cidades fica como
#                       está (só o quadrado muda de cor).
#
# Custo: a imagem da caixa é montada só quando a assinatura muda (atualizar). A assinatura é uma
# volta barata nas fontes do desenho: semente e tamanho do mapa, cidades com as casas e a fila de
# cada uma, unidades do jogador, casas em visão, casas exploradas e o interruptor de névoa. Fora
# isso não nasce imagem nem textura nova, e versao_da_imagem() conta quantas imagens nasceram, que
# é como a alternância da névoa prova que refez o desenho.
#
# Contrato público (quem chama é a cena):
#   pedido_de_centro(posicao: Vector2)       casa clicada ou arrastada, com fração
#   configurar(jogo)                         troca a partida lida e joga fora a imagem velha
#   atualizar()                              refaz a imagem se a assinatura mudou
#   assinatura() -> String                   texto curto da assinatura em vigor
#   definir_vista(centro, largura, altura)   retângulo da câmera, em casas
#   posicao_do_mapa(ponto_local) -> Vector2  ponto da caixa (pixel) para casa com fração
#   esta_pronto() -> bool                    tem partida e mapa de tamanho válido
#   definir_sem_nevoa(ligado)                liga e desliga a névoa, refazendo a imagem
#   sem_nevoa_ligado() -> bool               estado do interruptor
#   versao_da_imagem() -> int                quantas imagens já foram montadas
#
# A cada quadro a cena chama atualizar() e, quando a câmera anda ou o zoom muda, definir_vista().
# Ao receber pedido_de_centro, converte a casa em mundo e muda o alvo do rig, sem mexer na
# distância da câmera (a conta está no relatório desta entrega).
#
# Leitura do jogo: jogo.mapa (jogo.gd), jogo.cidades (jogo.gd), jogo.unidades (jogo.gd),
# jogo.visivel_para (jogo.gd) e jogo.explorado_por (jogo.gd), que leem os dois dicionários de
# névoa do jogo. Da cidade saem a casa, o dono, as casas e a fila; do mapa saem tamanho e terreno
# (mapa.largura, mapa.altura, mapa.semente e mapa.tipo) e o custo de cada casa, em
# mapa.custo_movimento, que no modelo de hoje devolve 0, 1 ou 2.

signal pedido_de_centro(posicao: Vector2)

const LARGURA := 280.0
const ALTURA := 190.0
const BORDA := 1.0

const T := preload("res://scripts/ui/tokens.gd")
# A cor do terreno e a da névoa moram na view 3D do mapa, e é de lá que elas vêm: repetir os
# números aqui faria o minimapa divergir do mapa no dia em que alguém ajustasse um tom. hex_grid.gd
# já é lido assim por nevoa3d.gd.
const GRADE := preload("res://scripts/hex_grid.gd")
const FRONTEIRA := preload("res://scripts/fronteira3d.gd")

# A margem de 20 px é a mesma que o botão de turno usa no canto inferior direito (hud.gd).
const MARGEM_DA_TELA := 20.0

# A interface joga pelo dono 0: DONO_DA_VEZ em jogo.gd, DONO_HUMANO em main.gd. O número está
# aqui porque o main.gd não pode ser preloadado daqui (o ciclo main -> hud -> minimapa -> main), e
# visivel_para e explorado_por respondem verdadeiro para qualquer dono que não seja este
# (jogo.gd), então a pergunta tem de ser feita com o dono certo.
const DONO_HUMANO := 0

# Fundo da tela, papel e luz do cartão (tokens.gd, 66 e 67). A moldura é de papel e não de
# tinta escura: sobre o mapa escuro, 1 px de tinta na borda da caixa não apareceria, e a borda é
# justamente a linha que separa a caixa do chão atrás dela.
const FUNDO := T.CINZA_1
const PAPEL := T.CINZA_2
const QUADRADO_DA_CIDADE := T.CINZA_3
# O retangulo da vista e a tinta do topo com 42 por cento, e nao a tinta cheia: medido em
# build/minimapa.png, na tinta cheia ele fica tao claro quanto a moldura da caixa e o canto le como
# duas bordas encaixadas em vez de mapa com uma area marcada.
const CONTORNO_DA_VISTA := Color(T.TINTA_DO_TOPO.r, T.TINTA_DO_TOPO.g, T.TINTA_DO_TOPO.b, 0.42)

# A água não está em GRADE.CORES: hex_grid.gd sorteia um tom entre dois para ela. Aqui vai o
# tom do meio, o mesmo da costa clara, para o mar do minimapa não piscar de casa em casa.
const COR_DA_AGUA := Color(0.135, 0.23, 0.31)
# O tipo da água é a palavra acentuada, como está em TIPOS de mapa.gd. Comparar com "agua" sem
# acento nunca casa: a primeira versão da camada de custo saiu com o mar escurecido e listrado por
# causa disso, medido em build/vila_final.png contra build/vila_limpa.png.
const TIPO_DA_AGUA := "água"
# A nevoa da view 3D e quase preta de proposito (nevoa3d.gd), porque no mapa 3D ela esconde o
# terreno e so a borda entrega o limite. Numa caixa de 280x190 o preto devolve um retangulo
# ilegivel no turno 1, medido em build/minimapa.png: a casa nunca vista usa um ardosia que mostra o
# recorte do mapa sem entregar bioma, e a casa explorada fora de visao fica em 0,78 do proprio tom,
# mais clara que os 0,62 da view 3D, que sobre o fundo escuro do cartao somem.
const COR_NAO_VISTA := Color(0.145, 0.16, 0.185)
const TINTA_DA_MEMORIA := 0.78
# Camada de custo de movimento, lida de mapa.custo_movimento(casa): 1 em campo aberto, 2 em
# floresta e colina, 0 em água, montanha e casa fora do mapa. O degrau de 18 por cento separa
# floresta e colina de campo aberto sem apagar o bioma; 34 por cento é o custo 3 ou mais, que o
# modelo de hoje não gera mas a regra aceita; 55 por cento é a casa que o exército não atravessa,
# escura o bastante para ler como barreira e ainda deixar o tom por baixo. Os degraus são
# decrescentes e nenhum chega a 100 por cento de propósito: casa bloqueada em preto viraria a
# mesma ardósia da névoa, e o traço da diagonal é que diz o motivo. A água não passa por aqui: ela
# usa CUSTO_LEVE em _cor_da_casa, porque o mar já é a própria barreira.
const CUSTO_LEVE := 1
const ESCURECE_PESADO := 0.18
const ESCURECE_MUITO := 0.34
const ESCURECE_BLOQUEADO := 0.55
# Quanto da cor do dono entra por cima do terreno. Em 0,45 a casa continua lendo o bioma e o
# território lê de quem é; a paleta clara de fronteira3d.gd foi escolhida para o terreno que este
# minimapa desenha, porque a paleta escura de main.gd é a das peças e sumiria na floresta.
const TINTA_DO_DONO := 0.45
# Lado do marcador em fração do passo da casa, arredondado para pixel inteiro: 3 px de cidade e
# 2 px de unidade no mapa normal (34x24), que é o tamanho em que a partida é jogada.
const LADO_DA_CIDADE := 0.55
const LADO_DA_UNIDADE := 0.35

# Dois acumuladores de 32 bits no estilo FNV-1a. Todo produto é mascarado antes de crescer: o passo
# 16777619 vezes um valor de 32 bits fica abaixo de 2^56, com folga no int de 64 bits do GDScript.
const HASH_MASCARA := 0xFFFFFFFF
const HASH_PASSO := 16777619
const HASH_A0 := 2166136261
const HASH_B0 := 16777619

var _jogo: Variant = null
var _largura := 0                     # casas na horizontal
var _altura := 0                      # casas na vertical
var _passo_x := 1.0                   # pixels por casa na horizontal
var _passo_y := 1.0                   # pixels por casa na vertical
var _assinatura := ""
var _textura: ImageTexture = null
var _vista_centro := Vector2.ZERO     # em casas, com fração
var _vista_largura := 0.0             # em casas
var _vista_altura := 0.0              # em casas
var _tem_vista := false
var _arrastando := false
var _sem_nevoa := false             # interruptor de depuração e de decisão
var _versao_da_imagem := 0          # quantas imagens já nasceram
var _hash_a := 0
var _hash_b := 0


func _ready() -> void:
	# A caixa é fixa e ela mesma se põe no canto: quem instancia não precisa saber dos números. Os
	# deslocamentos são negativos a partir do canto inferior direito, como no botão de turno.
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = MARGEM_DA_TELA
	offset_top = -(MARGEM_DA_TELA + ALTURA)
	offset_right = MARGEM_DA_TELA + LARGURA
	offset_bottom = -MARGEM_DA_TELA
	# O ponteiro para aqui: clicar e arrastar no minimapa move a câmera, não seleciona casa no mapa
	# que está atrás dele. Sem foco de teclado, porque o minimapa não tem nada a digitar.
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	# Guarda de desenho: o minimapa desenha nas constantes, e nada deve escapar da caixa.
	clip_contents = true
	queue_redraw()


# ------------------------------------------------------------------ contrato público

func configurar(j: Variant) -> void:
	# Troca a partida que o minimapa lê e joga fora a imagem velha. Chamar com a mesma partida é
	# barato, e chamar com null limpa a caixa (fim de partida, volta ao menu).
	_jogo = j
	_assinatura = ""
	_textura = null
	_ler_do_mapa()
	queue_redraw()


func atualizar() -> void:
	# Uma volta nas fontes baratas e, só quando o texto da assinatura muda, a imagem inteira. Fora
	# isso não toca em imagem nem em redraw, então pode ser chamada a cada quadro.
	if _jogo == null:
		return
	_ler_do_mapa()
	if not esta_pronto():
		return
	var nova := assinatura()
	if nova == _assinatura and _textura != null:
		return
	_assinatura = nova
	_montar_imagem()
	queue_redraw()


func assinatura() -> String:
	# Chave de cache, não prova de integridade: dois acumuladores de 32 bits viram um texto curto.
	# Entra tudo que muda o desenho, na ordem: terreno, donos, fila das cidades, unidades do jogador,
	# névoa e o interruptor de névoa.
	if _jogo == null:
		return "sem-jogo"
	if not esta_pronto():
		return "sem-mapa"
	_hash_a = HASH_A0
	_hash_b = HASH_B0
	var mapa: Variant = _jogo.mapa
	# O terreno nasce inteiro de mapa.gerar(semente, largura, altura) (mapa.gd) e não muda
	# durante a partida, então a semente e o tamanho respondem por todas as casas de terreno sem
	# varrer casa por casa. Se o jogo ganhar terreno editável, esta linha precisa do que mudou.
	_digitar(int(mapa.semente))
	_digitar(_largura)
	_digitar(_altura)
	# O interruptor de névoa entra com dois marcadores próprios, 5 e 6, e não com 0 ou 1: 0 e 1 já
	# são custo de casa e contagem na mesma digital, e um marcador que se confunde com dado some
	# quando outro valor cresce ao lado.
	_digitar(5 if _sem_nevoa else 6)
	# Donos: mesma ideia da digital de posses de main.gd (id, dono, número de casas e soma das
	# coordenadas). Casa que troca de lado com o total empatado muda a soma.
	var cidades: Array = _jogo.cidades
	for bruta_cidade in cidades:
		var cidade: Dictionary = bruta_cidade
		var casas: Array = cidade.get("tiles", [])
		var soma := 0
		for bruta_casa in casas:
			if bruta_casa is Vector2i:
				var casa_da_cidade: Vector2i = bruta_casa
				soma += casa_da_cidade.x * 131 + casa_da_cidade.y
		_digitar(1)
		_digitar(int(cidade.get("id", -1)))
		_digitar(int(cidade.get("dono", -1)))
		_digitar(casas.size())
		_digitar(soma)
		# A fila decide a cor do quadrado da cidade (âmbar vazia, cinza produzindo), então ela entra
		# na assinatura: sem isto, escolher a produção não refaria a imagem e a cidade continuaria
		# âmbar até outra coisa mudar. Vão o tamanho e o hash do texto, porque _digitar só recebe
		# inteiro e o tamanho sozinho não separa duas filas do mesmo comprimento.
		var fila := String(cidade.get("fila", ""))
		_digitar(fila.length())
		_digitar(fila.hash())
	# Unidades do jogador: só elas aparecem no minimapa, então só elas entram na assinatura.
	var unidades: Array = _jogo.unidades
	for bruta_unidade in unidades:
		var unidade: Dictionary = bruta_unidade
		if int(unidade.get("dono", -1)) != DONO_HUMANO:
			continue
		var casa_da_unidade: Vector2i = unidade.get("tile", Vector2i(-1, -1))
		_digitar(2)
		_digitar(int(unidade.get("id", -1)))
		_digitar(casa_da_unidade.x * 131 + casa_da_unidade.y)
	# Névoa: casa em visão e casa explorada. O conjunto é lido direto do dicionário do jogo
	# (jogo.gd e 192) porque a ordem de inserção é estável para o mesmo conteúdo, e casa que
	# entra ou sai muda a assinatura mesmo com a contagem empatada.
	var em_visao: Dictionary = _jogo.visivel_do_jogador
	for chave in em_visao:
		if chave is Vector2i:
			var visivel: Vector2i = chave
			_digitar(3)
			_digitar(visivel.x * 131 + visivel.y)
	var exploradas: Dictionary = _jogo.explorado_do_jogador
	for chave in exploradas:
		if chave is Vector2i:
			var explorada: Vector2i = chave
			_digitar(4)
			_digitar(explorada.x * 131 + explorada.y)
	return "%dx%d:%08x%08x" % [_largura, _altura, _hash_a, _hash_b]


func definir_vista(centro: Vector2, largura_em_casas: float, altura_em_casas: float) -> void:
	# O retângulo da câmera chega em casas, com fração, no mesmo espaço de posicao_do_mapa. Só
	# redesenha quando algum número muda: câmera parada não gasta desenho.
	var nova_largura := maxf(0.0, largura_em_casas)
	var nova_altura := maxf(0.0, altura_em_casas)
	var parada := _tem_vista and centro.is_equal_approx(_vista_centro) \
		and is_equal_approx(nova_largura, _vista_largura) \
		and is_equal_approx(nova_altura, _vista_altura)
	if parada:
		return
	_vista_centro = centro
	_vista_largura = nova_largura
	_vista_altura = nova_altura
	_tem_vista = nova_largura > 0.0 and nova_altura > 0.0
	queue_redraw()


func posicao_do_mapa(ponto_local: Vector2) -> Vector2:
	# Ponto dentro da caixa, em pixel, para casa do mapa com fração. A borda direita e a de baixo
	# caem em exatamente largura e altura casas; quem recebe o pedido limita o alvo à moldura do
	# mapa de qualquer forma (camera_rig.gd).
	if not esta_pronto():
		return Vector2.ZERO
	var x := clampf(ponto_local.x, 0.0, LARGURA) / _passo_x
	var y := clampf(ponto_local.y, 0.0, ALTURA) / _passo_y
	return Vector2(x, y)


func esta_pronto() -> bool:
	# Pronto é ter partida e mapa de tamanho válido. A textura pode ainda não existir: antes do
	# primeiro atualizar o desenho sai com o fundo e a moldura, sem quebrar.
	return _jogo != null and _largura > 0 and _altura > 0


func definir_sem_nevoa(ligado: bool) -> void:
	# Ligar e desligar a névoa olhando o mapa todo à vista. A assinatura é jogada fora na troca, e
	# não só deixada diferente, para a próxima atualização montar a imagem sem depender de o hash
	# ter caído em outro valor: a troca é a intenção, e a imagem velha já não serve.
	if _sem_nevoa == ligado:
		return
	_sem_nevoa = ligado
	_assinatura = ""
	queue_redraw()


func sem_nevoa_ligado() -> bool:
	return _sem_nevoa


func versao_da_imagem() -> int:
	# Sobe a cada imagem montada. É a prova de que a alternância da névoa refez o desenho: o
	# número muda mesmo quando a assinatura nova por acaso volta a bater com uma assinatura antiga.
	return _versao_da_imagem


# ------------------------------------------------------------------ camadas de decisão

static func tinta_do_custo(tom: Color, custo: int) -> Color:
	# Função pura e estática: recebe o tom e o custo lidos de fora, não pergunta nada ao jogo, para
	# a suíte headless poder provar os quatro degraus sem montar partida. A ordem dos testes importa:
	# custo 0 é menor que CUSTO_LEVE, então a casa bloqueada é a primeira a sair, senão ela voltaria
	# como campo aberto.
	if custo <= 0:
		return tom.darkened(ESCURECE_BLOQUEADO)
	if custo <= CUSTO_LEVE:
		return tom
	if custo == 2:
		return tom.darkened(ESCURECE_PESADO)
	return tom.darkened(ESCURECE_MUITO)


static func casa_intransponivel(custo: int) -> bool:
	# A mesma pergunta do desenho, separada para a suíte provar a marca da diagonal sem varrer
	# pixel. Verdadeiro só em custo 0, que é água, montanha e casa fora do mapa.
	return custo <= 0


static func cidade_ociosa(cidade: Dictionary) -> bool:
	# A fila mora em cidade["fila"] e é texto (jogo.gd): vazia quer dizer cidade sem produção
	# escolhida. Campo ausente conta como vazio, que é o estado da cidade recém-fundada.
	return String(cidade.get("fila", "")) == ""


# ------------------------------------------------------------------ entrada

func _gui_input(evento: InputEvent) -> void:
	# Clique e arrasto pedem o centro. O Godot continua entregando o movimento ao controle que
	# recebeu o clique, então o arrasto funciona mesmo quando o ponteiro sai da caixa.
	var botao := evento as InputEventMouseButton
	if botao != null and botao.button_index == MOUSE_BUTTON_LEFT:
		if botao.pressed:
			_arrastando = true
			_pedir_centro(botao.position)
		else:
			_arrastando = false
		accept_event()
		return
	var movimento := evento as InputEventMouseMotion
	if movimento != null and _arrastando:
		_pedir_centro(movimento.position)
		accept_event()


func _pedir_centro(ponto_local: Vector2) -> void:
	if not esta_pronto():
		return
	pedido_de_centro.emit(posicao_do_mapa(ponto_local))


# ------------------------------------------------------------------ leitura do jogo

func _ler_do_mapa() -> void:
	# Tamanho e passo saem do modelo, e não de uma cópia guardada na interface: mapa.largura e
	# mapa.altura (mapa.gd e 37) são a verdade, e o jogo tem três tamanhos (jogo.gd).
	_largura = 0
	_altura = 0
	_passo_x = 1.0
	_passo_y = 1.0
	if _jogo == null:
		return
	var mapa: Variant = _jogo.mapa
	if mapa == null:
		return
	_largura = int(mapa.largura)
	_altura = int(mapa.altura)
	if _largura <= 0 or _altura <= 0:
		_largura = 0
		_altura = 0
		return
	_passo_x = LARGURA / float(_largura)
	_passo_y = ALTURA / float(_altura)


func _posses_do_jogo() -> Dictionary:
	# Casa para dono, numa passada só sobre as cidades. A regra é a de jogo.gd (dono_do_tile),
	# mas aquela função varre as cidades a cada casa, o que daria centenas de milhares de
	# comparações por imagem; aqui a varredura é uma vez, e o dono da casa é o mesmo.
	var posses := {}
	var cidades: Array = _jogo.cidades
	for bruta_cidade in cidades:
		var cidade: Dictionary = bruta_cidade
		var dono := int(cidade.get("dono", -1))
		if dono < 0:
			continue
		for bruta_casa in cidade.get("tiles", []):
			if bruta_casa is Vector2i:
				posses[bruta_casa] = dono
	return posses


func _cor_do_dono(dono: int) -> Color:
	# A paleta é a da faixa de fronteira (fronteira3d.gd), a mesma que o jogador vê no mapa
	# delimitando território. Dono fora da paleta cai no cinza neutro dela.
	var paleta: Array = FRONTEIRA.CORES_DONO
	if paleta.is_empty():
		return FRONTEIRA.COR_NEUTRA
	var cor: Color = paleta[clampi(dono, 0, paleta.size() - 1)]
	return cor


# ------------------------------------------------------------------ imagem da caixa

func _montar_imagem() -> void:
	# Uma imagem do tamanho da caixa, repintada casa a casa. A partição é inteira: a fronteira de
	# cada casa é roundi(coluna * LARGURA / largura), então a última coluna fecha em 280 e a última
	# linha em 190, sem pixel órfão e sem casa cortada.
	var largura_px := roundi(LARGURA)
	var altura_px := roundi(ALTURA)
	var imagem := Image.create(largura_px, altura_px, false, Image.FORMAT_RGBA8)
	imagem.fill(FUNDO)
	var posses := _posses_do_jogo()
	for linha in range(_altura):
		var y0 := roundi(float(linha) * ALTURA / float(_altura))
		var y1 := roundi(float(linha + 1) * ALTURA / float(_altura))
		for coluna in range(_largura):
			var x0 := roundi(float(coluna) * LARGURA / float(_largura))
			var x1 := roundi(float(coluna + 1) * LARGURA / float(_largura))
			var casa := Vector2i(coluna, linha)
			var dono := int(posses.get(casa, -1))
			var custo := int(_jogo.mapa.custo_movimento(casa))
			var celula := Rect2i(x0, y0, x1 - x0, y1 - y0)
			imagem.fill_rect(celula, _cor_da_casa(casa, dono, custo))
			# Casa que o exército não atravessa ganha um traço de 1 px na diagonal, na ardósia da
			# casa nunca vista: escurecida 55 por cento ela ainda lê como terreno caro, e o traço é
			# o que diz que ali não se passa. Só nas casas em que a camada de custo vale, porque em
			# casa nunca vista o traço entregaria uma barreira que o jogador não descobriu.
			# A água fica de fora: ela já é a única casa com a cor do mar, e o traço no mar inteiro
			# virou listra em mais de um terço da caixa, medido em build/canto_vila_limpa.png. O
			# traço existe para a barreira que a cor sozinha não entrega, que é a montanha.
			var agua := String(_jogo.mapa.tipo(casa)) == TIPO_DA_AGUA
			if casa_intransponivel(custo) and not agua and _casa_com_custo(casa):
				_traco_da_barreira(imagem, celula)
	_textura = ImageTexture.create_from_image(imagem)
	_versao_da_imagem += 1


func _casa_com_custo(casa: Vector2i) -> bool:
	# Onde a camada de custo pode pintar: casa em visão, casa explorada e qualquer casa com a névoa
	# desligada. Casa nunca vista fica de fora em qualquer modo, porque ali não há território
	# desenhado, só a ardósia.
	if _sem_nevoa:
		return true
	if bool(_jogo.visivel_para(DONO_HUMANO, casa)):
		return true
	return bool(_jogo.explorado_por(DONO_HUMANO, casa))


func _traco_da_barreira(imagem: Image, celula: Rect2i) -> void:
	# Traço de 1 px na diagonal da casa, do canto superior esquerdo ao inferior direito. O número de
	# passos é o maior lado da célula e cada passo anda a fração certa nos dois eixos: numa célula de
	# 9x8 saem 9 pixels ligados, sem buraco visível. A célula tem no máximo 20x16 no mapa grande.
	var passos := maxi(celula.size.x, celula.size.y)
	if passos <= 0:
		return
	for passo in range(passos):
		var px := celula.position.x + int(float(passo) * celula.size.x / float(passos))
		var py := celula.position.y + int(float(passo) * celula.size.y / float(passos))
		imagem.set_pixel(
			clampi(px, 0, imagem.get_width() - 1),
			clampi(py, 0, imagem.get_height() - 1),
			COR_NAO_VISTA)


func _cor_da_casa(casa: Vector2i, dono: int, custo: int) -> Color:
	# Terreno, dono, custo e névoa na mesma cor final: a imagem nasce pronta e o desenho não pinta a
	# casa de novo por cima. A água é o único bioma que não está em GRADE.CORES (hex_grid.gd).
	var tipo := String(_jogo.mapa.tipo(casa))
	var cor: Color = GRADE.CORES.get(tipo, COR_DA_AGUA)
	if dono >= 0:
		cor = cor.lerp(_cor_do_dono(dono), TINTA_DO_DONO)
	# A água não recebe a tinta de custo: a cor do mar já é a marca da barreira, e escurecida 55 por
	# cento ela saía em 15,26,35, mais escura que a ardósia da casa nunca vista, que é o contrário
	# do que o mapa precisa dizer. Só a névoa escurece a água.
	var custo_da_tinta := CUSTO_LEVE if tipo == TIPO_DA_AGUA else custo
	# Custo antes da névoa, para a memória continuar escurecendo o que já era conhecido. Névoa na
	# mesma regra da view 3D (nevoa3d.gd), com tom próprio: memória escurece e casa nunca vista fica
	# coberta pela ardósia do minimapa, sem custo nenhum por cima.
	if _sem_nevoa:
		cor = tinta_do_custo(cor, custo_da_tinta)
	elif bool(_jogo.visivel_para(DONO_HUMANO, casa)):
		cor = tinta_do_custo(cor, custo_da_tinta)
	elif bool(_jogo.explorado_por(DONO_HUMANO, casa)):
		cor = tinta_do_custo(cor, custo_da_tinta) * TINTA_DA_MEMORIA
	else:
		cor = COR_NAO_VISTA
	cor.a = 1.0
	return cor


func _digitar(valor: int) -> void:
	# Um número entra nos dois acumuladores com misturas diferentes, para duas trocas de casa que se
	# cancelam no primeiro não se cancelarem no segundo.
	var v := valor & HASH_MASCARA
	_hash_a = ((_hash_a ^ v) * HASH_PASSO) & HASH_MASCARA
	_hash_b = ((_hash_b ^ ((v * 31 + 7) & HASH_MASCARA)) * HASH_PASSO) & HASH_MASCARA


# ------------------------------------------------------------------ desenho

func _draw() -> void:
	var caixa := Rect2(Vector2.ZERO, Vector2(LARGURA, ALTURA))
	draw_rect(caixa, FUNDO)
	if _textura != null:
		draw_texture_rect(_textura, caixa, false)
	if esta_pronto():
		_desenhar_cidades()
		_desenhar_unidades()
	if _tem_vista:
		_desenhar_vista()
	# Moldura por último: a borda é a linha que separa a caixa do mapa, e nada desenha por cima dela.
	_desenhar_moldura(caixa, PAPEL)


func _pixel_da_casa(casa: Vector2i) -> Vector2:
	# Centro da casa em pixel, o mesmo centro que a partição da imagem usou.
	return Vector2((float(casa.x) + 0.5) * _passo_x, (float(casa.y) + 0.5) * _passo_y)


func _desenhar_cidades() -> void:
	var lado := maxf(2.0, clampf(roundf(minf(_passo_x, _passo_y) * LADO_DA_CIDADE), 2.0, 6.0))
	var cidades: Array = _jogo.cidades
	for bruta_cidade in cidades:
		var cidade: Dictionary = bruta_cidade
		var casa: Vector2i = cidade.get("tile", Vector2i(-1, -1))
		# Cidade em casa nunca vista não aparece: o minimapa respeita a mesma névoa do mapa, senão
		# ele entregaria a posição de uma cidade que o jogador ainda não descobriu. Cidade já
		# explorada continua no mapa como memória, mesmo fora de visão agora.
		if not bool(_jogo.explorado_por(DONO_HUMANO, casa)):
			continue
		var canto := (_pixel_da_casa(casa) - Vector2(lado, lado) * 0.5).round()
		# Cidade com a fila vazia pinta em âmbar e cidade produzindo no cinza de sempre: parada é
		# turno perdido, e o quadrado é o aviso que o jogador vê sem abrir o painel. A fila vem como
		# texto em cidade["fila"] (jogo.gd), e quem responde é cidade_ociosa.
		var cor_do_quadrado: Color = T.AMBAR if cidade_ociosa(cidade) else QUADRADO_DA_CIDADE
		draw_rect(Rect2(canto, Vector2(lado, lado)), cor_do_quadrado)


func _desenhar_unidades() -> void:
	var lado := maxf(1.0, clampf(roundf(minf(_passo_x, _passo_y) * LADO_DA_UNIDADE), 1.0, 3.0))
	var cor := _cor_do_dono(DONO_HUMANO)
	var unidades: Array = _jogo.unidades
	for bruta_unidade in unidades:
		var unidade: Dictionary = bruta_unidade
		# Só as peças do jogador, como manda o contrato. A peça do jogador está sempre em casa em
		# visão por regra de visão, então não há névoa a filtrar aqui.
		if int(unidade.get("dono", -1)) != DONO_HUMANO:
			continue
		var casa: Vector2i = unidade.get("tile", Vector2i(-1, -1))
		if not bool(_jogo.mapa.existe(casa)):
			continue
		var canto := (_pixel_da_casa(casa) - Vector2(lado, lado) * 0.5).round()
		draw_rect(Rect2(canto, Vector2(lado, lado)), cor)


func _desenhar_vista() -> void:
	# O retângulo da vista em pixel, limitado ao interior da moldura: com o mapa todo em tela ele
	# encosta na borda em vez de sair por cima dela.
	var metade := Vector2(_vista_largura, _vista_altura) * 0.5
	var canto := Vector2(
		(_vista_centro.x - metade.x) * _passo_x,
		(_vista_centro.y - metade.y) * _passo_y)
	var tamanho := Vector2(_vista_largura * _passo_x, _vista_altura * _passo_y)
	var dentro := Rect2(BORDA, BORDA, LARGURA - BORDA * 2.0, ALTURA - BORDA * 2.0)
	var vista := Rect2(canto, tamanho).intersection(dentro)
	if vista.size.x < BORDA or vista.size.y < BORDA:
		return
	_desenhar_moldura(vista, CONTORNO_DA_VISTA)


func _desenhar_moldura(area: Rect2, cor: Color) -> void:
	# Contorno de 1 px em quatro retângulos cheios, e não em traço centrado: o traço cairia meio
	# pixel para fora da área e sairia borrado ou cortado, justamente na borda da caixa.
	draw_rect(Rect2(area.position, Vector2(area.size.x, BORDA)), cor)
	draw_rect(Rect2(Vector2(area.position.x, area.end.y - BORDA), Vector2(area.size.x, BORDA)), cor)
	draw_rect(Rect2(area.position, Vector2(BORDA, area.size.y)), cor)
	draw_rect(Rect2(Vector2(area.end.x - BORDA, area.position.y), Vector2(BORDA, area.size.y)), cor)
