extends Control

# Tela de Configurações: três colunas (Som, Tela, Gráficos), uma linha por ajuste, o valor no
# meio de dois botões. A tabela de ajustes mora em `config.gd`; esta tela só desenha o que está
# lá e avisa o main quando alguém muda, porque quem aplica no AudioServer, na janela e no
# viewport é o main.
#
# Por que não usar CheckButton, OptionButton nem HSlider do motor: os três chegam com desenho
# do tema padrão, canto arredondado grande e a fonte do sistema, e o jogo inteiro é papel
# impresso. Aqui a escolha é um valor escrito entre dois botões pequenos, que lê como a coluna
# de um formulário e cabe em 176 px.
#
# A geometria é fixa na base 1600x900 e a tela é ancorada no centro: quem muda a resolução
# ganha a mesma caixa no meio, com o papel em volta.

signal alterado(chave: String, valor: Variant)
signal pedido_fechar

const T := preload("res://scripts/ui/tokens.gd")
const TEMA := preload("res://scripts/ui/tema.gd")
const CFG := preload("res://scripts/ui/config.gd")

const LARGURA_DO_CARTAO := 1092.0
const ALTURA_DO_CARTAO := 396.0
const MARGEM := T.MARGEM_DIALOGO
const LARGURA_DA_COLUNA := 324.0
const PASSO_DA_COLUNA := 360.0
const TOPO_DAS_COLUNAS := 92.0
const ALTURA_DA_LINHA := 46.0
const PRIMEIRA_LINHA := 132.0
# Cluster de cada linha: [−] valor [+]. A largura do valor saiu da medida da fonte do tema:
# "2560 × 1440" em 14 px pede 85 px, e com 8 px de margem de cada lado cabe em 104.
const LARGURA_DO_CLUSTER := 176.0
const LADO_DO_BOTAO := 28.0
# Altura minima do alvo de clique: a suite de acessibilidade recusa qualquer botao abaixo de
# 32 px de altura, e o passo e o valor sao os alvos mais apertados da tela.
const ALTURA_DO_BOTAO := 32.0
const LARGURA_DO_VALOR := 112.0
const VAO_DO_CLUSTER := 4.0
const ALTURA_DO_RODAPE := 36.0

var config = null

var _carta: Panel
var _valor_por_chave := {}
var _botao_do_valor := {}
var _rotulo_por_chave := {}
var _resumo: Label
var _btn_voltar: Button
var _btn_padroes: Button
var _botoes: Array[Button] = []
var _construida := false


func _ready() -> void:
	# A tela cobre a partida inteira: sem isso um clique no mapa atravessaria o papel.
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


# Chamado pelo dono depois de definir `config` e depois de entrar na árvore, porque o tema
# tipográfico só se aplica a nó que está na árvore.
func montar() -> void:
	if _construida:
		return
	_construida = true
	var cortina := ColorRect.new()
	cortina.color = Color(T.FUNDO.r, T.FUNDO.g, T.FUNDO.b, T.CORTINA_DA_TELA)
	cortina.set_anchors_preset(Control.PRESET_FULL_RECT)
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cortina)

	_carta = Panel.new()
	_carta.position = Vector2(
		roundf((1600.0 - LARGURA_DO_CARTAO) * 0.5),
		roundf((900.0 - ALTURA_DO_CARTAO) * 0.5))
	_carta.size = Vector2(LARGURA_DO_CARTAO, ALTURA_DO_CARTAO)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = T.CARTAO
	estilo.border_color = T.BORDA_FORTE
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(T.RAIO_DIALOGO)
	estilo.shadow_color = Color(0.0, 0.0, 0.0, 0.18)
	estilo.shadow_size = T.SOMBRA_DA_TELA
	estilo.shadow_offset = Vector2(0.0, 2.0)
	_carta.add_theme_stylebox_override("panel", estilo)
	_carta.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_carta)

	_centralizar()

	var titulo := _rotulo("Configurações", T.TEXTO_TITULO, T.TEXTO)
	titulo.position = Vector2(MARGEM, 18.0)
	_carta.add_child(titulo)

	var linha := _rotulo(
		"Vale na hora e fica salvo para a próxima abertura.", T.TEXTO_1, T.FRACO)
	linha.position = Vector2(MARGEM, 58.0)
	_carta.add_child(linha)

	for indice in range(CFG.GRUPOS.size()):
		_montar_coluna(String(CFG.GRUPOS[indice]), MARGEM + float(indice) * PASSO_DA_COLUNA)

	# Rodapé: o resumo do que está fora do padrão à esquerda, as duas ações à direita. O resumo
	# é o que evita o jogador ter que abrir dez linhas para saber se o jogo está como ele deixou.
	_resumo = _rotulo("", T.TEXTO_1, T.FRACO)
	_resumo.position = Vector2(MARGEM, ALTURA_DO_CARTAO - MARGEM - 26.0)
	_carta.add_child(_resumo)

	_btn_padroes = _botao("Restaurar padrões", false)
	_btn_padroes.position = Vector2(
		LARGURA_DO_CARTAO - MARGEM - 160.0 - T.ESPACO_3 - 190.0,
		ALTURA_DO_CARTAO - MARGEM - ALTURA_DO_RODAPE)
	_btn_padroes.size = Vector2(190.0, ALTURA_DO_RODAPE)
	_btn_padroes.pressed.connect(restaurar_padroes)
	_carta.add_child(_btn_padroes)

	_btn_voltar = _botao("Voltar", true)
	_btn_voltar.position = Vector2(
		LARGURA_DO_CARTAO - MARGEM - 160.0,
		ALTURA_DO_CARTAO - MARGEM - ALTURA_DO_RODAPE)
	_btn_voltar.size = Vector2(160.0, ALTURA_DO_RODAPE)
	_btn_voltar.pressed.connect(fechar)
	_carta.add_child(_btn_voltar)

	_botoes.append(_btn_padroes)
	_botoes.append(_btn_voltar)
	_ligar_focos()
	atualizar()
	TEMA.aplicar(self)


func _centralizar() -> void:
	# A carta nasce no meio da tela de verdade, e nao no meio de um pai que pode ainda nao ter
	# tamanho: ancorar em 0,5 sem o pai medido jogava a carta para fora da tela (medido em
	# -546,-235 na prova de limites). O tamanho vem do proprio Control e, se ele ainda for
	# zero, do viewport, que no jogo e a janela.
	var base := size
	if base.x < LARGURA_DO_CARTAO or base.y < ALTURA_DO_CARTAO:
		base = get_viewport_rect().size
	_carta.position = Vector2(
		roundf((base.x - LARGURA_DO_CARTAO) * 0.5),
		roundf((base.y - ALTURA_DO_CARTAO) * 0.5))


func _montar_coluna(grupo: String, x: float) -> void:
	var cabecalho := _rotulo(grupo.to_upper(), T.TEXTO_CORPO, T.TEXTO_SECUNDARIO)
	cabecalho.position = Vector2(x, TOPO_DAS_COLUNAS)
	cabecalho.size = Vector2(LARGURA_DA_COLUNA, 22.0)
	# Fonte de grupo com 1 px entre letras, na mesma medida do título de bloco da lista de
	# produção (TEXTO_CORPO, 17 px): o mesmo cromo não pode ter dois tamanhos em duas telas, senão
	# o jogador aprende duas gramáticas para a mesma função. O respiro de baixo cresceu de 22 para
	# 24 para a tinta maior não encostar no fio.
	cabecalho.set_meta("papel", "grupo")
	_carta.add_child(cabecalho)

	var regua := Panel.new()
	regua.position = Vector2(x, TOPO_DAS_COLUNAS + 24.0)
	regua.size = Vector2(LARGURA_DA_COLUNA, T.SEPARADOR_DE_GRUPO)
	var tinta := StyleBoxFlat.new()
	tinta.bg_color = T.BORDA
	regua.add_theme_stylebox_override("panel", tinta)
	regua.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carta.add_child(regua)

	var y := PRIMEIRA_LINHA
	for chave in CFG.chaves_do_grupo(grupo):
		_montar_linha(str(chave), x, y)
		y += ALTURA_DA_LINHA


func _montar_linha(chave: String, x: float, y: float) -> void:
	var ajuste := CFG.ajuste(chave)
	var rotulo := _rotulo(String(ajuste["rotulo"]), T.TEXTO_2, T.TEXTO)
	rotulo.position = Vector2(x, y + 7.0)
	rotulo.size = Vector2(LARGURA_DA_COLUNA - LARGURA_DO_CLUSTER - T.ESPACO_2, 18.0)
	_carta.add_child(rotulo)
	_rotulo_por_chave[chave] = rotulo

	var cluster_x := x + LARGURA_DA_COLUNA - LARGURA_DO_CLUSTER
	var menos := _botao_do_passo("−", chave, -1)
	menos.position = Vector2(cluster_x, y)
	menos.size = Vector2(LADO_DO_BOTAO, ALTURA_DO_BOTAO)
	_carta.add_child(menos)

	var valor := _campo()
	valor.position = Vector2(cluster_x + LADO_DO_BOTAO + VAO_DO_CLUSTER, y)
	valor.size = Vector2(LARGURA_DO_VALOR, ALTURA_DO_BOTAO)
	valor.pressed.connect(func() -> void: passo(chave, 1))
	_carta.add_child(valor)
	_valor_por_chave[chave] = valor
	_botao_do_valor[chave] = valor

	var mais := _botao_do_passo("+", chave, 1)
	mais.position = Vector2(
		cluster_x + LADO_DO_BOTAO + VAO_DO_CLUSTER + LARGURA_DO_VALOR + VAO_DO_CLUSTER, y)
	mais.size = Vector2(LADO_DO_BOTAO, ALTURA_DO_BOTAO)
	_carta.add_child(mais)


func _botao_do_passo(texto: String, chave: String, direcao: int) -> Button:
	var botao := _botao(texto, false)
	# O glifo do passo em 17 px: com 13 ele lê como hífen, e o alvo de 26 px de largura
	# aguenta o sinal maior sem apertar o valor no meio.
	botao.add_theme_font_size_override("font_size", T.TEXTO_3)
	botao.pressed.connect(func() -> void: passo(chave, direcao))
	return botao


# ------------------------------------------------------------------ estado


func texto_de(chave: String) -> String:
	var rotulo: Button = _valor_por_chave.get(chave, null)
	return String(rotulo.text) if rotulo != null else ""


func chaves_da_tela() -> Array[String]:
	return CFG.chaves()


func linhas_construidas() -> int:
	return _valor_por_chave.size()


# O botão que mostra o valor de uma linha. Existe para a prova clicar no mesmo alvo que o
# jogador clica, e não numa função interna.
func botao_do_valor(chave: String) -> Button:
	return _valor_por_chave.get(chave, null)


func botao_de(chave: String, direcao: int) -> Button:
	# Existe para a prova: o alvo de clique de cada passo é este, e a prova confere que ele
	# está na tela com o mesmo tamanho que o desenho promete.
	if not _valor_por_chave.has(chave):
		return null
	var valor: Button = _valor_por_chave[chave]
	var irmaos := valor.get_parent().get_children()
	var indice := irmaos.find(valor)
	var alvo := indice + direcao
	if alvo < 0 or alvo >= irmaos.size():
		return null
	return irmaos[alvo] as Button


func passo(chave: String, direcao: int) -> bool:
	if config == null:
		return false
	if not config.passo(chave, direcao):
		return false
	atualizar()
	# Uma mudança de volume precisa soar na hora: o main toca o clique depois de aplicar, para
	# o jogador ouvir o novo volume em vez do antigo.
	alterado.emit(chave, config.obter(chave))
	return true


func restaurar_padroes() -> void:
	if config == null:
		return
	config.restaurar()
	atualizar()
	# Um aviso só, com chave vazia: o main reaplica tudo e grava uma vez, em vez de dez.
	alterado.emit("", null)


func atualizar() -> void:
	if config == null:
		return
	for chave in _valor_por_chave.keys():
		var botao: Button = _valor_por_chave[chave]
		botao.text = config.obter_texto(str(chave))
		var padrao: Variant = CFG.ajuste(str(chave)).get("padrao", null)
		var mudado := str(config.obter(str(chave))) != str(padrao)
		# Fora do padrão muda a cor e não o peso: o valor continua legível, e o que o jogador
		# mudou fica marcado sem precisar de bolinha nem de asterisco.
		botao.add_theme_color_override("font_color", T.AMBAR if mudado else T.TEXTO)
		botao.add_theme_color_override("font_focus_color", T.AMBAR if mudado else T.TEXTO)
		botao.add_theme_color_override("font_hover_color", T.AMBAR if mudado else T.TEXTO)
		botao.add_theme_color_override("font_pressed_color", T.AMBAR if mudado else T.TEXTO)
	if _resumo != null:
		var fora: int = int(config.quantos_fora_do_padrao())
		if fora == 0:
			_resumo.text = "Tudo no padrão."
		elif fora == 1:
			_resumo.text = "1 ajuste fora do padrão."
		else:
			_resumo.text = "%d ajustes fora do padrão." % fora


# ------------------------------------------------------------------ abrir e fechar


func abrir() -> void:
	visible = true
	atualizar()
	focar_primeiro()


func fechar() -> void:
	visible = false
	pedido_fechar.emit()


func em_exibicao() -> bool:
	return visible


func focar_primeiro() -> void:
	var primeiro := _primeiro_botao()
	if primeiro != null:
		primeiro.grab_focus()


func _primeiro_botao() -> Button:
	for botao in _botoes:
		if botao != null and botao.visible and not botao.disabled:
			return botao
	return null


func botao_com_foco() -> String:
	var dono := get_viewport().gui_get_focus_owner()
	return String(dono.text) if dono is Button else ""


func _ligar_focos() -> void:
	# Tab anda na ordem em que a tela foi construída: coluna por coluna, linha por linha, e
	# depois os dois botões do rodapé. Sem isto o motor adivinha pela posição e o Tab pula de
	# "Volume" para "Sombras", que é a linha de baixo da terceira coluna.
	var todos: Array[Button] = []
	var dono_padrao := get_parent()
	if dono_padrao == null:
		return
	for chave in CFG.chaves():
		var valor: Button = _valor_por_chave.get(chave, null)
		if valor == null:
			continue
		var irmaos := valor.get_parent().get_children()
		var indice := irmaos.find(valor)
		for deslocamento in [-1, 0, 1]:
			var alvo := irmaos[indice + deslocamento] as Button
			if alvo != null:
				todos.append(alvo)
	for botao in _botoes:
		todos.append(botao)
	for i in range(todos.size()):
		var atual := todos[i]
		var anterior := todos[(i - 1 + todos.size()) % todos.size()]
		var proximo := todos[(i + 1) % todos.size()]
		atual.focus_neighbor_top = atual.get_path_to(anterior)
		atual.focus_neighbor_bottom = atual.get_path_to(proximo)
		atual.focus_next = atual.get_path_to(proximo)
		atual.focus_previous = atual.get_path_to(anterior)


# ------------------------------------------------------------------ teclado


func _unhandled_key_input(evento: InputEvent) -> void:
	if not visible:
		return
	var tecla := evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	if tecla.keycode == KEY_ESCAPE:
		fechar()
		get_viewport().set_input_as_handled()


# As setas mudam o valor da linha que está com foco, em vez de andar de botão em botão: numa
# tela de configuração a seta é o gesto de ajustar, e Tab é o de trocar de linha. O foco é
# devolvido ao valor depois de cada passo, para a seta seguinte continuar na mesma linha.
func _input(evento: InputEvent) -> void:
	if not visible:
		return
	var tecla := evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	if tecla.keycode != KEY_LEFT and tecla.keycode != KEY_RIGHT:
		return
	var dono := get_viewport().gui_get_focus_owner()
	var chave := _chave_do_botao(dono)
	if chave == "":
		return
	passo(chave, -1 if tecla.keycode == KEY_LEFT else 1)
	var valor: Button = _valor_por_chave.get(chave, null)
	if valor != null:
		valor.grab_focus()
	get_viewport().set_input_as_handled()


func _chave_do_botao(botao: Node) -> String:
	for chave in _valor_por_chave.keys():
		var valor: Button = _valor_por_chave[chave]
		var irmaos := valor.get_parent().get_children()
		var indice := irmaos.find(valor)
		for deslocamento in [-1, 0, 1]:
			if indice + deslocamento >= 0 and indice + deslocamento < irmaos.size():
				if irmaos[indice + deslocamento] == botao:
					return str(chave)
	return ""


# ------------------------------------------------------------------ peças


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rotulo


func _botao(texto: String, primario: bool) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.focus_mode = Control.FOCUS_ALL
	botao.mouse_filter = Control.MOUSE_FILTER_STOP
	botao.add_theme_font_size_override("font_size", T.TEXTO_2 if primario else T.TEXTO_1)
	botao.add_theme_stylebox_override("focus", _anel(T.RAIO_ACAO))
	if primario:
		botao.add_theme_color_override("font_color", T.TINTA_SOBRE_COR)
		botao.add_theme_color_override("font_hover_color", T.TINTA_SOBRE_COR)
		botao.add_theme_color_override("font_pressed_color", T.TINTA_SOBRE_COR)
		botao.add_theme_color_override("font_focus_color", T.TINTA_SOBRE_COR)
		botao.add_theme_stylebox_override("normal", _estilo(T.AMBAR, T.AMBAR, 1))
		botao.add_theme_stylebox_override("hover", _estilo(T.AMBAR.lightened(0.05), T.AMBAR, 1))
		botao.add_theme_stylebox_override("pressed", _estilo(T.AMBAR.darkened(0.12), T.AMBAR, 1))
	else:
		botao.add_theme_color_override("font_color", T.TEXTO)
		botao.add_theme_color_override("font_hover_color", T.TEXTO)
		botao.add_theme_color_override("font_pressed_color", T.TEXTO)
		botao.add_theme_color_override("font_focus_color", T.TEXTO)
		botao.add_theme_stylebox_override("normal", _estilo(T.CARTAO_ALTO, T.BORDA, 1))
		botao.add_theme_stylebox_override("hover", _estilo(T.CARTAO_ALTO, T.BORDA_FORTE, 1))
		botao.add_theme_stylebox_override("pressed", _estilo(T.CARTAO, T.BORDA_FORTE, 1))
	return botao


func _campo() -> Button:
	# O valor não é uma ação: é um campo que se lê e, se o jogador quiser, também se clica para
	# andar um passo. Por isso ele não usa o âmbar dos botões primários, que com dez linhas
	# viraria dez chamadas iguais na tela; fica vazado, com uma borda de 1 px e a tinta do texto.
	var botao := Button.new()
	botao.focus_mode = Control.FOCUS_ALL
	botao.mouse_filter = Control.MOUSE_FILTER_STOP
	botao.add_theme_font_size_override("font_size", T.TEXTO_2)
	botao.add_theme_color_override("font_color", T.TEXTO)
	botao.add_theme_color_override("font_hover_color", T.TEXTO)
	botao.add_theme_color_override("font_pressed_color", T.TEXTO)
	botao.add_theme_color_override("font_focus_color", T.TEXTO)
	botao.add_theme_stylebox_override("normal", _estilo(T.SEM_FUNDO, T.BORDA, 1))
	botao.add_theme_stylebox_override("hover", _estilo(T.CARTAO_ALTO, T.BORDA_FORTE, 1))
	botao.add_theme_stylebox_override("pressed", _estilo(T.CARTAO_ALTO, T.BORDA_FORTE, 1))
	botao.add_theme_stylebox_override("focus", _anel(T.RAIO_ACAO))
	return botao


func _estilo(fundo: Color, borda: Color, espessura: int) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = borda
	caixa.set_border_width_all(espessura)
	caixa.set_corner_radius_all(T.RAIO_ACAO)
	caixa.content_margin_left = T.PADDING_ACAO_PEQUENA
	caixa.content_margin_right = T.PADDING_ACAO_PEQUENA
	caixa.content_margin_top = T.ESPACO_1
	caixa.content_margin_bottom = T.ESPACO_1
	return caixa


func _anel(raio: int) -> StyleBoxFlat:
	var anel := StyleBoxFlat.new()
	anel.bg_color = T.SEM_FUNDO
	anel.border_color = Color(T.TEXTO.r, T.TEXTO.g, T.TEXTO.b, T.TINTA_DO_ANEL)
	anel.set_border_width_all(int(T.ANEL_DE_FOCO))
	anel.set_corner_radius_all(raio)
	anel.set_expand_margin_all(T.ANEL_DE_FOCO)
	return anel
