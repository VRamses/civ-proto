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
# Gancho: uma chamada depois de hud.montar() (main.gd:_setup_hud) mais uma antes da
# captura, porque o cartao de diplomacia e as outras telas nascem sob demanda e nao existem
# no primeiro quadro. As duas chamadas sao idempotentes.
#
# Carga da fonte: por FontFile.data, lendo o .ttf do projeto, e nao por preload. O projeto
# tem os dois arquivos em assets/ui/fontes mas nunca os importou (nao existe .ttf.import),
# entao preload("res://...ttf") falha com "no resource loaders" e derrubaria o main.gd
# inteiro. Ler o arquivo em tempo de execucao nao depende do sistema de importacao e mede o
# mesmo: Inter 876.576 bytes, Source Serif 4 1.209.508 bytes, os dois com nome lido do
# proprio arquivo (Inter, Source Serif 4).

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
	if bytes.is_empty():
		push_error("tema: nao consegui ler a fonte " + caminho)
		return null
	var ff := FontFile.new()
	ff.data = bytes
	_cache[chave] = ff
	return ff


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


static func aplicar(raiz: Node) -> void:
	if raiz == null or raiz.get_tree() == null:
		return
	var corpo := _instancia(CAMINHO_CORPO, PESO_TEXTO)
	if corpo == null:
		return
	var tema := Theme.new()
	tema.default_font = corpo
	tema.default_font_size = T.TEXTO_CORPO
	# O tema na raiz cobre o que nascer depois: todo Control novo herda familia e corpo.
	raiz.get_tree().root.theme = tema
	_pintar(raiz)


static func _pintar(no: Node) -> void:
	var ctl := no as Control
	if ctl != null:
		if ctl is RichTextLabel:
			var rt := ctl as RichTextLabel
			var tamanho_rt: int = rt.get_theme_font_size("normal_font_size")
			rt.add_theme_font_override("normal_font", fonte_para(tamanho_rt))
			rt.add_theme_font_override("bold_font", _instancia(CAMINHO_CORPO, PESO_FORTE))
		else:
			var tamanho: int = ctl.get_theme_font_size("font_size")
			var fonte := fonte_para(tamanho)
			if fonte != null:
				ctl.add_theme_font_override("font", fonte)
	for filho in no.get_children():
		_pintar(filho)
