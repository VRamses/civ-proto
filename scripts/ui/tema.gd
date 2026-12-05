extends RefCounted

# Tema tipografico do HUD, por direcao de linguagem visual.
#
# O HUD cria rotulo com _rotulo(texto, tamanho, cor) (hud.gd:3722-3728), que define so
# font_size e font_color: nunca escolhe familia. Isso e uma sorte, porque deixa a familia
# inteira num lugar so. O que ele nao deixa e escolher a familia por papel sem olhar o
# tamanho de cada rotulo, e o tamanho e a unica pista de papel que o HUD tem.
#
# Duas familias, as duas com licenca OFL e ja no projeto:
#   Inter            texto de interface, eixo wght 400/500/600
#   Source Serif 4   titulo, so na direcao B (PAPEL)
#
# A familia nao muda o desenho da tela: ela muda a voz. Inter 400 em corpo de 13 px e a voz
# de instrumento; Source Serif 4 num titulo de 23 px e a voz de documento. E por isso que a
# direcao B, que e a de papel, e a unica com serifa: nas outras duas a serifa brigaria com a
# promessa de bancada e de painel.
#
# Gancho: quatro chamadas em scripts/main.gd, todas idempotentes:
#   main.gd:389   depois de montar a tela de titulo, no _montar_tela_de_titulo
#   main.gd:452   depois de montar o cartao de pausa, no _abrir_pausa
#   main.gd:1253  no fim do _setup_hud, depois de hud.montar() e salvamentos.montar()
#   main.gd:3267  no _frame_for_shot e main.gd:3291 no _frame_do_titulo, antes de fotografar
# As telas que nascem sob demanda (diplomacia, tecnologia, menu, salvamentos) nao existem no
# primeiro quadro, e e por isso que a chamada da captura vem depois de todas elas abrirem.
#
# Carga da fonte: por FontFile.data, lendo os bytes do .ttf, e nao por preload. A fonte
# variavel precisa dos bytes para montar cada peso pelo eixo wght, e o caminho cru tambem
# mede o arquivo: Inter 876.576 bytes, Source Serif 4 1.209.508 bytes, os dois com nome lido
# do proprio arquivo (Inter, Source Serif 4). No .exe o .ttf cru so viaja com o
# include_filter do export_presets.cfg; sem ele o FileAccess volta vazio e a carga cai no
# recurso importado, que e a mesma familia, em vez de cair na fonte padrao do motor.

const T := preload("res://scripts/ui/tokens.gd")

const CAMINHO_CORPO := "res://assets/ui/fontes/Inter-Variable.ttf"
const CAMINHO_SERIFA := "res://assets/ui/fontes/SourceSerif4-Variable.ttf"

# Pesos do eixo wght. A escala e a do proprio arquivo variavel: pedir 600 nao troca de
# arquivo, so muda a instancia. O eixo medido no arquivo vai de 100 a 900 com default 400.
const PESO_TEXTO := 400
const PESO_MEDIO := 500
const PESO_FORTE := 600
const PESO_DO_TITULO_SERIFA := 600

static var _cache: Dictionary = {}

# O Theme da raiz e um so, criado na primeira chamada. Sem isso, aplicar duas vezes trocaria o
# tema da raiz por outra instancia igual e a segunda aplicacao deixaria de ser um no-op.
static var _tema: Theme = null


static var _direcao := ""

static func direcao() -> String:
	# O marcador vive no proprio tokens.gd, escrito pelo gerador. Se o arquivo for o
	# original (sem marcador), a direcao e A e o tema nao quebra.
	# get_script_constant_map() nao e estatica, entao a leitura passa por uma instancia.
	if _direcao == "":
		# get_script_constant_map e metodo do Script, nao da instancia nem estatico.
		var s := T as Script
		var mapa: Dictionary = s.get_script_constant_map()
		_direcao = String(mapa.get("DIRECAO", "A"))
	return _direcao


static func _base(caminho: String) -> Font:
	var chave := "base|" + caminho
	if _cache.has(chave):
		return _cache[chave]
	var bytes := FileAccess.get_file_as_bytes(caminho)
	if not bytes.is_empty():
		var ff := FontFile.new()
		ff.data = bytes
		_cache[chave] = ff
		return ff
	# No .exe exportado o .ttf bruto nao esta no pacote quando ele so aparece pelo .import:
	# o caminho original volta vazio e a fonte fica em res://.godot/imported/*.fontdata.
	# Carregar o recurso importado entrega a mesma familia, em vez de cair na fonte padrao
	# do motor sem ninguem ver o painel mudar de letra.
	var importada := load(caminho)
	if importada is Font:
		_cache[chave] = importada
		return importada
	push_error("tema: nao consegui ler a fonte " + caminho)
	return null


static func _instancia(caminho: String, peso: int) -> Font:
	var chave := "%s|%d" % [caminho, peso]
	if _cache.has(chave):
		return _cache[chave]
	var base := _base(caminho)
	if base == null:
		return null
	var v := FontVariation.new()
	v.base_font = base
	v.variation_opentype = {"wght": peso}
	_cache[chave] = v
	return v


static func fonte_para(tamanho: int) -> Font:
	# Titulo na direcao de papel: serifa. Nas outras, a mesma sans com mais peso, que e o
	# que separa titulo de corpo quando so ha uma familia.
	if direcao() == "B" and tamanho >= T.TEXTO_TITULO:
		return _instancia(CAMINHO_SERIFA, PESO_DO_TITULO_SERIFA)
	if tamanho >= T.TEXTO_TITULO:
		return _instancia(CAMINHO_CORPO, PESO_FORTE)
	if tamanho >= T.TEXTO_DESTAQUE:
		return _instancia(CAMINHO_CORPO, PESO_MEDIO)
	return _instancia(CAMINHO_CORPO, PESO_TEXTO)


static func fonte_de_grupo() -> Font:
	# Cabecalho de grupo da lista de producao, que e o H1 do painel da cidade. Inter 600 com
	# 1 px de espaco entre letras: o nome do item logo abaixo e 15 px em 500, entao o titulo
	# do bloco nao vence por tamanho, vence por peso e por espaco. Sem isso ele era 11 px em
	# tinta fraca, e o dono leu o bloco "UNIDADES" como legenda do item que vinha depois.
	if _cache.has("grupo"):
		return _cache["grupo"]
	var base := _instancia(CAMINHO_CORPO, PESO_FORTE)
	if base == null:
		return null
	var v := FontVariation.new()
	v.base_font = base
	v.spacing_glyph = 1
	_cache["grupo"] = v
	return v


static func aplicar(raiz: Node) -> void:
	if raiz == null or raiz.get_tree() == null:
		return
	var corpo := _instancia(CAMINHO_CORPO, PESO_TEXTO)
	if corpo == null:
		return
	if _tema == null:
		_tema = Theme.new()
		_tema.default_font = corpo
		_tema.default_font_size = T.TEXTO_CORPO
	# O tema na raiz cobre o que nascer depois: todo Control novo herda familia e corpo.
	var arvore := raiz.get_tree()
	if arvore.root.theme != _tema:
		arvore.root.theme = _tema
	_pintar(raiz)


static func _trocar(ctl: Control, item: StringName, fonte: Font) -> void:
	# Sobrescrever com a mesma fonte muda a arvore de tema e suja o Control: a segunda
	# aplicacao tem que sair daqui sem tocar em nada.
	if fonte == null:
		return
	if ctl.has_theme_font_override(item) and ctl.get_theme_font(item) == fonte:
		return
	ctl.add_theme_font_override(item, fonte)


static func _pintar(no: Node) -> void:
	var ctl := no as Control
	if ctl != null:
		if ctl is RichTextLabel:
			var rt := ctl as RichTextLabel
			var tamanho_rt: int = rt.get_theme_font_size("normal_font_size")
			_trocar(rt, "normal_font", fonte_para(tamanho_rt))
			_trocar(rt, "bold_font", _instancia(CAMINHO_CORPO, PESO_FORTE))
		else:
			var tamanho: int = ctl.get_theme_font_size("font_size")
			# Papel "grupo" e o unico rotulo com fonte propria: peso forte e espaco entre
			# letras nao saem do tamanho, e por isso nao passam por fonte_para().
			if String(ctl.get_meta("papel", "")) == "grupo":
				_trocar(ctl, "font", fonte_de_grupo())
			else:
				_trocar(ctl, "font", fonte_para(tamanho))
	for filho in no.get_children():
		_pintar(filho)
