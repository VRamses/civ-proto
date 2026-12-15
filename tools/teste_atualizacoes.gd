extends SceneTree
# Prova da consulta de atualização do jogo (scripts/atualizacoes.gd) e do gancho na abertura
# (scripts/main.gd): comparação de versão por partes, leitura do manifesto a partir de texto
# local, os quatro estados de tela, as três portas do endereço, a linha montada no pé da tela de
# título e o contrato dos menus, que não pode mudar de contagem nem de posição.
#
# Uso:
#   Godot --headless --path . --script res://tools/teste_atualizacoes.gd --quit
#
# Sai com 0 quando todas as provas passam e 1 quando alguma falha. A saída de console é só ASCII;
# os comentários e os nomes dos métodos ficam em português acentuado.
#
# Nada aqui depende de internet, de servidor ou de relógio. A rede é provada pela porta única
# aplicar_resposta(), que é por onde passa a resposta de verdade, e a chamada de consulta é
# provada pelo estado em que ela volta: consultando, sem ter esperado nada.
#
# O arquivo de endereço em user:// e a variável de ambiente são os do jogador: a suíte guarda o
# que existir, trabalha em cima do que ela mesma escreveu e devolve tudo como estava no fim.

const ATUALIZACOES := preload("res://scripts/atualizacoes.gd")
const TITULO := preload("res://scripts/ui/titulo.gd")
const HUD := preload("res://scripts/hud.gd")
const CFG := preload("res://scripts/ui/config.gd")
const T := preload("res://scripts/ui/tokens.gd")

# O viewport lógico do projeto: 1600x900 com stretch "canvas_items". O autoload Escala força
# este tamanho quando o servidor é headless, que é o caso desta suíte.
const TELA := Vector2(1600.0, 900.0)
const CAMINHO_DO_SAVE := "user://partida.json"

# O exemplo exato que o dono vai hospedar: quebra de linha, dois espaços de recuo e o endereço do
# zip. Se a leitura aceitar este texto, aceita o arquivo que sai do bloco de notas.
const MANIFESTO_DE_EXEMPLO := """{
  "versao": "1.2.0",
  "download": "https://exemplo.invalid/CivProto-1.2.0.zip"
}"""

# Os cinco itens da abertura e os seis do menu da partida, na ordem em que o jogador lê. Estão
# escritos aqui de propósito: se um dia mudarem no script sem mudarem aqui, a prova falha.
const ITENS_DA_ABERTURA := ["Nova partida", "Continuar", "Opções", "Créditos", "Sair"]
const ITENS_DA_PARTIDA := ["Continuar", "Salvar", "Carregar jogo salvo", "Configurações",
		"Menu principal", "Sair"]

# Geometria da coluna de itens, medida na captura de 02/12/2026 e repetida nas duas telas.
const PRIMEIRO_ITEM := Vector2(608.0, 307.8)
const TAMANHO_DO_ITEM := Vector2(384.0, 46.8)
const PASSO_DO_ITEM := 59.4

# Total esperado de provas: o N é um contrato, não um acidente da máquina. Uma prova que aborta
# antes de contar não soma em provas nem em falhas, então só o total entrega o aborto.
const TOTAL_ESPERADO := 177

var provas := 0
var falhas := 0

# A linha em prova e a abertura em que ela foi montada.
var _linha = null
var _tela = null
var _camada_da_abertura: CanvasLayer = null

# O que a linha emitiu, para provar clique e download sem abrir navegador.
var _estados: Array = []
var _sons: Array = []
var _ultimo_download := ""

# O que existia no ambiente e no user:// do jogador antes da suíte.
var _ambiente_anterior := ""
var _tinha_ambiente := false
var _arquivo_anterior := ""
var _tinha_arquivo := false


func _initialize() -> void:
	print("== teste das atualizacoes ==")
	# Mexer no endereço é mexer em duas portas do jogador: guarda antes, devolve no fim.
	_tinha_ambiente = OS.has_environment(ATUALIZACOES.VARIAVEL_DO_ENDERECO)
	if _tinha_ambiente:
		_ambiente_anterior = OS.get_environment(ATUALIZACOES.VARIAVEL_DO_ENDERECO)
	_tinha_arquivo = FileAccess.file_exists(ATUALIZACOES.ARQUIVO_DO_ENDERECO)
	if _tinha_arquivo:
		_arquivo_anterior = _ler_fonte(ATUALIZACOES.ARQUIVO_DO_ENDERECO)
	_limpar_ambiente()
	_remover_arquivo()
	# A tela de título e o HUD montam foco de teclado: sem um quadro de verdade get_viewport()
	# é nulo e a prova de foco não teria onde acontecer.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_comparador()
	_conferir_manifesto()
	_conferir_endereco()
	_conferir_versao_instalada()
	_conferir_linha_na_abertura()
	_conferir_estados()
	_conferir_menu_da_partida()
	_conferir_gancho_do_main()
	_conferir_texto_das_fontes()
	# Devolve as duas portas do jogador e prova que devolveu.
	_restaurar_ambiente()
	_restaurar_arquivo()
	_ok(OS.get_environment(ATUALIZACOES.VARIAVEL_DO_ENDERECO) == _ambiente_anterior,
			"a variavel de ambiente do endereco voltou como estava")
	_ok(FileAccess.file_exists(ATUALIZACOES.ARQUIVO_DO_ENDERECO) == _tinha_arquivo,
			"o arquivo de endereco em user:// voltou como estava")
	if _camada_da_abertura != null and is_instance_valid(_camada_da_abertura):
		_camada_da_abertura.free()
	print("")
	if provas != TOTAL_ESPERADO:
		falhas += 1
		print("FALHOU: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas == 0:
		print("TESTE DAS ATUALIZACOES OK")
	quit(0 if falhas == 0 else 1)


# ------------------------------------------------------------------ o comparador


func _conferir_comparador() -> void:
	# Parte numérica, não texto: 10 é maior que 9 mesmo sendo "menos letras".
	_ok(_compara("1.2.0", "1.0.0") == 1, "1.2.0 e mais nova que 1.0.0")
	_ok(_compara("1.0.0", "1.2.0") == -1, "1.0.0 e mais velha que 1.2.0")
	_ok(_compara("1.0.0", "1.0.0") == 0, "1.0.0 e igual a 1.0.0")
	_ok(_compara("1.10.0", "1.9.0") == 1, "1.10.0 e mais nova que 1.9.0 porque 10 e maior que 9")
	_ok(_compara("1.9.0", "1.10.0") == -1, "1.9.0 e mais velha que 1.10.0")
	_ok(_compara("2.0.0", "1.99.99") == 1, "2.0.0 e mais nova que 1.99.99")
	_ok(_compara("0.9.0", "1.0.0") == -1, "0.9.0 e mais velha que 1.0.0")
	# Parte que falta conta como zero: "1.0" e "1.0.0" são a mesma versão.
	_ok(_compara("1.0", "1.0.0") == 0, "1.0 e 1.0.0 sao a mesma versao")
	_ok(_compara("1.0.1", "1.0") == 1, "1.0.1 e mais nova que 1.0")
	# Sufixo de pré-release: a release vale mais que a prévia dela.
	_ok(_compara("1.2.0-beta", "1.0.0") == 1, "1.2.0-beta e mais nova que 1.0.0")
	_ok(_compara("1.2.0-beta", "1.2.0") == -1, "1.2.0-beta e mais velha que a release 1.2.0")
	_ok(_compara("1.2.0", "1.2.0-beta") == 1, "a release 1.2.0 e mais nova que a beta dela")
	_ok(_compara("1.2.0-beta", "1.2.0-beta") == 0, "duas betas iguais sao a mesma versao")
	_ok(_compara("1.2.0-beta", "1.2.0-alfa") == 1,
			"entre dois sufixos vale a ordem alfabetica, que e so desempate estavel")
	# Etiqueta e espaço em volta não mudam a versão, e o que não dá para ler não acusa novidade.
	_ok(_compara("v1.3.0", "1.0.0") == 1, "a etiqueta v na frente nao atrapalha a comparacao")
	_ok(_compara("V1.3.0", "1.3.0") == 0, "a etiqueta V maiuscula tambem cai")
	_ok(_compara(" 1.3.0 ", "1.3.0") == 0, "espaco em volta da versao nao conta")
	_ok(_compara("", "1.0.0") == 0, "versao vazia nao acusa novidade")
	_ok(_compara("abc", "1.0.0") == 0, "versao sem numero nao acusa novidade")
	_ok(_compara("1.0.0", "") == 0, "versao instalada vazia nao acusa novidade")


# ------------------------------------------------------------------ o manifesto


func _conferir_manifesto() -> void:
	# O caso de verdade: o texto do arquivo que o dono hospeda.
	var exemplo := ATUALIZACOES.ler_manifesto(MANIFESTO_DE_EXEMPLO)
	_ok(exemplo.size() == 2, "o manifesto de exemplo tem versao e download, veio %s" % str(exemplo))
	_ok(String(exemplo.get("versao", "")) == "1.2.0", "a versao lida do exemplo e 1.2.0")
	_ok(String(exemplo.get("download", "")).ends_with("CivProto-1.2.0.zip"),
			"o endereco de download lido do exemplo e o do zip")
	# Espaço em volta do valor não gruda no texto.
	var com_espaco := ATUALIZACOES.ler_manifesto('{"versao": " 1.2.0 ", "download": " x "}')
	_ok(String(com_espaco.get("versao", "")) == "1.2.0", "a versao vem sem espaco em volta")
	_ok(String(com_espaco.get("download", "")) == "x", "o download vem sem espaco em volta")
	# Sufixo de pré-release é aceito: quem publica beta também avisa.
	var beta := ATUALIZACOES.ler_manifesto('{"versao": "1.2.0-beta", "download": "x"}')
	_ok(String(beta.get("versao", "")) == "1.2.0-beta", "o manifesto aceita versao com sufixo")
	# Campo a mais é ignorado sem quebrar; campo que falta derruba o manifesto inteiro.
	var extra := ATUALIZACOES.ler_manifesto(
			'{"versao": "1.2.0", "download": "x", "notas": "correcoes"}')
	_ok(extra.size() == 2, "campo a mais no manifesto e ignorado")
	_ok(ATUALIZACOES.ler_manifesto('{"versao": "1.2.0"}').is_empty(),
			"manifesto sem download e recusado")
	_ok(ATUALIZACOES.ler_manifesto('{"download": "x"}').is_empty(),
			"manifesto sem versao e recusado")
	_ok(ATUALIZACOES.ler_manifesto('{"versao": "", "download": "x"}').is_empty(),
			"manifesto com versao vazia e recusado")
	_ok(ATUALIZACOES.ler_manifesto('{"versao": "beta", "download": "x"}').is_empty(),
			"manifesto com versao sem numero e recusado")
	_ok(ATUALIZACOES.ler_manifesto('{"versao": 5, "download": "x"}').is_empty(),
			"manifesto com versao que nao e texto e recusado")
	_ok(ATUALIZACOES.ler_manifesto('{"versao": "1.2.0", "download": 5}').is_empty(),
			"manifesto com download que nao e texto e recusado")
	_ok(ATUALIZACOES.ler_manifesto('{"versao": "1.2.0", "download": "x"').is_empty(),
			"JSON quebrado e recusado")
	_ok(ATUALIZACOES.ler_manifesto("").is_empty(), "corpo vazio e recusado")
	_ok(ATUALIZACOES.ler_manifesto("[1, 2, 3]").is_empty(), "lista no lugar do objeto e recusada")
	_ok(ATUALIZACOES.ler_manifesto("sem manifesto").is_empty(),
			"texto que nao e JSON e recusado")
	_ok(ATUALIZACOES.ler_manifesto("null").is_empty(), "null no lugar do objeto e recusado")


# ------------------------------------------------------------------ o endereço


func _conferir_endereco() -> void:
	# A constante de fábrica é o manifesto publicado no servidor do dono. O jogo é distribuído por
	# release, então o endereço de fábrica tem de ser o de produção: domínio de verdade, HTTPS e
	# um arquivo no fim, sem depender de arquivo de configuração na máquina do jogador.
	_ok(ATUALIZACOES.ENDERECO_PADRAO.begins_with("https://")
			and ATUALIZACOES.ENDERECO_PADRAO.ends_with(".json"),
			"o endereco de fabrica e um manifesto HTTPS publicado")
	_ok(not ATUALIZACOES.ENDERECO_PADRAO.begins_with("res://")
			and not ATUALIZACOES.ENDERECO_PADRAO.begins_with("user://"),
			"o endereco de fabrica e um endereco de rede, nao um caminho de arquivo")
	_ok(not ATUALIZACOES.ENDERECO_PADRAO.begins_with("http://"),
			"o endereco de fabrica pede HTTPS, nao HTTP")
	var sonda = ATUALIZACOES.new()
	# Nada configurado: cai na constante.
	_ok(sonda.endereco_do_manifesto() == ATUALIZACOES.ENDERECO_PADRAO,
			"sem ambiente e sem arquivo, o endereco e a constante do projeto")
	# Primeira porta: variável de ambiente, com espaço em volta aparado.
	OS.set_environment(ATUALIZACOES.VARIAVEL_DO_ENDERECO, "  https://ambiente.invalid/versoes.json  ")
	_ok(sonda.endereco_do_manifesto() == "https://ambiente.invalid/versoes.json",
			"a variavel de ambiente troca o endereco")
	# Segunda porta: arquivo em user://, na primeira linha útil.
	_limpar_ambiente()
	_escrever_arquivo("# endereco do manifesto\n\nhttps://arquivo.invalid/versoes.json\n")
	_ok(sonda.endereco_do_manifesto() == "https://arquivo.invalid/versoes.json",
			"o arquivo em user:// troca o endereco")
	# Comentário e linha vazia não são endereço: a busca segue até achar linha de verdade.
	_ok(not sonda.endereco_do_manifesto().begins_with("#"),
			"a linha de comentario do arquivo nao vira endereco")
	# A variável de ambiente manda mais que o arquivo.
	OS.set_environment(ATUALIZACOES.VARIAVEL_DO_ENDERECO, "https://ambiente.invalid/versoes.json")
	_ok(sonda.endereco_do_manifesto() == "https://ambiente.invalid/versoes.json",
			"o ambiente tem prioridade sobre o arquivo")
	_limpar_ambiente()
	# Arquivo vazio ou só com comentário não aponta para lugar nenhum: volta a constante.
	_escrever_arquivo("")
	_ok(sonda.endereco_do_manifesto() == ATUALIZACOES.ENDERECO_PADRAO,
			"arquivo vazio cai na constante do projeto")
	_escrever_arquivo("# so comentario\n   \n")
	_ok(sonda.endereco_do_manifesto() == ATUALIZACOES.ENDERECO_PADRAO,
			"arquivo so com comentario cai na constante do projeto")
	# Deixa o user:// limpo para as provas seguintes caírem na constante.
	_remover_arquivo()
	_ok(not FileAccess.file_exists(ATUALIZACOES.ARQUIVO_DO_ENDERECO),
			"o arquivo de endereco da prova saiu do user://")
	_ok(sonda.endereco_do_manifesto() == ATUALIZACOES.ENDERECO_PADRAO,
			"sem arquivo, o endereco volta a ser a constante do projeto")
	sonda.free()


func _conferir_versao_instalada() -> void:
	var instalada := ATUALIZACOES.versao_instalada()
	_ok(instalada.split(".").size() == 3 and instalada != ATUALIZACOES.VERSAO_DE_RESERVA,
			"a versao instalada e a do project.godot, veio %s" % ATUALIZACOES.versao_instalada())
	_ok(ATUALIZACOES.versao_instalada()
			== String(ProjectSettings.get_setting("application/config/version")),
			"a versao instalada vem da chave application/config/version")
	_ok(ProjectSettings.has_setting("application/config/version"),
			"o project.godot tem a chave de versao que a consulta le")
	_ok(ATUALIZACOES.VERSAO_DE_RESERVA == "0.0.0",
			"a versao de reserva e 0.0.0, para nunca acusar novidade por engano")


# ------------------------------------------------------------------ a linha na abertura


func _conferir_linha_na_abertura() -> void:
	# A abertura montada como o main monta: camada 6, tela de título, config e sem save.
	_camada_da_abertura = CanvasLayer.new()
	_camada_da_abertura.name = "AtualizacoesDaProva"
	_camada_da_abertura.layer = 6
	get_root().add_child(_camada_da_abertura)
	_tela = TITULO.new()
	_tela.modo = TITULO.MODO_TITULO
	_tela.definir_config(CFG.new())
	_camada_da_abertura.add_child(_tela)
	_tela.montar()
	_tela.mostrar_sem_salvamento(CAMINHO_DO_SAVE)
	_ok(_tela.em_exibicao(), "a abertura esta em exibicao para a prova da linha")

	# O contrato: antes de a linha existir, a coluna tem cinco itens.
	var textos_antes := _textos(_tela.lista_do_menu())
	var posicoes_antes := _posicoes(_tela.lista_do_menu())
	_ok(_tela.botoes_do_menu() == 5, "a abertura tem cinco itens antes da linha de atualizacao")
	_ok(textos_antes == ITENS_DA_ABERTURA, "os cinco itens da abertura sao os de sempre")

	# A linha entra como o main a monta: filha da tela, depois de ela existir.
	_linha = ATUALIZACOES.new()
	_linha.name = "Atualizacoes"
	_tela.add_child(_linha)
	_linha.montar(_tela)
	_linha.estado_mudou.connect(_ao_mudar_estado)
	_linha.pedido_de_download.connect(_ao_pedir_download)
	_linha.pedido_som.connect(_ao_ouvir_som)
	_ok(_linha.get_parent() == _tela, "a linha de atualizacao e filha da tela de titulo")
	_ok(_linha.name == "Atualizacoes", "a linha tem nome proprio na arvore")

	# O contrato, depois: cinco itens, mesmos textos, mesmas posições. O botão novo não entra na
	# contagem e não desloca ninguém.
	_ok(_tela.botoes_do_menu() == 5, "a abertura continua com cinco itens depois da linha")
	_ok(_textos(_tela.lista_do_menu()) == textos_antes,
			"os textos dos cinco itens nao mudaram com a linha montada")
	_ok(_posicoes(_tela.lista_do_menu()) == posicoes_antes,
			"as posicoes dos cinco itens nao mudaram com a linha montada")
	_ok(not _contem(_textos(_tela.lista_do_menu()), "atualiza"),
			"nenhum dos cinco itens da abertura fala de atualizacao")
	var caixas: Array = _tela.layout_para(TELA)["botoes"]
	_ok(caixas.size() == 5, "o layout da abertura devolve as cinco caixas dos itens")
	_ok(_perto(caixas[0].position.x, PRIMEIRO_ITEM.x) and _perto(caixas[0].position.y, PRIMEIRO_ITEM.y),
			"o primeiro item da abertura continua em 608, 307.8, veio %s" % str(caixas[0].position))
	_ok(_perto(caixas[4].position.y + caixas[4].size.y, 592.2),
			"o quinto item termina em 592.2, veio %.1f" % (caixas[4].position.y + caixas[4].size.y))

	# A linha fica no pé, alinhada pela coluna e fora dela: começa onde o primeiro item começa,
	# tem a largura da coluna e mora 48 px acima da borda de baixo.
	_ok(_perto(_linha.position.x, PRIMEIRO_ITEM.x),
			"a linha comeca na mesma coluna dos itens, em %.1f" % _linha.position.x)
	_ok(_perto(_linha.position.y, TELA.y - ATUALIZACOES.ALTURA_DO_BOTAO - ATUALIZACOES.MARGEM_DO_PE),
			"a linha fica 48 px acima da borda de baixo, em %.1f" % _linha.position.y)
	_ok(_perto(_linha.size.x, TAMANHO_DO_ITEM.x) and _perto(_linha.size.y, ATUALIZACOES.ALTURA_DO_BOTAO),
			"a linha tem a largura da coluna e 32 px de altura, veio %s" % str(_linha.size))
	_ok(_linha.position.y > caixas[4].position.y + caixas[4].size.y,
			"a linha fica abaixo do quinto item, sem encostar na coluna")
	_ok(_linha.position.y + _linha.size.y <= TELA.y,
			"a linha cabe inteira dentro da tela de 900 px")
	_ok(_linha.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"o fundo da linha nao rouba clique da abertura")

	# Botão: a ação cabe na metade esquerda, com o texto de buscar atualizações.
	var botao: Button = _linha.botao()
	_ok(botao != null and _perto(botao.size.x, ATUALIZACOES.LARGURA_DO_BOTAO),
			"o botao da linha tem a largura da constante")
	_ok(_perto(botao.size.y, ATUALIZACOES.ALTURA_DO_BOTAO),
			"o botao da linha tem 32 px de altura")
	_ok(_perto(botao.position.x, 0.0) and _perto(botao.position.y, 0.0),
			"o botao da linha abre na ponta esquerda do bloco")
	_ok(botao.text == ATUALIZACOES.TEXTO_BOTAO_BUSCAR,
			"o botao nasce escrito Buscar atualizacoes, veio %s" % botao.text)
	_ok(botao.focus_mode == Control.FOCUS_ALL, "o botao da linha aceita foco de teclado")
	_ok(botao.get_theme_font_size("font_size") == T.TEXTO_1,
			"o botao da linha usa o tamanho de texto de 13 px")
	# Rótulo: ao lado, com corte e reticências, e contraste acima de 3:1 sobre o fundo do jogo.
	var rotulo: Label = _linha.rotulo()
	_ok(rotulo != null and rotulo.clip_text, "o rotulo do resultado corta o texto em vez de vazar")
	_ok(rotulo.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS,
			"o rotulo do resultado termina em reticencias")
	_ok(_perto(rotulo.position.x, ATUALIZACOES.LARGURA_DO_BOTAO + T.ESPACO_2),
			"o rotulo comeca 8 px depois do botao")
	_ok(_perto(rotulo.size.y, ATUALIZACOES.ALTURA_DO_BOTAO),
			"o rotulo tem a altura do botao")
	_ok(_perto(rotulo.size.x, TAMANHO_DO_ITEM.x - ATUALIZACOES.LARGURA_DO_BOTAO - T.ESPACO_2),
			"o rotulo ocupa o resto da coluna, veio %.1f" % rotulo.size.x)
	_ok(rotulo.get_theme_font_size("font_size") == T.TEXTO_1,
			"o rotulo usa o tamanho de texto de 13 px")
	_ok(rotulo.get_theme_color("font_color") == T.TINTA_DO_TOPO,
			"o rotulo usa a tinta clara do topo, a mesma do anel de foco")
	_ok(_contraste(rotulo.get_theme_color("font_color"), T.FUNDO) >= 3.0,
			"o rotulo tem contraste de %.1f para 1 sobre o fundo"
			% _contraste(rotulo.get_theme_color("font_color"), T.FUNDO))
	_ok(rotulo.text.contains(ATUALIZACOES.versao_instalada()), "em repouso o rotulo mostra a versao instalada")

	# A abertura não consulta sozinha: quem decide é o jogador, e nenhum pedido nasce na montagem.
	_ok(_linha._pedido == null, "montar a linha nao cria pedido de rede nenhum")
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_OCIOSO, "a linha nasce em repouso")

	# Visibilidade: aparece com a abertura, some nos painéis e na transição.
	_linha._process(0.0)
	_ok(_linha.visible, "a linha aparece junto com a abertura")
	_tela.mostrar_creditos()
	_linha._process(0.0)
	_ok(_tela.creditos_em_exibicao() and not _linha.visible,
			"a linha some enquanto os creditos estao na frente")
	_tela.fechar_paineis()
	_linha._process(0.0)
	_ok(not _tela.creditos_em_exibicao() and _linha.visible,
			"a linha volta quando os creditos fecham")
	_tela.mostrar_opcoes()
	_linha._process(0.0)
	_ok(_tela.opcoes_em_exibicao() and not _linha.visible,
			"a linha some enquanto as opcoes estao na frente")
	_tela.fechar_paineis()
	_linha._process(0.0)
	_ok(not _tela.opcoes_em_exibicao() and _linha.visible,
			"a linha volta quando as opcoes fecham")
	_tela.fechar()
	_linha._process(0.0)
	_ok(not _tela.em_exibicao() and not _linha.visible,
			"a linha some quando a abertura fecha")
	_tela.abrir()
	_linha._process(0.0)
	_ok(_tela.em_exibicao() and _linha.visible, "a linha volta quando a abertura reabre")


# ------------------------------------------------------------------ os estados


func _versao_disponivel() -> String:
	# A versão de exemplo tem de ser sempre mais nova que a instalada. Fixar um número aqui
	# quebraria a prova em toda release; subir só o último número é o que o comparador lê.
	var partes := ATUALIZACOES.versao_instalada().split(".")
	if partes.size() != 3:
		return "1.0.0"
	return "%s.%s.%d" % [partes[0], partes[1], int(partes[2]) + 1]


func _conferir_estados() -> void:
	var botao: Button = _linha.botao()
	# Repouso: versão instalada escrita, botão ativo, texto de buscar.
	_ok(_linha.texto_do_resultado().contains(ATUALIZACOES.versao_instalada()),
			"em repouso o resultado mostra a versao instalada, veio %s" % _linha.texto_do_resultado())
	_ok(not botao.disabled, "em repouso o botao esta ativo")

	# Consulta: a chamada volta na mesma hora, sem esperar a rede, e o botão apaga.
	OS.set_environment(ATUALIZACOES.VARIAVEL_DO_ENDERECO, "http://127.0.0.1:9/versoes.json")
	_linha.iniciar_consulta()
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_CONSULTANDO,
			"a consulta volta com o pedido em curso, sem esperar a rede")
	_ok(botao.disabled, "durante a consulta o botao fica apagado")
	_ok(_linha.texto_do_resultado() == ATUALIZACOES.TEXTO_CONSULTANDO,
			"durante a consulta o rotulo escreve consultando, veio %s" % _linha.texto_do_resultado())
	_ok(ATUALIZACOES.TEMPO_LIMITE == 5.0, "o tempo limite da consulta e de 5 segundos")
	_ok(_linha._pedido is HTTPRequest and _linha._pedido.timeout == ATUALIZACOES.TEMPO_LIMITE,
			"o pedido e um HTTPRequest com o tempo limite do projeto")
	_linha.iniciar_consulta()
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_CONSULTANDO,
			"chamar a consulta de novo durante ela nao comeca outro pedido")
	var pedido = _linha._pedido
	pedido.cancel_request()
	_limpar_ambiente()

	# Falha: sem conexão é o caso normal de quem abre o jogo no notebook errado.
	_linha.aplicar_resposta(HTTPRequest.RESULT_CANT_CONNECT, 0, "")
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_FALHA, "sem conexao a linha cai no estado de falha")
	_ok(_linha.motivo_da_falha() == ATUALIZACOES.MOTIVO_SEM_CONEXAO,
			"o motivo da falha sem conexao e escrito por extenso")
	_ok(_linha.texto_do_resultado().begins_with("falha:"),
			"o rotulo da falha comeca com falha:, veio %s" % _linha.texto_do_resultado())
	_ok(_linha.texto_do_resultado().contains("conex"),
			"o rotulo da falha sem conexao diz o que faltou")
	_ok(not botao.disabled, "depois da falha o botao volta a ficar ativo")
	_ok(_linha.endereco_de_download() == "", "a falha nao deixa endereco de download para tras")
	# Resposta de erro do servidor e manifesto quebrado também são falha, com motivo.
	_linha.aplicar_resposta(HTTPRequest.RESULT_SUCCESS, 404, "{}")
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_FALHA and _linha.texto_do_resultado().contains("404"),
			"codigo 404 vira falha com o numero na tela")
	_linha.aplicar_resposta(HTTPRequest.RESULT_SUCCESS, 200, '{"versao": "1.2.0"')
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_FALHA
			and _linha.motivo_da_falha() == ATUALIZACOES.MOTIVO_DO_MANIFESTO,
			"JSON quebrado vira falha de manifesto")
	_linha.aplicar_resposta(HTTPRequest.RESULT_SUCCESS, 200, "")
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_FALHA, "corpo vazio vira falha")
	_linha.aplicar_resposta(HTTPRequest.RESULT_SUCCESS, 200, '{"versao": "1.2.0"}')
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_FALHA, "manifesto sem download vira falha")
	_linha.aplicar_resposta(HTTPRequest.RESULT_TIMEOUT, 0, "")
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_FALHA, "tempo esgotado vira falha")

	# Atualizado: o jogo já é a versão publicada, ou é mais novo que ela.
	_linha.aplicar_resposta(HTTPRequest.RESULT_SUCCESS, 200,
			'{"versao": "%s", "download": "https://exemplo.invalid/a.zip"}' % ATUALIZACOES.versao_instalada())
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_ATUALIZADO,
			"versao igual a instalada deixa a linha atualizada")
	_ok(_linha.texto_do_resultado().contains("atualizado"),
			"o rotulo de atualizado diz atualizado, veio %s" % _linha.texto_do_resultado())
	_ok(_linha.texto_do_resultado().contains(ATUALIZACOES.versao_instalada()),
			"o rotulo de atualizado repete a versao instalada")
	_ok(_linha.endereco_de_download() == "", "atualizado nao guarda endereco de download")
	_ok(botao.text == ATUALIZACOES.TEXTO_BOTAO_BUSCAR,
			"atualizado volta o botao a buscar atualizacoes")
	_linha.aplicar_resposta(HTTPRequest.RESULT_SUCCESS, 200,
			'{"versao": "0.9.0", "download": "https://exemplo.invalid/a.zip"}')
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_ATUALIZADO,
			"versao publicada mais velha que a instalada nao pede download")
	_linha.aplicar_resposta(HTTPRequest.RESULT_SUCCESS, 200,
			'{"versao": "%s-beta", "download": "https://exemplo.invalid/a.zip"}' % ATUALIZACOES.versao_instalada())
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_ATUALIZADO,
			"pre-release da versao instalada continua mais velha que a release")

	# Disponível: versão nova com endereço, e o clique vira pedido de download. A versão nova
	# nasce da instalada, e não de um número fixo: assim a prova não quebra na próxima release.
	var nova := _versao_disponivel()
	var endereco_novo := "https://exemplo.invalid/CivProto-%s.zip" % nova
	_linha.aplicar_resposta(HTTPRequest.RESULT_SUCCESS, 200,
			'{"versao": "%s", "download": "%s"}' % [nova, endereco_novo])
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_DISPONIVEL,
			"versao %s publicada contra a %s instalada vira versao disponivel"
			% [nova, ATUALIZACOES.versao_instalada()])
	_ok(_linha.versao_publicada() == nova, "a linha guarda a versao publicada")
	_ok(_linha.endereco_de_download() == endereco_novo,
			"a linha guarda o endereco de download do manifesto")
	_ok(_linha.texto_do_resultado() == ATUALIZACOES.TEXTO_DISPONIVEL % nova,
			"o rotulo escreve versao %s disponivel, veio %s" % [nova, _linha.texto_do_resultado()])
	_ok(botao.text == ATUALIZACOES.TEXTO_BOTAO_BAIXAR % nova,
			"o botao passa a oferecer o download, veio %s" % botao.text)
	_ultimo_download = ""
	_sons.clear()
	botao.pressed.emit()
	_ok(_ultimo_download == endereco_novo,
			"o clique em versao disponivel pede o download do endereco do manifesto")
	_ok(_sons == ["clique"], "o clique tambem pede o som de clique")
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_DISPONIVEL,
			"o clique de download nao troca o estado da linha")
	# Versão com sufixo também é versão nova.
	_linha.aplicar_resposta(HTTPRequest.RESULT_SUCCESS, 200,
			'{"versao": "%s-beta", "download": "https://exemplo.invalid/beta.zip"}' % nova)
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_DISPONIVEL
			and _linha.versao_publicada() == nova + "-beta",
			"pre-release mais nova que a instalada tambem aparece como disponivel")
	# Falha depois de disponível não deixa o endereço velho no botão.
	_linha.aplicar_resposta(HTTPRequest.RESULT_CANT_CONNECT, 0, "")
	_ok(_linha.estado() == ATUALIZACOES.ESTADO_FALHA and _linha.endereco_de_download() == "",
			"falha depois de versao disponivel limpa o endereco de download")
	_ok(botao.text == ATUALIZACOES.TEXTO_BOTAO_BUSCAR,
			"depois da falha o botao volta a buscar atualizacoes")

	# O sinal de mudança de estado avisou, e os quatro estados de tela passaram por ele.
	_ok(_estados.has(ATUALIZACOES.ESTADO_CONSULTANDO), "o sinal de estado avisou consultando")
	_ok(_estados.has(ATUALIZACOES.ESTADO_ATUALIZADO), "o sinal de estado avisou atualizado")
	_ok(_estados.has(ATUALIZACOES.ESTADO_DISPONIVEL), "o sinal de estado avisou disponivel")
	_ok(_estados.has(ATUALIZACOES.ESTADO_FALHA), "o sinal de estado avisou falha")
	_ok(int(_estados[_estados.size() - 1]) == _linha.estado(),
			"o ultimo aviso de estado e o estado em que a linha esta")


# ------------------------------------------------------------------ o menu da partida


func _conferir_menu_da_partida() -> void:
	# A linha de atualização mora na abertura; o menu da partida tem de continuar com os mesmos
	# seis botões, nas mesmas posições e com os mesmos rótulos.
	var hud = HUD.new()
	hud.config = CFG.new()
	get_root().add_child(hud)
	hud.montar()
	hud.mostrar_menu(false)
	_ok(hud.menu_em_exibicao(), "o menu da partida esta em exibicao para a prova da contagem")
	_ok(hud.botoes_do_menu() == 6, "o menu da partida continua com 6 botoes, achou %d"
			% hud.botoes_do_menu())
	var menu: Array = hud.lista_do_menu()
	_ok(menu.size() == 6, "a lista do menu devolve os 6 botoes, veio %d" % menu.size())
	_ok(_textos(menu) == ITENS_DA_PARTIDA, "os seis rotulos do menu sao os de sempre")
	_ok(not _contem(_textos(menu), "atualiza"),
			"nenhum dos seis botoes do menu fala de atualizacao")
	_ok(not menu.has(_linha.botao()), "o botao da linha de atualizacao nao esta no menu da partida")
	var primeiro: Button = menu[0]
	_ok(_perto(primeiro.position.x, PRIMEIRO_ITEM.x) and _perto(primeiro.position.y, PRIMEIRO_ITEM.y),
			"o primeiro botao do menu fica em 608, 307.8, veio %s" % str(primeiro.position))
	_ok(_perto(primeiro.size.x, TAMANHO_DO_ITEM.x) and _perto(primeiro.size.y, TAMANHO_DO_ITEM.y),
			"o botao do menu mede 384 por 46.8, veio %s" % str(primeiro.size))
	var certos := 0
	var ultimo_y := 0.0
	for i in menu.size():
		var botao: Button = menu[i]
		var esperado_y := PRIMEIRO_ITEM.y + PASSO_DO_ITEM * float(i)
		if _perto(botao.position.x, PRIMEIRO_ITEM.x) and _perto(botao.position.y, esperado_y):
			certos += 1
		if i == menu.size() - 1:
			ultimo_y = botao.position.y
	_ok(certos == 6, "os seis botoes do menu seguem a coluna de 59.4 em 59.4, %d certos" % certos)
	_ok(_perto(ultimo_y, 604.8), "o sexto botao do menu fica em 604.8, veio %.1f" % ultimo_y)
	hud.free()


# ------------------------------------------------------------------ o gancho do main


func _conferir_gancho_do_main() -> void:
	var fonte := _ler_fonte("res://scripts/main.gd")
	var consulta := _ler_fonte("res://scripts/atualizacoes.gd")
	_ok(fonte.length() > 1000 and consulta.length() > 1000, "as duas fontes foram lidas")
	# O gancho vive dentro da montagem da abertura, entre ela e o fechamento.
	var inicio := fonte.find("func _montar_tela_de_titulo")
	var fim := fonte.find("func _abrir_download")
	var gancho := fonte.find("AtualizacoesScript.new()")
	_ok(inicio >= 0 and fim > inicio, "as funcoes da abertura e do download estao no main.gd")
	_ok(gancho > inicio and gancho < fim, "a linha e montada dentro da montagem da abertura")
	_ok(fonte.contains("const AtualizacoesScript := preload(\"res://scripts/atualizacoes.gd\")"),
			"o main.gd carrega o script de atualizacoes")
	_ok(fonte.contains("tela_de_titulo.add_child(_atualizacoes)"),
			"a linha entra como filha da tela de titulo")
	_ok(fonte.contains("_atualizacoes.montar(tela_de_titulo)"),
			"a linha e montada depois que a tela de titulo existe")
	_ok(fonte.contains("_atualizacoes.pedido_de_download.connect(_abrir_download)"),
			"o pedido de download da linha chega ao main")
	_ok(fonte.contains("_atualizacoes.pedido_som.connect(_som_pedido)"),
			"o som do clique da linha usa o som do projeto")
	_ok(fonte.contains("func _abrir_download(endereco: String) -> void"),
			"o main tem o tratador do download")
	_ok(fonte.contains("OS.shell_open("), "o download abre o endereco no navegador do sistema")
	_ok(fonte.contains("_atualizacoes = null"), "a referencia da linha e solta ao fechar a abertura")
	# A consulta é GET de um JSON, com tempo limite, e não escreve erro no console.
	_ok(consulta.contains("HTTPClient.METHOD_GET"), "a consulta pede GET ao manifesto")
	_ok(consulta.contains("HTTPRequest.new()"), "a consulta usa o HTTPRequest do proprio motor")
	_ok(consulta.contains("timeout = TEMPO_LIMITE"), "o pedido leva o tempo limite da constante")
	_ok(consulta.contains("JSON.new()") and not consulta.contains("JSON.parse_string("),
			"o manifesto e lido pelo JSON do motor, sem o parse que escreve erro no console")
	_ok(not consulta.contains("printerr") and not consulta.contains("push_error")
			and not consulta.contains("OS.alert"),
			"a consulta nao escreve erro no console quando falha sem internet")
	_ok(consulta.contains("aplicar_resposta("), "a resposta da rede passa por uma porta unica")


# ------------------------------------------------------------------ o texto das fontes


func _conferir_texto_das_fontes() -> void:
	var caminhos := ["res://scripts/atualizacoes.gd", "res://tools/teste_atualizacoes.gd"]
	for caminho in caminhos:
		var arquivo := FileAccess.open(caminho, FileAccess.READ)
		_ok(arquivo != null, "a fonte %s foi aberta para a prova de codificacao" % caminho)
		if arquivo == null:
			continue
		var primeiros := arquivo.get_buffer(3)
		var sem_bom := not (primeiros.size() == 3 and primeiros[0] == 0xEF
				and primeiros[1] == 0xBB and primeiros[2] == 0xBF)
		_ok(sem_bom, "a fonte %s esta em UTF-8 sem BOM" % caminho)
		var texto := _ler_fonte(caminho)
		_ok(texto.find(String.chr(0x2014)) < 0, "a fonte %s nao usa travessao" % caminho)
		_ok(texto.find(String.chr(0x2192)) < 0, "a fonte %s nao usa seta" % caminho)
		_ok(texto.find(String.chr(0x2026)) < 0, "a fonte %s nao usa reticencias de caractere" % caminho)


# ------------------------------------------------------------------ apoio


func _ok(condicao: bool, mensagem: String) -> void:
	provas += 1
	if condicao:
		return
	falhas += 1
	print("FALHOU: %s" % mensagem)


func _perto(a: float, b: float, tolerancia := 0.01) -> bool:
	return absf(a - b) <= tolerancia


func _compara(publicada: String, atual: String) -> int:
	return ATUALIZACOES.comparar_versoes(publicada, atual)


func _textos(lista: Array) -> Array:
	var saida: Array = []
	for item in lista:
		saida.append(String((item as Button).text))
	return saida


func _posicoes(lista: Array) -> Array:
	var saida: Array = []
	for item in lista:
		saida.append((item as Button).position)
	return saida


func _contem(textos: Array, trecho: String) -> bool:
	for texto in textos:
		if String(texto).to_lower().contains(trecho):
			return true
	return false


func _ao_mudar_estado(novo: int) -> void:
	_estados.append(novo)


func _ao_pedir_download(endereco: String) -> void:
	_ultimo_download = endereco


func _ao_ouvir_som(evento: String) -> void:
	_sons.append(evento)


func _ler_fonte(caminho: String) -> String:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return ""
	return arquivo.get_as_text()


func _escrever_arquivo(texto: String) -> void:
	var arquivo := FileAccess.open(ATUALIZACOES.ARQUIVO_DO_ENDERECO, FileAccess.WRITE)
	if arquivo == null:
		return
	arquivo.store_string(texto)
	arquivo.close()


func _remover_arquivo() -> void:
	if not FileAccess.file_exists(ATUALIZACOES.ARQUIVO_DO_ENDERECO):
		return
	var pasta := DirAccess.open("user://")
	if pasta != null:
		pasta.remove(ATUALIZACOES.ARQUIVO_DO_ENDERECO.get_file())


func _limpar_ambiente() -> void:
	OS.unset_environment(ATUALIZACOES.VARIAVEL_DO_ENDERECO)


func _restaurar_ambiente() -> void:
	if _tinha_ambiente:
		OS.set_environment(ATUALIZACOES.VARIAVEL_DO_ENDERECO, _ambiente_anterior)
	else:
		_limpar_ambiente()


func _restaurar_arquivo() -> void:
	if _tinha_arquivo:
		_escrever_arquivo(_arquivo_anterior)
	else:
		_remover_arquivo()


func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	var claro := maxf(la, lb)
	var escuro := minf(la, lb)
	return (claro + 0.05) / (escuro + 0.05)


func _luminancia(c: Color) -> float:
	# Fórmula WCAG 2.x sobre sRGB.
	var linear := []
	for v in [c.r, c.g, c.b]:
		var x := float(v)
		linear.append(x / 12.92 if x <= 0.03928 else pow((x + 0.055) / 1.055, 2.4))
	return 0.2126 * float(linear[0]) + 0.7152 * float(linear[1]) + 0.0722 * float(linear[2])
