extends CanvasLayer
# Cartão de inspeção da casa: o que o jogador lê ao passar o mouse no mapa, no formato do
# Civ 6. Terreno, relevo, rendimento, recurso e quem ocupa a casa, em até treze linhas curtas.
#
# Quem classifica é scripts/tile_info.gd; aqui só se desenha o que ele devolveu. O cartão não
# decide nada, não consulta a simulação e não guarda o mapa: recebe a casa pronta em
# mostrar() e pinta. Por isso ele também não pega o mouse: todo Control nasce com
# MOUSE_FILTER_IGNORE, então o cartão nunca rouba o clique nem o arrasto do mapa embaixo.
#
# Liga no main.gd assim, dentro do _setup_hud(), logo depois do salvamentos.montar():
#   inspecao = InspecaoScript.new()
#   add_child(inspecao)
# na casa realçada, no fim do _realce_do_ponteiro():
#   inspecao.mostrar(grid.tile_at(tile), contexto)
# e em todo caminho em que não há casa para mostrar, inclusive o retorno de casa inválida:
#   inspecao.esconder()
# O contexto é opcional e é o que o terreno não sabe: passagem, dono, unidade e melhoria.

const T := preload("res://scripts/ui/tokens.gd")
const TemaScript := preload("res://scripts/ui/tema.gd")
const Info := preload("res://scripts/tile_info.gd")

# Camada acima do HUD (que mora na 1) e abaixo da tela de título (6). Acima do HUD e o que este
# cartão precisa: ele pousa sobre o mapa e sobre a barra, e nada do HUD o cobre. Por isso a guarda
# de painel aberto não pode morar aqui: quem sabe quais painéis estão abertos é o main, e é lá que
# `_tela_por_cima()` cala o cartão antes de abrir. O comentário anterior dizia que o cartão sumia
# sozinho quando um painel de verdade abria por cima, o que nunca foi verdade nesta camada: em
# 09/12/2026 o cartão aparecia desenhado por cima do dossiê de diplomacia.
const CAMADA := 4

const LARGURA := 280.0
const MARGEM := T.ESPACO_3
const LINHA := 18.0
const LINHA_DO_TITULO := 26.0
# Meio passo entre a última linha da seção e o cabeçalho da próxima. Sem isso as três seções
# viram um bloco só e o cabeçalho deixa de separar.
const ESPACO_ANTES_DA_SECAO := T.ESPACO_1
# O cartão nasce ao lado do ponteiro, não em cima dele: o cursor não pode tapar a primeira
# linha do que ele pediu para ver.
const DESLOCAMENTO := Vector2(T.ESPACO_3, T.ESPACO_2)
const FOLGA_DA_TELA := T.ESPACO_2
const TELA_PADRAO := Vector2(1600.0, 900.0)

# Teto de linhas do cartão: título, classe, três cabeçalhos e no máximo três itens por seção,
# mais o recurso, que é o segundo item do rendimento desde a fatia A1.
const LIMITE_DE_LINHAS := 13

# A ordem das seções e as chaves de cada uma, na ordem em que tile_info.gd devolve. O teto de
# três itens por lista é o mesmo do resto do projeto (tokens.gd, TETO_DE_ACOES_POR_LINHA).
const SECOES := [
	{"titulo": "TERRENO", "chaves": ["margem", "relevo", "passagem"]},
	{"titulo": "RENDIMENTO", "chaves": ["rendimento", "recurso"]},
	{"titulo": "OCUPAÇÃO", "chaves": ["dono", "unidade", "melhoria"]},
]

var seguir_ponteiro := true

var _raiz: Control
var _cartao: Panel
var _lbl_titulo: Label
var _lbl_classe: Label
var _lbl_secao: Array = []
var _lbl_item: Array = []
# Um registro por seção, na ordem de SECOES: o cabeçalho e os rótulos de item daquela seção.
var _ordem: Array = []
var _aberto := false
var _chave := ""
var _contexto := {}
var _ancora := Vector2.ZERO


func _init() -> void:
	layer = CAMADA
	_raiz = Control.new()
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.visible = false
	add_child(_raiz)

	_cartao = Panel.new()
	_cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.add_theme_stylebox_override("panel", _estilo_do_cartao())
	_raiz.add_child(_cartao)

	_lbl_titulo = _novo_rotulo(T.TEXTO_4, T.TEXTO, LINHA_DO_TITULO)
	_cartao.add_child(_lbl_titulo)
	_lbl_classe = _novo_rotulo(T.TEXTO_2, T.AMBAR, LINHA)
	_cartao.add_child(_lbl_classe)

	for secao in SECOES:
		var chaves: Array = secao["chaves"]
		var cabecalho := _novo_rotulo(T.TEXTO_1, T.FRACO, LINHA)
		cabecalho.text = String(secao["titulo"])
		_cartao.add_child(cabecalho)
		_lbl_secao.append(cabecalho)
		var itens := []
		for _i in range(mini(chaves.size(), Info.MAXIMO_POR_LISTA)):
			var item := _novo_rotulo(T.TEXTO_2, T.TEXTO, LINHA)
			_cartao.add_child(item)
			itens.append(item)
		_lbl_item.append(itens)
		_ordem.append({"secao": cabecalho, "itens": itens})


func _ready() -> void:
	# O tema é aplicado depois que os rótulos existem: ele troca a fonte pelo tamanho medido,
	# e rótulo que nasce depois do aplicar ficaria com a fonte do projeto e com o tamanho só.
	TemaScript.aplicar(self)
	esconder()


func _process(_delta: float) -> void:
	if not _aberto or not seguir_ponteiro or not is_inside_tree():
		return
	var ponteiro := get_viewport().get_mouse_position()
	if ponteiro != _ancora:
		posicionar_em(ponteiro)


# A casa na tela. Chamar de novo com a mesma casa, e com o mesmo contexto, não reescreve
# texto nenhum: o hover roda a cada quadro e reescrever rótulo a cada quadro suja o layout
# à toa.
func mostrar(tile: Dictionary, contexto: Dictionary = {}) -> void:
	var dados: Dictionary = Info.classificar(tile, contexto)
	var chave := String(dados["chave"])
	if _aberto and chave == _chave and contexto == _contexto:
		return
	_chave = chave
	_contexto = contexto.duplicate()
	_lbl_titulo.text = "Casa " + String(dados["casa"])
	_lbl_classe.text = String(dados["classe"])

	var cursor := MARGEM
	cursor = _posicionar_rotulo(_lbl_titulo, cursor, LINHA_DO_TITULO)
	cursor = _posicionar_rotulo(_lbl_classe, cursor, LINHA)
	for indice in range(_ordem.size()):
		var entrada: Dictionary = _ordem[indice]
		var secao: Label = entrada["secao"]
		var itens: Array = entrada["itens"]
		var textos: Array = []
		for chave_da_secao in (SECOES[indice]["chaves"] as Array):
			if texto_vazio(dados, String(chave_da_secao)):
				continue
			if textos.size() >= itens.size():
				break
			textos.append(_texto_do_item(String(chave_da_secao), String(dados[String(chave_da_secao)])))
		# Seção sem nenhum item não existe na tela: cabeçalho órfão vira promessa de conteúdo.
		secao.visible = not textos.is_empty()
		if secao.visible:
			cursor += ESPACO_ANTES_DA_SECAO
			cursor = _posicionar_rotulo(secao, cursor, LINHA)
		for indice_do_item in range(itens.size()):
			var rotulo: Label = itens[indice_do_item]
			rotulo.visible = indice_do_item < textos.size()
			if rotulo.visible:
				rotulo.text = String(textos[indice_do_item])
				cursor = _posicionar_rotulo(rotulo, cursor, LINHA)
	var altura := cursor + MARGEM
	_cartao.size = Vector2(LARGURA, altura)
	_raiz.visible = true
	_aberto = true
	_colocar_ao_lado_do_ponteiro()


func esconder() -> void:
	_raiz.visible = false
	_aberto = false
	_chave = ""
	_contexto = {}


func aberto() -> bool:
	return _aberto


func limite_de_linhas() -> int:
	return LIMITE_DE_LINHAS


# Texto de tudo o que está na tela agora, na ordem em que o olho lê: título, classe e, por seção,
# o cabeçalho e os itens daquela seção. Cabeçalho de seção escondida e item não usado ficam de
# fora, então é a lista que a prova compara com o teto e a que o registro da captura imprime.
func linhas() -> Array:
	var saida := []
	# Fechado não desenha linha, mesmo com os rótulos ainda marcados como visíveis dentro da raiz
	# escondida: a raiz é que carrega o esconderijo, e quem pergunta a linha pergunta o que se vê.
	if not _aberto:
		return saida
	_anotar_linha(_lbl_titulo, saida)
	_anotar_linha(_lbl_classe, saida)
	for entrada in _ordem:
		var secao: Dictionary = entrada
		_anotar_linha(secao["secao"], saida)
		for rotulo in (secao["itens"] as Array):
			_anotar_linha(rotulo, saida)
	return saida


func _anotar_linha(rotulo: Label, saida: Array) -> void:
	if rotulo == null or not rotulo.visible:
		return
	if String(rotulo.text).strip_edges().is_empty():
		return
	saida.append(String(rotulo.text))


# Rótulos que estão na tela agora, e não os que só existem. Quem confere corte de texto, fonte
# ou contraste tem que olhar esta lista: rótulo desligado guarda o texto antigo dentro dele, e
# conferir isso daria aprovação para pixel que ninguém vê.
func rotulos_na_tela() -> Array:
	var saida := []
	if not _aberto:
		return saida
	for bruto in rotulos_do_cartao():
		var rotulo: Label = bruto
		if rotulo.visible and not String(rotulo.text).strip_edges().is_empty():
			saida.append(rotulo)
	return saida


# Título, classe, cabeçalhos e itens: todo rótulo do cartão, visível ou não.
func rotulos_do_cartao() -> Array:
	var saida := [_lbl_titulo, _lbl_classe]
	saida.append_array(_lbl_secao)
	for itens in _lbl_item:
		saida.append_array(itens)
	return saida


# Todo Control do cartão, inclusive os que nascem desligados, para a prova do mouse conferir
# que nenhum pega o ponteiro do mapa.
func controles() -> Array:
	var saida := []
	_juntar_controles(_raiz, saida)
	return saida


# Onde o cartão está na tela e quanto ele ocupa. É o que a prova precisa para conferir que
# ele não vaza pela borda, e o que uma captura usa para saber onde olhar.
func retangulo_do_cartao() -> Rect2:
	return Rect2(_cartao.position, _cartao.size)


# Coloca o cartão a partir de uma posição de tela (o ponteiro, na prática), preso dentro da
# janela: cartão cortado na borda não se lê.
func posicionar_em(pos: Vector2) -> void:
	if _cartao == null:
		return
	_ancora = pos
	var tamanho_do_cartao := _cartao.size
	var tela := get_viewport().get_visible_rect().size if is_inside_tree() else TELA_PADRAO
	var alvo := pos + DESLOCAMENTO
	alvo.x = clampf(alvo.x, FOLGA_DA_TELA, maxf(FOLGA_DA_TELA, tela.x - tamanho_do_cartao.x - FOLGA_DA_TELA))
	alvo.y = clampf(alvo.y, FOLGA_DA_TELA, maxf(FOLGA_DA_TELA, tela.y - tamanho_do_cartao.y - FOLGA_DA_TELA))
	_cartao.position = alvo


func texto_vazio(dados: Dictionary, chave: String) -> bool:
	# Chave que tile_info.gd não devolveu não é campo vazio: é campo que não se aplica, como a
	# passagem numa casa que o main não consultou.
	if not dados.has(chave):
		return true
	return String(dados[chave]).strip_edges().is_empty()


func _texto_do_item(chave: String, valor: String) -> String:
	var rotulo := String(Info.ROTULOS.get(chave, ""))
	if rotulo.is_empty():
		return valor
	return "%s: %s" % [rotulo, valor]


func _novo_rotulo(tamanho: int, cor: Color, altura: float) -> Label:
	var rotulo := Label.new()
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	# O corte com reticência é regra do projeto, não gosto: com clip_text sem
	# text_overrun_behavior o texto é mutilado no meio de uma palavra.
	rotulo.clip_text = true
	rotulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	rotulo.size = Vector2(LARGURA - MARGEM * 2.0, altura)
	return rotulo


func _posicionar_rotulo(rotulo: Label, cursor: float, altura: float) -> float:
	rotulo.position = Vector2(MARGEM, cursor)
	rotulo.size = Vector2(LARGURA - MARGEM * 2.0, altura)
	return cursor + altura


func _estilo_do_cartao() -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = T.CARTAO
	estilo.set_border_width_all(1)
	estilo.border_color = T.BORDA
	estilo.set_corner_radius_all(T.RAIO_CARTAO)
	# Sem sombra: o cartão pousa sobre o mapa e a sombra em 1 px só sujava a borda do papel.
	return estilo


func _colocar_ao_lado_do_ponteiro() -> void:
	if not is_inside_tree():
		return
	posicionar_em(get_viewport().get_mouse_position())


func _juntar_controles(no: Node, saida: Array) -> void:
	for filho in no.get_children():
		if filho is Control:
			saida.append(filho as Control)
			_juntar_controles(filho, saida)
