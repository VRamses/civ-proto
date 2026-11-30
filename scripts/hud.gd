extends CanvasLayer
# Interface do jogo: barra de recursos, cartão de pesquisa, avisos, cartão da unidade
# e painel da cidade.
# Só desenha o que a simulação informa; nenhuma regra mora aqui.

signal pedido_turno
signal pedido_fundar
signal pedido_produzir(cidade_id: int, item: String)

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

# Painel da cidade: sobreposição lateral direita, abaixo da barra superior e acima
# do botão de turno, para não cobrir nenhum dos dois.
const LARGURA_CIDADE := 380.0
const CIDADE_X := LARGURA - LARGURA_CIDADE - 16.0
const CIDADE_Y := 72.0
const CIDADE_ALTURA := 700.0
const CIDADE_MARGEM := 16.0
const CIDADE_INTERNA := LARGURA_CIDADE - 2.0 * CIDADE_MARGEM
const CIDADE_LINHA := 56.0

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
var _cidade_id := -1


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
	_painel_da_cidade(raiz)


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

	_lbl_dica = _rotulo("Clique numa unidade   ·   botão direito move   ·   B funda cidade   ·   C cidade   ·   N encerra o turno", 13, SECUNDARIO)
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


func _painel_da_cidade(raiz: Control) -> void:
	_painel_cidade = _painel(CARTAO, CIDADE_X, CIDADE_Y, LARGURA_CIDADE, CIDADE_ALTURA, 10, BORDA)
	# O painel consome o clique para o mapa não reagir atrás dele.
	_painel_cidade.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_cidade.visible = false
	raiz.add_child(_painel_cidade)

	_lbl_cid_nome = _rotulo("Cidade", 17, TEXTO)
	_lbl_cid_nome.position = Vector2(CIDADE_MARGEM, 10.0)
	_lbl_cid_nome.size = Vector2(244.0, 24.0)
	_lbl_cid_nome.clip_text = true
	_painel_cidade.add_child(_lbl_cid_nome)

	var fechar_topo := _botao("Fechar", false)
	fechar_topo.position = Vector2(LARGURA_CIDADE - CIDADE_MARGEM - 84.0, 8.0)
	fechar_topo.size = Vector2(84.0, 28.0)
	fechar_topo.pressed.connect(esconder_cidade)
	_painel_cidade.add_child(fechar_topo)

	_lbl_cid_info = _rotulo("", 13, SECUNDARIO)
	_lbl_cid_info.position = Vector2(CIDADE_MARGEM, 38.0)
	_lbl_cid_info.size = Vector2(CIDADE_INTERNA, 20.0)
	_lbl_cid_info.clip_text = true
	_painel_cidade.add_child(_lbl_cid_info)

	_painel_cidade.add_child(_painel(BORDA, CIDADE_MARGEM, 64.0, CIDADE_INTERNA, 1.0, 0, Color(1.0, 1.0, 1.0, 0.0)))

	_lbl_cid_fila_rotulo = _rotulo("EM PRODUÇÃO", 11, FRACO)
	_lbl_cid_fila_rotulo.position = Vector2(CIDADE_MARGEM, 76.0)
	_painel_cidade.add_child(_lbl_cid_fila_rotulo)

	_lbl_cid_fila_nome = _rotulo("", 16, TEXTO)
	_lbl_cid_fila_nome.position = Vector2(CIDADE_MARGEM, 94.0)
	_lbl_cid_fila_nome.size = Vector2(200.0, 22.0)
	_lbl_cid_fila_nome.clip_text = true
	_painel_cidade.add_child(_lbl_cid_fila_nome)

	_lbl_cid_fila_turnos = _rotulo("", 15, AMBAR)
	_lbl_cid_fila_turnos.position = Vector2(CIDADE_MARGEM + 200.0, 95.0)
	_lbl_cid_fila_turnos.size = Vector2(CIDADE_INTERNA - 200.0, 22.0)
	_lbl_cid_fila_turnos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_painel_cidade.add_child(_lbl_cid_fila_turnos)

	_trilho_cidade = _painel(CONTROLE, CIDADE_MARGEM, 124.0, CIDADE_INTERNA, 4.0, 2, Color(1.0, 1.0, 1.0, 0.0))
	_painel_cidade.add_child(_trilho_cidade)

	_barra_cidade = _painel(AMBAR, CIDADE_MARGEM, 124.0, 0.0, 4.0, 2, Color(1.0, 1.0, 1.0, 0.0))
	_painel_cidade.add_child(_barra_cidade)

	_lbl_cid_fila_progresso = _rotulo("", 12, FRACO)
	_lbl_cid_fila_progresso.position = Vector2(CIDADE_MARGEM, 132.0)
	_lbl_cid_fila_progresso.size = Vector2(CIDADE_INTERNA, 18.0)
	_lbl_cid_fila_progresso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_painel_cidade.add_child(_lbl_cid_fila_progresso)

	# O aviso de perder o acumulado aparece uma vez só, aqui, e não em toda linha da lista.
	_lbl_cid_dica_fila = _rotulo("Trocar a fila perde o acumulado", 12, FRACO)
	_lbl_cid_dica_fila.position = Vector2(CIDADE_MARGEM, 132.0)
	_lbl_cid_dica_fila.size = Vector2(CIDADE_INTERNA - 70.0, 18.0)
	_painel_cidade.add_child(_lbl_cid_dica_fila)

	_lbl_cid_vazio = _rotulo("Nada em produção. Escolha uma unidade ou um edifício.", 13, AMBAR)
	_lbl_cid_vazio.position = Vector2(CIDADE_MARGEM, 96.0)
	_lbl_cid_vazio.size = Vector2(CIDADE_INTERNA, 40.0)
	_lbl_cid_vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_cid_vazio.visible = false
	_painel_cidade.add_child(_lbl_cid_vazio)

	_painel_cidade.add_child(_painel(BORDA, CIDADE_MARGEM, 160.0, CIDADE_INTERNA, 1.0, 0, Color(1.0, 1.0, 1.0, 0.0)))

	var rotulo_lista := _rotulo("PRODUÇÃO DISPONÍVEL", 11, FRACO)
	rotulo_lista.position = Vector2(CIDADE_MARGEM, 172.0)
	_painel_cidade.add_child(rotulo_lista)

	var rolagem := ScrollContainer.new()
	rolagem.position = Vector2(CIDADE_MARGEM - 8.0, 192.0)
	rolagem.size = Vector2(CIDADE_INTERNA + 8.0, 440.0)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_cidade.add_child(rolagem)

	_lista_cidade = VBoxContainer.new()
	_lista_cidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_cidade.add_theme_constant_override("separation", 0)
	rolagem.add_child(_lista_cidade)

	_painel_cidade.add_child(_painel(BORDA, CIDADE_MARGEM, 644.0, CIDADE_INTERNA, 1.0, 0, Color(1.0, 1.0, 1.0, 0.0)))

	var dica_fechar := _rotulo("C também fecha", 12, FRACO)
	dica_fechar.position = Vector2(CIDADE_MARGEM, 662.0)
	_painel_cidade.add_child(dica_fechar)

	var fechar_rodape := _botao("Fechar  Esc", false)
	fechar_rodape.position = Vector2(LARGURA_CIDADE - CIDADE_MARGEM - 128.0, 652.0)
	fechar_rodape.size = Vector2(128.0, 34.0)
	fechar_rodape.pressed.connect(esconder_cidade)
	_painel_cidade.add_child(fechar_rodape)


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


# ------------------------------------------------------------------ painel da cidade

func mostrar_cidade(detalhe: Dictionary) -> void:
	# O chamador entrega o que jogo.cidade_detalhe devolveu; o painel só desenha.
	if _painel_cidade == null:
		return
	var id := int(detalhe.get("id", -1))
	if id < 0:
		esconder_cidade()
		return
	_cidade_id = id
	_painel_cidade.visible = true
	# O painel ocupa a faixa onde os avisos nascem: com ele aberto, os avisos saem de cena
	# em vez de aparecer cortados atrás do cartão. O texto continua no histórico da simulação.
	if _pilha_avisos != null:
		_pilha_avisos.visible = false

	var rival := int(detalhe.get("dono", 0)) != 0
	var producao := int(detalhe.get("producao", 0))
	_lbl_cid_nome.text = String(detalhe.get("nome", "Cidade"))
	var info := "População %d   ·   +%d produção por turno" % [int(detalhe.get("pop", 0)), producao]
	if rival:
		info += "   ·   Rival, só leitura"
	_lbl_cid_info.text = info

	_desenhar_fila(detalhe)
	_desenhar_opcoes(detalhe, rival)


func esconder_cidade() -> void:
	_cidade_id = -1
	if _painel_cidade != null:
		_painel_cidade.visible = false
	if _pilha_avisos != null:
		_pilha_avisos.visible = true


func cidade_em_exibicao() -> int:
	return _cidade_id


func _desenhar_fila(detalhe: Dictionary) -> void:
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
	if not tem_fila:
		_barra_cidade.size.x = 0.0
		return

	var custo := int(detalhe.get("custo", 0))
	var progresso := int(detalhe.get("progresso", 0))
	var producao := int(detalhe.get("producao", 0))
	var restantes := int(detalhe.get("turnos_restantes", -1))
	if restantes < 0 and producao > 0:
		# Sem o número da simulação, o painel estima pelo que falta e pelo rendimento.
		restantes = int(ceil(float(maxi(custo - progresso, 0)) / float(producao)))
	_lbl_cid_fila_nome.text = String(fila.get("nome", ""))
	_lbl_cid_fila_turnos.text = _texto_turnos(restantes)
	_lbl_cid_fila_progresso.text = "%d / %d" % [progresso, custo]
	var pct := 0.0 if custo <= 0 else clampf(float(progresso) / float(custo), 0.0, 1.0)
	_barra_cidade.size.x = roundf(CIDADE_INTERNA * pct)
	_pintar_barra(_barra_cidade, VERDE if (custo > 0 and progresso >= custo) else AMBAR)


func _desenhar_opcoes(detalhe: Dictionary, rival: bool) -> void:
	for filho in _lista_cidade.get_children():
		_lista_cidade.remove_child(filho)
		filho.queue_free()

	var tem_fila := String(_ler_fila(detalhe).get("id", "")) != ""
	var bruta = detalhe.get("opcoes", [])
	if not (bruta is Array):
		return
	var opcoes: Array = bruta
	if opcoes.is_empty():
		_lista_cidade.add_child(_rotulo("Nenhuma opção de produção disponível.", 13, FRACO))
		return
	for item in opcoes:
		if not (item is Dictionary):
			continue
		var op: Dictionary = item
		_lista_cidade.add_child(_linha_da_opcao(op, tem_fila, rival))


func _linha_da_opcao(op: Dictionary, _tem_fila: bool, rival: bool) -> Button:
	# Toda linha tem a mesma altura, bloqueada ou não, para a lista não mudar de
	# tamanho quando um item fica indisponível.
	var item_id := String(op.get("id", ""))
	var bloqueado := _opcao_bloqueada(op)
	var b := _botao_linha()
	b.custom_minimum_size = Vector2(0.0, CIDADE_LINHA)
	b.disabled = bloqueado or rival
	b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL

	var nome := _rotulo(String(op.get("nome", item_id)), 15, TEXTO)
	nome.position = Vector2(12.0, 7.0)
	nome.size = Vector2(200.0, 20.0)
	nome.clip_text = true
	b.add_child(nome)

	var custo := _rotulo("Custo %d" % int(op.get("custo", 0)), 13, AMBAR)
	custo.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	custo.offset_left = -140.0
	custo.offset_right = -12.0
	custo.offset_top = 9.0
	custo.offset_bottom = 27.0
	custo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_child(custo)

	var detalhe := ""
	var cor_detalhe := SECUNDARIO
	if bloqueado:
		detalhe = _motivo_da_opcao(op)
		cor_detalhe = VERMELHO
	else:
		# O aviso de perder o acumulado fica no rodapé, uma vez só, em vez de repetir
		# a mesma frase em toda linha da lista.
		detalhe = "Unidade" if String(op.get("tipo", "")) == "unidade" else "Edifício"
		cor_detalhe = FRACO
	if detalhe != "":
		var d := _rotulo(detalhe, 12, cor_detalhe)
		d.position = Vector2(12.0, 29.0)
		d.size = Vector2(CIDADE_INTERNA - 24.0, 18.0)
		d.clip_text = true
		b.add_child(d)

	if bloqueado:
		b.modulate = Color(1.0, 1.0, 1.0, 0.45)
	elif rival:
		b.modulate = Color(1.0, 1.0, 1.0, 0.55)
	else:
		b.pressed.connect(func(): pedido_produzir.emit(_cidade_id, item_id))
	return b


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
	return motivo


func _pintar_barra(barra: Panel, cor: Color) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(2)
	barra.add_theme_stylebox_override("panel", estilo)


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


func _botao_linha() -> Button:
	# Linha de lista: sem fundo parado, realce no cursor e separador de 1 px na base,
	# para a lista não virar uma pilha de botões cinza.
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_color_override("font_hover_color", TEXTO)
	b.add_theme_color_override("font_disabled_color", FRACO)

	var parado := StyleBoxFlat.new()
	parado.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	parado.border_color = Color(1.0, 1.0, 1.0, 0.06)
	parado.border_width_bottom = 1
	parado.set_corner_radius_all(6)
	parado.content_margin_left = 12.0
	parado.content_margin_right = 12.0

	var sobre := parado.duplicate()
	sobre.bg_color = CONTROLE

	var pressionado := parado.duplicate()
	pressionado.bg_color = CONTROLE * 0.8

	var desabilitado := parado.duplicate()
	desabilitado.bg_color = Color(0.0, 0.0, 0.0, 0.0)

	b.add_theme_stylebox_override("normal", parado)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)
	b.add_theme_stylebox_override("disabled", desabilitado)
	b.add_theme_stylebox_override("focus", sobre)
	return b
