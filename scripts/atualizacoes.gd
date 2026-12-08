extends Control

# Consulta de atualização da abertura: o jogo sai por release, o amigo recebe o zip e o menu
# principal pergunta a um manifesto JSON se saiu versão nova.
#
# A regra é a mais barata possível, sem dependência externa e sem tocar no jogo instalado:
# um HTTPRequest lê um arquivo de texto com dois campos, a versão publicada e o endereço do
# download. A comparação é numérica por partes, tolerando sufixo de pré-release, e o que não
# der para comparar conta como "sem novidade": o jogo nunca se acha desatualizado por engano.
#
# Onde o manifesto mora ainda não está decidido, então o endereço tem três portas, nesta
# ordem: a variável de ambiente (o dono testa sem recompilar), o arquivo em user:// (o amigo
# aponta outra hospedagem sem editar o jogo) e a constante do projeto. A constante aponta
# para o domínio reservado .invalid, que nunca resolve: enquanto o dono não publicar, a
# consulta responde "endereço não configurado" e não sai pacote pela rede à toa.
#
# A tela não faz nada com o resultado além de escrever: quem abre o navegador é o main, pelo
# sinal pedido_de_download. Assim a prova confere o endereço sem abrir janela nenhuma.

const T := preload("res://scripts/ui/tokens.gd")

# ------------------------------------------------------------------ estados
# Quatro estados de tela, na ordem em que o jogador os vê, mais o de repouso.
const ESTADO_OCIOSO := 0
const ESTADO_CONSULTANDO := 1
const ESTADO_ATUALIZADO := 2
const ESTADO_DISPONIVEL := 3
const ESTADO_FALHA := 4

# ------------------------------------------------------------------ endereço
# O manifesto publicado no servidor do dono, servido pelo Funnel do Tailscale em HTTPS. O
# endereço aponta para o arquivo e não para a pasta: o Funnel não tem listagem de diretório.
const ENDERECO_PADRAO := "https://servidor.tail056d02.ts.net/versao.json"
const VARIAVEL_DO_ENDERECO := "CIVPROTO_URL_DO_MANIFESTO"
const ARQUIVO_DO_ENDERECO := "user://atualizacoes_url.txt"

# Cinco segundos: no pior caso, sem internet, a linha escreve "falha" e o jogador segue para o
# jogo. Esperar mais que isso na abertura não se paga.
const TEMPO_LIMITE := 5.0

# Versão de reserva para o caso de o project.godot perder a chave: comparar contra zero é mais
# seguro do que comparar contra vazio, que nunca é maior que nada.
const VERSAO_DE_RESERVA := "0.0.0"

# ------------------------------------------------------------------ textos
const TEXTO_BOTAO_BUSCAR := "Buscar atualizações"
const TEXTO_BOTAO_BAIXAR := "Baixar a versão %s"
const TEXTO_OCIOSO := "versão %s"
const TEXTO_CONSULTANDO := "consultando"
const TEXTO_ATUALIZADO := "atualizado, a versão %s é a mais recente"
const TEXTO_DISPONIVEL := "versão %s disponível"
const TEXTO_FALHA := "falha: %s"

const MOTIVO_VAZIO := "endereço vazio"
const MOTIVO_SEM_CONEXAO := "sem conexão com a internet"
const MOTIVO_DO_SERVIDOR := "o servidor respondeu %d"
const MOTIVO_DO_MANIFESTO := "o manifesto não tem versão e download"
const MOTIVO_DO_PEDIDO := "não foi possível pedir o manifesto"

# ------------------------------------------------------------------ medidas
# A linha fica no pé da tela, na mesma faixa horizontal da coluna de itens e fora dela: não é
# item de menu, não entra na contagem dos itens e não recebe o foco do teclado pela roda deles.
const ALTURA_DO_BOTAO := 32.0
const MARGEM_DO_PE := 48.0
const LARGURA_DO_BOTAO := 184.0

signal estado_mudou(estado: int)
signal pedido_de_download(endereco: String)
signal pedido_som(evento: String)

var _estado := ESTADO_OCIOSO
var _motivo := ""
var _versao_publicada := ""
var _endereco_de_download := ""
# Sem tipo: o dono é a tela de título, e ela é lida por método (em_exibicao e as duas portas de
# painel). Tipar como Control fecharia a chamada.
var _dono = null
var _botao: Button = null
var _rotulo: Label = null
var _pedido: HTTPRequest = null
var _tela_guardada := Vector2.ZERO


# ------------------------------------------------------------------ montagem


func montar(dono) -> void:
	# Nasce depois de a tela de título estar montada: a coluna de itens já existe e a linha se
	# alinha por ela, sem mexer em nenhum dos cinco botões dela.
	_dono = dono
	name = "Atualizacoes"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_botao = Button.new()
	_botao.name = "Buscar"
	_botao.text = TEXTO_BOTAO_BUSCAR
	_botao.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_botao.focus_mode = Control.FOCUS_ALL
	# Fonte pequena e placa de controle: a linha lê como rodapé, não como sexto item.
	_botao.add_theme_font_size_override("font_size", T.TEXTO_1)
	_botao.add_theme_color_override("font_color", T.TEXTO)
	_botao.add_theme_color_override("font_hover_color", T.TEXTO)
	_botao.add_theme_color_override("font_pressed_color", T.TEXTO)
	_botao.add_theme_color_override("font_focus_color", T.TEXTO)
	_botao.add_theme_color_override("font_disabled_color", T.TINTA_FRACA_DO_TOPO)
	_botao.add_theme_stylebox_override("normal", _estilo(T.CONTROLE, T.BORDA))
	_botao.add_theme_stylebox_override("hover", _estilo(T.CONTROLE_ALTO, T.BORDA_DE_FOCO))
	_botao.add_theme_stylebox_override("pressed", _estilo(T.CONTROLE, T.AMBAR))
	_botao.add_theme_stylebox_override("disabled", _estilo(T.BORDA, T.SEM_BORDA))
	_botao.add_theme_stylebox_override("focus", _estilo_de_foco())
	_botao.pressed.connect(_ao_pressionar)
	add_child(_botao)
	_rotulo = Label.new()
	_rotulo.name = "Resultado"
	# Rótulo de rua estreita: com corte e reticências, para uma frase longa não vazar por cima da
	# coluna de itens.
	_rotulo.clip_text = true
	_rotulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo.add_theme_font_size_override("font_size", T.TEXTO_1)
	# Tinta clara do topo sobre a cortina escura do pé da abertura: o mesmo par do anel de foco
	# dos itens, que mede bem acima dos 3:1 mínimos.
	_rotulo.add_theme_color_override("font_color", T.TINTA_DO_TOPO)
	add_child(_rotulo)
	_acomodar()
	_definir_estado(ESTADO_OCIOSO)


func _acomodar() -> void:
	# Alinhamento pela coluna de itens da própria abertura: a linha começa onde o primeiro item
	# começa e tem a largura dele, então cresce junto com a janela sem número fixo de tela.
	if _dono == null or not is_instance_valid(_dono):
		return
	var tela: Vector2 = _dono.size
	if tela.x < 1.0 or tela.y < 1.0:
		return
	_tela_guardada = tela
	var layout: Dictionary = _dono.layout_para(tela)
	var caixas: Array = layout["botoes"]
	if caixas.is_empty():
		return
	var primeira: Rect2 = caixas[0]
	size = Vector2(primeira.size.x, ALTURA_DO_BOTAO)
	position = Vector2(primeira.position.x, tela.y - ALTURA_DO_BOTAO - MARGEM_DO_PE)
	_botao.position = Vector2.ZERO
	_botao.size = Vector2(LARGURA_DO_BOTAO, ALTURA_DO_BOTAO)
	var sobra := size.x - LARGURA_DO_BOTAO - T.ESPACO_2
	_rotulo.position = Vector2(LARGURA_DO_BOTAO + T.ESPACO_2, 0.0)
	_rotulo.size = Vector2(maxf(sobra, 1.0), ALTURA_DO_BOTAO)


func _estilo(fundo: Color, borda: Color) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = borda
	caixa.set_border_width_all(1)
	caixa.set_corner_radius_all(T.RAIO_CONTROLE)
	caixa.content_margin_left = T.PADDING_ACAO
	caixa.content_margin_right = T.PADDING_ACAO
	caixa.content_margin_top = T.ESPACO_1
	caixa.content_margin_bottom = T.ESPACO_1
	return caixa


func _estilo_de_foco() -> StyleBoxFlat:
	# O anel de 3 px do resto da interface, por fora da borda, com a tinta opaca do topo.
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = T.SEM_FUNDO
	caixa.border_color = T.TINTA_DO_TOPO
	caixa.set_border_width_all(int(T.ANEL_DE_FOCO))
	caixa.set_corner_radius_all(T.RAIO_CONTROLE)
	caixa.set_expand_margin_all(T.ESPACO_1)
	return caixa


func _process(_delta: float) -> void:
	# A linha é da abertura, e só dela: some enquanto a coluna some (créditos e opções ocupam a
	# tela) e some na segunda metade da transição, para não sobrar texto solto por cima da
	# cortina.
	if _dono == null or not is_instance_valid(_dono):
		return
	if _dono.size != _tela_guardada:
		_acomodar()
	visible = _dono.em_exibicao() and not _dono.creditos_em_exibicao() \
		and not _dono.opcoes_em_exibicao()


# ------------------------------------------------------------------ consulta


func iniciar_consulta() -> void:
	# Sem esperar resposta: a função volta na mesma hora e o HTTPRequest avisa depois. Duas
	# consultas ao mesmo tempo não existem, e o botão fica apagado enquanto a resposta não chega.
	if _estado == ESTADO_CONSULTANDO:
		return
	var endereco := endereco_do_manifesto()
	if endereco.strip_edges() == "":
		_falhou(MOTIVO_VAZIO)
		return
	_definir_estado(ESTADO_CONSULTANDO)
	if _pedido == null:
		_pedido = HTTPRequest.new()
		_pedido.name = "Pedido"
		_pedido.timeout = TEMPO_LIMITE
		add_child(_pedido)
		_pedido.request_completed.connect(_ao_responder)
	var erro := _pedido.request(endereco, [], HTTPClient.METHOD_GET, "")
	if erro != OK:
		_falhou(MOTIVO_DO_PEDIDO)


func endereco_do_manifesto() -> String:
	var do_ambiente := OS.get_environment(VARIAVEL_DO_ENDERECO).strip_edges()
	if do_ambiente != "":
		return do_ambiente
	var do_arquivo := _ler_arquivo_do_endereco()
	if do_arquivo != "":
		return do_arquivo
	return ENDERECO_PADRAO


func _ler_arquivo_do_endereco() -> String:
	# Uma linha por vez, ignorando vazias e comentários: o arquivo é para ser aberto no
	# bloco de notas pelo amigo, não para ser gerado por programa.
	if not FileAccess.file_exists(ARQUIVO_DO_ENDERECO):
		return ""
	var arquivo := FileAccess.open(ARQUIVO_DO_ENDERECO, FileAccess.READ)
	if arquivo == null:
		return ""
	for linha in arquivo.get_as_text().split("\n"):
		var limpa := String(linha).strip_edges()
		if limpa != "" and not limpa.begins_with("#"):
			return limpa
	return ""


func _ao_responder(resultado: int, codigo: int, _cabecalhos: PackedStringArray,
		corpo: PackedByteArray) -> void:
	aplicar_resposta(resultado, codigo, corpo.get_string_from_utf8())


func aplicar_resposta(resultado: int, codigo: int, corpo: String) -> void:
	# Porta única do que volta da rede. É por aqui que a prova percorre os três estados sem
	# internet e sem servidor: o resto do caminho é o mesmo de uma consulta de verdade.
	if resultado != HTTPRequest.RESULT_SUCCESS:
		_falhou(MOTIVO_SEM_CONEXAO)
		return
	if codigo != 200:
		_falhou(MOTIVO_DO_SERVIDOR % codigo)
		return
	var manifesto := ler_manifesto(corpo)
	if manifesto.is_empty():
		_falhou(MOTIVO_DO_MANIFESTO)
		return
	_versao_publicada = String(manifesto.get("versao", ""))
	if comparar_versoes(_versao_publicada, versao_instalada()) > 0:
		_endereco_de_download = String(manifesto.get("download", ""))
		_definir_estado(ESTADO_DISPONIVEL)
		return
	_endereco_de_download = ""
	_definir_estado(ESTADO_ATUALIZADO)


func _falhou(motivo: String) -> void:
	# Falha não escreve nada no console: sem internet é o caso normal de quem abre o jogo no
	# notebook errado, e um erro vermelho na abertura pareceria defeito do jogo.
	_motivo = motivo
	_endereco_de_download = ""
	_definir_estado(ESTADO_FALHA)


func _ao_pressionar() -> void:
	pedido_som.emit("clique")
	if _estado == ESTADO_DISPONIVEL and _endereco_de_download != "":
		pedido_de_download.emit(_endereco_de_download)
		return
	iniciar_consulta()


func _definir_estado(novo: int) -> void:
	_estado = novo
	_atualizar_textos()
	estado_mudou.emit(_estado)


func _atualizar_textos() -> void:
	if _botao == null or _rotulo == null:
		return
	_botao.disabled = _estado == ESTADO_CONSULTANDO
	match _estado:
		ESTADO_CONSULTANDO:
			_botao.text = TEXTO_BOTAO_BUSCAR
			_rotulo.text = TEXTO_CONSULTANDO
		ESTADO_DISPONIVEL:
			_botao.text = TEXTO_BOTAO_BAIXAR % _versao_publicada
			_rotulo.text = TEXTO_DISPONIVEL % _versao_publicada
		ESTADO_ATUALIZADO:
			_botao.text = TEXTO_BOTAO_BUSCAR
			_rotulo.text = TEXTO_ATUALIZADO % versao_instalada()
		ESTADO_FALHA:
			_botao.text = TEXTO_BOTAO_BUSCAR
			_rotulo.text = TEXTO_FALHA % _motivo
		_:
			_botao.text = TEXTO_BOTAO_BUSCAR
			_rotulo.text = TEXTO_OCIOSO % versao_instalada()


# ------------------------------------------------------------------ leitura


static func versao_instalada() -> String:
	# A versão do binário é a do project.godot: a release sobe essa linha antes de exportar, e é
	# ela que o manifesto tem de bater para o jogo se dar por atualizado.
	return String(ProjectSettings.get_setting("application/config/version", VERSAO_DE_RESERVA))


static func ler_manifesto(texto: String) -> Dictionary:
	# JSON.parse_string devolve null quando o texto está quebrado e não escreve no console, que
	# é o comportamento que a consulta offline precisa. Campo faltando ou versão sem número
	# também derrubam o manifesto inteiro: meio manifesto não serve para decidir download.
	# JSON.parse_string escreve erro no console quando o texto está quebrado; o parse de
	# instância devolve o código do erro calado, que é o que a consulta offline precisa. Campo
	# faltando ou versão sem número também derrubam o manifesto inteiro: meio manifesto não
	# serve para decidir download.
	var json := JSON.new()
	if json.parse(texto) != OK:
		return {}
	var dados = json.data
	if not (dados is Dictionary):
		return {}
	# Campo de texto é texto: número ou objeto no lugar da versão derruba o manifesto, em vez de
	# virar "5" por conversão silenciosa.
	var bruto_versao = dados.get("versao", "")
	var bruto_download = dados.get("download", "")
	if not (bruto_versao is String) or not (bruto_download is String):
		return {}
	var versao := String(bruto_versao).strip_edges()
	var download := String(bruto_download).strip_edges()
	if versao == "" or download == "":
		return {}
	if _partes(versao).is_empty():
		return {}
	return {"versao": versao, "download": download}


static func comparar_versoes(publicada: String, atual: String) -> int:
	# Devolve 1 quando a publicada é mais nova, -1 quando é mais velha e 0 quando são iguais ou
	# não dá para comparar. A comparação é por partes numéricas, da esquerda para a direita, e
	# "1.10.0" é maior que "1.9.0" porque 10 é maior que 9 e não porque o texto é maior.
	var a := _partes(publicada)
	var b := _partes(atual)
	if a.is_empty() or b.is_empty():
		return 0
	var partes := maxi(a.size(), b.size())
	for i in partes:
		var x: int = a[i] if i < a.size() else 0
		var y: int = b[i] if i < b.size() else 0
		if x != y:
			return 1 if x > y else -1
	# Mesmo núcleo: o sufixo decide. Release sem sufixo é mais nova que qualquer pré-release
	# dela ("1.2.0" vale mais que "1.2.0-beta"), e entre dois sufixos vale a ordem alfabética,
	# que é só um desempate estável para o jogo não ficar pedindo download a cada abertura.
	var sufixo_publicado := _sufixo(publicada)
	var sufixo_atual := _sufixo(atual)
	if sufixo_publicado == sufixo_atual:
		return 0
	if sufixo_publicado == "":
		return 1
	if sufixo_atual == "":
		return -1
	return 1 if sufixo_publicado > sufixo_atual else -1


static func _partes(versao: String) -> Array[int]:
	# "v1.2.0-beta" vira [1, 2, 0]: o "v" de etiqueta cai, o hífen corta o núcleo e o que não é
	# dígito dentro de um pedaço é descartado a partir do primeiro caractere que não for número.
	var limpo := versao.strip_edges().to_lower()
	if limpo.begins_with("v"):
		limpo = limpo.substr(1)
	var nucleo := limpo
	var corte := limpo.find("-")
	if corte >= 0:
		nucleo = limpo.substr(0, corte)
	var saida: Array[int] = []
	for pedaco in nucleo.split(".", false):
		var digitos := ""
		for caractere in pedaco:
			if caractere >= "0" and caractere <= "9":
				digitos += caractere
			else:
				break
		if digitos == "":
			return []
		saida.append(int(digitos))
	return saida


static func _sufixo(versao: String) -> String:
	var limpo := versao.strip_edges().to_lower()
	var corte := limpo.find("-")
	if corte < 0:
		return ""
	return limpo.substr(corte + 1).strip_edges()


# ------------------------------------------------------------------ leitura da tela


func estado() -> int:
	return _estado


func motivo_da_falha() -> String:
	return _motivo


func versao_publicada() -> String:
	return _versao_publicada


func endereco_de_download() -> String:
	return _endereco_de_download


func texto_do_resultado() -> String:
	return String(_rotulo.text) if _rotulo != null else ""


func botao() -> Button:
	return _botao


func rotulo() -> Label:
	return _rotulo
