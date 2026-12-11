class_name Salvamentos
extends CanvasLayer
# Tela de salvamentos (T13): lista os arquivos de uma pasta do mais novo para o mais antigo, com
# nome, data legível, turno e civilização; abre um pela ação "Carregar", apaga em dois toques e
# explica onde gravar quando não há nenhum. Some com a confirmação sozinha depois de alguns
# segundos, para o segundo toque não ficar armado para sempre.
#
# A tela é montada à mão, sem .tscn e sem Theme, e lê a aparência dos tokens da HUD: mesmo fundo,
# borda, elevação, tipografia e cor de estado. Nada aqui conhece jogo.gd nem main.gd, só o módulo
# de salvamento e os tokens.
#
# A capa é uma CanvasLayer própria, acima da HUD, como a tela de partida nova: a cortina opaca com
# MOUSE_FILTER_STOP barra o clique no mapa enquanto a lista está aberta, e o main.gd guarda de onde
# a tela foi aberta (menu ou F9) para devolver o jogador ao lugar certo quando ela fechar.
#
# Contrato: docs/estudio/10-salvar-carregar.md e docs/estudio/03-ux.md (T13).

signal pedido_carregar(caminho: String)
signal pedido_fechar

const SALVAR := preload("res://scripts/sim/salvar.gd")
const T := preload("res://scripts/ui/tokens.gd")

const LARGURA := 1600.0
const ALTURA := 900.0
const CARTAO_LARGURA := 820.0
const CARTAO_ALTURA := 620.0
const CARTAO_X := 390.0
const CARTAO_Y := 140.0
const MARGEM := T.ESPACO_6
const INTERNA := CARTAO_LARGURA - 2.0 * MARGEM

# Colunas da lista, na ordem em que o jogador lê. Somam a largura interna do cartão.
const COL_NOME := 250.0
const COL_DATA := 206.0
const COL_TURNO := 84.0
const COL_CIVILIZACAO := 216.0
const LINHA_ALTURA := 44.0
# Oito linhas cabem sem rolar; a partir daí a própria lista rola com a roda e com o teclado.
const LINHAS_VISIVEIS := 8
const LISTA_ALTURA := LINHA_ALTURA * LINHAS_VISIVEIS
const ALTURA_DA_ACAO := 40.0
# Tempo para o segundo toque no Apagar. Passado isso a pergunta se desarma e o botão volta.
const ESPERA_DA_CONFIRMACAO := 4.0

# A linha de baixo do título diz o que a lista faz antes de o jogador escolher. Com partida em
# andamento ela passa a avisar que abrir um arquivo troca a partida atual pela do arquivo: quem
# apertou F9 por engano lê o que perde antes de escolher, e não depois.
const SUBTITULO_PADRAO := "Os arquivos ficam na pasta do usuário, do mais novo para o mais antigo. F5 grava durante a partida."
const SUBTITULO_COM_PARTIDA := "Abrir um arquivo troca a partida em andamento pela do arquivo. F5 grava a de agora."

# Nome do arquivo que o jogo grava sozinho no fim de cada turno. A linha da lista não mostra
# "autosave": mostra o que o arquivo é e em que turno ele está, porque é isso que o jogador
# precisa saber para escolher entre a partida automática e a que ele gravou.
const ARQUIVO_AUTOMATICO := "autosave.json"

var _aberto := false
var _pasta := ""
var _nomes := {}
var _itens: Array = []
var _linhas: Array = []
var _selecionado := -1
var _confirmando := false
var _relogio: Timer = null

var _cortina: Panel = null
var _cartao: Panel = null
var _rolo: ScrollContainer = null
var _caixa: VBoxContainer = null
var _lbl_detalhe: Label = null
var _lbl_subtitulo: Label = null
var _lbl_aviso: Label = null
var _btn_carregar: Button = null
var _btn_apagar: Button = null
var _btn_fechar: Button = null


func montar() -> void:
	layer = 3
	visible = false
	var fundo := T.FUNDO
	# Cortina opaca, como a da tela de partida nova: a lista cobre o mapa inteiro, e o texto
	# precisa de fundo firme para a leitura não brigar com o relevo atrás.
	fundo.a = T.CORTINA_DO_MENU
	_cortina = _painel(fundo, 0.0, 0.0, LARGURA, ALTURA, 0, T.SEM_BORDA)
	# A cortina para o clique: o mapa atrás dela não recebe nem aperto, nem solta, nem roda.
	_cortina.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_cortina)

	_cartao = _painel(T.CARTAO, CARTAO_X, CARTAO_Y, CARTAO_LARGURA, CARTAO_ALTURA, T.RAIO_TELA, T.BORDA)
	_cartao.mouse_filter = Control.MOUSE_FILTER_STOP
	_cortina.add_child(_cartao)

	var titulo := _rotulo("Carregar jogo salvo", T.TEXTO_TITULO, T.TEXTO)
	titulo.position = Vector2(MARGEM, 18.0)
	titulo.size = Vector2(INTERNA, 32.0)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cartao.add_child(titulo)

	var sub := _rotulo(SUBTITULO_PADRAO, T.TEXTO_NOTA, T.TEXTO_SECUNDARIO)
	sub.position = Vector2(MARGEM, 54.0)
	sub.size = Vector2(INTERNA, 20.0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cartao.add_child(sub)
	_lbl_subtitulo = sub

	_cartao.add_child(_painel(T.BORDA, MARGEM, 84.0, INTERNA, 1.0, 0, T.SEM_BORDA))

	var x_nome := MARGEM + 12.0
	var x_data := x_nome + COL_NOME
	var x_turno := x_data + COL_DATA
	var x_civ := x_turno + COL_TURNO
	_cabecalho("NOME", x_nome, COL_NOME - 12.0)
	_cabecalho("GRAVADO (UTC)", x_data, COL_DATA - 8.0)
	_cabecalho("TURNO", x_turno, COL_TURNO - 8.0)
	_cabecalho("CIVILIZAÇÃO", x_civ, COL_CIVILIZACAO - 8.0)

	# Rolo com as linhas: a lista longa rola dentro do cartão em vez de esticar a tela.
	_rolo = ScrollContainer.new()
	_rolo.position = Vector2(MARGEM, 118.0)
	_rolo.size = Vector2(INTERNA, LISTA_ALTURA)
	_rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolo.mouse_filter = Control.MOUSE_FILTER_STOP
	_cartao.add_child(_rolo)

	_caixa = VBoxContainer.new()
	_caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caixa.add_theme_constant_override("separation", 0)
	_rolo.add_child(_caixa)

	_cartao.add_child(_painel(T.BORDA, MARGEM, 482.0, INTERNA, 1.0, 0, T.SEM_BORDA))

	_lbl_detalhe = _rotulo("", T.TEXTO_NOTA, T.TEXTO_SECUNDARIO)
	_lbl_detalhe.position = Vector2(MARGEM, 492.0)
	_lbl_detalhe.size = Vector2(INTERNA, 20.0)
	_cartao.add_child(_lbl_detalhe)

	# Linha de recado do apagar: some sozinha na próxima escolha, para não virar histórico.
	_lbl_aviso = _rotulo("", T.TEXTO_NOTA, T.VERDE)
	_lbl_aviso.position = Vector2(MARGEM, 514.0)
	_lbl_aviso.size = Vector2(INTERNA, 18.0)
	_cartao.add_child(_lbl_aviso)

	_btn_carregar = _botao("Carregar", true)
	_btn_carregar.position = Vector2(MARGEM, 538.0)
	_btn_carregar.size = Vector2(180.0, ALTURA_DA_ACAO)
	_btn_carregar.pressed.connect(_carregar)
	_cartao.add_child(_btn_carregar)

	_btn_apagar = _botao("Apagar", false)
	_btn_apagar.position = Vector2(MARGEM + 192.0, 538.0)
	_btn_apagar.size = Vector2(150.0, ALTURA_DA_ACAO)
	_btn_apagar.pressed.connect(_apagar)
	_cartao.add_child(_btn_apagar)

	_btn_fechar = _botao("Fechar  Esc", false)
	_btn_fechar.position = Vector2(MARGEM + INTERNA - 150.0, 538.0)
	_btn_fechar.size = Vector2(150.0, ALTURA_DA_ACAO)
	_btn_fechar.pressed.connect(fechar)
	_cartao.add_child(_btn_fechar)

	# O Esc já mora no rótulo do botão Fechar, então o rodapé não repete a tecla: só ensina o que
	# não está escrito em botão nenhum.
	var rodape := _rotulo("Setas escolhem   ·   Enter carrega", T.TEXTO_LEGENDA, T.FRACO)
	rodape.position = Vector2(MARGEM, 584.0)
	rodape.size = Vector2(INTERNA, 18.0)
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cartao.add_child(rodape)

	_relogio = Timer.new()
	_relogio.one_shot = true
	_relogio.wait_time = ESPERA_DA_CONFIRMACAO
	_relogio.timeout.connect(_cancelar_confirmacao)
	add_child(_relogio)

	set_process_input(true)
	_atualizar_acoes()
	_atualizar_detalhe()


# Abre a lista da pasta recebida. Pasta que não existe abre no estado vazio, que é o que o
# jogador precisa ver na primeira partida.
func abrir(pasta: String, com_partida := false, nomes := {}) -> void:
	if _cortina == null:
		montar()
	_pasta = pasta
	_nomes = nomes
	if _lbl_subtitulo != null:
		_lbl_subtitulo.text = SUBTITULO_COM_PARTIDA if com_partida else SUBTITULO_PADRAO
		_pintar(_lbl_subtitulo, T.AMBAR if com_partida else T.TEXTO_SECUNDARIO)
	_recarregar(0)
	_avisar("")
	visible = true
	_aberto = true
	if not _linhas.is_empty():
		_linhas[0].grab_focus()


func fechar() -> void:
	if not _aberto:
		return
	_esconder()
	pedido_fechar.emit()


func aberto() -> bool:
	return _aberto


func pasta_da_lista() -> String:
	return _pasta


func quantidade() -> int:
	return _itens.size()


func selecionado() -> int:
	return _selecionado


func item_selecionado() -> Dictionary:
	return _item_atual()


# Texto que o jogador lê na linha, montado como o cartão mostra: serve às provas de cena para
# conferir a lista sem alcançar os nós por dentro.
func texto_da_linha(indice: int) -> String:
	if indice < 0 or indice >= _itens.size():
		return ""
	var item: Dictionary = _itens[indice]
	return "%s   %s   %s   %s" % [
		_nome_do_item(item),
		_data_legivel(String(item.get("gravado_em", ""))),
		_texto_do_turno(item),
		_texto_da_civilizacao(item),
	]


func texto_do_detalhe() -> String:
	return "" if _lbl_detalhe == null else _lbl_detalhe.text


func texto_do_aviso() -> String:
	return "" if _lbl_aviso == null else _lbl_aviso.text


func texto_do_subtitulo() -> String:
	return "" if _lbl_subtitulo == null else _lbl_subtitulo.text


func carregar_selecionado() -> void:
	_carregar()


func apagar_selecionado() -> void:
	_apagar()


func confirmacao_armada() -> bool:
	return _confirmando


# Chamado pelo main.gd quando a tela já está aberta: a tela cuida das setas e do Enter, e o
# main.gd só fecha as teclas que sobrarem. Nada aqui deixa o evento subir para a partida.
func _input(evento: InputEvent) -> void:
	if not _aberto or not (evento is InputEventKey):
		return
	var tecla := evento as InputEventKey
	if not tecla.pressed or tecla.echo:
		return
	match tecla.keycode:
		KEY_UP:
			_mover(-1)
			get_viewport().set_input_as_handled()
		KEY_DOWN:
			_mover(1)
			get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			fechar()
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			# Enter com o foco numa ação é da ação: o botão já responde sozinho e repetir o
			# carregamento aqui abriria a partida duas vezes.
			if _foco_em_acao():
				return
			_carregar()
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ lista

func _recarregar(alvo: int) -> void:
	for filho in _caixa.get_children():
		_caixa.remove_child(filho)
		filho.queue_free()
	_linhas.clear()
	_confirmando = false
	_itens = SALVAR.listar(_pasta)
	_selecionado = -1
	if _itens.is_empty():
		_montar_vazio()
		_atualizar_acoes()
		_atualizar_detalhe()
		return
	for indice in range(_itens.size()):
		var linha := _criar_linha(indice)
		_caixa.add_child(linha)
		_linhas.append(linha)
	_selecionar(clampi(alvo, 0, _itens.size() - 1))


func _montar_vazio() -> void:
	# Estado vazio com o que fazer: sem esta frase, "nenhum jogo salvo" não ensina onde salvar.
	var vazio := _rotulo("Nenhum jogo salvo ainda.\n\nDurante a partida, F5 grava o jogo na pasta do usuário.",
			T.TEXTO_NOTA, T.TEXTO_SECUNDARIO)
	vazio.custom_minimum_size = Vector2(0.0, LISTA_ALTURA)
	vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caixa.add_child(vazio)


func _criar_linha(indice: int) -> Button:
	var item: Dictionary = _itens[indice]
	var valido := bool(item.get("valido", false))
	var linha := _botao_linha()
	linha.custom_minimum_size = Vector2(0.0, LINHA_ALTURA)
	linha.focus_mode = Control.FOCUS_ALL
	linha.clip_contents = true
	linha.pressed.connect(_selecionar.bind(indice))
	# O foco anda pelas linhas com as setas do próprio Godot, mas a seleção é a mesma coisa:
	# quem chega pelo teclado vê o mesmo realce de quem clicou, e as ações seguem a seleção.
	linha.focus_entered.connect(_selecionar.bind(indice))

	var x_nome := 12.0
	var x_data := x_nome + COL_NOME
	var x_turno := x_data + COL_DATA
	var x_civ := x_turno + COL_TURNO
	var nome := _nome_do_item(item)
	linha.add_child(_celula(nome, x_nome, COL_NOME - 12.0, T.TEXTO if valido else T.VERMELHO))
	linha.add_child(_celula(_data_legivel(String(item.get("gravado_em", ""))), x_data, COL_DATA - 8.0, T.TEXTO_SECUNDARIO))
	linha.add_child(_celula(_texto_do_turno(item), x_turno, COL_TURNO - 8.0, T.TEXTO_SECUNDARIO))
	linha.add_child(_celula(_texto_da_civilizacao(item), x_civ, COL_CIVILIZACAO - 8.0, T.TEXTO_SECUNDARIO))
	_aplicar_roupa(linha, false)
	return linha


func _selecionar(indice: int) -> void:
	if indice < 0 or indice >= _itens.size():
		return
	var mudou := indice != _selecionado
	_selecionado = indice
	for i in range(_linhas.size()):
		_aplicar_roupa(_linhas[i], i == indice)
	_atualizar_acoes()
	_atualizar_detalhe()
	if mudou:
		_avisar("")
		_cancelar_confirmacao()
	if not _linhas[indice].has_focus():
		_linhas[indice].grab_focus()
	_rolo.ensure_control_visible(_linhas[indice])


func _mover(passo: int) -> void:
	if _itens.is_empty():
		return
	var alvo := _selecionado + passo
	if alvo < 0:
		alvo = _itens.size() - 1
	if alvo >= _itens.size():
		alvo = 0
	_selecionar(alvo)


func _item_atual() -> Dictionary:
	if _selecionado < 0 or _selecionado >= _itens.size():
		return {}
	return _itens[_selecionado]


func _atualizar_acoes() -> void:
	var item := _item_atual()
	var tem := not item.is_empty()
	var valido := tem and bool(item.get("valido", false))
	_btn_carregar.disabled = not valido
	_btn_apagar.disabled = not tem


func _atualizar_detalhe() -> void:
	var item := _item_atual()
	if item.is_empty():
		_pintar(_lbl_detalhe, T.TEXTO_SECUNDARIO)
		_lbl_detalhe.text = ""
		return
	if not bool(item.get("valido", false)):
		_pintar(_lbl_detalhe, T.VERMELHO)
		_lbl_detalhe.text = "Arquivo inválido: " + String(item.get("motivo", "sem motivo"))
		return
	_pintar(_lbl_detalhe, T.TEXTO_SECUNDARIO)
	_lbl_detalhe.text = "Gravado em %s   ·   versão do arquivo %d   ·   %s" % [
		_data_legivel(String(item.get("gravado_em", ""))),
		int(item.get("versao", 0)),
		_tamanho_legivel(int(item.get("tamanho", 0))),
	]


func _avisar(texto: String, bom: bool = true) -> void:
	if _lbl_aviso == null:
		return
	_lbl_aviso.text = texto
	_pintar(_lbl_aviso, T.VERDE if bom else T.VERMELHO)


# ------------------------------------------------------------------ ações

func _carregar() -> void:
	var item := _item_atual()
	if item.is_empty() or not bool(item.get("valido", false)):
		return
	var escolhido := String(item.get("caminho", ""))
	_esconder()
	pedido_carregar.emit(escolhido)


func _apagar() -> void:
	var item := _item_atual()
	if item.is_empty():
		return
	if not _confirmando:
		# Primeiro toque pergunta; o segundo apaga. O botão diz o que vai acontecer.
		_confirmando = true
		_btn_apagar.text = "Confirmar"
		_pintar(_btn_apagar, T.VERMELHO)
		_relogio.start(ESPERA_DA_CONFIRMACAO)
		return
	_relogio.stop()
	_confirmando = false
	_restaurar_botao_apagar()
	var indice := _selecionado
	var nome := String(item.get("nome", ""))
	var apagou: Dictionary = SALVAR.apagar(String(item.get("caminho", "")))
	if bool(apagou.get("ok", false)):
		_recarregar(indice)
		_avisar("Salvamento apagado: " + nome)
	else:
		_atualizar_acoes()
		_avisar("Não apaguei: " + String(apagou.get("motivo", "")), false)


func _cancelar_confirmacao() -> void:
	if not _confirmando:
		return
	_confirmando = false
	_relogio.stop()
	_restaurar_botao_apagar()


func _restaurar_botao_apagar() -> void:
	if _btn_apagar == null:
		return
	_btn_apagar.text = "Apagar"
	_pintar(_btn_apagar, T.TEXTO)


func _esconder() -> void:
	_aberto = false
	_confirmando = false
	if _relogio != null:
		_relogio.stop()
	_restaurar_botao_apagar()
	visible = false
	var dono := get_viewport().gui_get_focus_owner()
	if dono != null:
		dono.release_focus()


func _foco_em_acao() -> bool:
	var dono := get_viewport().gui_get_focus_owner()
	return dono != null and (dono == _btn_carregar or dono == _btn_apagar or dono == _btn_fechar)


# ------------------------------------------------------------------ texto

# Data do envelope em UTC, no formato que o jogador lê. Sem data legível, a linha diz que não
# sabe em vez de mostrar 01/01/1970.
func _data_legivel(iso: String) -> String:
	var texto := iso.strip_edges()
	if texto.ends_with("Z"):
		texto = texto.substr(0, texto.length() - 1)
	if texto.length() < 19:
		return "data desconhecida"
	var partes := Time.get_datetime_dict_from_datetime_string(texto, false)
	if partes.is_empty() or int(partes.get("year", 0)) <= 0:
		return "data desconhecida"
	return "%02d/%02d/%04d %02d:%02d" % [
		int(partes.get("day", 1)), int(partes.get("month", 1)), int(partes.get("year", 1970)),
		int(partes.get("hour", 0)), int(partes.get("minute", 0)),
	]


# Nome que a linha mostra. O arquivo automático não se chama "autosave" na cara do jogador: ele
# é o "Automático", e a linha diz o turno dele, que é o que decide se vale abrir no lugar do save
# gravado à mão. Arquivo inválido continua marcado, mas sem prometer o turno que não foi lido.
func _nome_do_item(item: Dictionary) -> String:
	var valido := bool(item.get("valido", false))
	var automatico := String(item.get("caminho", "")).get_file() == ARQUIVO_AUTOMATICO
	var nome := String(item.get("nome", ""))
	if automatico:
		nome = "Automático" if not valido else "Automático, turno %d" % int(item.get("turno", 0))
	if not valido:
		nome += "  ·  inválido"
	return nome


func _texto_do_turno(item: Dictionary) -> String:
	if not bool(item.get("valido", false)):
		return "-"
	return "%d" % int(item.get("turno", 0))


func _texto_da_civilizacao(item: Dictionary) -> String:
	# O retrato guarda o id do povo, e é ele que a lista recebia: a coluna escrevia
	# "estados_unidos" com o sublinhado do id aparecendo na tela. Quem sabe o nome é a simulação,
	# e ela empresta o dicionário id para nome no aberto. Id que não está no catálogo cai nele
	# mesmo, para a linha de um save antigo continuar legível em vez de sumir.
	var civilizacao := String(item.get("civilizacao", ""))
	if civilizacao == "":
		return "não registrada"
	return String(_nomes.get(civilizacao, civilizacao))


func _tamanho_legivel(bytes: int) -> String:
	if bytes < 1024:
		return "%d B" % bytes
	if bytes < 1024 * 1024:
		return ("%.1f KB" % (float(bytes) / 1024.0)).replace(".", ",")
	return ("%.1f MB" % (float(bytes) / (1024.0 * 1024.0))).replace(".", ",")


# ------------------------------------------------------------------ peças

func _painel(cor: Color, x: float, y: float, w: float, h: float, raio: int, borda: Color) -> Panel:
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
	p.add_theme_stylebox_override("panel", estilo)
	return p


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _celula(texto: String, x: float, largura: float, cor: Color) -> Label:
	var l := _rotulo(texto, T.TEXTO_3, cor)
	l.position = Vector2(x, 0.0)
	l.size = Vector2(largura, LINHA_ALTURA)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


func _cabecalho(texto: String, x: float, largura: float) -> void:
	var rot := _rotulo(texto, T.TEXTO_LEGENDA, T.FRACO)
	rot.position = Vector2(x, 94.0)
	rot.size = Vector2(largura, 20.0)
	_cartao.add_child(rot)


func _pintar(controle: Control, cor: Color) -> void:
	# Vale para rótulo e para botão: o Apagar fica vermelho com o Confirmar armado, e o hover
	# não pode devolver a cor de antes por cima do vermelho.
	controle.add_theme_color_override("font_color", cor)
	if controle is Button:
		controle.add_theme_color_override("font_hover_color", cor)
		controle.add_theme_color_override("font_pressed_color", cor)


func _botao(texto: String, primario: bool) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", T.TEXTO_3)
	b.add_theme_color_override("font_color", T.TINTA_SOBRE_COR if primario else T.TEXTO)
	b.add_theme_color_override("font_hover_color", T.TINTA_SOBRE_COR if primario else T.TEXTO)
	b.add_theme_color_override("font_disabled_color", T.FRACO)

	var base := StyleBoxFlat.new()
	base.set_corner_radius_all(T.RAIO_CONTROLE)
	base.bg_color = T.AMBAR if primario else T.CONTROLE
	base.border_color = T.BORDA_FORTE
	base.set_border_width_all(1)
	base.content_margin_left = T.ESPACO_3
	base.content_margin_right = T.ESPACO_3

	var sobre := base.duplicate()
	sobre.bg_color = (T.AMBAR * 1.12) if primario else T.CONTROLE * 1.35

	var pressionado := base.duplicate()
	pressionado.bg_color = (T.AMBAR * 0.86) if primario else T.CONTROLE * 0.75

	var desabilitado := base.duplicate()
	desabilitado.bg_color = T.CARTAO_ALTO
	desabilitado.border_color = T.BORDA

	var foco := base.duplicate()
	foco.border_color = T.TEXTO
	foco.set_border_width_all(2)

	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)
	b.add_theme_stylebox_override("disabled", desabilitado)
	b.add_theme_stylebox_override("focus", foco)
	return b


func _botao_linha() -> Button:
	# Linha de lista: sem fundo parado, realce no ponteiro e separador de 1 px na base, como as
	# listas do HUD. A linha escolhida ganha barra âmbar à esquerda.
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", T.TEXTO_3)
	b.add_theme_color_override("font_color", T.TEXTO)
	b.add_theme_color_override("font_hover_color", T.TEXTO)
	b.add_theme_color_override("font_disabled_color", T.FRACO)
	return b


func _aplicar_roupa(linha: Button, selecionada: bool) -> void:
	var parado := _caixa_da_linha(selecionada)
	var sobre := parado.duplicate()
	sobre.bg_color = T.CONTROLE
	if selecionada:
		sobre.bg_color = T.CARTAO_ALTO
	var pressionado := parado.duplicate()
	pressionado.bg_color = T.CONTROLE * 0.8
	linha.add_theme_stylebox_override("normal", parado)
	linha.add_theme_stylebox_override("hover", sobre)
	linha.add_theme_stylebox_override("pressed", pressionado)
	linha.add_theme_stylebox_override("focus", parado if not selecionada else sobre)


func _caixa_da_linha(selecionada: bool) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.set_corner_radius_all(T.RAIO_CONTROLE)
	caixa.content_margin_left = T.ESPACO_3
	caixa.content_margin_right = T.ESPACO_3
	caixa.bg_color = T.CARTAO_ALTO if selecionada else T.SEM_FUNDO
	caixa.border_color = T.BORDA
	caixa.border_width_bottom = 1
	if selecionada:
		caixa.border_color = T.AMBAR
		caixa.border_width_left = 3
	return caixa
