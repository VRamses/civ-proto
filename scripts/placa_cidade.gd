extends CanvasLayer

# Placa de nome da cidade, no desenho do Civilization V: uma pílula escura translúcida flutuando
# acima da cidade, com o nome em caixa alta, a população à esquerda e a defesa à direita.
#
# A placa é desenhada em pixels de tela, não no espaço do mundo: o texto sai nítido e do mesmo
# tamanho em qualquer zoom, que é o que faz o nome valer de longe e de perto. A posição vem do
# ponto do mundo projetado pela câmera, então ela acompanha a cidade quando o mapa anda.
#
# Esta camada só sabe posição e texto. Quem decide se a cidade está visível, de quem ela é e
# quanta defesa tem é a simulação: o main entrega tudo pronto em atualizar().

const T := preload("res://scripts/ui/tokens.gd")
const TemaScript := preload("res://scripts/ui/tema.gd")

const ALTURA := 28.0
const RAIO := 14.0
const BORDA := 2.0
const PADDING := 8.0
# Respiro entre o topo da cidade e o pé da placa, em pixels de tela. Fica na casa dos 30
# porque a marca de domínio flutua acima do telhado e cresce com o zoom: a placa tem de
# começar acima dela, e não em cima. Medir em pixel, e não em unidade de mundo, é o que
# mantém o afastamento igual de perto e de longe.
const FOLGA := 34.0
# A barra do topo do HUD come 40 px, mais 4 de respiro: placa de cidade no canto não passa por
# baixo dela, senão o nome some atrás do turno.
const TOPO_RESERVADO := 44.0
const ESPACO := 6.0
const ALTURA_DO_SEPARADOR := 14.0
# A placa não encolhe abaixo disto, senão "Roma" vira um selo mais estreito que a própria sombra.
const LARGURA_MINIMA := 92.0
const TEXTO_DA_POP := T.TEXTO_2
const TEXTO_DO_NOME := T.TEXTO_3
const TEXTO_DA_DEFESA := T.TEXTO_2
# O FUNDO do HUD é opaco porque é barra; sobre o mapa a placa tem de ser translúcida, e é a
# mesma cor com alfa. A tinta é a do topo, que é a única tinta clara do HUD sobre fundo escuro.
const FUNDO := Color(0.1098, 0.0902, 0.0667, 0.86)
const TINTA := Color(0.9529, 0.9333, 0.902, 1.0)
const TINTA_FRACA := Color(0.7922, 0.7451, 0.651, 1.0)

# O clique na placa é do jogador, não do mapa (ressalva 13 do dono): com uma unidade estacionada
# na cidade, o hexágono e o nome disputavam o mesmo clique e escolher um dos dois era sorte. A
# placa fica acima do telhado, então ela rouba o clique só do próprio retângulo e devolve o id da
# cidade; quem decide o que abrir é o main, que é quem conhece o dono dela.
signal pedido_cidade(id: int)

var raiz: Control = null
var _placas := {}
var _fonte_do_nome: Font = null
var _fonte_do_numero: Font = null


func montar() -> void:
	raiz = Control.new()
	raiz.name = "PlacasDeCidade"
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_fonte_do_nome = TemaScript.fonte_de_grupo()
	_fonte_do_numero = TemaScript.fonte_para(TEXTO_DA_POP)
	# O tema da árvore cobre o que nasceu aqui: sem esta chamada os rótulos da placa sairiam na
	# fonte do motor numa tela onde todo o resto já está na família do documento.
	TemaScript.aplicar(raiz)


func apagar() -> void:
	for id in _placas.keys():
		var no: Control = _placas[id].no
		if no != null and is_instance_valid(no):
			no.queue_free()
	_placas.clear()
	if raiz != null and is_instance_valid(raiz):
		raiz.queue_free()
	raiz = null


func atualizar(lista: Array, cam: Camera3D, tela: Vector2) -> void:
	# Cada item: id, nome, pop, defesa, se_defende, cor (do dono), mundo (Vector3), visivel.
	if raiz == null:
		return
	if _fonte_do_nome == null:
		_fonte_do_nome = TemaScript.fonte_de_grupo()
	if _fonte_do_numero == null:
		_fonte_do_numero = TemaScript.fonte_para(TEXTO_DA_POP)
	var vistos := {}
	for item in lista:
		var id := int(item.get("id", -1))
		if id < 0:
			continue
		vistos[id] = true
		var placa: Dictionary = _placas.get(id, {})
		if placa.is_empty():
			placa = _criar()
			# O id mora no nó porque o clique chega sem argumento: o gui_input só diz qual
			# retângulo foi tocado.
			placa.no.set_meta("cidade", id)
			_placas[id] = placa
		var assinatura := _assinatura(item)
		if String(placa.assinatura) != assinatura:
			_preencher(placa, item, assinatura)
		var no: Control = placa.no
		if cam == null or not bool(item.get("visivel", false)):
			no.visible = false
			continue
		var mundo: Vector3 = item.get("mundo", Vector3.ZERO)
		# Cidade atrás da câmera não tem ponto na tela: unproject devolveria uma coordenada
		# espelhada e a placa apareceria do lado errado do mapa.
		if cam.is_position_behind(mundo):
			no.visible = false
			continue
		no.visible = true
		var largura := float(placa.largura)
		var p := cam.unproject_position(mundo)
		var x := clampf(p.x - largura * 0.5, FOLGA, maxf(FOLGA, tela.x - largura - FOLGA))
		var y := p.y - ALTURA - FOLGA
		y = clampf(y, TOPO_RESERVADO, maxf(TOPO_RESERVADO, tela.y - ALTURA - FOLGA))
		no.position = Vector2(round(x), round(y))
	for id in _placas.keys():
		if not vistos.has(id):
			var velho: Control = _placas[id].no
			if velho != null and is_instance_valid(velho):
				velho.queue_free()
			_placas.erase(id)


func ficha() -> Array:
	# O que a suíte lê para provar a placa: nome, número e retângulo na tela de cada cidade.
	# Mora aqui porque medir por dentro do nó é o único jeito de saber o que o jogador vê.
	# "clicavel" existe para a prova do clique no nome (ressalva 13): se a placa não receber
	# evento, o pedido nunca sai, e isso não aparece no desenho.
	var saida := []
	for id in _placas.keys():
		var placa: Dictionary = _placas[id]
		var no: Control = placa.no
		if no == null or not is_instance_valid(no):
			continue
		saida.append({"id": int(id), "nome": String(placa.nome_texto), "pop": int(placa.pop_valor),
			"defesa": int(placa.defesa_valor), "se_defende": bool(placa.se_defende),
			"visivel": no.visible, "clicavel": no.mouse_filter == Control.MOUSE_FILTER_STOP,
			"retangulo": Rect2(no.position, Vector2(float(placa.largura), ALTURA))})
	return saida


func no_da_placa(id: int) -> Control:
	# O retângulo que o jogador toca. Existe para a prova do clique chegar ao mesmo nó que o motor
	# entrega ao mouse, e não a uma cópia montada pela suíte.
	var placa: Dictionary = _placas.get(id, {})
	if placa.is_empty():
		return null
	return placa.no


func _ao_clicar_na_placa(evento: InputEvent, no: Control) -> void:
	# Só o botão esquerdo pede a cidade: o direito é o do mapa e o resto do mouse não tem assunto
	# aqui. O evento é aceito para o clique não atravessar e virar seleção de unidade embaixo.
	var clique := evento as InputEventMouseButton
	if clique == null or clique.button_index != MOUSE_BUTTON_LEFT or not clique.pressed:
		return
	var id := int(no.get_meta("cidade", -1))
	if id < 0:
		return
	no.accept_event()
	pedido_cidade.emit(id)


func _assinatura(item: Dictionary) -> String:
	# O que muda o desenho da placa. Enquanto o nome, a população e a defesa não mudam, a placa
	# não é remedida: medir fonte a cada quadro seria caro e o resultado seria o mesmo.
	return "%s|%d|%d|%s" % [String(item.get("nome", "")), int(item.get("pop", 0)),
		int(item.get("defesa", 0)), bool(item.get("se_defende", false))]


func _criar() -> Dictionary:
	var no := Control.new()
	# A raiz da camada continua atravessável e cada placa recebe o clique: é o retângulo do nome
	# que responde, e o resto do mapa segue clicável por baixo dela.
	no.mouse_filter = Control.MOUSE_FILTER_STOP
	no.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	no.gui_input.connect(_ao_clicar_na_placa.bind(no))
	raiz.add_child(no)

	var borda := Panel.new()
	borda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(borda)

	var fundo := Panel.new()
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(fundo)

	var pop := _rotulo(TEXTO_DA_POP, TINTA_FRACA, _fonte_do_numero)
	no.add_child(pop)
	var sep_a := _separador()
	no.add_child(sep_a)
	var nome := _rotulo(TEXTO_DO_NOME, TINTA, _fonte_do_nome)
	no.add_child(nome)
	var sep_b := _separador()
	no.add_child(sep_b)
	var defesa := _rotulo(TEXTO_DA_DEFESA, TINTA_FRACA, _fonte_do_numero)
	no.add_child(defesa)

	return {"no": no, "borda": borda, "fundo": fundo, "lbl_pop": pop, "sep_a": sep_a,
		"lbl_nome": nome, "sep_b": sep_b, "lbl_def": defesa, "assinatura": "",
		"largura": LARGURA_MINIMA, "nome_texto": "", "pop_valor": 0, "defesa_valor": 0,
		"se_defende": false}


func _rotulo(tamanho: int, cor: Color, fonte: Font) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", tamanho)
	lbl.add_theme_color_override("font_color", cor)
	if fonte != null:
		lbl.add_theme_font_override("font", fonte)
	return lbl


func _separador() -> ColorRect:
	var linha := ColorRect.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.color = Color(TINTA.r, TINTA.g, TINTA.b, 0.28)
	linha.size = Vector2(1.0, ALTURA_DO_SEPARADOR)
	return linha


func _preencher(placa: Dictionary, item: Dictionary, assinatura: String) -> void:
	var nome := String(item.get("nome", "")).to_upper()
	var pop := int(item.get("pop", 0))
	var defesa := int(item.get("defesa", 0))
	var se_defende := bool(item.get("se_defende", false))
	var cor: Color = item.get("cor", Color(0.6, 0.6, 0.6))

	var lbl_nome: Label = placa.lbl_nome
	lbl_nome.text = nome
	var lbl_pop: Label = placa.lbl_pop
	lbl_pop.text = str(pop)
	var lbl_def: Label = placa.lbl_def
	# "DEF 6" diz o que o número é; um 6 solto no canto não diz nada. Quando a cidade não se
	# defende o número é zero e a tinta é a de aviso, que é a leitura que o jogador tem de fazer.
	lbl_def.text = "DEF %d" % defesa
	lbl_def.add_theme_color_override("font_color", TINTA_FRACA if se_defende else T.AMBAR)

	var largura_pop := _largura_do_texto(lbl_pop)
	var largura_nome := _largura_do_texto(lbl_nome)
	var largura_def := _largura_do_texto(lbl_def)
	var largura: float = PADDING + largura_pop + ESPACO + 1.0 + ESPACO + largura_nome \
		+ ESPACO + 1.0 + ESPACO + largura_def + PADDING
	largura = maxf(LARGURA_MINIMA, round(largura))
	placa.largura = largura

	var no: Control = placa.no
	no.size = Vector2(largura, ALTURA)

	var borda: Panel = placa.borda
	var sb_borda := StyleBoxFlat.new()
	sb_borda.bg_color = cor
	sb_borda.set_corner_radius_all(int(RAIO))
	borda.add_theme_stylebox_override("panel", sb_borda)
	borda.position = Vector2.ZERO
	borda.size = Vector2(largura, ALTURA)

	var fundo: Panel = placa.fundo
	var sb_fundo := StyleBoxFlat.new()
	sb_fundo.bg_color = FUNDO
	sb_fundo.set_corner_radius_all(int(RAIO - BORDA))
	fundo.add_theme_stylebox_override("panel", sb_fundo)
	fundo.position = Vector2(BORDA, BORDA)
	fundo.size = Vector2(largura - BORDA * 2.0, ALTURA - BORDA * 2.0)

	var x := PADDING
	_centrar(lbl_pop, x, largura_pop)
	x += largura_pop + ESPACO
	var sep_a: ColorRect = placa.sep_a
	sep_a.position = Vector2(round(x), round((ALTURA - ALTURA_DO_SEPARADOR) * 0.5))
	x += 1.0 + ESPACO
	_centrar(lbl_nome, x, largura_nome)
	x += largura_nome + ESPACO
	var sep_b: ColorRect = placa.sep_b
	sep_b.position = Vector2(round(x), round((ALTURA - ALTURA_DO_SEPARADOR) * 0.5))
	x += 1.0 + ESPACO
	_centrar(lbl_def, x, largura_def)

	placa.nome_texto = nome
	placa.pop_valor = pop
	placa.defesa_valor = defesa
	placa.se_defende = se_defende
	placa.assinatura = assinatura


func _centrar(lbl: Label, x: float, largura: float) -> void:
	# Rótulo com tamanho próprio e alinhamento à esquerda: a altura vem da fonte, e centrar por
	# ela é o que deixa população, nome e defesa na mesma linha de base.
	var tamanho: int = lbl.get_theme_font_size("font_size")
	var altura_da_linha := 0.0
	var fonte := lbl.get_theme_font("font")
	if fonte != null:
		altura_da_linha = fonte.get_height(tamanho)
	lbl.size = Vector2(largura, altura_da_linha)
	lbl.position = Vector2(round(x), round((ALTURA - altura_da_linha) * 0.5))


func _largura_do_texto(lbl: Label) -> float:
	var tamanho: int = lbl.get_theme_font_size("font_size")
	var fonte := lbl.get_theme_font("font")
	if fonte == null:
		return float(lbl.text.length() * 8)
	return fonte.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
