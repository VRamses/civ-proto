extends Control
# Fluxograma da pesquisa: uma coluna por era, lida da esquerda para a direita na ordem do
# catálogo, um retângulo por tecnologia e uma linha para cada pré-requisito declarado.
#
# A lista antiga mostrava os mesmos nós em cartões soltos e o jogador só descobria o caminho
# lendo o "Falta ..." de cada um. Aqui o caminho é o desenho: a linha sai da tecnologia que
# o jogador já domina e entra na que ela destrava.
#
# O Control desenha só caixas e linhas em _draw(). Todo texto é Label de verdade, filho do
# nó, para o leitor de tela ler a tela e para a prova medir o que está escrito. O grafo não
# abre o arquivo de tecnologias: recebe o catálogo que a simulação já carregou.

signal escolhida(id: String)

const T := preload("res://scripts/ui/tokens.gd")
const TemaScript := preload("res://scripts/ui/tema.gd")

# Aresta que chega a um nó ainda bloqueado é a futura: âmbar com alfa. No alfa de recuo dos
# tokens ela ficava em 1,4:1 sobre o cartão, praticamente invisível; em 0,75 dá 3,4:1 e
# continua mais fraca que a aresta aberta, que é âmbar cheio e 2 px.
const ALFA_DA_ARESTA_FUTURA := 0.75

# Medidas. O cartão da tecnologia tem 1440 de largura por 780 de altura; a faixa do grafo
# começa em 88, logo abaixo do separador do cabeçalho, e termina na linha do rodapé, em 700,
# então ela mede 1440 por 612. O catálogo de hoje tem 8 eras de 6 tecnologias, e a largura
# natural do grafo é 2*MARGEM + 8*COLUNA + 7*VAO = 2270 px: 830 px além dos 1440 da faixa.
# Por isso o grafo mora num ScrollContainer de rolagem horizontal (hud.gd) e nasce com a
# largura do conteúdo: a coluna fica sempre nos 248 px e nenhum nome encolhe para caber.
# A altura do conteúdo é CABECALHO + 6*(NO_ALTURA+NO_ESPACO) - NO_ESPACO = 598 px, dentro
# dos 612 da faixa, então a rolagem é só horizontal.
const MARGEM := 24.0
const COLUNA := 248.0
const VAO := 34.0
const NO_ALTURA := 88.0
const NO_ESPACO := 10.0
const CABECALHO := 20.0
# Trilho é o vão vertical entre colunas por onde corre o trecho de uma linha que contorna
# um nó. O vão mede 34 px entre colunas e 24 px nas margens; os trilhos ficam centrados e
# guardam 4 px entre si, para duas linhas não se encostarem.
const TRILHO_MARGEM := 3.0
const TRILHO_PASSO := 4.0
# Faixa é o vão horizontal de 10 px entre duas linhas de tecnologia por onde corre o trecho
# horizontal de uma linha que contorna os nós. Até três linhas cabem com 3 px entre elas.
const FAIXA_MARGEM := 2.0
const FAIXA_PASSO := 3.0
# Saídas descem e entradas sobem a partir do centro da lateral do nó. A folga de 4 px e o
# limite de 36 px cabem nos 44 px de meia altura do nó e nunca deixam uma saída e uma
# entrada no mesmo y, que era a sobreposição que o jogador via como uma linha só.
const FOLGA_DA_LATERAL := 4.0
const PASSO_DA_LATERAL := 8.0
const LIMITE_DA_LATERAL := 36.0
const TEXTO_MARGEM := 12.0
const MARCA_LARGURA := 72.0

# Cada nó é um Button invisível: ele dá a área de clique e o alvo do ponteiro, o grafo pinta
# a caixa e os Labels escrevem o conteúdo. Sem estilo nenhum o Button não cobre o desenho.
var _por_id: Dictionary = {}
var _rotulos: Dictionary = {}
var _estados: Dictionary = {}
var _detalhes: Dictionary = {}
var _nomes: Dictionary = {}
var _escolhiveis: Dictionary = {}
var _botoes: Dictionary = {}
var _eras: Array = []
var _arestas: Array = []
var _dividir_em := -1
var _selecionado := ""
var _sob_o_ponteiro := ""
# Nós da cadeia de pré-requisitos do nó sob o ponteiro, incluindo ele. A aresta leva o
# destaque junto, então o desenho e a prova leem a mesma decisão.
var _cadeia: Dictionary = {}
var _largura_da_coluna := COLUNA
var _passo_das_colunas := COLUNA + VAO
# Tamanho que o grafo pede ao pai: a largura do conteúdo (2270 px com as 8 eras), que é o
# que faz a rolagem horizontal existir, e a altura da era mais alta.
var _largura_do_conteudo := 0.0
var _altura_do_conteudo := 0.0
var _paleta: Dictionary = {}
var _caixas: Dictionary = {}
var _anel: StyleBoxFlat = null
var _anel_da_cadeia: StyleBoxFlat = null
var _concluidas := 0
var _total := 0
# Ciência por turno do império, para o nó escrever também o tempo: zero significa "não sei",
# e aí o rótulo do custo fica só com o custo.
var _ciencia := 0
var _marca_medida := 0.0


func _init() -> void:
	# O foco de teclado é do grafo inteiro, não de cada nó: assim as setas andam de nó em nó
	# sem o Tab parar em cada um dos 48. O grafo não recebe clique: os filhos recebem.
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Dentro do ScrollContainer da tela, o grafo ocupa o que for maior entre o tamanho mínimo
	# (a largura do conteúdo) e a janela: é o que estica as colunas quando elas cabem e o que
	# deixa a rolagem aparecer quando não cabem. Na vertical o grafo fica com a altura do
	# conteúdo, 598 px, e não estica até a faixa: com EXPAND_FILL ele media 608 px e passava
	# 6 px por baixo da barra de rolagem, que começa em 602.
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_FILL


# ------------------------------------------------------------------ montagem

func definir_tecnologias(defs: Dictionary, catalogo: Dictionary = {}) -> void:
	# Reconstrói o grafo inteiro a cada atualização: são 48 nós, e reconstruir custa menos
	# que sincronizar estado, linha e rótulo um por um. O catálogo é o da simulação, com o
	# "requer" de cada tecnologia; sem ele o grafo desenha os nós e nenhuma linha.
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_por_id.clear()
	_rotulos.clear()
	_estados.clear()
	_detalhes.clear()
	_nomes.clear()
	_escolhiveis.clear()
	_botoes.clear()
	_eras.clear()
	_arestas.clear()
	_cadeia.clear()
	_sob_o_ponteiro = ""
	_dividir_em = -1
	_concluidas = 0
	_total = 0
	# Ciência que o império faz por turno: só o custo do nó não responde "quanto tempo falta".
	_ciencia = int(defs.get("ciencia", 0))

	var bruto_disponiveis = defs.get("disponiveis", [])
	var disponiveis: Array = bruto_disponiveis if bruto_disponiveis is Array else []
	for bruto_id in disponiveis:
		_escolhiveis[String(bruto_id)] = true

	var bruto_eras = defs.get("eras", [])
	var eras: Array = bruto_eras if bruto_eras is Array else []
	var largura_da_era := _medir(eras)
	for posicao in range(eras.size()):
		var bruto_era = eras[posicao]
		if not (bruto_era is Dictionary):
			continue
		var era: Dictionary = bruto_era
		var bruto_nos = era.get("tecnologias", [])
		var nos: Array = bruto_nos if bruto_nos is Array else []
		var x := _x_da_coluna(posicao)
		var feitas := 0
		for bruto_no in nos:
			if bruto_no is Dictionary and String(bruto_no.get("estado", "")) == "concluida":
				feitas += 1
		var nome_da_era := String(era.get("nome", ""))
		var cabecalho := _rotulo(_texto_da_era(nome_da_era, feitas, nos.size()),
			T.TEXTO_LEGENDA, T.FRACO)
		cabecalho.position = Vector2(x, 0.0)
		cabecalho.size = Vector2(largura_da_era, 18.0)
		cabecalho.clip_text = true
		cabecalho.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(cabecalho)
		_eras.append(nome_da_era)
		for linha in range(nos.size()):
			var bruto_no = nos[linha]
			if not (bruto_no is Dictionary):
				continue
			_montar_no(bruto_no, posicao, linha, largura_da_era)

	_ligar_arestas(catalogo)
	_total = _por_id.size()
	for chave in _estados:
		if String(_estados[chave]) == "concluida":
			_concluidas += 1
	if not _por_id.has(_selecionado):
		_selecionado = _primeiro_escolhivel()
	queue_redraw()


func _montar_no(no: Dictionary, coluna: int, linha: int, largura: float) -> void:
	var tec_id := String(no.get("id", ""))
	if tec_id == "":
		return
	var estado := String(no.get("estado", "disponivel"))
	var detalhe := String(no.get("detalhe", ""))
	var posicao := Vector2(_x_da_coluna(coluna), _y_da_linha(linha))

	var botao := Button.new()
	botao.focus_mode = Control.FOCUS_NONE
	botao.mouse_filter = Control.MOUSE_FILTER_STOP
	botao.position = posicao
	botao.size = Vector2(largura, NO_ALTURA)
	botao.custom_minimum_size = Vector2(largura, NO_ALTURA)
	for nome_estilo in ["normal", "hover", "pressed", "focus", "disabled"]:
		botao.add_theme_stylebox_override(String(nome_estilo), StyleBoxEmpty.new())
	botao.pressed.connect(_ao_apertar.bind(tec_id))
	botao.mouse_entered.connect(_ao_entrar.bind(tec_id))
	botao.mouse_exited.connect(_ao_sair.bind(tec_id))
	add_child(botao)

	var rotulo_nome := _rotulo(String(no.get("nome", tec_id)), T.TEXTO_CORPO, T.TEXTO)
	rotulo_nome.position = Vector2(TEXTO_MARGEM, 8.0)
	rotulo_nome.size = Vector2(largura - TEXTO_MARGEM * 2.0, 20.0)
	rotulo_nome.clip_text = true
	rotulo_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	botao.add_child(rotulo_nome)

	# A marca escrita é a segunda pista de estado: a cor nunca aparece sozinha, e a palavra
	# é o que o leitor de tela anuncia junto com o nome do nó. Ela divide a linha do custo
	# em vez da linha do nome, para o nome do nó ficar com os 224 px inteiros da coluna: o
	# nome mais longo do catálogo tem 18 letras e não pode virar reticências.
	# A marca é alinhada à direita dentro da coluna da marca. Sem `clip_text` o Label não corta
	# nada: o texto que passa dos MARCA_LARGURA é desenhado a partir da borda esquerda do
	# retângulo e vaza para a direita, atravessando a borda do cartão. Era isso que fazia
	# "disponível" e "em pesquisa" saírem da caixa em toda coluna, e pior quanto menor a
	# janela, porque a coluna encolhe e o texto não.
	var largura_da_marca := _largura_da_marca(largura)
	var rotulo_marca := _rotulo(_marca_do_estado(estado), T.TEXTO_LEGENDA, T.FRACO)
	rotulo_marca.position = Vector2(largura - TEXTO_MARGEM - largura_da_marca, 31.0)
	rotulo_marca.size = Vector2(largura_da_marca, 18.0)
	rotulo_marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_marca.clip_text = true
	botao.add_child(rotulo_marca)

	var rotulo_custo := _rotulo(_texto_do_custo(int(no.get("custo", 0)), estado),
		T.TEXTO_LEGENDA, T.FRACO)
	rotulo_custo.position = Vector2(TEXTO_MARGEM, 31.0)
	rotulo_custo.size = Vector2(largura - TEXTO_MARGEM * 2.0 - largura_da_marca, 18.0)
	rotulo_custo.clip_text = true
	rotulo_custo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	botao.add_child(rotulo_custo)

	var rotulo_detalhe := _rotulo(detalhe, T.TEXTO_LEGENDA, T.FRACO)
	rotulo_detalhe.position = Vector2(TEXTO_MARGEM, 52.0)
	rotulo_detalhe.size = Vector2(largura - TEXTO_MARGEM * 2.0, 15.0)
	rotulo_detalhe.clip_text = true
	rotulo_detalhe.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	botao.add_child(rotulo_detalhe)

	# O que a tecnologia destrava fica no próprio nó: escolher sem saber o que ganha seria
	# escolher no escuro, e o resto da tela não tem espaço para essa lista.
	var libera := _rotulo(String(no.get("libera", "")), T.TEXTO_LEGENDA, T.FRACO)
	libera.position = Vector2(TEXTO_MARGEM, 68.0)
	libera.size = Vector2(largura - TEXTO_MARGEM * 2.0, 16.0)
	libera.clip_text = true
	libera.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	botao.add_child(libera)

	_botoes[tec_id] = botao
	_por_id[tec_id] = {"id": tec_id, "coluna": coluna, "linha": linha}
	_rotulos[tec_id] = {"nome": rotulo_nome, "marca": rotulo_marca, "custo": rotulo_custo,
		"detalhe": rotulo_detalhe, "libera": libera}
	_estados[tec_id] = estado
	_detalhes[tec_id] = detalhe
	_nomes[tec_id] = String(no.get("nome", tec_id))
	_pintar(tec_id, estado)


func _medir(eras: Array) -> float:
	# A largura do grafo é a do conteúdo, nunca a da janela: 8 eras de 6 nós medem 2270 px e
	# a faixa do cartão mostra 1440, então o que passa da vista fica para a rolagem
	# horizontal do ScrollContainer em volta. Quando o conteúdo é menor que a janela (até 5
	# eras), o passo estica as colunas para preencher a vista, que é o desenho de antes: a
	# coluna nunca encolhe e o nome do nó nunca vira reticências por falta de coluna.
	# Devolve a largura da coluna e guarda o passo em _passo_das_colunas, que posiciona as
	# eras, e o tamanho do conteúdo em custom_minimum_size, que é o que o pai lê.
	var quantas := maxi(eras.size(), 1)
	var linhas := 0
	for bruto_era in eras:
		if not (bruto_era is Dictionary):
			continue
		var bruto_nos = (bruto_era as Dictionary).get("tecnologias", [])
		if bruto_nos is Array:
			linhas = maxi(linhas, (bruto_nos as Array).size())
	_largura_do_conteudo = maxf(_largura_da_vista(), _largura_natural(quantas))
	_altura_do_conteudo = _altura_natural(linhas)
	custom_minimum_size = Vector2(_largura_do_conteudo, _altura_do_conteudo)
	var passo := COLUNA + VAO
	if quantas > 1:
		passo = (_largura_do_conteudo - MARGEM * 2.0 - COLUNA) / float(quantas - 1)
	_largura_da_coluna = COLUNA
	_passo_das_colunas = passo
	return COLUNA


func _largura_natural(quantas: int) -> float:
	# Margem dos dois lados, uma coluna por era e um vão entre cada duas colunas.
	return MARGEM * 2.0 + float(quantas) * COLUNA + float(quantas - 1) * VAO


func _altura_natural(linhas: int) -> float:
	# Cabeçalho da era, uma linha por tecnologia e um respiro entre cada duas linhas.
	if linhas <= 0:
		return 0.0
	return CABECALHO + float(linhas) * (NO_ALTURA + NO_ESPACO) - NO_ESPACO


func _largura_da_vista() -> float:
	# A janela é a do ScrollContainer em volta, não o grafo: o grafo pode ser mais largo que
	# ela. Sem rolagem em volta (o grafo solto numa prova) a janela é o próprio grafo.
	var rolo := get_parent() as ScrollContainer
	if rolo != null and rolo.size.x > 0.0:
		return rolo.size.x
	return size.x


func _x_da_coluna(coluna: int) -> float:
	return MARGEM + float(coluna) * _passo_das_colunas


func _y_da_linha(linha: int) -> float:
	return CABECALHO + float(linha) * (NO_ALTURA + NO_ESPACO)


func _retangulo_do_no(tec_id: String) -> Rect2:
	var no: Dictionary = _por_id[tec_id]
	return Rect2(Vector2(_x_da_coluna(int(no["coluna"])), _y_da_linha(int(no["linha"]))),
		Vector2(_largura_da_coluna, NO_ALTURA))


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	# Mesmo rótulo do resto do HUD: só tamanho e cor por cima do tema, e o ponteiro não
	# para em cima do texto para não roubar o clique do botão que fica atrás.
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	return rotulo


## Custo em ciência e tempo em turnos no mesmo rótulo: o custo sozinho não diz se a
## tecnologia sai antes ou depois da próxima era, e o jogador decide entre dois nós pelo tempo
## que cada um leva. A conta é a da prévia de produção: falta dividida pelo rendimento do
## turno, arredondada para cima, com piso de um turno. Sem rendimento conhecido (ou com a
## tecnologia já concluída) o rótulo volta a escrever só o custo.
func _texto_do_custo(custo: int, estado: String) -> String:
	if custo <= 0 or _ciencia <= 0 or estado == "concluida":
		return "Custo %d" % custo
	var turnos := maxi(int(ceil(float(custo) / float(_ciencia))), 1)
	if turnos == 1:
		return "Custo %d · 1 turno" % custo
	return "Custo %d · %d turnos" % [custo, turnos]


func _largura_da_marca(largura: float) -> float:
	# A coluna da marca é a largura medida do texto mais longo que ela escreve, não um número
	# redondo: 72 px era menos que "em pesquisa" e "disponível" em Inter 13, e o Label sem
	# corte vazava pela direita. O teto de metade da coluna impede que a marca coma a linha
	# do custo em qualquer largura de coluna que chegue aqui.
	if _marca_medida <= 0.0:
		var fonte := TemaScript.fonte_para(T.TEXTO_LEGENDA)
		for texto in ["concluída", "em pesquisa", "bloqueada", "disponível"]:
			_marca_medida = maxf(_marca_medida, fonte.get_string_size(texto,
				HORIZONTAL_ALIGNMENT_LEFT, -1, T.TEXTO_LEGENDA).x)
		_marca_medida = maxf(ceilf(_marca_medida) + 2.0, MARCA_LARGURA)
	return minf(_marca_medida, largura * 0.5)


func _texto_da_era(nome: String, feitas: int, total: int) -> String:
	# Mesmo formato do cabeçalho que a lista antiga escrevia: era em caixa alta e quantas
	# tecnologias da era já foram concluídas.
	var titulo := nome.to_upper()
	if titulo == "":
		titulo = "SEM ERA"
	return "%s   %d de %d" % [titulo, feitas, total]


# ------------------------------------------------------------------ estado e cor

func _marca_do_estado(estado: String) -> String:
	match estado:
		"concluida":
			return "concluída"
		"em_pesquisa":
			return "em pesquisa"
		"bloqueada", "fora_de_alcance":
			return "bloqueada"
		_:
			return "disponível"


func _aberto(estado: String) -> bool:
	# Um nó está aberto quando o jogador já o concluiu ou já pode escolhê-lo agora. É a
	# mesma divisão que a linha da rota usa em main.gd: uma parte aberta e o resto futuro.
	return estado == "concluida" or estado == "em_pesquisa" \
		or estado == "confirmar" or estado == "disponivel"


func _cores(estado: String) -> Dictionary:
	if _paleta.has(estado):
		return _paleta[estado]
	var cores := {}
	match estado:
		"concluida":
			cores = {"borda": T.VERDE, "fundo": T.CARTAO, "grossura": 1, "nome": T.VERDE,
				"custo": T.VERDE, "detalhe": T.VERDE, "marca": T.VERDE,
				"borda_acesa": T.VERDE.darkened(0.40)}
		"em_pesquisa":
			cores = {"borda": T.AMBAR, "fundo": T.CARTAO_ALTO, "grossura": 2, "nome": T.AMBAR,
				"custo": T.AMBAR, "detalhe": T.AMBAR, "marca": T.AMBAR,
				"borda_acesa": T.AMBAR.darkened(0.34)}
		"confirmar":
			cores = {"borda": T.AMBAR, "fundo": T.CARTAO_ALTO, "grossura": 2, "nome": T.AMBAR,
				"custo": T.AMBAR, "detalhe": T.AMBAR, "marca": T.AMBAR,
				"borda_acesa": T.AMBAR.darkened(0.34)}
		"disponivel":
			cores = {"borda": T.AMBAR, "fundo": T.CARTAO_ALTO, "grossura": 2, "nome": T.TEXTO,
				"custo": T.AMBAR, "detalhe": T.TEXTO_SECUNDARIO, "marca": T.AMBAR,
				"borda_acesa": T.AMBAR.darkened(0.34)}
		"bloqueada":
			# A borda fraca não escurece até o piso de 3,0:1 para forma. O nó bloqueado acende
			# na tinta de texto, que é o que separa a caixa do fundo do cartão.
			cores = {"borda": T.BORDA, "fundo": T.CARTAO, "grossura": 1,
				"nome": T.TEXTO_SECUNDARIO, "custo": T.FRACO, "detalhe": T.VERMELHO,
				"marca": T.FRACO, "borda_acesa": T.TEXTO}
		_:
			cores = {"borda": T.BORDA, "fundo": T.CARTAO, "grossura": 1, "nome": T.FRACO,
				"custo": T.FRACO, "detalhe": T.FRACO, "marca": T.FRACO,
				"borda_acesa": T.TEXTO}
	_paleta[estado] = cores
	return cores


func _pintar(tec_id: String, estado: String) -> void:
	if not _rotulos.has(tec_id):
		return
	var rotulos: Dictionary = _rotulos[tec_id]
	var cores := _cores(estado)
	var nome: Label = rotulos["nome"]
	nome.add_theme_color_override("font_color", cores["nome"])
	var custo: Label = rotulos["custo"]
	custo.add_theme_color_override("font_color", cores["custo"])
	var detalhe: Label = rotulos["detalhe"]
	detalhe.add_theme_color_override("font_color", cores["detalhe"])
	var marca: Label = rotulos["marca"]
	marca.text = _marca_do_estado(estado)
	marca.add_theme_color_override("font_color", cores["marca"])


func _caixa(estado: String, sob_o_ponteiro: bool) -> StyleBoxFlat:
	# Três pesos de caixa, um por grupo de estado: a concluída tem borda verde fina, a que
	# aceita ordem tem borda âmbar de 2 px e fundo mais alto, e a bloqueada fica chapada no
	# fundo do cartão com a borda fraca, sem brilho de alvo.
	#
	# O ponteiro muda só a borda, nunca o fundo: com o fundo de controle o âmbar do custo caía
	# para 1,81:1 e o verde concluída para 1,97:1 sobre a própria caixa que ele acabou de
	# acender. A borda acesa é a do próprio estado, um degrau mais escura, e não a tinta de
	# texto: em tinta escura o nó disponível perdia o âmbar que diz "dá para escolher" e ficava
	# igual ao nó com o anel de foco.
	var chave := ("sob|" if sob_o_ponteiro else "") + estado
	if _caixas.has(chave):
		return _caixas[chave]
	var cores := _cores(estado)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = cores["fundo"]
	caixa.border_color = cores["borda_acesa"] if sob_o_ponteiro else cores["borda"]
	caixa.set_border_width_all(int(cores["grossura"]) + (1 if sob_o_ponteiro else 0))
	caixa.set_corner_radius_all(T.RAIO_CARTAO)
	_caixas[chave] = caixa
	return caixa


func _estilo_do_anel() -> StyleBoxFlat:
	if _anel != null:
		return _anel
	_anel = StyleBoxFlat.new()
	_anel.bg_color = T.SEM_FUNDO
	_anel.border_color = Color(T.TEXTO.r, T.TEXTO.g, T.TEXTO.b, T.TINTA_DO_ANEL)
	_anel.set_border_width_all(int(T.ANEL_DE_FOCO))
	_anel.set_corner_radius_all(T.RAIO_CARTAO)
	return _anel


func marcar_estado(tec_id: String, estado: String) -> void:
	# Troca o estado de um nó sem reconstruir o grafo: só repinta o que está escrito nele.
	# A lista de escolhíveis, a cor das linhas e o rodapé não mudam aqui, porque quem decide
	# o que o jogador pode escolher agora é a simulação, e ela chega em definir_tecnologias,
	# que remonta o grafo inteiro.
	if not _por_id.has(tec_id):
		return
	_estados[tec_id] = estado
	_pintar(tec_id, estado)
	queue_redraw()


# ------------------------------------------------------------------ arestas

func _requisitos(catalogo: Dictionary, tec_id: String) -> Array:
	var bruto_no = catalogo.get(tec_id, {})
	var no: Dictionary = bruto_no if bruto_no is Dictionary else {}
	var bruto_requer = no.get("requer", [])
	var requer: Array = bruto_requer if bruto_requer is Array else []
	return requer


func _deslocamento(indice: int, quantos: int, lado: float) -> float:
	# Espalha as saídas para baixo e as entradas para cima, a partir do centro da lateral.
	# A separação por lado é o que impede que a linha que sai de um nó e a que entra no nó da
	# coluna seguinte dividam o mesmo y no vão e pareçam uma linha só.
	if quantos <= 1:
		return FOLGA_DA_LATERAL * lado
	var passo := minf(PASSO_DA_LATERAL,
		(LIMITE_DA_LATERAL - FOLGA_DA_LATERAL) / float(quantos - 1))
	return lado * (FOLGA_DA_LATERAL + float(indice) * passo)


func _ligar_arestas(catalogo: Dictionary) -> void:
	_arestas.clear()
	_dividir_em = -1
	if _por_id.is_empty():
		return
	var saidas := {}
	var entradas := {}
	for chave in _por_id:
		var tec_id := String(chave)
		for bruto_pre in _requisitos(catalogo, tec_id):
			var pre := String(bruto_pre)
			if not _por_id.has(pre):
				continue
			saidas[pre] = int(saidas.get(pre, 0)) + 1
			entradas[tec_id] = int(entradas.get(tec_id, 0)) + 1

	var linhas := 1
	for chave in _por_id:
		linhas = maxi(linhas, int(_por_id[chave]["linha"]) + 1)

	# Primeiro monta todas as arestas e os trechos que disputam trilho. A ordem de _por_id é
	# a ordem do catálogo, então o desenho é o mesmo em toda montagem.
	var usadas_saida := {}
	var usadas_entrada := {}
	var candidatas: Array = []
	var indice := 0
	for chave in _por_id:
		var tec_id := String(chave)
		for bruto_pre in _requisitos(catalogo, tec_id):
			var pre := String(bruto_pre)
			if not _por_id.has(pre):
				continue
			var de: Dictionary = _por_id[pre]
			var para: Dictionary = _por_id[tec_id]
			var indice_saida := int(usadas_saida.get(pre, 0))
			usadas_saida[pre] = indice_saida + 1
			var indice_entrada := int(usadas_entrada.get(tec_id, 0))
			usadas_entrada[tec_id] = indice_entrada + 1
			var aresta := {
				"de": pre,
				"para": tec_id,
				"saida": _deslocamento(indice_saida, int(saidas[pre]), 1.0),
				"entrada": _deslocamento(indice_entrada, int(entradas[tec_id]), -1.0),
				"destaque": false,
				"indice": indice,
			}
			_montar_caminho(aresta, de, para, linhas)
			candidatas.append(aresta)
			indice += 1

	_atribuir_faixas(candidatas)
	_atribuir_trilhos(candidatas)

	# Duas cores e uma divisão só, como a linha da rota: a aresta é forte quando chega a um
	# nó aberto, e é fraca quando o alvo ainda está bloqueado. A lista fica com as fortes na
	# frente e _dividir_em guarda o índice da primeira fraca; o desenho percorre a lista de
	# trás para a frente, então as fortes ficam por cima.
	var fortes: Array = []
	var fracas: Array = []
	for aresta in candidatas:
		aresta["pontos"] = _rota(_por_id[String(aresta["de"])],
			_por_id[String(aresta["para"])], aresta)
		if _aberto(String(_estados.get(String(aresta["para"]), ""))):
			fortes.append(aresta)
		else:
			fracas.append(aresta)
	_arestas = fortes + fracas
	if not fracas.is_empty():
		_dividir_em = fortes.size()


func _montar_caminho(aresta: Dictionary, de: Dictionary, para: Dictionary,
		linhas: int) -> void:
	# Guarda a geometria que o roteamento precisa e a que o desenho vai ler. Três casos:
	# era vizinha reta, era vizinha com uma dobra e era distante (ou mesma era), que contorna
	# a coluna por um trilho e corre na faixa entre duas linhas de nós.
	var coluna_de := int(de["coluna"])
	var coluna_para := int(para["coluna"])
	var linha_de := int(de["linha"])
	var linha_para := int(para["linha"])
	aresta["x_saida"] = _x_da_coluna(coluna_de) + _largura_da_coluna
	aresta["x_entrada"] = _x_da_coluna(coluna_para)
	aresta["y_saida"] = _y_da_linha(linha_de) + NO_ALTURA * 0.5 + float(aresta["saida"])
	aresta["y_entrada"] = _y_da_linha(linha_para) + NO_ALTURA * 0.5 + float(aresta["entrada"])
	aresta["coluna_de"] = coluna_de
	aresta["coluna_para"] = coluna_para
	aresta["linha_de"] = linha_de
	aresta["linha_para"] = linha_para
	aresta["reto"] = coluna_para == coluna_de + 1 \
		and is_equal_approx(float(aresta["y_saida"]), float(aresta["y_entrada"]))
	aresta["vao_adj"] = -1
	aresta["vao_saida"] = -1
	aresta["vao_entrada"] = -1
	aresta["faixa"] = -1
	aresta["faixa_y"] = 0.0
	if bool(aresta["reto"]):
		return
	if coluna_para == coluna_de + 1:
		aresta["vao_adj"] = coluna_de
		aresta["y0"] = minf(float(aresta["y_saida"]), float(aresta["y_entrada"]))
		aresta["y1"] = maxf(float(aresta["y_saida"]), float(aresta["y_entrada"]))
		return

	aresta["vao_saida"] = coluna_de
	aresta["vao_entrada"] = coluna_para - 1
	var limites_saida := _limites_do_vao(coluna_de)
	var limites_entrada := _limites_do_vao(coluna_para - 1)
	aresta["faixa_x0"] = minf(limites_saida.x, limites_entrada.x) + TRILHO_MARGEM
	aresta["faixa_x1"] = maxf(limites_saida.y, limites_entrada.y) - TRILHO_MARGEM

	# A faixa fica sempre entre a linha do pré-requisito e a do alvo. Quando os dois estão
	# na mesma linha, usa o vão de baixo, ou o de cima se ela for a última.
	var candidatos: Array = []
	if linha_para > linha_de:
		candidatos = range(linha_de, linha_para)
	elif linha_para < linha_de:
		candidatos = range(linha_para, linha_de)
	elif linha_de < linhas - 1:
		candidatos = [linha_de]
	else:
		candidatos = [maxi(linha_de - 1, 0)]
	aresta["candidatos"] = candidatos


func _atribuir_faixas(candidatas: Array) -> void:
	# Cada aresta distante escolhe a faixa entre linhas que já tem menos intervalos
	# sobrepostos. O critério é determinístico (sobreposição, distância da faixa antiga,
	# menor faixa) e espalha as horizontais, que antes empilhavam no mesmo vão de 10 px.
	var por_faixa := {}
	for aresta in candidatas:
		# Só a era distante (ou a mesma era) contorna coluna e precisa de faixa. A era
		# vizinha dobra no próprio vão, e a reta não dobra.
		if int(aresta["vao_saida"]) < 0 or int(aresta["faixa"]) >= 0:
			continue
		var linha_de := int(aresta["linha_de"])
		var linha_para := int(aresta["linha_para"])
		var preferida := linha_de if (linha_para > linha_de or linha_de == 0) \
			else linha_de - 1
		var melhor := -1
		var melhor_sobreposicao := 0
		var melhor_distancia := 0
		for bruto_faixa in aresta["candidatos"]:
			var faixa := int(bruto_faixa)
			var atuais: Array = por_faixa.get(faixa, [])
			var sobreposicao := _sobreposicao_maxima(atuais,
				float(aresta["faixa_x0"]), float(aresta["faixa_x1"]))
			var distancia := absi(faixa - preferida)
			var escolher := melhor < 0 or sobreposicao < melhor_sobreposicao \
				or (sobreposicao == melhor_sobreposicao and distancia < melhor_distancia) \
				or (sobreposicao == melhor_sobreposicao and distancia == melhor_distancia \
					and faixa < melhor)
			if escolher:
				melhor = faixa
				melhor_sobreposicao = sobreposicao
				melhor_distancia = distancia
		aresta["faixa"] = melhor
		if not por_faixa.has(melhor):
			por_faixa[melhor] = []
		por_faixa[melhor].append(aresta)

	for bruto_faixa in por_faixa:
		var faixa := int(bruto_faixa)
		var fila: Array = por_faixa[faixa]
		fila.sort_custom(_comparar_horizontais)
		var ocupados: Array = []
		for aresta in fila:
			var x0 := float(aresta["faixa_x0"])
			var x1 := float(aresta["faixa_x1"])
			var usadas := {}
			for ocupado in ocupados:
				if not (x1 < float(ocupado["x0"]) or float(ocupado["x1"]) < x0):
					usadas[int(ocupado["lane"])] = true
			var lane := 0
			while usadas.has(lane):
				lane += 1
			aresta["faixa_lane"] = lane
			ocupados.append({"lane": lane, "x0": x0, "x1": x1})
		var total := 0
		for aresta in fila:
			total = maxi(total, int(aresta["faixa_lane"]) + 1)
		var passo := FAIXA_PASSO
		if total > 1:
			passo = minf(FAIXA_PASSO,
				(NO_ESPACO - 2.0 * FAIXA_MARGEM) / float(total - 1))
		var centro := _y_da_linha(faixa) + NO_ALTURA + NO_ESPACO * 0.5
		var inicio := centro - float(total - 1) * passo * 0.5
		for aresta in fila:
			aresta["faixa_y"] = inicio + float(aresta["faixa_lane"]) * passo


func _sobreposicao_maxima(intervalos: Array, x0: float, x1: float) -> int:
	# Conta quantos intervalos horizontais se sobrepõem no pior ponto. Intervalos são
	# fechados: encostar na ponta já conta como sobreposição, para nenhuma linha dividir px.
	var eventos: Array = []
	for intervalo in intervalos:
		eventos.append(Vector2(float(intervalo["faixa_x0"]), 1.0))
		eventos.append(Vector2(float(intervalo["faixa_x1"]), -1.0))
	eventos.append(Vector2(x0, 1.0))
	eventos.append(Vector2(x1, -1.0))
	eventos.sort_custom(_comparar_eventos)
	var atual := 0
	var maximo := 0
	for evento in eventos:
		atual += int(evento.y)
		maximo = maxi(maximo, atual)
	return maximo


func _comparar_eventos(a: Vector2, b: Vector2) -> bool:
	if is_equal_approx(a.x, b.x):
		return a.y > b.y
	return a.x < b.x


func _comparar_horizontais(a: Dictionary, b: Dictionary) -> bool:
	if not is_equal_approx(float(a["faixa_x0"]), float(b["faixa_x0"])):
		return float(a["faixa_x0"]) < float(b["faixa_x0"])
	return int(a["indice"]) < int(b["indice"])


func _atribuir_trilhos(candidatas: Array) -> void:
	# Cada trecho vertical ganha o trilho mais à esquerda que não encosta em outro trecho do
	# mesmo vão, nem divide a fonte ou o alvo. O x do trilho é centrado no vão e recalculado
	# com a largura real: quando as eras esticam, o vão é maior que os 34 px do catálogo.
	var por_vao := {}
	for aresta in candidatas:
		if bool(aresta["reto"]):
			continue
		if int(aresta["vao_adj"]) >= 0:
			_adicionar_segmento(por_vao, int(aresta["vao_adj"]), "adj", aresta,
				float(aresta["y_saida"]), float(aresta["y_entrada"]))
			continue
		_adicionar_segmento(por_vao, int(aresta["vao_saida"]), "saida", aresta,
			float(aresta["y_saida"]), float(aresta["faixa_y"]))
		_adicionar_segmento(por_vao, int(aresta["vao_entrada"]), "entrada", aresta,
			float(aresta["faixa_y"]), float(aresta["y_entrada"]))

	for bruto_vao in por_vao:
		var vao := int(bruto_vao)
		var fila: Array = por_vao[vao]
		fila.sort_custom(_comparar_segmentos)
		var ocupados: Array = []
		for segmento in fila:
			var y0 := float(segmento["y0"])
			var y1 := float(segmento["y1"])
			var usadas := {}
			for ocupado in ocupados:
				var encosta := not (y1 < float(ocupado["y0"]) \
					or float(ocupado["y1"]) < y0)
				var mesma_ponta := String(segmento["de"]) == String(ocupado["de"]) \
					or String(segmento["para"]) == String(ocupado["para"])
				if encosta or mesma_ponta:
					usadas[int(ocupado["lane"])] = true
			var lane := 0
			while usadas.has(lane):
				lane += 1
			segmento["lane"] = lane
			ocupados.append({"lane": lane, "y0": y0, "y1": y1,
				"de": segmento["de"], "para": segmento["para"]})
		var total := 0
		for segmento in fila:
			total = maxi(total, int(segmento["lane"]) + 1)
		var limites := _limites_do_vao(vao)
		var largura := limites.y - limites.x
		var util := largura - 2.0 * TRILHO_MARGEM
		var passo := TRILHO_PASSO
		if total > 1:
			passo = minf(TRILHO_PASSO, util / float(total - 1))
		var inicio := limites.x + largura * 0.5 - float(total - 1) * passo * 0.5
		for segmento in fila:
			segmento["x"] = inicio + float(segmento["lane"]) * passo
			var aresta: Dictionary = segmento["aresta"]
			match String(segmento["tipo"]):
				"adj":
					aresta["trilho_adj"] = segmento["x"]
				"saida":
					aresta["trilho_saida"] = segmento["x"]
				"entrada":
					aresta["trilho_entrada"] = segmento["x"]


func _adicionar_segmento(por_vao: Dictionary, vao: int, tipo: String,
		aresta: Dictionary, y0: float, y1: float) -> void:
	if not por_vao.has(vao):
		por_vao[vao] = []
	por_vao[vao].append({
		"vao": vao,
		"tipo": tipo,
		"de": String(aresta["de"]),
		"para": String(aresta["para"]),
		"indice": int(aresta["indice"]),
		"aresta": aresta,
		"y0": minf(y0, y1),
		"y1": maxf(y0, y1),
	})


func _comparar_segmentos(a: Dictionary, b: Dictionary) -> bool:
	if not is_equal_approx(float(a["y0"]), float(b["y0"])):
		return float(a["y0"]) < float(b["y0"])
	if not is_equal_approx(float(a["y1"]), float(b["y1"])):
		return float(a["y1"]) < float(b["y1"])
	if int(a["indice"]) != int(b["indice"]):
		return int(a["indice"]) < int(b["indice"])
	return String(a["tipo"]) < String(b["tipo"])


func _limites_do_vao(gap: int) -> Vector2:
	# Faixa livre entre duas colunas: a margem esquerda, um vão interno ou a margem direita.
	# A largura vem da geometria montada, não de VAO, porque o passo estica quando as eras
	# cabem na janela e o vão interno pode ficar bem maior que os 34 px do catálogo.
	if gap < 0:
		return Vector2(0.0, MARGEM)
	if gap >= _eras.size() - 1:
		var inicio := _x_da_coluna(_eras.size() - 1) + _largura_da_coluna
		return Vector2(inicio, maxf(inicio + MARGEM, _largura_do_conteudo))
	var esquerda := _x_da_coluna(gap) + _largura_da_coluna
	return Vector2(esquerda, _x_da_coluna(gap + 1))


func _rota(de: Dictionary, para: Dictionary, aresta: Dictionary) -> PackedVector2Array:
	# Ortogonal de ponta a ponta: sai pela direita do pré-requisito e entra pela esquerda do
	# alvo, sem diagonal e sem atravessar nó. O trilho é o x do trecho vertical e a faixa é o
	# y do trecho horizontal; ambos vêm da distribuição determinística de _ligar_arestas.
	var saida := Vector2(float(aresta["x_saida"]), float(aresta["y_saida"]))
	var entrada := Vector2(float(aresta["x_entrada"]), float(aresta["y_entrada"]))
	var pontos := PackedVector2Array()
	_juntar(pontos, saida)
	if bool(aresta["reto"]):
		_juntar(pontos, entrada)
		return pontos
	if int(aresta["vao_adj"]) >= 0:
		var trilho := float(aresta["trilho_adj"])
		_juntar(pontos, Vector2(trilho, saida.y))
		_juntar(pontos, Vector2(trilho, entrada.y))
		_juntar(pontos, entrada)
		return pontos
	var trilho_saida := float(aresta["trilho_saida"])
	var trilho_entrada := float(aresta["trilho_entrada"])
	var faixa := float(aresta["faixa_y"])
	_juntar(pontos, Vector2(trilho_saida, saida.y))
	_juntar(pontos, Vector2(trilho_saida, faixa))
	_juntar(pontos, Vector2(trilho_entrada, faixa))
	_juntar(pontos, Vector2(trilho_entrada, entrada.y))
	_juntar(pontos, entrada)
	return pontos


func _juntar(pontos: PackedVector2Array, ponto: Vector2) -> void:
	if pontos.is_empty() or not pontos[pontos.size() - 1].is_equal_approx(ponto):
		pontos.append(ponto)


# ------------------------------------------------------------------ cadeia do ponteiro

func _calcular_cadeia(tec_id: String) -> void:
	# A cadeia é o nó apontado mais todos os pré-requisitos que ele exige, diretos e
	# transitivos, e as arestas entre eles. Desce pelo "de" das arestas que chegam ao nó
	# atual: é a mesma direção que o jogador lê no grafo e no "Falta ...". O que a tecnologia
	# destrava fica de fora, porque o destaque responde "o que falta para esta".
	_cadeia.clear()
	for aresta in _arestas:
		aresta["destaque"] = false
	if not _por_id.has(tec_id):
		return
	_cadeia[tec_id] = true
	var fila: Array = [tec_id]
	while not fila.is_empty():
		var atual := String(fila.pop_front())
		for aresta in _arestas:
			if String(aresta["para"]) != atual:
				continue
			aresta["destaque"] = true
			var pre := String(aresta["de"])
			if not _cadeia.has(pre):
				_cadeia[pre] = true
				fila.append(pre)


func _estilo_da_cadeia() -> StyleBoxFlat:
	if _anel_da_cadeia != null:
		return _anel_da_cadeia
	# O anel da cadeia é âmbar de 2 px e fica 3 px fora da caixa, como um halo do caminho.
	# Ele não substitui a borda de estado nem o anel de foco do nó selecionado.
	_anel_da_cadeia = StyleBoxFlat.new()
	_anel_da_cadeia.bg_color = T.SEM_FUNDO
	_anel_da_cadeia.border_color = T.AMBAR
	_anel_da_cadeia.set_border_width_all(2)
	_anel_da_cadeia.set_corner_radius_all(T.RAIO_CARTAO)
	return _anel_da_cadeia


# ------------------------------------------------------------------ desenho

func _draw() -> void:
	if _por_id.is_empty():
		return
	# Linhas primeiro e do fim para o começo: as fortes ficam por cima das fracas, e a caixa
	# do nó é pintada depois, então nenhuma linha aparece por dentro de um nó. A cadeia do nó
	# sob o ponteiro é desenhada por último e por cima, com halo, para o caminho inteiro ler
	# como um só traço sem competir com o anel de foco do nó selecionado.
	for i in range(_arestas.size() - 1, -1, -1):
		var aresta: Dictionary = _arestas[i]
		if bool(aresta.get("destaque", false)):
			continue
		var futuro := _dividir_em >= 0 and i >= _dividir_em
		var cor: Color = Color(T.AMBAR, ALFA_DA_ARESTA_FUTURA) if futuro else T.AMBAR
		var grossura := 1.0 if futuro else 2.0
		draw_polyline(aresta["pontos"], cor, grossura, true)
	for aresta in _arestas:
		if bool(aresta.get("destaque", false)):
			draw_polyline(aresta["pontos"], Color(T.AMBAR, 0.24), 6.0, true)
	for aresta in _arestas:
		if bool(aresta.get("destaque", false)):
			draw_polyline(aresta["pontos"], T.AMBAR, 2.5, true)
	for chave in _por_id:
		var tec_id := String(chave)
		var estado := String(_estados.get(tec_id, "disponivel"))
		draw_style_box(_caixa(estado, _sob_o_ponteiro == tec_id), _retangulo_do_no(tec_id))
	for chave in _cadeia:
		var tec_id := String(chave)
		# O nó apontado já tem a borda acesa e o selecionado já tem o anel de foco: repetir
		# outro anel neles faria dois destaques disputarem o mesmo pixel.
		if tec_id == _sob_o_ponteiro or tec_id == _selecionado:
			continue
		draw_style_box(_estilo_da_cadeia(), _retangulo_do_no(tec_id).grow(3.0))
	if _por_id.has(_selecionado):
		# O anel cresce para fora do nó, para não cobrir a borda que diz o estado.
		var foco := _retangulo_do_no(_selecionado).grow(float(T.ANEL_DE_FOCO))
		draw_style_box(_estilo_do_anel(), foco)


# ------------------------------------------------------------------ ponteiro e teclado

func _ao_entrar(tec_id: String) -> void:
	# main.gd chama este método direto para capturar a tela com o nó sob o ponteiro, então
	# a cadeia é calculada aqui, e não no sinal do botão.
	_sob_o_ponteiro = tec_id
	_calcular_cadeia(tec_id)
	queue_redraw()


func _ao_sair(tec_id: String) -> void:
	# Só apaga se o ponteiro ainda está neste nó: entrar no vizinho chega depois da saída do
	# anterior, e a ordem dos sinais não pode apagar o destaque do nó que ficou sob o mouse.
	if _sob_o_ponteiro == tec_id:
		_sob_o_ponteiro = ""
		_calcular_cadeia("")
		queue_redraw()


func _ao_apertar(tec_id: String) -> void:
	# Todo nó responde, inclusive o bloqueado: quem decide se a escolha vale é o HUD, que
	# explica o motivo na linha de aviso quando a simulação não oferece a tecnologia.
	_selecionado = tec_id
	queue_redraw()
	if is_visible_in_tree():
		grab_focus()
	escolhida.emit(tec_id)


func _gui_input(evento: InputEvent) -> void:
	# Setas e Enter são do grafo enquanto ele tem foco. Esc e T continuam com quem já os
	# trata hoje: o grafo não consome esses dois, e o painel fecha como fechava.
	var tecla := evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	# Escondido o grafo não consome tecla nenhuma: o mapa usa as setas para andar e não pode
	# perdê-las para uma tela que está fechada.
	if not is_visible_in_tree():
		return
	match tecla.keycode:
		KEY_LEFT:
			_passar_para(-1, 0)
			accept_event()
		KEY_RIGHT:
			_passar_para(1, 0)
			accept_event()
		KEY_UP:
			_passar_para(0, -1)
			accept_event()
		KEY_DOWN:
			_passar_para(0, 1)
			accept_event()
		KEY_ENTER, KEY_KP_ENTER:
			_escolher_o_selecionado()
			accept_event()


func _passar_para(dx: int, dy: int) -> void:
	if _por_id.is_empty():
		return
	if not _por_id.has(_selecionado):
		_selecionar(_primeiro_escolhivel())
		return
	var atual: Dictionary = _por_id[_selecionado]
	var coluna := int(atual["coluna"])
	var linha := int(atual["linha"])
	if dx == 0:
		var vizinho := _no_na_linha(coluna, linha + dy)
		if vizinho != "":
			_selecionar(vizinho)
		return
	# Esquerda e direita andam pelo pré-requisito: primeiro a tecnologia ligada por linha,
	# que é o caminho que o jogador está lendo; sem linha, a coluna vizinha mais próxima.
	var ligado := _ligado_na_direcao(_selecionado, dx)
	if ligado != "":
		_selecionar(ligado)
		return
	var proximo := _no_na_coluna(coluna + dx, linha)
	if proximo != "":
		_selecionar(proximo)


func _no_na_linha(coluna: int, linha: int) -> String:
	for chave in _por_id:
		var no: Dictionary = _por_id[chave]
		if int(no["coluna"]) == coluna and int(no["linha"]) == linha:
			return String(chave)
	return ""


func _no_na_coluna(coluna: int, linha: int) -> String:
	var melhor := ""
	var melhor_distancia := 0
	for chave in _por_id:
		var no: Dictionary = _por_id[chave]
		if int(no["coluna"]) != coluna:
			continue
		var distancia := absi(int(no["linha"]) - linha)
		if melhor == "" or distancia < melhor_distancia:
			melhor = String(chave)
			melhor_distancia = distancia
	return melhor


func _ligado_na_direcao(tec_id: String, dx: int) -> String:
	# A tecnologia ligada por linha na direção pedida, a mais perto em coluna e depois em
	# linha. À direita, quem a tecnologia destrava; à esquerda, quem ela exige.
	if not _por_id.has(tec_id):
		return ""
	var origem: Dictionary = _por_id[tec_id]
	var melhor := ""
	var melhor_coluna := 0
	var melhor_linha := 0
	for aresta in _arestas:
		var outro := ""
		if dx > 0 and String(aresta["de"]) == tec_id:
			outro = String(aresta["para"])
		elif dx < 0 and String(aresta["para"]) == tec_id:
			outro = String(aresta["de"])
		if outro == "" or not _por_id.has(outro):
			continue
		var no: Dictionary = _por_id[outro]
		if int(no["coluna"]) == int(origem["coluna"]):
			continue
		var distancia_coluna := absi(int(no["coluna"]) - int(origem["coluna"]))
		var distancia_linha := absi(int(no["linha"]) - int(origem["linha"]))
		if melhor == "" or distancia_coluna < melhor_coluna \
				or (distancia_coluna == melhor_coluna and distancia_linha < melhor_linha):
			melhor = outro
			melhor_coluna = distancia_coluna
			melhor_linha = distancia_linha
	return melhor


func _selecionar(tec_id: String) -> void:
	if tec_id == "" or not _por_id.has(tec_id):
		return
	_selecionado = tec_id
	queue_redraw()
	_trazer_para_a_vista(tec_id)


func _escolher_o_selecionado() -> void:
	if _selecionado == "":
		return
	_ao_apertar(_selecionado)


# ------------------------------------------------------------------ leitura de fora

func selecionado() -> String:
	return _selecionado


func focar_primeira() -> void:
	# Abre a tela com a escolha no primeiro nó que o jogador já pode pesquisar, na ordem de
	# leitura. Sem nada disponível, o foco fica no primeiro nó do grafo.
	var alvo := _primeiro_escolhivel()
	if alvo == "":
		alvo = _primeiro_no()
	_selecionado = alvo
	queue_redraw()
	_trazer_para_a_vista(alvo)
	if is_inside_tree():
		grab_focus()


func _trazer_para_a_vista(tec_id: String) -> void:
	# O foco de teclado é do grafo inteiro, de 2270 px, e não dos nós: o follow_focus do
	# ScrollContainer só sabe mostrar o grafo todo, que é mais largo que a janela. Quem sabe
	# qual nó está selecionado é o grafo, e é ele que pede a rolagem até o botão do nó, para
	# a seta nunca andar para fora da vista.
	var rolo := get_parent() as ScrollContainer
	if rolo == null or not _botoes.has(tec_id):
		return
	var botao = _botoes[tec_id]
	if botao is Control:
		rolo.ensure_control_visible(botao)


func _primeiro_escolhivel() -> String:
	if _escolhiveis.is_empty():
		return ""
	for chave in _por_id:
		if _escolhiveis.has(String(chave)):
			return String(chave)
	return ""


func _primeiro_no() -> String:
	for chave in _por_id:
		return String(chave)
	return ""


func botoes() -> Dictionary:
	return _botoes.duplicate()


## Arestas na ordem do desenho, já roteadas. A prova lê os pontos e o "destaque" daqui.
func arestas() -> Array:
	return _arestas.duplicate(true)


## Nós da cadeia de pré-requisitos sob o ponteiro, incluindo o nó apontado.
func cadeia_destacada() -> Dictionary:
	return _cadeia.duplicate()


func sob_o_ponteiro() -> String:
	return _sob_o_ponteiro


func estados() -> Dictionary:
	return _estados.duplicate()


func detalhes() -> Dictionary:
	return _detalhes.duplicate()


func nomes() -> Dictionary:
	return _nomes.duplicate()


## Custo e tempo de cada nó, como o rótulo escreve. A suíte de cena prova o texto e a
## largura medida contra a coluna do nó.
func custos() -> Dictionary:
	var saida := {}
	for tec_id in _rotulos:
		var custo: Label = _rotulos[tec_id].get("custo")
		if custo != null:
			saida[tec_id] = String(custo.text)
	return saida


func escolhiveis() -> Dictionary:
	return _escolhiveis.duplicate()


func colunas() -> int:
	return _eras.size()


func concluidas() -> int:
	return _concluidas


func total_de_nos() -> int:
	return _total


## Largura que o grafo desenha, em pixels de conteúdo: 2270 com as 8 eras do catálogo.
func largura_do_conteudo() -> float:
	return _largura_do_conteudo


## Altura que o grafo desenha, em pixels: o cabeçalho mais a era mais alta, 598 com 6 nós.
func altura_do_conteudo() -> float:
	return _altura_do_conteudo


## Largura da janela em volta do grafo, em pixels: o que o jogador vê sem rolar.
func largura_visivel() -> float:
	return _largura_da_vista()


## Quanto de rolagem horizontal existe, em pixels: zero quando o conteúdo cabe na janela.
func rolagem_horizontal() -> float:
	return maxf(0.0, _largura_do_conteudo - _largura_da_vista())


## Largura de toda coluna de era, em pixels: COLUNA, que não encolhe.
func largura_da_coluna() -> float:
	return _largura_da_coluna


## Canto esquerdo da coluna, em pixels de conteúdo, contados da margem esquerda.
func x_da_coluna(coluna: int) -> float:
	return _x_da_coluna(coluna)

