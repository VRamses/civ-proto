extends "res://scripts/hud/telas.gd"
# Interface do jogo, camada dos atalhos: o cartão do F1, a busca que só aparece acima de
# 30 linhas e o que a legenda esconde e devolve. Herda de hud/telas.gd e é a última camada
# antes da fachada (hud.gd), que só monta e atualiza a HUD e fecha as sobreposições.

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


# Recria as linhas do cartão para a lista recebida. O cartão de hoje chama com os 27 atalhos do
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
	# A divisão é a do catálogo de 27 (16 de mapa e 11 de tela); a lista curta é aparada no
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
	# O cartão de 27 (16 de mapa e 11 de tela) cresce de 420 para 454, o necessário para a
	# última linha não cair fora; 30 itens (16 numa coluna e 14 na outra) também param em 454.
	# Acima de 30 quem assume é o modo busca, então este crescimento tem teto: 454 px no máximo.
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
