extends "res://scripts/hud/cartao.gd"
# Interface do jogo, camada das telas: o menu, as configurações, a partida nova, a tela de
# tecnologia, a diplomacia, a placa de escolhas, o tutorial e o progresso, o fim de partida e
# o ajuste de tela. Herda de hud/cartao.gd; os atalhos (hud/atalhos.gd) herdam desta, e a
# HUD (hud.gd) é a fachada.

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
	# Ancorado pelo pé, não pelo topo: em tela mais larga que 16:9 o quadro lógico perde altura
	# (790 em 3440x1440) e um topo fixo em 468 faria o cartão descer sobre o botão do turno e o
	# minimapa, que agora dividem o canto esquerdo. O valor 300 é a folga que o cartão mais alto
	# (132) deixa abaixo dele em 1600x900, onde começa o botão em 630.
	_painel_prog.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_painel_prog.offset_left = PROG_X
	_painel_prog.offset_right = PROG_X + PROG_LARGURA
	_painel_prog.offset_top = -PROG_FUNDO - PROG_ALTURA
	_painel_prog.offset_bottom = -PROG_FUNDO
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

	# O dono tirou o cartão da vitória porque ele ficava na cara, e agora quer o cartão de volta
	# sem que ele volte a ocupar o canto sozinho: a porta de entrada é esta aba, colada no topo
	# do cartão (32 px de altura e 4 px de respiro até ele). Ela nasce escondida e só aparece
	# quando o tutorial termina, o mesmo instante em que o cartão troca de conteúdo. Fica
	# depois do painel na árvore para o anel de foco, que cresce para fora, não ficar por baixo.
	_aba_vitoria = _botao("Vitória", false)
	_aba_vitoria.name = "AbaVitoria"
	# A aba anda colada no topo do cartão, que agora é ancorado pelo pé (ver _ajustar abaixo).
	_aba_vitoria.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_aba_vitoria.offset_left = PROG_X
	_aba_vitoria.offset_right = PROG_X + 104.0
	_aba_vitoria.offset_top = -PROG_FUNDO - PROG_ALTURA - 36.0
	_aba_vitoria.offset_bottom = -PROG_FUNDO - PROG_ALTURA - 4.0
	_aba_vitoria.custom_minimum_size = Vector2(104.0, 32.0)
	_aba_vitoria.tooltip_text = "Abrir o caminho da vitória"
	_aba_vitoria.visible = false
	_aba_vitoria.pressed.connect(alternar_vitoria)
	raiz.add_child(_aba_vitoria)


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
	_painel_prog.offset_top = -PROG_FUNDO - altura
	_painel_prog.offset_bottom = -PROG_FUNDO
	_painel_prog.offset_right = PROG_X + PROG_LARGURA
	_lbl_prog_texto.size = Vector2(PROG_LARGURA - 32.0, altura - 60.0)
	_lbl_prog_rodape.position.y = altura - 26.0
	if _aba_vitoria != null:
		_aba_vitoria.offset_top = -PROG_FUNDO - altura - 36.0
		_aba_vitoria.offset_bottom = -PROG_FUNDO - altura - 4.0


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

	# O líder é o assunto do dossiê: a linha maior leva o título com o epíteto (campo
	# `titulo` do dado) e o povo vem abaixo, menor, como contexto. O arquivo guarda o povo
	# em `nome` por herança, então a tela lê pelo sentido; os nomes dos rótulos continuam
	# os antigos (`_lbl_dip_nome` é o líder, `_lbl_dip_lider` é o povo) porque o resto do
	# HUD e as provas já os conhecem assim.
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


## As duas linhas do cabeçalho do dossiê, na ordem em que a tela as desenha: a maior com o
## líder (campo `titulo` do dado) e a menor com o povo (campo `nome`). O arquivo guarda o povo
## em `nome` por herança, então a leitura é por sentido. Sem título, o povo sobe para a linha
## maior e a menor fica vazia: o cartão de erro abre com "Rival", não com um buraco no topo.
static func linhas_do_lider(dados: Dictionary) -> Array[String]:
	var lider := String(dados.get("titulo", ""))
	var povo := String(dados.get("nome", "Outro povo"))
	if lider == "":
		return [povo, ""]
	return [lider, povo]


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
	# O líder é quem fala, então ocupa a linha maior; o povo fica na linha menor e segue
	# também na placa ao lado do retrato. As duas linhas saem da mesma função que a prova
	# lê, para a ordem não poder divergir entre o desenho e o teste.
	var linhas := linhas_do_lider(dados)
	_lbl_dip_nome.text = linhas[0]
	_lbl_dip_lider.text = linhas[1]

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
# a placa cai na silhueta vetorial e a legenda fica em branco, em vez de a tela abrir com um
# retângulo de papel vazio. A legenda é o povo, que é de quem o rosto é; o nome do líder já
# está na linha maior do dossiê.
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


# A placa espelho: a legenda dela não repete o nome do povo, que já está na fita do topo e na
# linha menor do dossiê. Ela responde o que a outra placa responde (de quem é aquele rosto), e
# a resposta do seu lado é "VOCÊ". A faixa leva a cor do seu povo, então as duas placas se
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


## A frase que identifica o líder: primeiro ele, com o epíteto, e depois o povo entre
## parênteses. O parêntese evita a corrente de "da ... da" que uma vírgula criaria quando o
## epíteto já traz artigo ("Vitória, a Rainha do Império (Inglaterra)"). Sem uma das partes,
## devolve só a que existe, sem parêntese vazio.
static func frase_do_lider(lider: String, povo: String) -> String:
	if lider.is_empty():
		return povo
	if povo.is_empty():
		return lider
	return "%s (%s)" % [lider, povo]


func texto_do_lider() -> String:
	if _lbl_dip_nome == null or _lbl_dip_lider == null:
		return ""
	return frase_do_lider(_lbl_dip_nome.text, _lbl_dip_lider.text)


## As duas linhas do cabeçalho, na ordem em que a tela as desenha: a maior com o líder e a
## menor com o povo. A prova de tela confere a ordem por aqui, sem escavar os rótulos.
func linhas_do_lider_na_tela() -> Array[String]:
	if _lbl_dip_nome == null or _lbl_dip_lider == null:
		return []
	return [_lbl_dip_nome.text, _lbl_dip_lider.text]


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
	# Enquanto o tutorial corre, a aba da vitória não existe para o jogador: o cartão do canto
	# ainda é a dica do passo, e abrir o caminho da vitória por cima dela trocaria a lição.
	_vitoria_aberta = false
	if _aba_vitoria != null:
		_aba_vitoria.visible = false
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


func focar_controle_inicial() -> bool:
	# Com o mapa livre o Tab entra pelo unico botao fixo do HUD, a aba Vitoria. Sem foco
	# anterior o Godot nao escolhe um primeiro controle sozinho; a tecla e recebida aqui e
	# entrega o foco a aba, que continua sendo um botao normal para o Enter abrir e fechar.
	if _aba_vitoria != null and _aba_vitoria.is_visible_in_tree():
		_aba_vitoria.grab_focus()
		return true
	return false


func mostrar_meta(dados: Dictionary) -> void:
	# O cartão "RUMO À VITÓRIA" saiu da tela em 05/12/2026 a pedido do dono e voltou como aba
	# em 14/12/2026 (item 8 do doc 100): o texto continua sendo escrito para o cartão e para o
	# rodapé de legado, mas ele nasce fechado e só a aba Vitória o abre. A cena chama este
	# método em toda atualização do HUD, então nada aqui pode fechar um cartão que o jogador
	# abriu: _vitoria_aberta manda, e a aba só reaparece quando o tutorial já terminou.
	if _painel_prog == null:
		return
	_prog_modo = "meta"
	if _aba_vitoria != null:
		# A partida encerrada tem prioridade: se a tela de fim já está na frente, a aba não
		# pode voltar por cima dela numa atualização tardia do HUD.
		_aba_vitoria.visible = _painel_fim == null or not _painel_fim.visible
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
	# F1 não fecha mais este cartão, então o rodapé não pode prometer o que a tecla não faz:
	# quem fecha é a própria aba, que agora tem o nome do caminho que abre.
	_lbl_prog_rodape.text = "Legado   você %d   ·   outro povo %d   ·   aba fecha" % [
		int(dados.get("legado", 0)), int(dados.get("legado_rival", 0))]
	_pintar_texto(_lbl_prog_rodape, SECUNDARIO)
	_ajustar_cartao_progresso()
	_painel_prog.visible = _vitoria_aberta


func esconder_progresso() -> void:
	# Fechar de vez (menu, tela de fim, partida nova) também zera a escolha da aba: sem isso, o
	# próximo mostrar_meta reabriria um cartão que o jogador já tinha deixado para trás.
	if _painel_prog != null:
		_painel_prog.visible = false
	_vitoria_aberta = false
	_prog_modo = ""
	if _aba_vitoria != null:
		_aba_vitoria.visible = false


func progresso_em_exibicao() -> String:
	if _painel_prog == null or not _painel_prog.visible:
		return ""
	return _prog_modo


func alternar_vitoria() -> bool:
	# A aba só vale quando o tutorial já terminou: durante ele o cartão do canto é a dica do
	# passo, e a aba está escondida. Devolve se o cartão ficou aberto, para o chamador e para
	# a prova não precisarem ler o estado por dentro.
	if _painel_prog == null or _prog_modo != "meta":
		return false
	_vitoria_aberta = not _vitoria_aberta
	_painel_prog.visible = _vitoria_aberta
	return _vitoria_aberta


func vitoria_em_exibicao() -> bool:
	return _painel_prog != null and _painel_prog.visible \
		and _prog_modo == "meta" and _vitoria_aberta


func alternar_progresso() -> bool:
	# F1 liga e desliga o cartão do tutorial; o estado fica no HUD para a cena não precisar
	# guardar. O caminho da vitória tem porta própria (a aba), então F1 não o abre nem o fecha:
	# o dono pediu a aba dedicada e a tecla continua sendo só a dica do tutorial.
	_prog_escondido = not _prog_escondido
	if _painel_prog != null and _prog_modo != "meta":
		_painel_prog.visible = not _prog_escondido and _prog_modo != ""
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
	# O esconder_progresso já tira a aba; repetir aqui deixa explícito que a tela de fim cobre
	# o canto inteiro, e não só o cartão, mesmo que o estado mude entre as duas chamadas.
	if _aba_vitoria != null:
		_aba_vitoria.visible = false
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
