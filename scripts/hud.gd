extends CanvasLayer
# Interface do jogo: barra de recursos, cartão de pesquisa, avisos e cartão da unidade.
# Só desenha o que a simulação informa; nenhuma regra mora aqui.

signal pedido_turno
signal pedido_fundar

const FUNDO := Color(0.106, 0.122, 0.141, 0.94)
const CARTAO := Color(0.141, 0.165, 0.192, 0.96)
const CONTROLE := Color(0.180, 0.212, 0.251, 1.0)
const BORDA := Color(1.0, 1.0, 1.0, 0.09)
const TEXTO := Color(0.910, 0.902, 0.882)
const SECUNDARIO := Color(0.604, 0.639, 0.682)
const FRACO := Color(0.365, 0.392, 0.427)
const AMBAR := Color(0.851, 0.643, 0.255)
const VERDE := Color(0.498, 0.753, 0.416)
const VERMELHO := Color(0.753, 0.224, 0.169)

const LARGURA := 1600.0
const ALTURA := 900.0

var _lbl_turno: Label
var _lbl_ouro: Label
var _lbl_ciencia: Label
var _lbl_cultura: Label
var _lbl_cidades: Label
var _lbl_pesq_rotulo: Label
var _lbl_pesq_nome: Label
var _lbl_pesq_valor: Label
var _barra_pesquisa: Panel
var _cartao_unidade: Panel
var _lbl_unid_nome: Label
var _lbl_unid_detalhe: Label
var _btn_fundar: Button
var _pilha_avisos: VBoxContainer
var _lbl_dica: Label


func montar() -> void:
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_barra_superior(raiz)
	_cartao_pesquisa(raiz)
	_area_avisos(raiz)
	_cartao_da_unidade(raiz)
	_botao_turno(raiz)


# ------------------------------------------------------------------ montagem

func _barra_superior(raiz: Control) -> void:
	var barra := _painel(FUNDO, 0.0, 0.0, LARGURA, 56.0, 0, BORDA)
	raiz.add_child(barra)

	_lbl_turno = _rotulo("Turno 1", 17, TEXTO)
	_lbl_turno.position = Vector2(20.0, 16.0)
	barra.add_child(_lbl_turno)

	_lbl_ouro = _rotulo("Ouro 0", 15, AMBAR)
	_lbl_ouro.position = Vector2(150.0, 18.0)
	barra.add_child(_lbl_ouro)

	_lbl_ciencia = _rotulo("Ciência 0", 15, Color(0.55, 0.78, 0.95))
	_lbl_ciencia.position = Vector2(320.0, 18.0)
	barra.add_child(_lbl_ciencia)

	_lbl_cultura = _rotulo("Cultura 0", 15, Color(0.80, 0.60, 0.90))
	_lbl_cultura.position = Vector2(500.0, 18.0)
	barra.add_child(_lbl_cultura)

	_lbl_cidades = _rotulo("Cidades 0", 15, SECUNDARIO)
	_lbl_cidades.position = Vector2(670.0, 18.0)
	barra.add_child(_lbl_cidades)

	_lbl_dica = _rotulo("Clique numa unidade   ·   botão direito move   ·   B funda cidade   ·   N encerra o turno", 13, SECUNDARIO)
	_lbl_dica.position = Vector2(880.0, 20.0)
	barra.add_child(_lbl_dica)


func _cartao_pesquisa(raiz: Control) -> void:
	var cartao := _painel(CARTAO, 16.0, 72.0, 360.0, 66.0, 10, BORDA)
	raiz.add_child(cartao)

	_lbl_pesq_rotulo = _rotulo("PESQUISANDO", 11, FRACO)
	_lbl_pesq_rotulo.position = Vector2(16.0, 9.0)
	cartao.add_child(_lbl_pesq_rotulo)

	_lbl_pesq_nome = _rotulo("nada", 16, TEXTO)
	_lbl_pesq_nome.position = Vector2(16.0, 25.0)
	cartao.add_child(_lbl_pesq_nome)

	_lbl_pesq_valor = _rotulo("", 13, SECUNDARIO)
	_lbl_pesq_valor.position = Vector2(160.0, 27.0)
	_lbl_pesq_valor.size = Vector2(184.0, 20.0)
	_lbl_pesq_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cartao.add_child(_lbl_pesq_valor)

	var trilho := _painel(CONTROLE, 16.0, 52.0, 328.0, 4.0, 2, Color(1.0, 1.0, 1.0, 0.0))
	cartao.add_child(trilho)

	_barra_pesquisa = _painel(AMBAR, 16.0, 52.0, 0.0, 4.0, 2, Color(1.0, 1.0, 1.0, 0.0))
	cartao.add_child(_barra_pesquisa)


func _area_avisos(raiz: Control) -> void:
	_pilha_avisos = VBoxContainer.new()
	_pilha_avisos.position = Vector2(1040.0, 72.0)
	_pilha_avisos.size = Vector2(544.0, 300.0)
	_pilha_avisos.alignment = BoxContainer.ALIGNMENT_BEGIN
	_pilha_avisos.add_theme_constant_override("separation", 6)
	_pilha_avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_pilha_avisos)


func _cartao_da_unidade(raiz: Control) -> void:
	_cartao_unidade = _painel(CARTAO, 16.0, 764.0, 380.0, 120.0, 10, BORDA)
	_cartao_unidade.visible = false
	raiz.add_child(_cartao_unidade)

	_lbl_unid_nome = _rotulo("Colono", 17, TEXTO)
	_lbl_unid_nome.position = Vector2(16.0, 12.0)
	_cartao_unidade.add_child(_lbl_unid_nome)

	_lbl_unid_detalhe = _rotulo("", 13, SECUNDARIO)
	_lbl_unid_detalhe.position = Vector2(16.0, 36.0)
	_cartao_unidade.add_child(_lbl_unid_detalhe)

	_btn_fundar = _botao("Fundar cidade  B", true)
	_btn_fundar.position = Vector2(16.0, 70.0)
	_btn_fundar.size = Vector2(168.0, 34.0)
	_btn_fundar.pressed.connect(func(): pedido_fundar.emit())
	_cartao_unidade.add_child(_btn_fundar)

	var solta: Label = _rotulo("Escolha o destino com o botão direito", 12, FRACO)
	solta.position = Vector2(196.0, 78.0)
	solta.size = Vector2(172.0, 20.0)
	_cartao_unidade.add_child(solta)


func _botao_turno(raiz: Control) -> void:
	var b := _botao("Próximo turno  N", true)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = -236.0
	b.offset_top = -68.0
	b.offset_right = -16.0
	b.offset_bottom = -20.0
	b.pressed.connect(func(): pedido_turno.emit())
	raiz.add_child(b)


# ------------------------------------------------------------------ atualização

func atualizar(jogo, selecionada: Dictionary) -> void:
	if _lbl_turno == null:
		return
	var j: Dictionary = jogo.jogador(0)
	var r: Dictionary = jogo.rendimento(0)
	_lbl_turno.text = "Turno %d" % int(jogo.turno)
	_lbl_ouro.text = "Ouro  %d   (+%d)" % [int(j.get("ouro", 0)), int(r.ouro)]
	_lbl_ciencia.text = "Ciência  %d/turno" % int(r.ciencia)
	_lbl_cultura.text = "Cultura  %d   (+%d)" % [int(j.get("cultura", 0)), int(r.cultura)]
	_lbl_cidades.text = "Cidades  %d" % jogo.cidades.size()

	var p: Dictionary = jogo.estado_pesquisa(0)
	var atual := String(p.get("atual", ""))
	if atual == "":
		_lbl_pesq_nome.text = "Escolha uma tecnologia"
		_lbl_pesq_valor.text = ""
		_barra_pesquisa.size.x = 0.0
	else:
		var tec: Dictionary = jogo.tecnologias.get(atual, {})
		var custo: int = jogo.custo_pesquisa(atual)
		var acumulado: int = int(p.get("acumulado", 0))
		_lbl_pesq_nome.text = String(tec.get("nome", atual))
		_lbl_pesq_valor.text = "%d / %d   ·   %d %s" % [acumulado, custo, p.get("concluidas", []).size(),
			"pronta" if p.get("concluidas", []).size() == 1 else "prontas"]
		var pct := 0.0 if custo <= 0 else clampf(float(acumulado) / float(custo), 0.0, 1.0)
		_barra_pesquisa.size.x = roundf(328.0 * pct)

	_cartao_unidade.visible = not selecionada.is_empty()
	if not selecionada.is_empty():
		var rotulo := String(selecionada.tipo).capitalize()
		_lbl_unid_nome.text = "%s %d" % [rotulo, int(selecionada.id)]
		_lbl_unid_detalhe.text = "%d de %d movimentos   ·   casa %d, %d" % [
			int(selecionada.movimentos), int(selecionada.movimentos_max),
			selecionada.tile.x, selecionada.tile.y,
		]
		_btn_fundar.disabled = String(selecionada.tipo) != "colono"


func avisar(texto: String, cor := TEXTO) -> void:
	if _pilha_avisos == null:
		return
	var cartao := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = CARTAO
	estilo.border_color = BORDA
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 12.0
	estilo.content_margin_right = 12.0
	estilo.content_margin_top = 7.0
	estilo.content_margin_bottom = 7.0
	cartao.add_theme_stylebox_override("panel", estilo)
	cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var l: Label = _rotulo(texto, 13, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cartao.add_child(l)

	_pilha_avisos.add_child(cartao)
	while _pilha_avisos.get_child_count() > 4:
		var velho := _pilha_avisos.get_child(0)
		_pilha_avisos.remove_child(velho)
		velho.queue_free()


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


func _botao(texto: String, primario: bool) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color(0.08, 0.09, 0.10) if primario else TEXTO)
	b.add_theme_color_override("font_hover_color", Color(0.08, 0.09, 0.10) if primario else TEXTO)
	b.add_theme_color_override("font_disabled_color", FRACO)

	var base := StyleBoxFlat.new()
	base.set_corner_radius_all(6)
	base.bg_color = AMBAR if primario else CONTROLE
	base.border_color = Color(1.0, 1.0, 1.0, 0.14)
	base.set_border_width_all(1)
	base.content_margin_left = 12.0
	base.content_margin_right = 12.0

	var sobre := base.duplicate()
	sobre.bg_color = (AMBAR * 1.12) if primario else CONTROLE * 1.35

	var pressionado := base.duplicate()
	pressionado.bg_color = (AMBAR * 0.86) if primario else CONTROLE * 0.75

	var desabilitado := base.duplicate()
	desabilitado.bg_color = Color(0.16, 0.18, 0.20)
	desabilitado.border_color = BORDA

	b.add_theme_stylebox_override("normal", base)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)
	b.add_theme_stylebox_override("disabled", desabilitado)
	b.add_theme_stylebox_override("focus", base)
	return b
