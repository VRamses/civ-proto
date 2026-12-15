extends CanvasLayer
# Tela de carregamento: a cortina que cobre a troca de cena entre o Começar da tela de partida
# nova (T17, scripts/hud.gd) e o mapa montado pelo main. Fundo opaco da paleta, o nome do jogo,
# a linha "Preparando o mundo", a nação escolhida, a barra de progresso e uma dica curta.
#
# Por que ela existe: gerar o mapa, criar a simulação e levantar a HUD custa o suficiente para o
# quadro travar. Sem a cortina o jogador vê o mundo aparecer pela metade e não sabe se o clique
# valeu. A tela não esconde o trabalho, dá nome a ele.
#
# O que esta camada sabe: aparecer, contar progresso, mostrar uma dica e sair. Quem mede o
# progresso é o main, que chama marcar(); nada aqui conhece jogo.gd, o mapa ou a HUD.
#
# Como ligar no main.gd, nesta ordem:
#   carregamento = CarregamentoScript.new()
#   add_child(carregamento)                      # uma vez, no _setup_hud()
#   carregamento.mostrar(nome_legivel_da_nacao)  # no _comecar_partida_nova(), antes do mapa
#   await get_tree().process_frame               # deixa a cortina opaca pintar antes do trabalho pesado
#   carregamento.marcar(0.5)                     # a cada etapa pesada que terminar
#   carregamento.marcar(1.0)
#   if carregamento.pronto_para_sair():
#       carregamento.esconder()
#
# A entrada é opaca e imediata, sem fade. O mapa antigo fica atrás da cortina, e o trabalho de
# montar o mundo pode congelar o desenho por mais de um segundo: qualquer transparência na
# entrada apareceria como o mapa piscando antes da tela de carregamento. O fade é só da saída.
#
# O nó é de uso único: esconder() faz o fade de saída e chama queue_free(). Depois disso o main
# precisa criar outra instância, e a referência antiga só pode ser tocada dentro de
# is_instance_valid(). O mesmo vale quando o teto de tempo faz a tela sair sozinha.

const T := preload("res://scripts/ui/tokens.gd")
const TemaScript := preload("res://scripts/ui/tema.gd")

# Camada acima de tudo o que o jogo já usa: HUD 1, capa da partida nova 2, lista de salvamentos
# 3, cartão de inspeção 4 e tela de título 6 (scripts/main.gd e scripts/ui/*.gd). A cortina tem
# de cobrir até a transição do título, senão o nome do jogo aparece por baixo dela.
const CAMADA := 7

const TEMPO_MINIMO := 0.6
# Teto de permanência. Existe porque a tela não pode depender de alguém chamar esconder: um
# caminho de erro no main deixaria o jogador preso numa barra parada para sempre.
const TEMPO_MAXIMO := 2.4
const TEMPO_DO_FADE := 0.18

# Enquanto ninguém chama marcar(), a barra anda sozinha até aqui. 0,95 é honesto: quem sabe se o
# mapa terminou é o main, e barra cheia sem mapa seria mentira.
const TETO_DA_BARRA := 0.95
# Fração por segundo da barra automática: chega a 0,95 em cerca de 2,1 s, um pouco antes do teto
# de tempo, para a tela não passar o último trecho parada esperando o relógio.
const VELOCIDADE_DA_BARRA := 0.45

# A tela é desenhada no quadro lógico de 1600x900 do projeto (scripts/ui/escala.gd). O fundo usa
# âncora de tela cheia e o texto é centralizado por âncora horizontal, então a cortina cobre a
# janela inteira e o bloco continua no meio mesmo que a largura lógica mude.
const Y_DO_BLOCO := 352.0
const ALTURA_DO_TITULO := 40.0
const ALTURA_DO_PREPARO := 28.0
const ALTURA_DA_NACAO := 34.0
const ALTURA_DA_DICA := 22.0

const LARGURA_DA_BARRA := 520.0
const ALTURA_DA_BARRA := 6.0
const RAIO_DA_BARRA := 3
# Alfa do trilho: é a tinta clara do topo do HUD com o alfa modulado, não uma cor nova. A
# cortina é escura, e o trilho tem de aparecer sem competir com o preenchimento.
const ALFA_DO_TRILHO := 0.18

# A cortina é o fundo do jogo em alfa cheio: é uma tela de espera, não um cartão sobre o mapa.
const COR_DO_FUNDO := T.FUNDO
const TINTA := T.TINTA_DO_TOPO
const TINTA_SECUNDARIA := T.TINTA_SECUNDARIA_DO_TOPO
const TINTA_FRACA := T.TINTA_FRACA_DO_TOPO
const OURO := T.OURO_DO_TOPO

# Dicas curtas e verdadeiras do jogo de hoje, não promessas: cada uma repete uma tecla ou um
# gesto que scripts/main.gd já atende. O prefixo é somado só na hora de escrever, para
# dica_atual() devolver exatamente o texto que está na tela.
const DICAS := [
	"clique numa casa para ver o que ela rende",
	"N vira o turno e o botão Próximo turno faz o mesmo",
	"B funda cidade com o colono",
	"C abre a cidade da unidade parada nela",
	"T escolhe a pesquisa da era",
	"G liga e desliga a grade do mapa",
	"a roda do mouse dá zoom e o meio arrasta o mapa",
	"F5 grava a partida e F9 abre a lista de salvamentos",
]
const PREFIXO_DA_DICA := "Dica: "

var _raiz: Control = null
var _lbl_nacao: Label = null
var _enchimento: Panel = null
var _lbl_dica: Label = null

var _montada := false
var _saindo := false
var _marcado := false
var _alfa := 0.0
var _tempo := 0.0
var _fracao := 0.0
var _nacao := ""
var _dica := ""


func _init() -> void:
	layer = CAMADA


func _ready() -> void:
	# A camada pode ser montada antes de entrar na árvore. O tema só se aplica com a árvore de
	# pé, então esta é a segunda porta para o caso de mostrar() ter vindo primeiro.
	if _montada:
		_aplicar_tema()


# Mostra a tela com a nação recebida já opaca, no mesmo quadro da chamada. Chamar de novo com a
# tela já montada só troca o nome, e não reinicia o relógio: um clique duplo no Começar não pode
# fazer a cortina piscar. Ver acima por que a entrada não tem fade.
func mostrar(nome_da_nacao: String) -> void:
	if _saindo:
		# A tela já está indo embora e o nó será liberado: mostrar de novo não ressuscita nada.
		return
	if _montada:
		_escrever_nacao(nome_da_nacao)
		return
	_montar()
	_escrever_nacao(nome_da_nacao)
	_escolher_dica()
	_marcado = false
	_alfa = 1.0
	_tempo = 0.0
	_fracao = 0.0
	_aplicar_alfa()
	_atualizar_barra()
	set_process(true)
	print("carregamento: tela montada")


# Progresso real, de 0,0 a 1,0. Fora da faixa é preso nas pontas em vez de estourar a barra.
func marcar(fracao: float) -> void:
	if _saindo:
		return
	# A partir da primeira chamada, quem manda no progresso é o main: a barra automática para,
	# senão ela brigaria com o valor real a cada quadro.
	_marcado = true
	_fracao = clampf(fracao, 0.0, 1.0)
	_atualizar_barra()


# Verdadeiro quando o tempo mínimo passou. Não olha a barra de propósito: quem decide se o mapa
# está pronto é o main, aqui só se responde "já deu tempo". A entrada é opaca desde o primeiro
# quadro, então não há fade de entrada para esperar.
func pronto_para_sair() -> bool:
	if not _montada or _saindo:
		return false
	return _tempo >= TEMPO_MINIMO


# Fade de saída e queue_free no fim. Funciona no mesmo quadro do mostrar: o primeiro _process já
# começa a baixar o alfa, sem tween esperando nada.
func esconder() -> void:
	if not _montada:
		# Camada que nunca montou não tem o que animar: sai agora e não deixa nó órfão.
		queue_free()
		return
	if _saindo:
		return
	_saindo = true
	if not is_inside_tree():
		# Sem árvore não há _process: a saída tem de acontecer na hora, não no próximo quadro.
		_finalizar()
		return
	set_process(true)


# Durante a saída a tela já está indo embora, então não conta como visível. Quem precisa saber
# se o nó ainda existe pergunta por is_instance_valid(), não por aqui.
func esta_visivel() -> bool:
	if not _montada or _saindo:
		return false
	if _raiz == null or not is_instance_valid(_raiz):
		return false
	return _raiz.visible


func dica_atual() -> String:
	if _lbl_dica != null and is_instance_valid(_lbl_dica):
		return _lbl_dica.text
	return _dica


func fracao_atual() -> float:
	return _fracao


# Alfa do fundo da cortina. A prova de entrada confere que ele já nasce em 1,0: qualquer valor
# menor no primeiro quadro deixaria o mapa antigo aparecer atrás do trabalho pesado.
func alfa_atual() -> float:
	return _alfa


func _process(delta: float) -> void:
	if not _montada:
		set_process(false)
		return
	_tempo += delta
	if _saindo:
		_alfa = maxf(0.0, _alfa - delta / TEMPO_DO_FADE)
		_aplicar_alfa()
		if _alfa <= 0.0:
			_finalizar()
			return
	if not _marcado and _fracao < TETO_DA_BARRA:
		_fracao = minf(TETO_DA_BARRA, _fracao + VELOCIDADE_DA_BARRA * delta)
		_atualizar_barra()
	if not _saindo and _tempo >= TEMPO_MAXIMO:
		# Teto: mesmo com a barra em 1,0 e ninguém chamando esconder, a tela não fica presa.
		# A barra fecha antes da saída para a prova que lê a fração encontrar 1,0 e não 0,95.
		print("carregamento: teto de tempo atingido, saindo sozinha")
		_marcado = true
		_fracao = 1.0
		_atualizar_barra()
		esconder()


# ------------------------------------------------------------------ montagem

func _montar() -> void:
	_raiz = Control.new()
	_raiz.name = "Carregamento"
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.modulate = Color(1.0, 1.0, 1.0, 1.0)
	add_child(_raiz)

	var cortina := ColorRect.new()
	cortina.name = "Cortina"
	cortina.color = COR_DO_FUNDO
	cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# A tela não captura clique: o mouse segue atravessando para o mapa, como no cartão de
	# inspeção. Quem barra o clique é a tela de partida nova, que ainda está por cima neste
	# instante e só some depois.
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(cortina)

	var y := Y_DO_BLOCO
	var titulo := _faixa("Civ Proto", T.TEXTO_MARCA, TINTA, y, ALTURA_DO_TITULO)
	# A abertura não escreve o nome do jogo: em 04/12/2026 o texto embaixo da marca saiu, e sobrou
	# só o símbolo (scripts/ui/titulo.gd). Aqui o nome é pedido da tela, e tem função: dizer ao
	# jogador que ele ainda está no Civ Proto e não num mapa em branco.
	# A voz é a de cabeçalho de grupo do projeto: peso forte e 1 px entre letras, o mesmo
	# tratamento do título de bloco da HUD, que também não vence por tamanho.
	titulo.set_meta("papel", "grupo")
	var fonte := TemaScript.fonte_de_grupo()
	if fonte != null:
		titulo.add_theme_font_override("font", fonte)
	_raiz.add_child(titulo)

	y += ALTURA_DO_TITULO + T.ESPACO_3
	_raiz.add_child(_faixa("Preparando o mundo", T.TEXTO_4, TINTA_SECUNDARIA, y, ALTURA_DO_PREPARO))

	y += ALTURA_DO_PREPARO + T.ESPACO_1
	_lbl_nacao = _faixa("", T.TEXTO_TITULO, OURO, y, ALTURA_DA_NACAO)
	_raiz.add_child(_lbl_nacao)

	y += ALTURA_DA_NACAO + T.ESPACO_5
	_montar_barra(y)

	y += ALTURA_DA_BARRA + T.ESPACO_4
	_lbl_dica = _faixa("", T.TEXTO_2, TINTA_FRACA, y, ALTURA_DA_DICA)
	_raiz.add_child(_lbl_dica)

	_montada = true
	_aplicar_tema()


func _montar_barra(y: float) -> void:
	var trilho := Panel.new()
	trilho.name = "Barra"
	trilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trilho.add_theme_stylebox_override("panel",
			_estilo(Color(TINTA.r, TINTA.g, TINTA.b, ALFA_DO_TRILHO), RAIO_DA_BARRA))
	# Centralizado por âncora: metade da largura de cada lado do meio da tela, sem depender de a
	# largura lógica ser exatamente 1600.
	trilho.anchor_left = 0.5
	trilho.anchor_right = 0.5
	trilho.offset_left = -LARGURA_DA_BARRA * 0.5
	trilho.offset_right = LARGURA_DA_BARRA * 0.5
	trilho.offset_top = y
	trilho.offset_bottom = y + ALTURA_DA_BARRA
	_raiz.add_child(trilho)

	_enchimento = Panel.new()
	_enchimento.name = "Preenchimento"
	_enchimento.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enchimento.add_theme_stylebox_override("panel", _estilo(OURO, RAIO_DA_BARRA))
	_enchimento.position = Vector2.ZERO
	_enchimento.size = Vector2(0.0, ALTURA_DA_BARRA)
	trilho.add_child(_enchimento)


func _aplicar_tema() -> void:
	if _raiz == null or not is_instance_valid(_raiz):
		return
	if not is_inside_tree():
		return
	TemaScript.aplicar(_raiz)


func _escrever_nacao(nome_da_nacao: String) -> void:
	_nacao = nome_da_nacao.strip_edges()
	if _lbl_nacao == null or not is_instance_valid(_lbl_nacao):
		return
	# Nome vazio vira frase neutra: "Preparando o mundo" com um vazio embaixo parece defeito.
	_lbl_nacao.text = _nacao if _nacao != "" else "Sem nação escolhida"


func _escolher_dica() -> void:
	_dica = PREFIXO_DA_DICA + String(DICAS[randi() % DICAS.size()])
	if _lbl_dica != null and is_instance_valid(_lbl_dica):
		_lbl_dica.text = _dica


func _atualizar_barra() -> void:
	if _enchimento == null or not is_instance_valid(_enchimento):
		return
	# Largura arredondada: barra de 6 px com fração quebrada serrilha a borda do preenchimento.
	var largura := roundf(LARGURA_DA_BARRA * _fracao)
	_enchimento.size = Vector2(largura, ALTURA_DA_BARRA)


func _aplicar_alfa() -> void:
	if _raiz == null or not is_instance_valid(_raiz):
		return
	_raiz.modulate = Color(1.0, 1.0, 1.0, _alfa)


func _finalizar() -> void:
	print("carregamento: tela encerrada")
	_montada = false
	_saindo = false
	_raiz = null
	_lbl_nacao = null
	_enchimento = null
	_lbl_dica = null
	set_process(false)
	queue_free()


# ------------------------------------------------------------------ peças

func _faixa(texto: String, tamanho: int, cor: Color, y: float, altura: float) -> Label:
	var lbl := _rotulo(texto, tamanho, cor)
	# Âncora horizontal de tela cheia: o rótulo ocupa a largura toda e centraliza o texto, então
	# o bloco fica no meio em qualquer largura lógica.
	lbl.anchor_left = 0.0
	lbl.anchor_right = 1.0
	lbl.offset_left = 0.0
	lbl.offset_right = 0.0
	lbl.offset_top = y
	lbl.offset_bottom = y + altura
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return lbl


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var lbl := Label.new()
	lbl.text = texto
	lbl.add_theme_font_size_override("font_size", tamanho)
	lbl.add_theme_color_override("font_color", cor)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _estilo(cor: Color, raio: int) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = cor
	caixa.set_corner_radius_all(raio)
	return caixa
