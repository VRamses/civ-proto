extends "res://scripts/hud/faixa.gd"
# Interface do jogo, camada dos cartões: o cartão da unidade, o da prévia de ataque, o painel
# de promoção, o painel da cidade e o painel da casa. Herda de hud/faixa.gd; as telas e os
# atalhos (hud/telas.gd e hud/atalhos.gd) herdam desta camada, e a HUD (hud.gd) é a fachada.

const TERRITORIO := preload("res://scripts/sim/territorio.gd")
# Rótulo de cada chave de rendimento na tela. A ordem de exibição é a de TERRITORIO.CHAVES,
# a mesma que a casa usa, para o painel da cidade e o da casa contarem do mesmo jeito.
const ROTULOS_DO_RENDIMENTO := {
	"comida": "Comida",
	"producao": "Produção",
	"ouro": "Ouro",
	"ciencia": "Ciência",
	"cultura": "Cultura",
}

func _cartao_da_unidade(raiz: Control) -> void:
	# O cartão tem duas linhas de conteúdo antes das ações: nome com vida e detalhe. A
	# linha de ações fica no fluxo abaixo delas, e a ajuda fecha o cartão. Cartão sem ação
	# encolhe até a ajuda, em vez de guardar um vão vazio no rodapé.
	_cartao_unidade = _painel(CARTAO, UNIDADE_X, UNIDADE_Y, UNIDADE_LARGURA, UNIDADE_ALTURA,
		T.RAIO_CARTAO, BORDA, true)
	# Preso no canto inferior direito: em tela mais alta que 16:9 o cartão desce junto com o
	# canto em vez de ficar boiando no meio, e em tela mais estreita ele acompanha a borda.
	_ancorar_a_direita(_cartao_unidade, T.MARGEM_TELA)
	_ancorar_a_esquerda_e_embaixo(_cartao_unidade, T.MARGEM_TELA)
	_cartao_unidade.visible = false
	raiz.add_child(_cartao_unidade)
	# Verde de unidade na lombada: o mesmo gesto de identificação do cartão de pesquisa, para
	# a família do cartão ser dita pela cor antes do texto.
	_faixa_unidade = _faixa_do_cartao(_cartao_unidade, VERDE, UNIDADE_ALTURA)

	_lbl_unid_nome = _rotulo("Colono", T.TEXTO_CORPO, TEXTO)
	_lbl_unid_nome.position = Vector2(16.0, 10.0)
	_lbl_unid_nome.size = Vector2(180.0, 24.0)
	_lbl_unid_nome.clip_text = true
	_lbl_unid_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_unidade.add_child(_lbl_unid_nome)

	_lbl_unid_vida = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_unid_vida.position = Vector2(196.0, 13.0)
	_lbl_unid_vida.size = Vector2(148.0, 20.0)
	_lbl_unid_vida.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cartao_unidade.add_child(_lbl_unid_vida)

	# Barra de vida: trilho fixo e preenchimento proporcional a VIDA_CHEIA.
	_trilho_unidade = _painel(T.CARTAO_ALTO, 16.0, 40.0, UNIDADE_INTERNA, 4.0, T.RAIO_BARRA, BORDA)
	_cartao_unidade.add_child(_trilho_unidade)

	_barra_unidade = _painel(VERDE, 16.0, 40.0, 0.0, 4.0, T.RAIO_BARRA, T.SEM_BORDA)
	_cartao_unidade.add_child(_barra_unidade)

	_lbl_unid_detalhe = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_unid_detalhe.position = Vector2(16.0, 52.0)
	_lbl_unid_detalhe.size = Vector2(UNIDADE_INTERNA, 20.0)
	_lbl_unid_detalhe.clip_text = true
	_lbl_unid_detalhe.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cartao_unidade.add_child(_lbl_unid_detalhe)

	# A grade comporta oito ações, e a fileira de uma unidade nunca passa de cinco: cada botão
	# nasce com o rótulo e a tecla da tabela, sem uma segunda cópia do texto aqui. Só o
	# trabalhador carrega o Construir, então oito slots cobrem todas as combinações.
	_btn_atacar = _acao(ACOES.ROTULOS[ACOES.ATACAR], false)
	_btn_atacar.pressed.connect(_pedir_atacar)
	_btn_atacar.visible = false
	_apagar_controle(_btn_atacar, true)
	_cartao_unidade.add_child(_btn_atacar)

	_btn_fundar = _acao(ACOES.ROTULOS[ACOES.FUNDAR], true)
	_btn_fundar.pressed.connect(func(): pedido_fundar.emit())
	_cartao_unidade.add_child(_btn_fundar)

	# Construir é a ação do trabalhador: ele ergue a melhoria que o cartão julgou possível na
	# casa onde está. A ordem leva o id da melhoria, não um "constrói o que der".
	_btn_melhorar = _acao(ACOES.ROTULOS[ACOES.MELHORAR], false)
	_btn_melhorar.pressed.connect(_pedir_acao.bind(ACOES.MELHORAR))
	_cartao_unidade.add_child(_btn_melhorar)

	# Parar a rota é ordem do jogador: o botão só entra na linha quando a unidade tem rota
	# agendada, porque sem rota não existe o que parar.
	_btn_parar = _acao(ACOES.ROTULOS[ACOES.PARAR], false)
	_btn_parar.pressed.connect(_pedir_parar)
	_cartao_unidade.add_child(_btn_parar)

	# As ações que cada tipo de unidade tem nascem todas aqui e só aparecem quando a tabela
	# manda: assim a fileira não depende de quem chegou por último nem de ordem de criação.
	_btn_explorar = _acao(ACOES.ROTULOS[ACOES.EXPLORAR], false)
	_btn_explorar.pressed.connect(_pedir_acao.bind(ACOES.EXPLORAR))
	_cartao_unidade.add_child(_btn_explorar)

	_btn_fortificar = _acao(ACOES.ROTULOS[ACOES.FORTIFICAR], false)
	_btn_fortificar.pressed.connect(_pedir_acao.bind(ACOES.FORTIFICAR))
	_cartao_unidade.add_child(_btn_fortificar)

	# Promover não manda ordem como as outras: abre a lista, porque a promoção precisa de nome.
	_btn_promover = _acao(ACOES.ROTULOS[ACOES.PROMOVER], false)
	_btn_promover.pressed.connect(_abrir_promocao)
	_cartao_unidade.add_child(_btn_promover)

	_btn_dormir = _acao(ACOES.ROTULOS[ACOES.DORMIR], false)
	_btn_dormir.pressed.connect(_pedir_acao.bind(ACOES.DORMIR))
	_cartao_unidade.add_child(_btn_dormir)

	_btn_desbandar = _acao(ACOES.ROTULOS[ACOES.DESBANDAR], false)
	_btn_desbandar.pressed.connect(_pedir_acao.bind(ACOES.DESBANDAR))
	_cartao_unidade.add_child(_btn_desbandar)

	_lbl_unid_ajuda = _rotulo("Botão direito move", T.TEXTO_NOTA, SECUNDARIO)
	_lbl_unid_ajuda.position = Vector2(float(T.MARGEM_CARTAO), UNIDADE_Y_DA_AJUDA)
	_lbl_unid_ajuda.size = Vector2(UNIDADE_INTERNA, UNIDADE_ALTURA_DA_AJUDA)
	_cartao_unidade.add_child(_lbl_unid_ajuda)

	_linha_de_acoes()


func _acao(texto: String, primaria: bool) -> Button:
	# Botão de ação do cartão: herda cor, borda, raio e os quatro estados do botão comum, e
	# o que muda vem dos tokens, não de número solto. A tipografia é a de ação (13 px) e a
	# medida é a coluna fixa do fluxo: toda ação tem o mesmo tamanho, então nenhuma fica maior
	# ou menor por causa do texto que carrega. O cartão único tem 360 px e a coluna da grade
	# caiu para 104; com o respiro de 8 px o rótulo mais longo (Construir) cabe sem empurrar o
	# botão para 108 e estourar a fileira de três colunas.
	var botao := _botao(texto, primaria)
	botao.add_theme_font_size_override("font_size", T.TEXTO_ACAO)
	for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
		var caixa: StyleBox = botao.get_theme_stylebox(estado)
		if caixa is StyleBoxFlat:
			var estilo: StyleBoxFlat = caixa
			estilo.content_margin_left = float(T.ESPACO_2)
			estilo.content_margin_right = float(T.ESPACO_2)
	botao.custom_minimum_size = Vector2(UNIDADE_LARGURA_DA_GRADE, UNIDADE_ALTURA_DA_ACAO)
	botao.size = botao.custom_minimum_size
	return botao


func _linha_de_acoes() -> void:
	# Fluxo da esquerda para a direita: o botão que não vale para a unidade sai da linha e o
	# seguinte encosta no primeiro, sem buraco no meio. Entra a ação de classe (Atacar de quem
	# tem força, Fundar do colono) e o Parar de quem tem rota. Ação de classe sem possibilidade
	# fica apagada e escreve o motivo na ajuda; classe que não tem a ação não ganha botão
	# nenhum, porque condição normal da classe não é erro do jogador. Sem ação nenhuma a ajuda
	# sobe para a linha dos botões com a frase do estado vazio, e o cartão encolhe sem vão.
	if _cartao_unidade == null:
		return
	var botoes := _botoes_das_acoes()
	for chave in botoes.keys():
		var escondido: Button = botoes[chave]
		if escondido != null:
			escondido.visible = false
	var acoes := []
	for item in _acoes_da_unidade:
		var botao: Button = botoes.get(String(item.get("id", "")), null)
		if botao == null:
			continue
		botao.visible = true
		# O rótulo vem da tabela a cada atualização: o Construir do trabalhador leva o nome da
		# obra que ele vai erguer, então o texto do botão não pode ficar preso ao da criação.
		botao.text = String(item.get("rotulo", botao.text))
		_apagar_controle(botao, not bool(item.get("disponivel", false)))
		acoes.append({"botao": botao, "colunas": maxi(1, int(item.get("colunas", 1)))})
	# Grade de três colunas, da esquerda para a direita e de cima para baixo, na ordem da
	# tabela de ações: cinco ações cabem em duas fileiras e o cartão cresce para cima (ele é
	# ancorado no rodapé), nunca para fora da tela. O item pode pedir mais de uma coluna: é o
	# caso do Construir do trabalhador, que escreve o nome da obra no rótulo.
	var colunas := UNIDADE_COLUNAS_DA_ACAO
	var y_das_acoes := UNIDADE_Y_DAS_ACOES
	if _previa_aberta:
		# A prévia ocupa uma faixa entre o detalhe e os botões; a grade desce inteira e o
		# cartão cresce para cima, sem cobrir nenhum botão.
		y_das_acoes += UNIDADE_PREVIA_ALTURA + UNIDADE_PREVIA_VAO
	var fileira := 0
	var usadas := 0
	var altura_das_fileiras := 0
	for acao in acoes:
		var botao: Button = acao["botao"]
		var vao := mini(int(acao["colunas"]), colunas)
		if usadas + vao > colunas:
			fileira += 1
			usadas = 0
		var largura := float(vao) * UNIDADE_LARGURA_DA_GRADE + float(vao - 1) * float(T.ESPACO_2)
		botao.custom_minimum_size = Vector2(largura, UNIDADE_ALTURA_DA_ACAO)
		botao.size = botao.custom_minimum_size
		botao.position = Vector2(
			float(T.MARGEM_CARTAO) + float(usadas) * (UNIDADE_LARGURA_DA_GRADE + float(T.ESPACO_2)),
			y_das_acoes + float(fileira) * UNIDADE_PASSO_DA_FILEIRA)
		usadas += vao
	var fileiras := 0 if acoes.is_empty() else fileira + 1
	var altura_dos_botoes := y_das_acoes + float(fileiras) * UNIDADE_PASSO_DA_FILEIRA
	var altura := altura_dos_botoes + UNIDADE_ALTURA_DA_AJUDA + T.ESPACO_2
	if _lbl_unid_ajuda != null:
		_lbl_unid_ajuda.position.y = altura_dos_botoes
		_lbl_unid_ajuda.text = _texto_da_ajuda()
		# O motivo do botão apagado é leitura neutra: vermelho é de recusa depois que o
		# jogador agiu, e uma condição normal da classe nunca foi erro dele.
		_pintar_texto(_lbl_unid_ajuda, SECUNDARIO)
	_cartao_unidade.size.y = altura
	# Ancorado pelo canto inferior direito: com a segunda fileira ou com a prévia o cartão
	# cresce para cima e continua inteiro dentro da tela. Mexer só na altura deixaria a base
	# fora do canto; mexer só na âncora horizontal deixaria o pé fora da margem.
	_ancorar_a_direita(_cartao_unidade, T.MARGEM_TELA)
	_ancorar_a_esquerda_e_embaixo(_cartao_unidade, T.MARGEM_TELA)
	# A lombada acompanha o cartão: ela é o que fecha a peça visualmente e não pode parar no
	# meio quando a unidade ganha a segunda fileira de ações.
	if _faixa_unidade != null:
		_faixa_unidade.size.y = maxf(altura - 20.0, 8.0)


func _texto_da_ajuda() -> String:
	# Ajuda do cartão: o motivo do primeiro botão apagado, na ordem da fileira, que é a ordem em
	# que o jogador os vê. Com tudo aceso, o trabalhador diz o que vai erguer e em quantos turnos
	# (o clique precisa ter nome e preço na tela), depois a nota do tipo e, para quem não tem
	# nota, a frase de movimento. Nenhuma das frases acusa o jogador.
	for item in _acoes_da_unidade:
		if bool(item.get("disponivel", true)):
			continue
		var motivo := String(item.get("motivo", ""))
		if motivo != "":
			return motivo
	if _unidade_pode_melhorar and not _unidade_melhoria.is_empty():
		return _frase_da_obra()
	var nota := ACOES.nota(_unidade_tipo)
	if nota != "":
		return nota
	return "Botão direito move"


func _frase_da_obra() -> String:
	# Nome e turnos da melhoria oferecida: "Fazenda: 4 turnos de obra". Singular só para a obra
	# de um turno, que é o piso de melhorias.gd.
	var nome := String(_unidade_melhoria.get("nome", ""))
	var turnos := int(_unidade_melhoria.get("turnos", 0))
	if nome.is_empty() or turnos <= 0:
		return "Botão direito move"
	return "%s: %d %s de obra" % [nome, turnos, "turno" if turnos == 1 else "turnos"]


func _botoes_das_acoes() -> Dictionary:
	# O nome de cada ação é o mesmo da tabela da simulação: é o que liga o item julgado ao
	# botão que já existe, sem o painel guardar uma segunda cópia da lista.
	return {
		ACOES.ATACAR: _btn_atacar,
		ACOES.FUNDAR: _btn_fundar,
		ACOES.MELHORAR: _btn_melhorar,
		ACOES.EXPLORAR: _btn_explorar,
		ACOES.FORTIFICAR: _btn_fortificar,
		ACOES.PROMOVER: _btn_promover,
		ACOES.DORMIR: _btn_dormir,
		ACOES.PARAR: _btn_parar,
		ACOES.DESBANDAR: _btn_desbandar,
	}


func _painel_das_promocoes(raiz: Control) -> void:
	# Placa própria, encostada acima do cartão da unidade: escolher promoção é decisão, e a
	# lista tem nome e efeito, o que não cabe na grade de três colunas dos botões de postura.
	_painel_promocao = _painel(CARTAO, PROMOCAO_X, PROMOCAO_Y, PROMOCAO_LARGURA,
		PROMOCAO_ALTURA_MINIMA, T.RAIO_CARTAO, BORDA, true)
	_faixa_promocao = _faixa_do_cartao(_painel_promocao, VERDE, PROMOCAO_ALTURA_MINIMA)
	_lbl_promocao_titulo = _rotulo("Promoções", T.TEXTO_1, SECUNDARIO)
	_lbl_promocao_titulo.position = Vector2(float(T.MARGEM_CARTAO), 9.0)
	_lbl_promocao_titulo.size = Vector2(PROMOCAO_INTERNA, 18.0)
	_lbl_promocao_titulo.clip_text = true
	_lbl_promocao_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_promocao.add_child(_lbl_promocao_titulo)
	_painel_promocao.visible = false
	raiz.add_child(_painel_promocao)


func promocao_aberta() -> bool:
	return _painel_promocao != null and _painel_promocao.visible


func abrir_promocao() -> void:
	# Porta pública para o atalho V do main: teclado e botão abrem a mesma placa.
	_abrir_promocao()


func opcoes_da_promocao() -> int:
	# Conta só as opções, sem o Fechar: é o número que a prova de tela confere.
	return maxi(0, _botoes_da_promocao.size() - 1)


func _abrir_promocao() -> void:
	if _painel_promocao == null:
		return
	if not bool(_promocao_do_cartao.get("pode", false)):
		# Botão apagado já escreve o motivo na ajuda do cartão; abrir uma placa vazia seria
		# prometer escolha que a regra não dá.
		return
	_desenhar_promocao()
	# A placa fica logo acima do cartão, na mesma coluna de 360 px: o botão que a abriu e as
	# opções que ela oferece ficam na mesma altura de olho. O piso de 72 px a mantém abaixo da
	# barra do topo mesmo quando o cartão tem duas fileiras e a prévia aberta.
	var altura := _painel_promocao.size.y
	var y := _cartao_unidade.position.y - altura - T.ESPACO_4 if _cartao_unidade != null else PROMOCAO_Y
	_painel_promocao.position = Vector2(UNIDADE_X, maxf(72.0, y))
	_painel_promocao.visible = true


func fechar_promocao() -> void:
	for antigo in _botoes_da_promocao:
		if is_instance_valid(antigo):
			antigo.queue_free()
	_botoes_da_promocao = []
	if _painel_promocao != null:
		_painel_promocao.visible = false


func _escolher_promocao(promocao: String) -> void:
	var unidade := _unidade_em_exibicao
	fechar_promocao()
	if unidade >= 0 and promocao != "":
		pedido_promocao.emit(unidade, promocao)


func _desenhar_promocao() -> void:
	for antigo in _botoes_da_promocao:
		if is_instance_valid(antigo):
			antigo.queue_free()
	_botoes_da_promocao = []
	var xp := int(_promocao_do_cartao.get("xp", 0))
	var nivel := int(_promocao_do_cartao.get("nivel", 0))
	var marco := int(_promocao_do_cartao.get("proximo_marco", -1))
	var titulo := "Promoção  ·  nível %d  ·  %d de experiência" % [nivel, xp]
	if marco > 0:
		titulo = "%s  ·  próxima em %d" % [titulo, marco]
	_lbl_promocao_titulo.text = titulo
	var y := 30.0
	for bruto in _promocao_do_cartao.get("opcoes", []):
		var opcao: Dictionary = bruto
		var botao := _acao("%s  ·  %s" % [String(opcao.get("nome", "")),
			String(opcao.get("efeito", ""))], true)
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.clip_text = true
		botao.custom_minimum_size = Vector2(PROMOCAO_INTERNA, UNIDADE_ALTURA_DA_ACAO)
		botao.size = botao.custom_minimum_size
		botao.position = Vector2(float(T.MARGEM_CARTAO), y)
		botao.pressed.connect(_escolher_promocao.bind(String(opcao.get("id", ""))))
		_painel_promocao.add_child(botao)
		_botoes_da_promocao.append(botao)
		y += UNIDADE_ALTURA_DA_ACAO + float(T.ESPACO_2)
	var fechar := _acao("Fechar", false)
	fechar.custom_minimum_size = Vector2(PROMOCAO_INTERNA, UNIDADE_ALTURA_DA_ACAO)
	fechar.size = fechar.custom_minimum_size
	fechar.position = Vector2(float(T.MARGEM_CARTAO), y)
	fechar.pressed.connect(fechar_promocao)
	_painel_promocao.add_child(fechar)
	_botoes_da_promocao.append(fechar)
	y += UNIDADE_ALTURA_DA_ACAO + 12.0
	_painel_promocao.size.y = y
	if _faixa_promocao != null:
		_faixa_promocao.size.y = maxf(y - 20.0, 8.0)


func _cartao_da_previa(raiz: Control) -> void:
	# A prévia do combate não é um segundo cartão: é uma faixa interna do cartão da unidade,
	# entre o detalhe e a grade de ações, e nasce como filha dele para subir e descer junto.
	# O fundo, a borda e a lombada são os do próprio cartão; aqui só entra uma linha divisória
	# e o texto, para a prévia ser lida como parte da mesma peça.
	_cartao_previa = Control.new()
	_cartao_previa.name = "PreviaDoAtaque"
	_cartao_previa.position = Vector2(0.0, UNIDADE_PREVIA_Y)
	_cartao_previa.size = Vector2(UNIDADE_LARGURA, UNIDADE_PREVIA_ALTURA)
	# A prévia é leitura: não pode roubar o clique dos botões que ficam abaixo dela.
	_cartao_previa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_previa.visible = false
	_cartao_unidade.add_child(_cartao_previa)

	var divisor := _painel(BORDA, 16.0, 0.0, UNIDADE_INTERNA, 1.0, 0.0, T.SEM_BORDA)
	divisor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_previa.add_child(divisor)

	var rotulo := _rotulo("PRÉVIA DO ATAQUE", T.TEXTO_1, FRACO)
	rotulo.position = Vector2(16.0, 6.0)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_previa.add_child(rotulo)

	_lbl_prev_mata = _rotulo("mata", T.TEXTO_1, VERMELHO)
	_lbl_prev_mata.position = Vector2(UNIDADE_LARGURA - 16.0 - 60.0, 6.0)
	_lbl_prev_mata.size = Vector2(60.0, 18.0)
	_lbl_prev_mata.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_prev_mata.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_previa.add_child(_lbl_prev_mata)

	_lbl_prev_alvo = _rotulo("", T.TEXTO_2, TEXTO)
	_lbl_prev_alvo.position = Vector2(16.0, 26.0)
	_lbl_prev_alvo.size = Vector2(UNIDADE_INTERNA, 22.0)
	_lbl_prev_alvo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_previa.add_child(_lbl_prev_alvo)

	_lbl_prev_volta = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_prev_volta.position = Vector2(16.0, 48.0)
	_lbl_prev_volta.size = Vector2(UNIDADE_INTERNA, 20.0)
	_lbl_prev_volta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_previa.add_child(_lbl_prev_volta)

	# O preço do ataque em movimento, na mesma linguagem do cartão da unidade: o número que
	# o combate desconta aparece antes do clique, e não só depois, quando já não há volta.
	_lbl_prev_custo = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_prev_custo.position = Vector2(16.0, 68.0)
	_lbl_prev_custo.size = Vector2(UNIDADE_INTERNA, 20.0)
	_lbl_prev_custo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_previa.add_child(_lbl_prev_custo)

	# Com a previsão recusada, o motivo ocupa o lugar dos números, em texto apagado.
	_lbl_prev_motivo = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_prev_motivo.position = Vector2(16.0, 26.0)
	_lbl_prev_motivo.size = Vector2(UNIDADE_INTERNA, 56.0)
	_lbl_prev_motivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_prev_motivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao_previa.add_child(_lbl_prev_motivo)


func _painel_da_cidade(raiz: Control) -> void:
	# A cidade é papel solto sobre o mapa como as fichas, então leva a mesma sombra dura. Ela
	# não leva lombada: são 680 px de altura, 5,2 vezes a maior lombada de hoje (130 px), o que
	# viraria régua em vez de marca; quem diz "isto é uma folha" aqui é o título de 17 px mais
	# o fio de 1 px de cada seção.
	_painel_cidade = _painel(CARTAO, CIDADE_X, CIDADE_Y, LARGURA_CIDADE, CIDADE_ALTURA,
		T.RAIO_CARTAO, BORDA, true)
	# Sobreposição da direita: ancorada na borda, ela encosta no canto em qualquer largura.
	_ancorar_a_direita(_painel_cidade, T.MARGEM_TELA)
	# O painel consome o clique para o mapa não reagir atrás dele.
	_painel_cidade.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_cidade.visible = false
	raiz.add_child(_painel_cidade)

	_lbl_cid_nome = _rotulo("Cidade", T.TEXTO_CORPO, TEXTO)
	_lbl_cid_nome.position = Vector2(CIDADE_MARGEM, 10.0)
	_lbl_cid_nome.size = Vector2(244.0, 24.0)
	_lbl_cid_nome.clip_text = true
	_lbl_cid_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_cidade.add_child(_lbl_cid_nome)

	# A cidade tem um fechar só, o do rodapé: o do topo era um segundo caminho para a mesma
	# tela, com outro tamanho e outro canto, e sem a tecla escrita.

	# Enquanto o nome é editado, esta linha deixa de mostrar população e felicidade e
	# passa a explicar a recusa, sem fechar o painel nem perder o que foi digitado.
	_lbl_cid_aviso = _rotulo("", T.TEXTO_1, VERMELHO)
	_lbl_cid_aviso.position = Vector2(CIDADE_MARGEM, 38.0)
	_lbl_cid_aviso.size = Vector2(CIDADE_INTERNA, 20.0)
	_lbl_cid_aviso.clip_text = true
	_lbl_cid_aviso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_cid_aviso.visible = false
	_painel_cidade.add_child(_lbl_cid_aviso)

	_lbl_cid_info = _rotulo("", T.TEXTO_1, SECUNDARIO)
	_lbl_cid_info.position = Vector2(CIDADE_MARGEM, 38.0)
	_lbl_cid_info.size = Vector2(CIDADE_INTERNA, 20.0)
	_lbl_cid_info.clip_text = true
	_lbl_cid_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_cid_info.mouse_filter = Control.MOUSE_FILTER_PASS
	_painel_cidade.add_child(_lbl_cid_info)

	_painel_cidade.add_child(_painel(BORDA, CIDADE_MARGEM, 64.0, CIDADE_INTERNA, 1.0, 0, T.SEM_BORDA))

	_lbl_cid_fila_rotulo = _rotulo("EM PRODUÇÃO", T.TEXTO_1, FRACO)
	_lbl_cid_fila_rotulo.position = Vector2(CIDADE_MARGEM, 76.0)
	_painel_cidade.add_child(_lbl_cid_fila_rotulo)

	_lbl_cid_fila_nome = _rotulo("", T.TEXTO_CORPO, TEXTO)
	_lbl_cid_fila_nome.position = Vector2(CIDADE_MARGEM, 94.0)
	_lbl_cid_fila_nome.size = Vector2(200.0, 22.0)
	_lbl_cid_fila_nome.clip_text = true
	_lbl_cid_fila_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_cidade.add_child(_lbl_cid_fila_nome)

	_lbl_cid_fila_turnos = _rotulo("", T.TEXTO_2, AMBAR)
	_lbl_cid_fila_turnos.position = Vector2(CIDADE_MARGEM + 200.0, 95.0)
	_lbl_cid_fila_turnos.size = Vector2(CIDADE_INTERNA - 200.0, 22.0)
	_lbl_cid_fila_turnos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_painel_cidade.add_child(_lbl_cid_fila_turnos)

	_trilho_cidade = _painel(T.CARTAO_ALTO, CIDADE_MARGEM, 124.0, CIDADE_INTERNA, 4.0,
		T.RAIO_BARRA, BORDA)
	_painel_cidade.add_child(_trilho_cidade)

	_barra_cidade = _painel(AMBAR, CIDADE_MARGEM, 124.0, 0.0, 4.0, T.RAIO_BARRA, T.SEM_BORDA)
	_painel_cidade.add_child(_barra_cidade)

	# A conta da produção fica sozinha na linha do acumulado: quando o aviso do acumulado
	# dividia essa linha, o número ficava por baixo do texto do aviso e ninguém lia quanto
	# já tinha. O aviso subiu para a linha do título, alinhado à direita.
	_lbl_cid_fila_progresso = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_cid_fila_progresso.position = Vector2(CIDADE_MARGEM, 132.0)
	_lbl_cid_fila_progresso.size = Vector2(CIDADE_INTERNA, 18.0)
	_lbl_cid_fila_progresso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_painel_cidade.add_child(_lbl_cid_fila_progresso)

	# O aviso de perder o acumulado aparece uma vez só, aqui, e não em toda linha da lista.
	_lbl_cid_dica_fila = _rotulo("Trocar a fila perde o acumulado", T.TEXTO_1, FRACO)
	_lbl_cid_dica_fila.position = Vector2(CIDADE_MARGEM + 116.0, 76.0)
	_lbl_cid_dica_fila.size = Vector2(CIDADE_INTERNA - 116.0, 18.0)
	_lbl_cid_dica_fila.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_cid_dica_fila.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_cidade.add_child(_lbl_cid_dica_fila)

	_lbl_cid_vazio = _rotulo("", T.TEXTO_1, AMBAR)
	_lbl_cid_vazio.position = Vector2(CIDADE_MARGEM, 96.0)
	_lbl_cid_vazio.size = Vector2(CIDADE_INTERNA, 40.0)
	_por_texto(_lbl_cid_vazio, "Nada em produção. Escolha uma unidade ou um edifício.", LINHAS_DO_TETO)
	_lbl_cid_vazio.visible = false
	_painel_cidade.add_child(_lbl_cid_vazio)

	_painel_cidade.add_child(_painel(BORDA, CIDADE_MARGEM, 160.0, CIDADE_INTERNA, 1.0, 0, T.SEM_BORDA))

	# Legenda do topo do bloco: mais clara que os cabeçalhos de grupo, porque ela nomeia o
	# painel inteiro e não um assunto dentro dele. 12 px em SECUNDARIO ainda mede contraste
	# de sobra sobre o papel; o que saiu foi o FRACO, que a deixava sumir antes do H1.
	var rotulo_lista := _rotulo("PRODUÇÃO DISPONÍVEL", T.TEXTO_1, SECUNDARIO)
	rotulo_lista.position = Vector2(CIDADE_MARGEM, 172.0)
	_painel_cidade.add_child(rotulo_lista)

	_rolo_cidade = ScrollContainer.new()
	_rolo_cidade.position = Vector2(CIDADE_MARGEM - 8.0, 192.0)
	_rolo_cidade.size = Vector2(CIDADE_INTERNA + 8.0, 440.0)
	_rolo_cidade.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolo_cidade.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_cidade.add_child(_rolo_cidade)

	_lista_cidade = VBoxContainer.new()
	_lista_cidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_cidade.add_theme_constant_override("separation", 0)
	_rolo_cidade.add_child(_lista_cidade)

	_painel_cidade.add_child(_painel(BORDA, CIDADE_MARGEM, 644.0, CIDADE_INTERNA, 1.0, 0, T.SEM_BORDA))

	# A dica de fechar saiu daqui: ela era cortada pelo botão Fechar e a mesma
	# informação cabe no próprio botão e na barra de cima.
	# O rodapé da cidade divide 348 px entre três botões: o Cancelar da fila, o Renomear e o
	# Fechar de 128 no canto direito, que começa em 236. Com o Cancelar armado o Renomear
	# sai e o Cancelar ocupa os 204 px livres: o rótulo armado carrega o número do que se
	# perde ("Cancela 12 de 20") e não cabe nos 84 px do estado de repouso.
	# Desistir da fila é clique, não tecla escondida, e some quando não há fila.
	_btn_cancelar_fila = _botao("Cancelar", false)
	_btn_cancelar_fila.position = Vector2(CIDADE_MARGEM, 652.0)
	_btn_cancelar_fila.size = Vector2(CIDADE_LARGURA_DO_CANCELAR, 36.0)
	_btn_cancelar_fila.visible = false
	_btn_cancelar_fila.pressed.connect(_pedir_cancelar)
	_painel_cidade.add_child(_btn_cancelar_fila)

	# Renomear é decisão do jogador: o painel da cidade é onde o nome aparece, então é
	# aqui que ele pode ser trocado, sem tecla escondida nem outra tela.
	_btn_renomear = _botao("Renomear  F2", false)
	_btn_renomear.position = Vector2(CIDADE_MARGEM + 96.0, 652.0)
	_btn_renomear.size = Vector2(112.0, 36.0)
	_btn_renomear.pressed.connect(_abrir_renomeio_da_cidade)
	_painel_cidade.add_child(_btn_renomear)

	_btn_fechar_rodape = _botao("Fechar  Esc  C", false)
	_btn_fechar_rodape.position = Vector2(LARGURA_CIDADE - CIDADE_MARGEM - LARGURA_DO_FECHAR, 652.0)
	_btn_fechar_rodape.size = Vector2(LARGURA_DO_FECHAR, ALTURA_DO_FECHAR)
	_btn_fechar_rodape.pressed.connect(esconder_cidade)
	_painel_cidade.add_child(_btn_fechar_rodape)

	# Linha do renomeio: o campo e os dois botões tomam o rodapé inteiro enquanto dura. O
	# campo não tem teto de tamanho aqui de propósito: quem recusa nome longo é a simulação,
	# e o HUD não pode repetir um limite que mora no modelo.
	_campo_nome = _campo_de_texto("Nome da cidade", 0)
	_campo_nome.position = Vector2(CIDADE_MARGEM, 652.0)
	_campo_nome.size = Vector2(172.0, 36.0)
	_campo_nome.visible = false
	_campo_nome.text_submitted.connect(func(_texto: String) -> void: _pedir_renomear())
	_campo_nome.gui_input.connect(_tecla_do_campo_nome)
	_painel_cidade.add_child(_campo_nome)

	_btn_salvar_nome = _botao("OK", true)
	_btn_salvar_nome.position = Vector2(CIDADE_MARGEM + 180.0, 652.0)
	_btn_salvar_nome.size = Vector2(64.0, 36.0)
	_btn_salvar_nome.visible = false
	_btn_salvar_nome.pressed.connect(_pedir_renomear)
	_painel_cidade.add_child(_btn_salvar_nome)

	_btn_cancelar_nome = _botao("Cancelar", false)
	_btn_cancelar_nome.position = Vector2(CIDADE_MARGEM + 252.0, 652.0)
	_btn_cancelar_nome.size = Vector2(96.0, 36.0)
	_btn_cancelar_nome.visible = false
	_btn_cancelar_nome.pressed.connect(fechar_renomeio)
	_painel_cidade.add_child(_btn_cancelar_nome)


# ------------------------------------------------------------------ renomeio da cidade

func _abrir_renomeio_da_cidade() -> void:
	# O botão abre o campo com o nome de hoje: quem sabe o nome é o painel, então o campo
	# nasce preenchido sem a cena ter de mandar o texto de volta.
	if _cidade_id < 0 or _renomeando:
		return
	abrir_renomeio(_nome_cidade)


func abrir_renomeio(nome_atual: String) -> void:
	# O campo abre com o nome de hoje: renomear não pode obrigar a redigitar tudo.
	if _campo_nome == null:
		return
	_renomeando = true
	_por_texto(_lbl_cid_nome, "Renomear cidade")
	_lbl_cid_info.visible = false
	_lbl_cid_aviso.visible = true
	_por_texto(_lbl_cid_aviso, "Enter confirma, Esc cancela")
	_pintar_texto(_lbl_cid_aviso, SECUNDARIO)
	_campo_nome.text = nome_atual
	_campo_nome.caret_column = nome_atual.length()
	_campo_nome.visible = true
	_btn_salvar_nome.visible = true
	_btn_cancelar_nome.visible = true
	_btn_renomear.visible = false
	_btn_cancelar_fila.visible = false
	_btn_fechar_rodape.visible = false
	_campo_nome.grab_focus()
	_campo_nome.select_all()


func renomeando() -> bool:
	return _renomeando


func fechar_renomeio() -> void:
	# Voltar ao estado normal do painel: população e felicidade de volta, rodapé de volta.
	_renomeando = false
	if _campo_nome == null:
		return
	_campo_nome.visible = false
	_campo_nome.release_focus()
	_btn_salvar_nome.visible = false
	_btn_cancelar_nome.visible = false
	_lbl_cid_aviso.visible = false
	_por_texto(_lbl_cid_aviso, "")
	_lbl_cid_info.visible = true
	_btn_renomear.visible = _cidade_id >= 0
	_btn_fechar_rodape.visible = true
	# O título volta a ser o nome da cidade em vez de "Renomear cidade": cancelar não pode
	# deixar o painel com o rótulo do modo que acabou.
	if _cidade_id >= 0 and _lbl_cid_nome != null and _nome_cidade != "":
		_por_texto(_lbl_cid_nome, _nome_cidade)
	# O Cancelar da fila é decisão de _desenhar_fila; devolver a linha ao estado de antes.
	_btn_cancelar_fila.visible = String(_lbl_cid_fila_nome.text).strip_edges() != ""


func recusar_renomeio(motivo: String) -> void:
	# A recusa aparece na linha do painel e o campo continua aberto com o texto digitado.
	if _lbl_cid_aviso == null:
		return
	_lbl_cid_aviso.visible = true
	_por_texto(_lbl_cid_aviso, motivo)
	_pintar_texto(_lbl_cid_aviso, VERMELHO)
	if _campo_nome != null and _campo_nome.visible:
		# O Enter recusado fecha o modo de edição do LineEdit depois que o handler da tecla
		# termina: reabrir a edição aqui na hora seria desfeito, então fica para o frame
		# seguinte. Sem isso o jogador continua com o campo em foco e nenhuma tecla entra.
		_campo_nome.call_deferred("grab_focus")
		_campo_nome.call_deferred("edit")


func _pedir_renomear() -> void:
	if not _renomeando or _cidade_id < 0 or _campo_nome == null:
		return
	pedido_renomear.emit(_cidade_id, _campo_nome.text)


func _tecla_do_campo_nome(evento: InputEvent) -> void:
	# Esc cancela sem fechar o painel e sem apagar o nome que está lá.
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_ESCAPE:
		fechar_renomeio()
		_campo_nome.accept_event()


func _dados_da_unidade(jogo, u: Dictionary) -> Dictionary:
	# Retrato da unidade de agora, com os vereditos que o cartão precisa para desenhar a linha
	# de ações. Quem julga ataque e fundação é a simulação; o HUD só pergunta e escreve.
	var tipo := String(u.get("tipo", ""))
	var id := int(u.get("id", -1))
	var casa: Vector2i = u.get("tile", Vector2i(-1, -1))
	var catalogo: Dictionary = {}
	if jogo.catalogo_unidades.has(tipo):
		catalogo = jogo.catalogo_unidades[tipo]
	var dados := {
		"id": id,
		"tipo": tipo,
		"classe": String(catalogo.get("classe", "")),
		# O número do id saiu do cartão: "Guerreiro 2" não diz nada ao jogador (o "2" é o
		# índice interno da unidade, não o segundo guerreiro de um exército) e poluía o
		# título. O id continua no dicionário, que é de onde o cartão tira as ordens.
		"nome": tipo.capitalize(),
		"vida": int(u.get("vida", 0)),
		"forca": int(u.get("forca", 0)),
		"movimentos": int(u.get("movimentos", 0)),
		"movimentos_max": int(u.get("movimentos_max", 0)),
		"casa": casa,
		"tem_rota": not jogo.rota_da_unidade(id).is_empty(),
		# Dano que a unidade faria num alvo de força igual: a linha de detalhe escreve do lado
		# da força, para o número não ficar sem consequência na tela.
		"dano": jogo.dano_de_referencia(id) if jogo.has_method("dano_de_referencia") else 0,
	}
	var pode_fundar: bool = tipo == "colono" and jogo.cidade_no_tile(casa).is_empty()
	dados["pode_fundar"] = pode_fundar
	dados["motivo_do_fundar"] = "Já existe cidade aqui" if tipo == "colono" and not pode_fundar else ""
	var alvos := _alvos_do_ataque(jogo, u)
	dados["pode_atacar"] = alvos.size() == 1
	dados["alvo_do_ataque"] = alvos[0] if alvos.size() == 1 else Vector2i(-1, -1)
	dados["motivo_do_ataque"] = _motivo_do_ataque(jogo, u, alvos)
	# O Construir do trabalhador: o cartão pergunta a melhorias.gd onde a obra cabe e leva o
	# veredito pronto, para o botão nascer apagado já com o motivo escrito.
	var melhoria := _veredito_da_melhoria(jogo, u, tipo)
	dados["pode_melhorar"] = bool(melhoria.get("pode", false))
	dados["motivo_da_melhoria"] = String(melhoria.get("motivo", ""))
	dados["melhoria_sugerida"] = melhoria.get("sugerida", {})
	# Promoção: o cartão pergunta à simulação o que está livre agora e recebe a lista pronta,
	# com o motivo em português quando não há nada para comprar. Unidade civil não tem XP de
	# combate, então nem pergunta.
	var promocao := {}
	if int(dados["forca"]) > 0:
		promocao = jogo.promocao_do_cartao(id)
	dados["promocao"] = promocao
	dados["pode_promover"] = bool(promocao.get("pode", false))
	dados["motivo_da_promocao"] = String(promocao.get("motivo", ""))
	# A fileira do cartão vem pronta da tabela de ações: a mesma lista que a prova automática
	# confere por tipo. Só a exploração é cara de julgar (busca em largura no mapa), então ela
	# só é perguntada para quem tem a ação.
	var tem_escuro := false
	if tipo == "batedor" or String(dados["classe"]) == "naval":
		tem_escuro = jogo.exploracao_possivel(u)
	dados["acoes"] = ACOES.da_unidade({
		"tipo": tipo,
		"classe": String(dados["classe"]),
		"forca": int(dados["forca"]),
		"movimentos": int(dados["movimentos"]),
		"pode_atacar": bool(dados["pode_atacar"]),
		"motivo_do_ataque": String(dados["motivo_do_ataque"]),
		"pode_fundar": pode_fundar,
		"motivo_do_fundar": String(dados["motivo_do_fundar"]),
		"pode_melhorar": bool(dados["pode_melhorar"]),
		"motivo_da_melhoria": String(dados["motivo_da_melhoria"]),
		# O nome da obra vai junto porque o botão Construir passa a dizer o que ergue.
		"melhoria_sugerida": dados["melhoria_sugerida"],
		"pode_promover": bool(dados["pode_promover"]),
		"motivo_da_promocao": String(dados["motivo_da_promocao"]),
		"tem_rota": bool(dados["tem_rota"]),
		"fortificado": bool(u.get("fortificado", false)),
		"dormindo": bool(u.get("dormindo", false)),
		"tem_escuro": tem_escuro,
	})
	return dados


func _veredito_da_melhoria(jogo, u: Dictionary, tipo: String) -> Dictionary:
	# O que o Construir do trabalhador pode erguer na casa em que ele está. A ordem das
	# perguntas é a da ordem `melhorar` de jogo.gd, para o painel não escrever um motivo que a
	# simulação não daria: obra em andamento, centro da cidade, casa fora do território e, por
	# último, a regra de melhorias.pode_construir (terreno, obra existente e tecnologia).
	# Devolve {"pode", "motivo", "sugerida": {"id", "nome", "turnos"}}.
	var sem := {"pode": false, "motivo": "", "sugerida": {}}
	if tipo != "trabalhador" or not jogo.has_method("melhoria_da_casa"):
		return sem
	var casa: Vector2i = u.get("tile", Vector2i(-1, -1))
	var obra := String(u.get("obra_id", ""))
	if not obra.is_empty():
		var faltam := int(u.get("obra_turnos", 0))
		return {"pode": false,
			"motivo": _frase("obra de %s em andamento: faltam %d %s" % [
				MELHORIAS.nome(jogo.catalogo_melhorias, obra), faltam,
				"turno" if faltam == 1 else "turnos"]),
			"sugerida": {}}
	if not jogo.cidade_no_tile(casa).is_empty():
		return {"pode": false, "motivo": _frase("não se constrói no centro da cidade"),
			"sugerida": {}}
	if jogo.dono_do_tile(casa) != int(u.get("dono", 0)):
		return {"pode": false, "motivo": _frase("a casa está fora do território"), "sugerida": {}}
	var catalogo: Dictionary = jogo.catalogo_melhorias
	if catalogo.is_empty():
		return {"pode": false, "motivo": _frase("catálogo de melhorias ausente"), "sugerida": {}}
	var tipo_do_tile := String(jogo.mapa.tipo(casa))
	var concluidas: Array = jogo.tecnologias_concluidas(int(u.get("dono", 0)))
	var da_casa := String(jogo.melhoria_da_casa(casa))
	var encosta := bool(jogo.encosta_na_agua(casa)) if jogo.has_method("encosta_na_agua") else false
	var motivo := ""
	for melhoria_id_variante in MELHORIAS.da_casa(catalogo, tipo_do_tile):
		var melhoria_id := String(melhoria_id_variante)
		var veredito: Dictionary = MELHORIAS.pode_construir(catalogo, melhoria_id, tipo_do_tile,
			concluidas, da_casa, encosta)
		if bool(veredito.get("pode", false)):
			return {"pode": true, "motivo": "", "sugerida": {
				"id": melhoria_id,
				"nome": MELHORIAS.nome(catalogo, melhoria_id),
				"turnos": MELHORIAS.turnos(catalogo, melhoria_id),
			}}
		if motivo.is_empty():
			motivo = String(veredito.get("motivo", ""))
	if motivo.is_empty():
		# Nenhuma melhoria da tabela cabe neste terreno: o motivo do terreno é o da regra, e a
		# primeira melhoria do catálogo serve de cobaia para ela responder (montanha, água).
		motivo = String(MELHORIAS.pode_construir(catalogo, String(MELHORIAS.ids(catalogo)[0]),
			tipo_do_tile, concluidas, da_casa).get("motivo", ""))
	return {"pode": false, "motivo": _frase(motivo), "sugerida": {}}


static func _frase(motivo: String) -> String:
	# A regra escreve o motivo no meio de frases ("exige a tecnologia agricultura"): na linha
	# de ajuda a frase começa em maiúscula, e só a primeira letra muda.
	if motivo.is_empty():
		return ""
	return motivo.substr(0, 1).to_upper() + motivo.substr(1)


func _alvos_do_ataque(jogo, u: Dictionary) -> Array:
	# Casas com inimigo que a simulação aceita como alvo desta unidade. O botão do cartão leva
	# um alvo só quando existe um só: com dois ou nenhum, ele nasce apagado e o motivo é
	# escrito na ajuda, em vez de o jogador apertar A e o jogo adivinhar por ele.
	var alvos := []
	if int(u.get("forca", 0)) <= 0:
		return alvos
	var id := int(u.get("id", -1))
	var dono := int(u.get("dono", 0))
	var vistas := {}
	for bruta in jogo.unidades:
		var outra: Dictionary = bruta
		if outra.is_empty() or int(outra.get("dono", -1)) == dono:
			continue
		_alvo_na_casa(jogo, id, outra.get("tile", Vector2i(-1, -1)), vistas, alvos)
	for bruta in jogo.cidades:
		var cidade: Dictionary = bruta
		if cidade.is_empty() or int(cidade.get("dono", -1)) == dono:
			continue
		_alvo_na_casa(jogo, id, cidade.get("tile", Vector2i(-1, -1)), vistas, alvos)
	return alvos


func _alvo_na_casa(jogo, id: int, casa: Vector2i, vistas: Dictionary, alvos: Array) -> void:
	# Casa coberta não vira alvo de botão: o motivo escrito denunciaria a peça do adversário que o
	# jogador ainda não vê, do mesmo jeito que a prévia do ponteiro já evita.
	if vistas.has(casa):
		return
	vistas[casa] = true
	if not jogo.visivel_para(0, casa):
		return
	if bool(jogo.previsao_ataque(id, casa).get("ok", false)):
		alvos.append(casa)


func _motivo_do_ataque(jogo, u: Dictionary, alvos: Array) -> String:
	# Motivo escrito do Atacar apagado, na ordem em que o jogador esbarra nele. Classe sem força
	# não ataca e não ganha botão: a frase dela é a do estado vazio.
	if int(u.get("forca", 0)) <= 0:
		return ""
	if int(u.get("movimentos", 0)) <= 0:
		return traduzir_motivo("sem movimento")
	if alvos.is_empty():
		return "Nenhum alvo ao alcance"
	if alvos.size() > 1:
		return "Vários alvos: clique no inimigo"
	var previa: Dictionary = jogo.previsao_ataque(int(u.get("id", -1)), alvos[0])
	if bool(previa.get("ok", false)):
		return ""
	return traduzir_motivo(String(previa.get("motivo", "")))


# ------------------------------------------------------------------ unidade e prévia

func texto_do_detalhe_da_unidade() -> String:
	# Linha de força, dano e movimentos do cartão aberto: a prova de cena lê por aqui em vez de
	# alcançar o rótulo por dentro.
	if _lbl_unid_detalhe == null:
		return ""
	return _lbl_unid_detalhe.text


func mostrar_unidade(dados: Dictionary) -> void:
	# A cena entrega vida, força e movimentos prontos; o cartão só vira barra e texto.
	if _cartao_unidade == null:
		return
	var id: int = int(dados.get("id", -1))
	var nome := String(dados.get("nome", "")).strip_edges()
	if nome == "":
		if id >= 0:
			nome = "Unidade %d" % id
		else:
			nome = "Unidade"
	_por_texto(_lbl_unid_nome, nome)

	var vida: int = int(dados.get("vida", 0))
	var pct := clampf(float(vida) / float(VIDA_CHEIA), 0.0, 1.0)
	_lbl_unid_vida.text = "Vida  %d / %d" % [vida, VIDA_CHEIA]
	_barra_unidade.size.x = roundf(UNIDADE_INTERNA * pct)
	_pintar_barra(_barra_unidade, _cor_da_vida(pct))

	var forca_da_unidade: int = int(dados.get("forca", 0))
	var detalhe := "Força  %d  ·  %d de %d movimentos" % [
		forca_da_unidade,
		int(dados.get("movimentos", 0)),
		int(dados.get("movimentos_max", 0)),
	]
	# Força sem consequência é número solto: com força o cartão escreve o dano que a unidade
	# faria num alvo de força igual, e quem ataca vê a diferença no número antes de escolher.
	var dano: int = int(dados.get("dano", 0))
	if forca_da_unidade > 0 and dano > 0:
		detalhe = "Força  %d  ·  dano %d  ·  %d de %d movimentos" % [
			forca_da_unidade, dano,
			int(dados.get("movimentos", 0)),
			int(dados.get("movimentos_max", 0)),
		]
	# "casa" é opcional: só o retrato de atualizar manda o tile, a cena não precisa. Ela saiu da
	# linha de detalhe para a dica do cartão: com o dano escrito, o par de coordenadas empurrava
	# o texto para fora dos 348 pixels e o fim da linha virava reticências.
	_cartao_unidade.tooltip_text = ""
	if dados.get("casa") is Vector2i:
		var casa: Vector2i = dados["casa"]
		_cartao_unidade.tooltip_text = "Casa %d, %d" % [casa.x, casa.y]
	_por_texto(_lbl_unid_detalhe, detalhe)

	# Trocar de unidade invalida a prévia anterior: número de um ataque antigo ao lado
	# de outra unidade é leitura errada. A cena pode chamar mostrar_previsao de novo.
	if _unidade_em_exibicao != id:
		esconder_previsao()
	_unidade_em_exibicao = id

	# A linha de ações lê o veredito que veio junto do retrato: classe que tem a ação ganha o
	# botão (apagado ou não) e classe que não tem não ganha botão nenhum, porque condição normal
	# da classe não é erro do jogador. Quem não manda veredito é tratado como "não pode", nunca
	# como "pode".
	_unidade_tem_rota = bool(dados.get("tem_rota", false))
	_unidade_ataca = int(dados.get("forca", 0)) > 0
	_unidade_pode_atacar = bool(dados.get("pode_atacar", false))
	_unidade_motivo_do_ataque = String(dados.get("motivo_do_ataque", ""))
	var alvo = dados.get("alvo_do_ataque", Vector2i(-1, -1))
	_unidade_alvo_do_ataque = alvo if alvo is Vector2i else Vector2i(-1, -1)
	_unidade_tipo = String(dados.get("tipo", ""))
	_unidade_classe = String(dados.get("classe", ""))
	_unidade_funda = _unidade_tipo == "colono"
	_unidade_pode_fundar = bool(dados.get("pode_fundar", false))
	_unidade_motivo_do_fundar = String(dados.get("motivo_do_fundar", ""))
	_unidade_pode_melhorar = bool(dados.get("pode_melhorar", false))
	_unidade_motivo_da_melhoria = String(dados.get("motivo_da_melhoria", ""))
	var melhoria = dados.get("melhoria_sugerida", {})
	_unidade_melhoria = melhoria if melhoria is Dictionary else {}
	# A lista de promoção aberta é do retrato anterior: qualquer atualização do cartão fecha a
	# placa em vez de deixá-la oferecendo opção que o último combate ou a compra já mudou.
	var promocao = dados.get("promocao", {})
	_promocao_do_cartao = promocao if promocao is Dictionary else {}
	fechar_promocao()
	# A lista vem pronta de `_dados_da_unidade`. Quem monta um retrato à mão (as provas de tela)
	# não precisa repetir a tabela: o cartão a reconstrói com os campos que recebeu.
	if dados.has("acoes"):
		_acoes_da_unidade = dados["acoes"]
	else:
		_acoes_da_unidade = ACOES.da_unidade({
			"tipo": _unidade_tipo,
			"classe": _unidade_classe,
			"forca": int(dados.get("forca", 0)),
			"movimentos": int(dados.get("movimentos", 0)),
			"pode_atacar": _unidade_pode_atacar,
			"motivo_do_ataque": _unidade_motivo_do_ataque,
			"pode_fundar": _unidade_pode_fundar,
			"motivo_do_fundar": _unidade_motivo_do_fundar,
			"pode_melhorar": _unidade_pode_melhorar,
			"motivo_da_melhoria": _unidade_motivo_da_melhoria,
			"melhoria_sugerida": _unidade_melhoria,
			"pode_promover": bool(_promocao_do_cartao.get("pode", false)),
			"motivo_da_promocao": String(_promocao_do_cartao.get("motivo", "")),
			"tem_rota": _unidade_tem_rota,
			"fortificado": bool(dados.get("fortificado", false)),
			"dormindo": bool(dados.get("dormindo", false)),
			"tem_escuro": bool(dados.get("tem_escuro", false)),
		})
	_linha_de_acoes()

	# Um cartão por vez: com a cidade ou a casa abertas, o cartão fica pronto por baixo e
	# aparece quando elas fecharem. A prévia do ataque não é um segundo cartão, é uma faixa
	# interna deste, então ela não tira o cartão da tela nem os botões dele.
	if _cartao_ativo == "":
		_cartao_ativo = "unidade"
	_aplicar_cartoes()


func esconder_unidade() -> void:
	_unidade_em_exibicao = -1
	if _cartao_unidade == null:
		return
	_cartao_unidade.visible = false
	_unidade_tem_rota = false
	_unidade_ataca = false
	_unidade_funda = false
	_unidade_pode_atacar = false
	_unidade_pode_fundar = false
	_unidade_pode_melhorar = false
	_unidade_motivo_do_ataque = ""
	_unidade_motivo_do_fundar = ""
	_unidade_motivo_da_melhoria = ""
	_unidade_melhoria = {}
	_promocao_do_cartao = {}
	fechar_promocao()
	_unidade_alvo_do_ataque = Vector2i(-1, -1)
	_unidade_tipo = ""
	_acoes_da_unidade = []
	_linha_de_acoes()
	# Sem unidade selecionada não existe ataque para pré-visualizar.
	esconder_previsao()
	if _cartao_ativo == "unidade" or _cartao_ativo == "previa":
		_cartao_ativo = ""
	_aplicar_cartoes()


func _pedir_atacar() -> void:
	# A tecla A faz o mesmo caminho do botão: quem decide se o alvo vale é a cena, e o HUD só
	# entrega o alvo que a simulação já aceitou para a unidade do cartão.
	if _unidade_alvo_do_ataque.x < 0:
		return
	pedido_atacar.emit(_unidade_alvo_do_ataque)


func _pedir_acao(id: String) -> void:
	# Uma porta só para as ordens de postura: o cartão manda o id da tabela de ações e a cena
	# executa. Quem não está exibido não tem ordem para dar.
	if _unidade_em_exibicao < 0:
		return
	pedido_acao.emit(id)


func unidade_do_cartao() -> int:
	# Id da unidade que o cartão está mostrando, para a cena montar a ordem sem adivinhar.
	return _unidade_em_exibicao


func alvo_do_ataque() -> Vector2i:
	# Alvo único do botão, para a tecla A atacar o mesmo que o clique no botão atacaria.
	return _unidade_alvo_do_ataque


func pode_atacar() -> bool:
	return _unidade_pode_atacar


func melhoria_do_cartao() -> String:
	# Id da melhoria que o cartão está oferecendo, para a cena montar a ordem de obra. Vazio
	# quer dizer que o trabalhador do cartão não tem obra possível agora.
	return String(_unidade_melhoria.get("id", ""))


func pode_melhorar() -> bool:
	return _unidade_pode_melhorar


func _pedir_parar() -> void:
	# A ordem leva o id da unidade do cartão: quem decide se há rota é a simulação.
	if _unidade_em_exibicao < 0:
		return
	pedido_parar.emit(_unidade_em_exibicao)


func _cor_da_vida(pct: float) -> Color:
	# Faixa de leitura da barra, sem regra de jogo: cheia é verde, apertada é âmbar,
	# perto de zero é vermelha.
	if pct >= 0.6:
		return VERDE
	if pct >= 0.3:
		return AMBAR
	return VERMELHO


func mostrar_previsao(dados: Dictionary) -> void:
	# O número vem da mesma função que aplica o ataque; aqui ele só é desenhado.
	if _cartao_previa == null:
		return
	# Com a cidade ou a casa abertas não há cartão do momento na tela, e a prévia não é
	# exceção: passar o mouse no mapa com a cidade aberta não abre um segundo cartão.
	if _cartao_ativo == "cidade" or _cartao_ativo == "casa":
		return
	var ok: bool = bool(dados.get("ok", false))
	var mata: bool = bool(dados.get("mata", false))
	# A prévia é uma faixa dentro do cartão da unidade, e não um painel que o substitui: o
	# cartão continua na tela com os botões dele, porque a prévia fica aberta enquanto o jogador
	# pensa, e os botões são justamente o que ele vai usar depois de ler o número.
	var abriu := not _previa_aberta
	_previa_aberta = true
	_cartao_ativo = "previa"
	# A faixa interna entra acima da grade: o cartão cresce para cima e os botões descem
	# junto, sem sumir nem trocar de lugar entre um quadro e outro. Atualizar a prévia aberta
	# com o mesmo alvo não refaz a grade a cada quadro.
	if abriu:
		_linha_de_acoes()
	_aplicar_cartoes()
	_lbl_prev_alvo.visible = ok
	_lbl_prev_volta.visible = ok
	_lbl_prev_mata.visible = ok and mata
	_lbl_prev_custo.visible = ok
	_lbl_prev_motivo.visible = not ok

	if not ok:
		# O motivo vem da simulação em ASCII: a tela traduz antes de escrever, senão a prévia
		# do ataque mostra "unidade civil nao ataca" para o jogador.
		var motivo := traduzir_motivo(String(dados.get("motivo", "")).strip_edges())
		if motivo == "":
			motivo = "Este ataque não pode ser feito agora."
		_por_texto(_lbl_prev_motivo, motivo, LINHAS_DO_TETO)
		_lbl_prev_alvo.text = ""
		_lbl_prev_volta.text = ""
		_lbl_prev_custo.text = ""
		return

	var dano_alvo: int = int(dados.get("dano_no_alvo", 0))
	var dano_volta: int = int(dados.get("dano_no_atacante", 0))
	_lbl_prev_alvo.text = "Alvo perde %d de vida" % dano_alvo
	# O custo vem da simulação junto com o resto da prévia: "2 de 2 movimentos" é o mesmo
	# número que o ataque gasta, porque atacar encerra o turno da unidade. O padrão acompanha
	# a regra para uma prévia sem o campo não voltar a prometer um custo menor que o gasto.
	var movimentos: int = int(dados.get("movimentos", 0))
	var custo: int = int(dados.get("custo", movimentos))
	if custo > 0 and movimentos > 0:
		# Um movimento no total pede singular: "Custa 1 de 1 movimento" é o que cabe na boca,
		# e a linha já aparece com a unidade certa desde o primeiro turno.
		var unidade := "movimento" if movimentos == 1 else "movimentos"
		_lbl_prev_custo.text = "Custa %d de %d %s" % [custo, movimentos, unidade]
		_lbl_prev_custo.visible = true
	else:
		_lbl_prev_custo.text = ""
		_lbl_prev_custo.visible = false
	if dano_volta > 0:
		_lbl_prev_volta.text = "Sua unidade perde %d de vida" % dano_volta
		_lbl_prev_volta.add_theme_color_override("font_color", VERMELHO)
	else:
		_lbl_prev_volta.text = "Sua unidade não é atingida"
		_lbl_prev_volta.add_theme_color_override("font_color", FRACO)


func esconder_previsao() -> void:
	if _cartao_previa == null:
		return
	var estava_aberta := _previa_aberta
	_previa_aberta = false
	_cartao_previa.visible = false
	# A faixa sai e o cartão da unidade continua onde estava: a unidade segue selecionada, e
	# quem abriu um painel de leitura não pode ser surpreendido por ele reaberto aqui.
	if _cartao_ativo == "previa":
		_cartao_ativo = "unidade" if _unidade_em_exibicao >= 0 else ""
	# A faixa sai e a grade volta para cima: o cartão encolhe para a altura de sempre. Sem
	# essa conta o vão da prévia ficaria vazio até a próxima atualização do cartão. A chamada
	# repetida com a prévia já fechada não refaz o cartão a cada quadro.
	if estava_aberta:
		_linha_de_acoes()


# ------------------------------------------------------------------ um cartão por vez

# A fatia 2 da nota 96: cidade, casa, unidade e prévia do combate disputam o mesmo espaço e
# nunca aparecem juntas. Quem abre um painel de leitura fecha o cartão do momento; quem fecha o
# painel devolve o cartão da unidade selecionada. O main atualiza o cartão e o painel no mesmo
# quadro, então quem manda é o painel de leitura: com a cidade aberta, o cartão fica pronto por
# baixo e só aparece quando ela fechar.

func cartao_em_exibicao() -> String:
	# "unidade", "previa", "cidade", "casa" ou vazio. É a resposta que a prova lê, em vez de
	# adivinhar por visibilidade de nó.
	return _cartao_ativo


func _fechar_o_cartao_do_momento() -> void:
	if _cartao_unidade != null:
		_cartao_unidade.visible = false
	if _cartao_previa != null:
		_cartao_previa.visible = false


func _devolver_o_cartao_do_momento() -> bool:
	# Sem unidade selecionada não há o que devolver: o cartão do momento fica vazio.
	if _unidade_em_exibicao < 0 or _cartao_unidade == null:
		_cartao_ativo = ""
		return false
	_cartao_ativo = "previa" if _previa_aberta else "unidade"
	_aplicar_cartoes()
	return true


func _aplicar_cartoes() -> void:
	# Porta única da visibilidade do cartão do momento e da faixa da prévia. Com um painel de
	# leitura aberto nada disso aparece; fora dele, o cartão segue a unidade em exibição e a
	# faixa segue a prévia, sempre dentro do cartão.
	var leitura := _cartao_ativo == "cidade" or _cartao_ativo == "casa"
	var tem_unidade := _unidade_em_exibicao >= 0
	if _cartao_unidade != null:
		_cartao_unidade.visible = tem_unidade and not leitura
	if _cartao_previa != null:
		_cartao_previa.visible = tem_unidade and _previa_aberta and not leitura
		if _cartao_previa.visible:
			_por_a_previa_dentro_do_cartao()


func _por_a_previa_dentro_do_cartao() -> void:
	# A prévia mora dentro do cartão, abaixo do detalhe e acima da grade de ações. A posição
	# é relativa ao próprio cartão, então ela sobe e desce junto quando o cartão cresce para
	# cima; o x zero alinha a faixa com a largura inteira da peça.
	_cartao_previa.position = Vector2(0.0, UNIDADE_PREVIA_Y)


# ------------------------------------------------------------------ painel da cidade

func mostrar_cidade(detalhe: Dictionary) -> void:
	# O chamador entrega o que jogo.cidade_detalhe devolveu; o painel só desenha. A HUD
	# (fachada) já fechou a diplomacia e a tecnologia; esta camada fecha o painel da casa e
	# o cartão do momento (unidade ou prévia).
	esconder_casa()
	var id := int(detalhe.get("id", -1))
	if id < 0:
		esconder_cidade()
		return
	_fechar_o_cartao_do_momento()
	_cartao_ativo = "cidade"
	_aplicar_cartoes()
	_cidade_id = id
	# Painel redesenhado é painel sem renomeio pendente: o campo não pode reaparecer
	# aberto com o texto de uma cidade que nem é mais a exibida.
	fechar_renomeio()
	# E é também painel sem cancelamento armado: o número do rótulo é de um item que pode
	# ter mudado de acumulado, e confirmar um cancelamento com número velho é pior do que
	# pedir o primeiro clique de novo.
	_cancelar_armado = false
	_painel_cidade.visible = true
	# O painel ocupa a faixa onde os avisos nascem. Antes a pilha inteira desaparecia com
	# o painel aberto, e era justo onde nascem "Produção recusada" e "Produção cancelada".
	# Agora ela se muda para a esquerda do painel e continua visível.
	if _coluna_avisos != null:
		_posicionar_avisos(true)
		_coluna_avisos.visible = true

	var rival := int(detalhe.get("dono", 0)) != 0
	var producao := int(detalhe.get("producao", 0))
	_nome_cidade = String(detalhe.get("nome", "Cidade"))
	_por_texto(_lbl_cid_nome, _nome_cidade)
	var info := "População %d   ·   Felicidade %d %s" % [
		int(detalhe.get("pop", 0)),
		int(detalhe.get("felicidade", 0)),
		_texto_da_faixa(String(detalhe.get("faixa_felicidade", "")), float(detalhe.get("multiplicador_producao", 1.0))),
	]
	if rival:
		# O nome do povo dono no lugar de "Rival": a cidade é do Egito, não de um rótulo.
		var povo := String(detalhe.get("dono_nome", ""))
		info += "   ·   %s, só leitura" % (povo if povo != "" else "outro povo")
	_lbl_cid_info.text = info
	# A conta da felicidade inteira vai na dica da linha: as quatro parcelas não cabem nos 378 px
	# do painel, e um número que ninguém consegue abrir é pior do que número com conta atrás.
	# A dica diz de onde vem cada ponto, inclusive os luxos que a cidade alcança (fatia A1) e as
	# maravilhas erguidas (fatia A2). A quinta parcela só entra quando existe: cidade sem
	# maravilha não ganha "maravilhas 0", que só faria a conta parecer maior do que é.
	var conta_da_felicidade := "Felicidade: base %d, população %d, edifícios %d, luxos %d" % [
		int(detalhe.get("felicidade_base", 0)),
		int(detalhe.get("felicidade_populacao", 0)),
		int(detalhe.get("felicidade_edificios", 0)),
		int(detalhe.get("felicidade_luxos", 0)),
	]
	var de_maravilhas := int(detalhe.get("felicidade_maravilhas", 0))
	if de_maravilhas != 0:
		conta_da_felicidade += ", maravilhas %d" % de_maravilhas
	# O número de edifícios sozinho não responde "de onde veio": a mesma dica passa a nomear
	# as construções erguidas que dão felicidade, com o quanto cada uma dá. A conta continua
	# a da simulação; esta linha só abre a parcela dos edifícios.
	var nomes_da_felicidade := _texto_dos_edificios_da_felicidade(id)
	if nomes_da_felicidade != "":
		conta_da_felicidade += "\nEdifícios: " + nomes_da_felicidade
	_lbl_cid_info.tooltip_text = conta_da_felicidade
	# Cidade de outro povo é leitura: o botão de renomear some em vez de abrir um campo
	# que a simulação recusaria.
	if _btn_renomear != null:
		_btn_renomear.visible = not rival

	_desenhar_fila(detalhe, rival)
	_desenhar_opcoes(detalhe, rival)
	# A lista de produção é refeita a cada abertura, então os rótulos que acabaram de nascer
	# ficam na fonte do motor. Aplicar aqui só pinta o que existe agora e é idempotente
	# (TemaScript.aplicar em tema.gd): abrir o painel de novo não acumula override.
	TemaScript.aplicar(self)


func esconder_cidade() -> void:
	_cidade_id = -1
	fechar_renomeio()
	if _painel_cidade != null:
		_painel_cidade.visible = false
	# A coluna volta para a margem direita com a conta da largura do momento: é o mesmo lugar de
	# quando o HUD montou, e não o de quando a coluna tinha 544 px.
	if _coluna_avisos != null:
		_posicionar_avisos(false)
		_coluna_avisos.visible = true
	# Fechar o painel devolve o cartão do momento: a unidade selecionada continua selecionada,
	# e o jogador volta a ter os botões dela sem ter clicado de novo.
	if _cartao_ativo == "cidade":
		_cartao_ativo = ""
		_devolver_o_cartao_do_momento()


func cidade_em_exibicao() -> int:
	return _cidade_id


func _painel_da_casa(raiz: Control) -> void:
	_painel_casa = _painel(CARTAO, CASA_X, CASA_Y, LARGURA_CASA, CASA_ALTURA, T.RAIO_CARTAO, BORDA)
	_painel_casa.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel_casa.visible = false
	raiz.add_child(_painel_casa)

	_lbl_casa_titulo = _rotulo("Casa", T.TEXTO_CORPO, TEXTO)
	_lbl_casa_titulo.position = Vector2(CASA_MARGEM, 10.0)
	_lbl_casa_titulo.size = Vector2(200.0, 24.0)
	_lbl_casa_titulo.clip_text = true
	_lbl_casa_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_casa.add_child(_lbl_casa_titulo)

	# O fechar da casa mora no rodapé, junto do Comprar: 128 x 36, com a tecla escrita. Era
	# 84 x 32 no topo, sem tecla, e um segundo caminho para a mesma tela.

	_lbl_casa_terreno = _rotulo("", T.TEXTO_2, AMBAR)
	_lbl_casa_terreno.position = Vector2(CASA_MARGEM, 40.0)
	_lbl_casa_terreno.size = Vector2(CASA_INTERNA, 22.0)
	_painel_casa.add_child(_lbl_casa_terreno)

	_painel_casa.add_child(_painel(BORDA, CASA_MARGEM, 68.0, CASA_INTERNA, 1.0, 0, T.SEM_BORDA))

	var rotulo_renda := _rotulo("RENDIMENTO DA CASA", T.TEXTO_1, FRACO)
	rotulo_renda.position = Vector2(CASA_MARGEM, 78.0)
	_painel_casa.add_child(rotulo_renda)

	# Cinco linhas fixas, na mesma ordem de TERRITORIO.CHAVES: a casa mostra zero onde
	# não rende em vez de esconder a linha e deixar o jogador adivinhando o que falta.
	var nomes := ["Comida", "Produção", "Ouro", "Ciência", "Cultura"]
	var cores := [VERDE, AMBAR, AMBAR, T.AZUL, T.ROXO]
	for i in range(5):
		var nome := _rotulo(nomes[i], T.TEXTO_2, cores[i])
		nome.position = Vector2(CASA_MARGEM, 98.0 + CASA_LINHA * float(i))
		nome.size = Vector2(CASA_INTERNA - 60.0, 20.0)
		_painel_casa.add_child(nome)
		var valor := _rotulo("+0", T.TEXTO_2, TEXTO)
		valor.position = Vector2(CASA_MARGEM + CASA_INTERNA - 60.0, 98.0 + CASA_LINHA * float(i))
		valor.size = Vector2(60.0, 20.0)
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_painel_casa.add_child(valor)
		_lbl_casa_renda.append(valor)

	_painel_casa.add_child(_painel(BORDA, CASA_MARGEM, 224.0, CASA_INTERNA, 1.0, 0, T.SEM_BORDA))

	var rotulo_dono := _rotulo("DONO", T.TEXTO_1, FRACO)
	rotulo_dono.position = Vector2(CASA_MARGEM, 234.0)
	_painel_casa.add_child(rotulo_dono)

	_lbl_casa_dono = _rotulo("", T.TEXTO_2, SECUNDARIO)
	_lbl_casa_dono.position = Vector2(CASA_MARGEM, 252.0)
	_lbl_casa_dono.size = Vector2(CASA_INTERNA, 40.0)
	_por_texto(_lbl_casa_dono, "Sem dono", LINHAS_DO_TETO)
	_painel_casa.add_child(_lbl_casa_dono)

	_painel_casa.add_child(_painel(BORDA, CASA_MARGEM, 300.0, CASA_INTERNA, 1.0, 0, T.SEM_BORDA))

	_btn_comprar_casa = _botao("Comprar casa", true)
	_btn_comprar_casa.position = Vector2(CASA_MARGEM, 312.0)
	# O rodapé é uma linha só: comprar à esquerda, fechar à direita, os dois com a mesma
	# altura e o mesmo canto. A casa tinha o fechar no topo, 84 x 32 e sem tecla escrita.
	_btn_comprar_casa.size = Vector2(CASA_INTERNA - LARGURA_DO_FECHAR - float(T.ESPACO_3), ALTURA_DO_FECHAR)
	_btn_comprar_casa.pressed.connect(_pedir_compra_da_casa)
	_painel_casa.add_child(_btn_comprar_casa)

	var fechar_casa := _botao("Fechar  Esc  I", false)
	fechar_casa.position = Vector2(LARGURA_CASA - CASA_MARGEM - LARGURA_DO_FECHAR, 312.0)
	fechar_casa.size = Vector2(LARGURA_DO_FECHAR, ALTURA_DO_FECHAR)
	fechar_casa.pressed.connect(esconder_casa)
	_painel_casa.add_child(fechar_casa)
	_btn_casa_fechar = fechar_casa

	# O motivo fica no lugar do preço quando a compra não passa: esconder o botão faria
	# o jogador achar que a casa não é comprável nunca.
	_lbl_casa_motivo = _rotulo("", T.TEXTO_1, FRACO)
	_lbl_casa_motivo.position = Vector2(CASA_MARGEM, 354.0)
	_lbl_casa_motivo.size = Vector2(CASA_INTERNA, 22.0)
	_lbl_casa_motivo.clip_text = true
	_lbl_casa_motivo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_painel_casa.add_child(_lbl_casa_motivo)


# ------------------------------------------------------------------ casa selecionada

func mostrar_casa(dados: Dictionary) -> void:
	# O chamador entrega o que jogo.dados_da_casa devolveu; o painel só desenha. A HUD
	# (fachada) confere o painel e já fechou a cidade, a diplomacia e a tecnologia; esta
	# camada fecha o cartão do momento (unidade ou prévia).
	var alvo := Vector2i(-1, -1)
	var bruto: Variant = dados.get("alvo", null)
	if bruto is Vector2i:
		alvo = bruto
	if not bool(dados.get("existe", false)) or alvo.x < 0:
		esconder_casa()
		return
	_fechar_o_cartao_do_momento()
	_cartao_ativo = "casa"
	_aplicar_cartoes()
	_casa_em_exibicao = alvo
	_painel_casa.visible = true

	_por_texto(_lbl_casa_titulo, "Casa %d, %d" % [alvo.x, alvo.y])
	_lbl_casa_terreno.text = _nome_do_terreno(String(dados.get("terreno", "")))
	var renda: Dictionary = dados.get("rendimento", {})
	var chaves := ["comida", "producao", "ouro", "ciencia", "cultura"]
	for i in range(_lbl_casa_renda.size()):
		var valor := 0
		if i < chaves.size():
			valor = int(renda.get(chaves[i], 0))
		_lbl_casa_renda[i].text = "+%d" % valor
		_lbl_casa_renda[i].add_theme_color_override("font_color", TEXTO if valor > 0 else FRACO)

	var cidade := String(dados.get("cidade_nome", ""))
	_casa_cidade = int(dados.get("cidade", -1))
	if int(dados.get("dono", -1)) >= 0:
		var dono := String(dados.get("dono_nome", ""))
		if dono == "":
			_por_texto(_lbl_casa_dono, cidade, LINHAS_DO_TETO)
		else:
			_por_texto(_lbl_casa_dono, "%s, de %s" % [cidade, dono], LINHAS_DO_TETO)
	else:
		_por_texto(_lbl_casa_dono, "Sem dono", LINHAS_DO_TETO)

	var preco := int(dados.get("preco", 0))
	var pode := bool(dados.get("pode_comprar", false))
	_btn_comprar_casa.visible = int(dados.get("dono", -1)) < 0
	_apagar_controle(_btn_comprar_casa, not pode)
	if preco > 0:
		_btn_comprar_casa.text = "Comprar por %d de ouro" % preco
	else:
		_btn_comprar_casa.text = "Comprar casa"
	var motivo := String(dados.get("motivo", "")).strip_edges()
	if _btn_comprar_casa.visible and pode and cidade != "":
		_por_texto(_lbl_casa_motivo, "Entra no território de %s." % cidade)
	else:
		_por_texto(_lbl_casa_motivo, motivo)


func esconder_casa() -> void:
	_casa_em_exibicao = Vector2i(-1, -1)
	_casa_cidade = -1
	if _painel_casa != null:
		_painel_casa.visible = false
	# Fechar a casa devolve o cartão do momento, igual ao painel da cidade.
	if _cartao_ativo == "casa":
		_cartao_ativo = ""
		_devolver_o_cartao_do_momento()


func casa_em_exibicao() -> Vector2i:
	return _casa_em_exibicao


func _pedir_compra_da_casa() -> void:
	# O botão não decide nada: quem cobra e anexa é jogo.comprar_tile, pela simulação.
	var cidade := -1
	if _painel_casa != null:
		cidade = _casa_cidade
	if cidade < 0:
		return
	pedido_comprar_tile.emit(cidade, _casa_em_exibicao)


func _nome_do_terreno(tipo: String) -> String:
	match tipo:
		"agua":
			return "Água"
		"planicie":
			return "Planície"
		"campo":
			return "Campo"
		"floresta":
			return "Floresta"
		"colina":
			return "Colina"
		"montanha":
			return "Montanha"
	return tipo.capitalize() if tipo != "" else "Terreno"


# Retângulos das duas linhas da fila, para a suíte de cena provar que a conta do acumulado e o
# aviso de perder o acumulado não se sobrepõem quando o rendimento efetivo difere da base.
func retangulos_da_fila() -> Array[Rect2]:
	var saida: Array[Rect2] = []
	if _lbl_cid_fila_progresso == null or _lbl_cid_dica_fila == null:
		return saida
	saida.append(Rect2(_lbl_cid_fila_progresso.global_position, _lbl_cid_fila_progresso.size))
	saida.append(Rect2(_lbl_cid_dica_fila.global_position, _lbl_cid_dica_fila.size))
	return saida


func _desenhar_fila(detalhe: Dictionary, rival: bool = false) -> void:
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
	if _btn_cancelar_fila != null:
		_btn_cancelar_fila.visible = tem_fila and not rival
	if not tem_fila:
		_barra_cidade.size.x = 0.0
		_cancelar_custo = 0
		_cancelar_progresso = 0
		_pintar_cancelar(rival)
		return

	var custo := int(detalhe.get("custo", 0))
	var progresso := int(detalhe.get("progresso", 0))
	var producao := int(detalhe.get("producao", 0))
	var restantes := int(detalhe.get("turnos_restantes", -1))
	if restantes < 0 and producao > 0:
		# Sem o número da simulação, o painel estima pelo que falta e pelo rendimento.
		restantes = int(ceil(float(maxi(custo - progresso, 0)) / float(producao)))
	_por_texto(_lbl_cid_fila_nome, String(fila.get("nome", "")))
	# A conta da produção fica na mesma linha do acumulado: quando a felicidade ou a dívida
	# mudam o rendimento, o número efetivo é outro e o painel mostra a base ao lado.
	var base := int(detalhe.get("producao_base", producao))
	if base != producao:
		_lbl_cid_fila_progresso.text = "%d / %d   ·   +%d por turno (base %d)" % [progresso, custo, producao, base]
	else:
		_lbl_cid_fila_progresso.text = "%d / %d   ·   +%d por turno" % [progresso, custo, producao]
	if bool(detalhe.get("travada", false)):
		# Item pronto esperando casa livre não pode prometer "Neste turno" para sempre:
		# o painel diz que travou e por quê.
		_lbl_cid_fila_turnos.text = "Travada"
		_pintar_texto(_lbl_cid_fila_turnos, VERMELHO)
		_dica_da_fila(String(detalhe.get("motivo_travada", "Sem casa livre")), VERMELHO)
	else:
		_lbl_cid_fila_turnos.text = _texto_turnos(restantes)
		_pintar_texto(_lbl_cid_fila_turnos, AMBAR)
		_dica_da_fila("Trocar a fila perde o acumulado", FRACO)
	var pct := 0.0 if custo <= 0 else clampf(float(progresso) / float(custo), 0.0, 1.0)
	_barra_cidade.size.x = roundf(CIDADE_INTERNA * pct)
	_pintar_barra(_barra_cidade, VERDE if (custo > 0 and progresso >= custo) else AMBAR)
	# O acumulado que o clique joga fora é o que o botão armado escreve. Guardar os números
	# aqui deixa o clique ler o mesmo valor que está na tela, sem perguntar de novo à
	# simulação entre o primeiro e o segundo clique.
	_cancelar_custo = custo
	_cancelar_progresso = progresso
	if _cancelar_armado and not rival:
		# A dica do rodapé repete a instrução que falta: o botão diz o que se perde, a
		# linha acima diz o que fazer para perder.
		_dica_da_fila("Clique de novo para cancelar", VERMELHO)
	_pintar_cancelar(rival)


func _dica_da_fila(texto: String, cor: Color) -> void:
	# A caixa da dica não é a coluna declarada no _montar_cidade: o Label pede a largura da
	# fonte do tema para o texto, e a caixa obedece ao mínimo. Alinhada à direita dentro de
	# uma caixa mais larga que a coluna, a frase terminava 14 px depois da margem interna, em
	# cima da borda do cartão. Aqui a caixa encolhe até o texto e é reancorada pela direita,
	# então o fim da dica coincide com o fim do trilho e da linha do acumulado em qualquer
	# frase, inclusive nas longas como "Clique de novo para cancelar".
	if _lbl_cid_dica_fila == null:
		return
	_lbl_cid_dica_fila.text = texto
	_pintar_texto(_lbl_cid_dica_fila, cor)
	var fonte: Font = _lbl_cid_dica_fila.get_theme_font("font")
	var tamanho: int = _lbl_cid_dica_fila.get_theme_font_size("font_size")
	var medido: float = fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var largura: float = minf(medido + 2.0, CIDADE_INTERNA)
	_lbl_cid_dica_fila.size = Vector2(largura, _lbl_cid_dica_fila.size.y)
	_lbl_cid_dica_fila.position.x = CIDADE_MARGEM + CIDADE_INTERNA - largura


func _pedir_cancelar() -> void:
	if _cidade_id < 0:
		return
	if not _cancelar_armado:
		# Primeiro clique: arma. Nada é cancelado e a fila continua acumulando enquanto o
		# jogador decide, porque a simulação só ouve o segundo clique.
		_cancelar_armado = true
		_pintar_cancelar(false)
		if _lbl_cid_dica_fila != null and _lbl_cid_dica_fila.visible:
			_dica_da_fila("Clique de novo para cancelar", VERMELHO)
		return
	_cancelar_armado = false
	_pintar_cancelar(false)
	pedido_cancelar.emit(_cidade_id)


# Roupas do Cancelar da fila: repouso (84 px, "Cancelar") e armado (204 px, "Cancela 12 de
# 20" em vermelho, Renomear fora do caminho). Uma função só porque o desenho do painel e o
# clique precisam do mesmo estado, e duas cópias divergiriam no primeiro ajuste.
func _pintar_cancelar(rival: bool) -> void:
	if _btn_cancelar_fila == null:
		return
	var tinta := VERMELHO if _cancelar_armado else TEXTO
	for papel in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_btn_cancelar_fila.add_theme_color_override(String(papel), tinta)
	if _cancelar_armado:
		# Sem acumulado não há perda para escrever: o rótulo nomeia a ação, e o vermelho
		# continua marcando que o segundo clique é definitivo.
		if _cancelar_progresso > 0:
			_btn_cancelar_fila.text = "Cancela %d de %d" % [_cancelar_progresso, _cancelar_custo]
		else:
			_btn_cancelar_fila.text = "Cancela a fila"
		_btn_cancelar_fila.size.x = CIDADE_LARGURA_DO_CANCELAR_ARMADO
	else:
		_btn_cancelar_fila.text = "Cancelar"
		_btn_cancelar_fila.size.x = CIDADE_LARGURA_DO_CANCELAR
	# Renomear não divide o rodapé com uma confirmação de perda: enquanto o cancelamento
	# está armado, o único botão da esquerda é o que confirma.
	if _btn_renomear != null:
		_btn_renomear.visible = not rival and not _cancelar_armado


# Estado do Cancelar da fila, para a suíte de cena provar os dois cliques e o que o rótulo
# armado escreve.
func cancelar_armado() -> bool:
	return _cancelar_armado


func texto_do_cancelar() -> String:
	return "" if _btn_cancelar_fila == null else String(_btn_cancelar_fila.text)


func cor_do_cancelar() -> Color:
	if _btn_cancelar_fila == null:
		return TEXTO
	return _btn_cancelar_fila.get_theme_color("font_color")


func texto_da_dica_da_fila() -> String:
	return "" if _lbl_cid_dica_fila == null else String(_lbl_cid_dica_fila.text)


func _desenhar_opcoes(detalhe: Dictionary, rival: bool) -> void:
	# A lista é refeita a cada ordem: Produzir e Cancelar remontam o painel, e sem guardar estas
	# duas coisas o foco do teclado e a rolagem voltavam para o topo no meio da escolha. O
	# jogador que estava na linha 15 de 20 era jogado de volta para a primeira linha.
	_ultimo_detalhe = detalhe
	_ultimo_rival = rival
	var rolagem_antes: int = _rolo_cidade.scroll_vertical if _rolo_cidade != null else 0
	var foco_item := ""
	var foco_papel := ""
	var foco_bloco := -1
	var focado := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focado != null and _lista_cidade.is_ancestor_of(focado):
		var alvo: Node = focado
		foco_papel = String(focado.get_meta("papel", ""))
		while alvo != null and not alvo.has_meta("item_id") and not alvo.has_meta("bloco"):
			alvo = alvo.get_parent()
		if alvo != null:
			if alvo.has_meta("bloco"):
				foco_bloco = int(alvo.get_meta("bloco"))
			else:
				foco_item = String(alvo.get_meta("item_id"))

	for filho in _lista_cidade.get_children():
		_lista_cidade.remove_child(filho)
		filho.queue_free()
	_nomes_opcoes.clear()

	var fila := _ler_fila(detalhe)
	var fila_id := String(fila.get("id", ""))
	var progresso := int(detalhe.get("progresso", 0))
	var producao := int(detalhe.get("producao", 0))
	var bruta = detalhe.get("opcoes", [])
	var opcoes: Array = bruta if bruta is Array else []
	var ocultos := {}
	# A simulação entrega uma lista só, ordenada por custo, com unidade, edifício e maravilha
	# intercalados: era isso que fazia "Batedor" encostar em "Monumento" sem o jogador ver
	# onde acabava um assunto e começava o outro. O painel separa em três blocos, unidade
	# primeiro, maravilha por último, e dentro do bloco mantém a ordem que veio (custo
	# crescente, desempate por id). O agrupamento é do painel, não da simulação: a IA continua
	# lendo a mesma lista.
	var blocos := [[], [], []]
	for item in opcoes:
		if not (item is Dictionary):
			continue
		var op: Dictionary = item
		# Opção travada não vira linha: o jogador não pode clicar no que a simulação já
		# recusou. Ela entra só no resumo do fim da lista, sem nome e sem clique.
		if _opcao_bloqueada(op):
			var grupo := _grupo_do_bloqueio(op)
			ocultos[grupo] = int(ocultos.get(grupo, 0)) + 1
			continue
		var tipo := String(op.get("tipo", ""))
		var bloco := 1
		if tipo == "unidade":
			bloco = 0
		elif tipo == "maravilha":
			bloco = 2
		blocos[bloco].append(op)
	var visiveis := 0
	for bloco in 3:
		var lista: Array = blocos[bloco]
		if lista.is_empty():
			continue
		# O cabeçalho é a única parte do bloco que nunca some: ele é o botão que traz as linhas
		# de volta, e continua mostrando quantas estão escondidas.
		_lista_cidade.add_child(_cabecalho_do_grupo(bloco, lista.size()))
		if _blocos_fechados[bloco]:
			continue
		for op in lista:
			_lista_cidade.add_child(_linha_da_opcao(op, fila_id, progresso, producao, rival))
			visiveis += 1
	if visiveis == 0 and blocos[0].is_empty() and blocos[1].is_empty() \
			and blocos[2].is_empty():
		_lista_cidade.add_child(_nota_da_lista("Nada disponível para produzir agora.", T.TEXTO_1, FRACO))
	# As maravilhas já erguidas são fato da cidade, não opção de produção: entram numa linha
	# discreta no fim, com os nomes, e não ganham cartão nem lista própria. Vêm depois do
	# resumo dos ocultos, que é o rodapé do assunto "o que dá para produzir".
	if not ocultos.is_empty():
		_lista_cidade.add_child(_nota_da_lista(_resumo_dos_ocultos(ocultos), T.TEXTO_1, FRACO))
	var erguidas := _texto_das_maravilhas_erguidas(detalhe)
	if erguidas != "":
		_lista_cidade.add_child(_nota_da_lista(erguidas, T.TEXTO_1, FRACO))
	# A produção que a cidade entrega não é a soma de tudo o que está no raio: é a soma das
	# casas que a população trabalha. Sem esta seção, o jogador via o total e não via de onde
	# ele vinha, nem por que comprar uma casa boa às vezes não mudava nada.
	_desenhar_casas_trabalhadas(detalhe)
	# Devolve a rolagem e o foco para onde estavam. O foco era o que morria de verdade a cada
	# ordem, porque a linha antiga ia embora com o foco dentro. A rolagem costuma sobreviver
	# sozinha, já que a lista nova tem a mesma altura, mas repor é o que segura o caso de a
	# lista encolher. A rolagem vai adiada porque o tamanho do conteúdo só fecha no fim do quadro.
	if rolagem_antes > 0:
		_rolar_a_lista.call_deferred(rolagem_antes)
	if foco_item != "":
		_repor_foco_da_lista(foco_item, foco_papel)
	elif foco_bloco >= 0:
		_repor_foco_do_cabecalho(foco_bloco)


func _rolar_a_lista(valor: int) -> void:
	if _rolo_cidade == null or not is_instance_valid(_rolo_cidade):
		return
	_rolo_cidade.scroll_vertical = valor


func _repor_foco_da_lista(item_id: String, papel: String) -> void:
	# A linha é procurada pelo id que ela já carrega, e o foco volta para o mesmo lugar: a linha
	# inteira, ou o Comprar dela quando era o Comprar que estava focado.
	for filho in _lista_cidade.get_children():
		if not (filho is Button):
			continue
		var botao := filho as Button
		if String(botao.get_meta("item_id", "")) != item_id:
			continue
		if papel == "comprar":
			for neto in botao.get_children():
				if neto is Button and String((neto as Button).get_meta("papel", "")) == "comprar":
					(neto as Button).grab_focus()
					return
		if botao.focus_mode != Control.FOCUS_NONE and botao.is_visible_in_tree():
			botao.grab_focus()
		return


func _repor_foco_do_cabecalho(indice: int) -> void:
	# O cabeçalho é procurado pelo bloco que ele carrega. Depois de fechar ou abrir, o foco vai
	# para o mesmo cabeçalho: o botão antigo foi embora junto com a lista refeita, e devolver o
	# foco é o que permite fechar com Enter e abrir de novo com Enter sem tocar no mouse.
	for filho in _lista_cidade.get_children():
		if not (filho is Button):
			continue
		if int((filho as Button).get_meta("bloco", -1)) != indice:
			continue
		if (filho as Button).focus_mode != Control.FOCUS_NONE and (filho as Button).is_visible_in_tree():
			(filho as Button).grab_focus()
		return


func _alternar_bloco(indice: int) -> void:
	# Abre e fecha o bloco, e refaz a lista a partir do último detalhe conhecido: sem isso o
	# cabeçalho só reagiria no próximo turno, que é o mesmo que não reagir.
	if indice < 0 or indice >= _blocos_fechados.size():
		return
	_blocos_fechados[indice] = not _blocos_fechados[indice]
	if _ultimo_detalhe.is_empty():
		return
	_desenhar_opcoes(_ultimo_detalhe, _ultimo_rival)
	_repor_foco_do_cabecalho(indice)


func _estilo_do_cabecalho(fundo: Color) -> StyleBoxFlat:
	# O cabeçalho não tem chanfro nem margem de conteúdo: o desenho de dentro é do
	# MarginContainer filho, que é o que dá os 14/7/2 de recuo do título. O raio acompanha o
	# da linha para a faixa não brigar com o arredondamento dos itens logo abaixo.
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.set_corner_radius_all(T.RAIO_CONTROLE)
	return estilo


func _cabecalho_do_grupo(indice: int, quantos: int) -> Button:
	# H1 do painel da cidade, agora clicável: a faixa inteira abre e fecha as linhas do bloco.
	# Ele continua sendo cabeçalho e não item da lista: não tem texto próprio (o texto é o rótulo
	# filho), então não entra na conta das opções nem é lido como item da produção. A faixa tem
	# 32 px de altura, que é o alvo mínimo que o teste de acessibilidade exige, e alcança o
	# teclado como qualquer botão. Quando o bloco está fechado ele é a única coisa que sobra,
	# por isso carrega a contagem: é o que diz ao jogador quantos itens estão escondidos.
	var fechado := _blocos_fechados[indice]
	var botao := Button.new()
	botao.custom_minimum_size = Vector2(0.0, ALTURA_DO_CABECALHO)
	botao.focus_mode = Control.FOCUS_ALL
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	botao.set_meta("bloco", indice)
	botao.add_theme_stylebox_override("normal", _estilo_do_cabecalho(T.SEM_FUNDO))
	botao.add_theme_stylebox_override("hover", _estilo_do_cabecalho(_tinta_com_alfa(T.TEXTO, 0.06)))
	botao.add_theme_stylebox_override("pressed", _estilo_do_cabecalho(_tinta_com_alfa(T.TEXTO, 0.10)))
	# O foco usa a mesma tinta do cursor e ganha contorno de 1 px: sem isso a faixa focada não
	# se distingue da faixa sob o mouse, e o teclado não teria onde se ver.
	var foco := _estilo_do_cabecalho(_tinta_com_alfa(T.TEXTO, 0.06))
	foco.set_border_width_all(1)
	foco.border_color = T.TEXTO_SECUNDARIO
	botao.add_theme_stylebox_override("focus", foco)
	botao.pressed.connect(func() -> void: pedido_som.emit("clique"))
	botao.pressed.connect(_alternar_bloco.bind(indice))

	var caixa := MarginContainer.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_constant_override("margin_left", 14)
	caixa.add_theme_constant_override("margin_right", 14)
	caixa.add_theme_constant_override("margin_top", 7)
	caixa.add_theme_constant_override("margin_bottom", 2)
	# Button não é contêiner: o recuo não vem de graça, então a caixa de dentro ocupa a faixa
	# inteira por âncora. É o que mantém o título colado no mesmo 14 px da margem das linhas.
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	botao.add_child(caixa)

	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 8)
	caixa.add_child(linha)

	var seta := SETA.nova(not fechado, 12.0, TEXTO)
	seta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(seta)

	# T.TEXTO_CORPO (17 px) da escala: a tinta do cabeçalho mede 13 px de altura contra 11 px
	# do nome do item, então o título vence por tamanho, peso e espaço. Em 13 px ele media
	# 9 px, menos que o nome do item logo abaixo, e o bloco voltava a ser lido como legenda.
	var rotulo := _rotulo(GRUPOS_DA_LISTA[indice], T.TEXTO_CORPO, TEXTO)
	rotulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rotulo.set_meta("papel", "grupo")
	linha.add_child(rotulo)

	var fio := Panel.new()
	fio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fio.custom_minimum_size = Vector2(0.0, 1.0)
	fio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fio.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var estilo_do_fio := StyleBoxFlat.new()
	estilo_do_fio.bg_color = BORDA
	fio.add_theme_stylebox_override("panel", estilo_do_fio)
	linha.add_child(fio)

	var contagem := _rotulo(str(quantos), T.TEXTO_1, FRACO)
	contagem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	contagem.set_meta("papel", "contagem")
	linha.add_child(contagem)
	return botao


func _grupo_do_bloqueio(op: Dictionary) -> String:
	# O resumo agrupa por família de motivo, não pelo texto inteiro: dois itens que exigem
	# tecnologias diferentes continuam sendo a mesma frase curta para o jogador. A chave é a
	# família; o texto que vai para a tela sai de GRUPOS_DE_BLOQUEIO, com singular e plural.
	var motivo := _motivo_da_opcao(op)
	var minusculo := motivo.to_lower()
	if minusculo.contains("tecnologia"):
		return "tecnologia"
	if minusculo.contains("constru"):
		return "construido"
	if minusculo.contains("costeir") or minusculo.contains("costa") \
			or minusculo.contains("naval") or minusculo.contains("mar"):
		return "costa"
	if minusculo.contains("casa livre") or minusculo.contains("alojamento") \
			or minusculo.contains("moradia"):
		return "casa"
	return minusculo


func _comparar_ocultos(a: Dictionary, b: Dictionary) -> bool:
	if int(a.quantidade) != int(b.quantidade):
		return int(a.quantidade) > int(b.quantidade)
	return String(a.grupo) < String(b.grupo)


func _resumo_dos_ocultos(ocultos: Dictionary) -> String:
	var linhas: Array = []
	var total := 0
	for grupo in ocultos.keys():
		var quantidade := int(ocultos[grupo])
		total += quantidade
		linhas.append({"grupo": String(grupo), "quantidade": quantidade})
	linhas.sort_custom(_comparar_ocultos)
	var partes := PackedStringArray()
	for linha in linhas:
		var quantidade := int(linha.quantidade)
		var rotulos: Array = GRUPOS_DE_BLOQUEIO.get(String(linha.grupo), [])
		# Família sem rótulo próprio escreve o motivo cru, que já vem da simulação no plural
		# certo porque é frase inteira ("exige cidade costeira" só cai aqui se não for costa).
		var texto := String(linha.grupo)
		if rotulos.size() == 2:
			texto = String(_plural(quantidade, String(rotulos[0]), String(rotulos[1])))
		partes.append("%d %s" % [quantidade, texto])
	return "%d %s: %s" % [total, _plural(total, "oculto", "ocultos"),
		", ".join(partes)]


func _texto_das_maravilhas_erguidas(detalhe: Dictionary) -> String:
	# A simulação manda as maravilhas da cidade como {id, dono, cidade, turno}; o nome de cada
	# uma é o mesmo da linha da lista, e a lista de opções é a única fonte de nomes que o painel
	# tem (a obra já erguida continua nela, bloqueada). Obra sem nome cai no id escrito, que é o
	# que a fila faz quando não acha o nome. Lista vazia devolve vazio: cidade sem maravilha não
	# ganha linha nenhuma.
	var bruta = detalhe.get("maravilhas", [])
	if not (bruta is Array):
		return ""
	var nomes_das_opcoes := {}
	var opcoes_brutas = detalhe.get("opcoes", [])
	if opcoes_brutas is Array:
		for item in opcoes_brutas:
			if not (item is Dictionary):
				continue
			var op: Dictionary = item
			if String(op.get("tipo", "")) != "maravilha":
				continue
			nomes_das_opcoes[String(op.get("id", ""))] = String(op.get("nome", ""))
	var nomes := []
	for item in bruta:
		if not (item is Dictionary):
			continue
		var id := String((item as Dictionary).get("id", ""))
		if id == "":
			continue
		var nome := String(nomes_das_opcoes.get(id, ""))
		if nome == "":
			nome = id.capitalize()
		nomes.append(nome)
	if nomes.is_empty():
		return ""
	return "Erguidas nesta cidade: %s" % ", ".join(nomes)


# ------------------------------------------------------------------ edifícios e casas

func _catalogo_de_edificios() -> Dictionary:
	# O painel não carrega o catálogo: ele lê o que a simulação já tem em memória. Sem jogo
	# (testes que chamam mostrar_cidade direto), a leitura devolve vazio e o painel desenha
	# só o que veio no detalhe, como antes.
	if _jogo == null:
		return {}
	var bruto = _jogo.get("catalogo_edificios")
	if bruto is Dictionary:
		var catalogo: Dictionary = bruto
		return catalogo
	return {}


func _edificio_do_catalogo(item_id: String) -> Dictionary:
	var bruto = _catalogo_de_edificios().get(item_id, {})
	if bruto is Dictionary:
		var edificio: Dictionary = bruto
		return edificio
	return {}


func _edificios_construidos(cidade_id: int) -> Array:
	# A lista de obras erguidas mora na cidade da simulação, não no detalhe. Ler por id evita
	# duplicar essa lista no que cidade_detalhe entrega.
	if _jogo == null or not _jogo.has_method("cidade_por_id"):
		return []
	var cidade_bruta = _jogo.cidade_por_id(cidade_id)
	if not (cidade_bruta is Dictionary):
		return []
	var cidade: Dictionary = cidade_bruta
	var bruto = cidade.get("edificios", [])
	if bruto is Array:
		var lista: Array = bruto
		return lista
	return []


func _texto_dos_edificios_da_felicidade(cidade_id: int) -> String:
	# A parcela "edifícios" da conta de felicidade é a soma do rendimento de felicidade do
	# catálogo para cada obra erguida. Nomear essas obras reproduz o número que a simulação
	# já somou, sem inventar uma segunda regra.
	var catalogo := _catalogo_de_edificios()
	var partes := PackedStringArray()
	for item_bruto in _edificios_construidos(cidade_id):
		var id := ""
		if item_bruto is String:
			id = String(item_bruto)
		elif item_bruto is Dictionary:
			id = String((item_bruto as Dictionary).get("id", ""))
		if id == "" or not catalogo.has(id):
			continue
		var edificio_bruto = catalogo[id]
		if not (edificio_bruto is Dictionary):
			continue
		var edificio: Dictionary = edificio_bruto
		var renda_bruta = edificio.get("rendimento", {})
		if not (renda_bruta is Dictionary):
			continue
		var felicidade := int((renda_bruta as Dictionary).get("felicidade", 0))
		if felicidade <= 0:
			continue
		var nome := String(edificio.get("nome", id.capitalize()))
		partes.append("%s +%d" % [nome, felicidade])
	if partes.is_empty():
		return ""
	return ", ".join(partes)


func _renda_do_edificio(edificio: Dictionary) -> String:
	# A linha visível do edifício comum segue a ordem da casa: comida, produção, ouro, ciência,
	# cultura e, por último, felicidade e defesa. Zero não aparece; edifício sem efeito nenhum
	# diz isso com todas as letras em vez de ficar com a linha vazia.
	var partes := PackedStringArray()
	var renda_bruta = edificio.get("rendimento", {})
	if renda_bruta is Dictionary:
		var renda: Dictionary = renda_bruta
		for chave: String in TERRITORIO.CHAVES:
			var valor := int(renda.get(chave, 0))
			if valor > 0:
				partes.append("%s +%d" % [String(ROTULOS_DO_RENDIMENTO.get(chave, chave)), valor])
		var felicidade := int(renda.get("felicidade", 0))
		if felicidade > 0:
			partes.append("Felicidade +%d" % felicidade)
	var defesa := int(edificio.get("defesa", 0))
	if defesa > 0:
		partes.append("Defesa +%d" % defesa)
	if partes.is_empty():
		return "Sem rendimento direto"
	return " · ".join(partes)


func _texto_do_rendimento(renda: Dictionary) -> String:
	var partes := PackedStringArray()
	for chave: String in TERRITORIO.CHAVES:
		var valor := int(renda.get(chave, 0))
		if valor != 0:
			partes.append("%s +%d" % [String(ROTULOS_DO_RENDIMENTO.get(chave, chave)), valor])
	if partes.is_empty():
		return "Sem rendimento"
	return " · ".join(partes)


func _texto_do_total(renda: Dictionary) -> String:
	# O total mostra as cinco chaves mesmo quando valem zero: é a conta inteira da cidade, e
	# esconder zero aqui faria o jogador comparar linhas de casas com um total de formato
	# diferente.
	var partes := PackedStringArray()
	for chave: String in TERRITORIO.CHAVES:
		partes.append("%s +%d" % [String(ROTULOS_DO_RENDIMENTO.get(chave, chave)), int(renda.get(chave, 0))])
	return "Total das casas: " + " · ".join(partes)


func _casas_trabalhadas(detalhe: Dictionary) -> Array:
	# A escolha das casas é da simulação, não do painel: a mesma função que rendimento_da_cidade
	# usa devolve as casas e o rendimento de cada uma, com a melhoria já somada. Só desenha
	# quando o detalhe traz o centro e o raio; detalhe de teste sem eles não ganha seção.
	if _jogo == null:
		return []
	var centro = detalhe.get("tile", null)
	if not (centro is Vector2i):
		return []
	var mapa = _jogo.get("mapa")
	if mapa == null:
		return []
	var extras := {}
	if _jogo.has_method("_extras_das_casas"):
		var bruto = _jogo._extras_das_casas()
		if bruto is Dictionary:
			extras = bruto
	var raio := int(detalhe.get("raio", TERRITORIO.RAIO_INICIAL))
	var populacao := int(detalhe.get("pop", 0))
	return TERRITORIO.casas_trabalhadas(mapa, centro, raio, populacao, extras)


func _linha_da_casa_trabalhada(item: Dictionary) -> Control:
	var casa := Vector2i.ZERO
	var casa_bruta = item.get("casa", Vector2i.ZERO)
	if casa_bruta is Vector2i:
		casa = casa_bruta
	var renda := {}
	var renda_bruta = item.get("rendimento", {})
	if renda_bruta is Dictionary:
		renda = renda_bruta
	var linha := Control.new()
	linha.custom_minimum_size = Vector2(0.0, 24.0)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.set_meta("casa", casa)
	var nome := _rotulo("", T.TEXTO_1, TEXTO)
	nome.position = Vector2(12.0, 3.0)
	nome.size = Vector2(92.0, 18.0)
	linha.add_child(nome)
	_por_texto(nome, "Casa %d, %d" % [casa.x, casa.y])
	var valores := _rotulo("", T.TEXTO_1, SECUNDARIO)
	valores.position = Vector2(104.0, 3.0)
	valores.size = Vector2(CIDADE_INTERNA - 116.0, 18.0)
	linha.add_child(valores)
	_por_texto(valores, _texto_do_rendimento(renda))
	return linha


func _desenhar_casas_trabalhadas(detalhe: Dictionary) -> void:
	var casas := _casas_trabalhadas(detalhe)
	if casas.is_empty():
		return
	var quantas := casas.size()
	var palavra := "1 casa" if quantas == 1 else "%d casas" % quantas
	var titulo := _nota_da_lista("CASAS TRABALHADAS", T.TEXTO_1, SECUNDARIO)
	titulo.set_meta("papel", "casas_titulo")
	_lista_cidade.add_child(titulo)
	var regra := _nota_da_lista(
		"Trabalha %s do raio: população + 1, as de maior rendimento."
			% palavra, T.TEXTO_1, FRACO)
	regra.set_meta("papel", "casas_regra")
	_lista_cidade.add_child(regra)
	for item_bruto in casas:
		if item_bruto is Dictionary:
			_lista_cidade.add_child(_linha_da_casa_trabalhada(item_bruto))
	var renda_bruta = detalhe.get("rendimento", {})
	if renda_bruta is Dictionary:
		var renda: Dictionary = renda_bruta
		var total := _nota_da_lista(_texto_do_total(renda), T.TEXTO_1, TEXTO)
		total.set_meta("papel", "casas_total")
		_lista_cidade.add_child(total)


func _nota_da_lista(texto: String, tamanho: int, cor: Color) -> MarginContainer:
	# O VBox não tem margem interna; a caixa dá o mesmo respiro de 12 px das linhas e
	# deixa o texto do resumo alinhado com o nome dos itens.
	var caixa := MarginContainer.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_constant_override("margin_left", 12)
	caixa.add_theme_constant_override("margin_right", 12)
	caixa.add_theme_constant_override("margin_top", 8)
	caixa.add_theme_constant_override("margin_bottom", 4)
	var rotulo := _rotulo("", tamanho, cor)
	_por_texto(rotulo, texto, LINHAS_DO_TETO)
	rotulo.custom_minimum_size = Vector2(0.0, 18.0)
	caixa.add_child(rotulo)
	return caixa


func _renda_da_maravilha(op: Dictionary) -> String:
	# O que a linha da maravilha carrega do rendimento é a parcela de felicidade: ouro, ciência,
	# cultura e produção ficam no catálogo da simulação, que o painel não lê. Texto pronto, se
	# um dia vier no campo "renda", manda mais do que a conta daqui. Sem felicidade a linha não
	# escreve nada: "sem rendimento" seria mentira para a obra que rende só ciência, e a linha
	# comum de custo já carrega os turnos que faltam.
	var pronto := String(op.get("renda", "")).strip_edges()
	if pronto != "":
		return pronto
	var felicidade := int(op.get("felicidade", 0))
	if felicidade == 0:
		return ""
	return "Felicidade +%d" % felicidade


func _linha_da_opcao(op: Dictionary, fila_id: String, progresso: int,
		producao: int, rival: bool) -> Button:
	# Toda linha visível tem a mesma altura. A linha de baixo é a conta que o jogador
	# precisa para decidir: tipo, custo e turnos, ou o que falta do item já enfileirado.
	var item_id := String(op.get("id", ""))
	var custo := int(op.get("custo", 0))
	var b := _botao_linha()
	b.custom_minimum_size = Vector2(0.0, CIDADE_LINHA)
	b.set_meta("item_id", item_id)
	# Cidade adversária é leitura: a linha fica desligada e não emite ordem nenhuma.
	_apagar_controle(b, rival)
	_nomes_opcoes[item_id] = String(op.get("nome", item_id))

	var nome := _rotulo("", T.TEXTO_2, FRACO if rival else TEXTO)
	nome.position = Vector2(12.0, 7.0)
	nome.size = Vector2(CIDADE_INTERNA - 24.0, 20.0)
	b.add_child(nome)
	_por_texto(nome, String(op.get("nome", item_id)))

	var na_fila := fila_id != "" and fila_id == item_id
	var eh_maravilha := String(op.get("tipo", "")) == "maravilha"
	var tipo := "Unidade" if String(op.get("tipo", "")) == "unidade" else "Edifício"
	# A maravilha já diz o assunto no cabeçalho do bloco: a linha dela gasta o espaço com
	# custo, turnos, rendimento e Legado, e o nome do tipo sairia caro no meio disso.
	var prefixo := "" if eh_maravilha else tipo + " · "
	var detalhe := ""
	if na_fila:
		var restante := maxi(custo - progresso, 0)
		if producao > 0:
			var turnos := int(ceil(float(restante) / float(producao)))
			detalhe = "faltam %d de %d · %s" % [restante, custo, _texto_turnos(turnos)]
		else:
			detalhe = "faltam %d de %d · sem produção" % [restante, custo]
	elif producao > 0:
		var turnos := int(ceil(float(custo) / float(producao)))
		detalhe = "%s%d produção · %s" % [prefixo, custo, _texto_turnos(turnos)]
	elif eh_maravilha:
		detalhe = "%d produção" % custo
	else:
		detalhe = "%s%d produção · sem produção" % [prefixo, custo]

	var preco := int(op.get("preco_ouro", 0))
	var tem_compra := not rival and preco > 0
	var d := _rotulo("", T.TEXTO_1, AMBAR if na_fila else FRACO)
	d.position = Vector2(12.0, 29.0)
	d.size = Vector2(CIDADE_INTERNA - 24.0 - (112.0 if tem_compra else 0.0), 18.0)
	d.set_meta("papel", "detalhe")
	b.add_child(d)
	_por_texto(d, detalhe)

	# Edifício comum passou a ter a mesma linha de rendimento que a maravilha já tinha: sem
	# ela, o amigo via o custo e não via o que a obra entrega, e a felicidade era o único
	# efeito que aparecia em algum lugar. A descrição completa fica na dica do ponteiro para
	# não gastar a altura da lista, que já rola.
	var edificio := _edificio_do_catalogo(item_id)
	var renda_do_edificio := ""
	if not eh_maravilha and not edificio.is_empty():
		renda_do_edificio = _renda_do_edificio(edificio)
		if renda_do_edificio != "":
			b.custom_minimum_size = Vector2(0.0, CIDADE_LINHA + 20.0)
			var lbl_renda := _rotulo("", T.TEXTO_1, FRACO if rival else SECUNDARIO)
			lbl_renda.position = Vector2(12.0, 51.0)
			lbl_renda.size = Vector2(CIDADE_INTERNA - 24.0 - (112.0 if tem_compra else 0.0), 18.0)
			lbl_renda.set_meta("papel", "renda")
			b.add_child(lbl_renda)
			_por_texto(lbl_renda, renda_do_edificio)

	if eh_maravilha and not tem_compra:
		# Maravilha não tem preço em ouro, então a direita da linha está livre, e é onde os dois
		# números que decidem a obra cabem sem empurrar nome, custo e turnos: o Legado que ela
		# vale depois de erguida fica na linha do nome, e o que ela rende, na linha da conta.
		var legado := int(op.get("legado", 0))
		if legado > 0:
			var lbl_legado := _rotulo("Legado +%d" % legado, T.TEXTO_1,
				FRACO if rival else AMBAR)
			lbl_legado.position = Vector2(CIDADE_INTERNA - 12.0 - 80.0, 7.0)
			lbl_legado.size = Vector2(80.0, 20.0)
			lbl_legado.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lbl_legado.set_meta("papel", "legado")
			b.add_child(lbl_legado)
			nome.size = Vector2(CIDADE_INTERNA - 24.0 - 88.0, 20.0)
		var renda := _renda_da_maravilha(op)
		if renda != "":
			var lbl_renda := _rotulo(renda, T.TEXTO_1, FRACO)
			lbl_renda.position = Vector2(CIDADE_INTERNA - 12.0 - 96.0, 29.0)
			lbl_renda.size = Vector2(96.0, 18.0)
			lbl_renda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lbl_renda.clip_text = true
			lbl_renda.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			lbl_renda.set_meta("papel", "renda")
			b.add_child(lbl_renda)
			d.size = Vector2(CIDADE_INTERNA - 24.0 - 102.0, 18.0)

	# A dica da linha leva nome, conta, rendimento e, por último, a descrição que veio do
	# catálogo. A ordem segue a leitura da tela, e o texto comprido não rouba altura de lista.
	if not edificio.is_empty():
		var descricao := String(edificio.get("descricao", "")).strip_edges()
		if descricao != "":
			var dica := String(b.tooltip_text)
			b.tooltip_text = descricao if dica == "" else dica + "\n" + descricao

	if tem_compra:
		# Preço em ouro é opcional: sem o campo a simulação não oferece compra e nenhum
		# botão nasce. O botão pequeno não rouba o clique da linha.
		var id_da_cidade := _cidade_id
		var comprar := _botao("Comprar %d" % preco, false)
		comprar.add_theme_font_size_override("font_size", T.TEXTO_1)
		comprar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		comprar.offset_left = -104.0
		comprar.offset_right = -8.0
		comprar.offset_top = -30.0
		comprar.offset_bottom = -5.0
		comprar.set_meta("papel", "comprar")
		comprar.pressed.connect(func() -> void:
			pedido_comprar_producao.emit(id_da_cidade, item_id))
		b.add_child(comprar)

	if not rival:
		b.pressed.connect(func(): pedido_produzir.emit(_cidade_id, item_id))
	return b


func _avisar_bloqueio(item_id: String, motivo: String) -> void:
	# O clique numa linha indisponível não vira pedido de produção: a tela diz por que não
	# dá, com a frase que a própria linha já mostra.
	var nome := String(_nomes_opcoes.get(item_id, item_id))
	avisar("%s indisponível: %s." % [nome, motivo], VERMELHO)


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
	return traduzir_motivo(motivo)


func _pintar_barra(barra: Panel, cor: Color) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(2)
	barra.add_theme_stylebox_override("panel", estilo)
