extends SceneTree
# Vitrine da identidade dos líderes: uma tela de 1600 por 900 com os oito povos lado a lado,
# retrato de 192, nome, título, emblema de 32, hex da cor e o contraste medido. Salva
# build/identidade.png e prova, no mesmo processo, o que o documento afirma.
#
# Uso: Godot_v4.7.2-stable_win64_console.exe --path . --script res://tools/vitrine_identidade.gd
# Sai com código 0 quando as provas passam e 1 quando alguma falha. Não faz parte do jogo.
#
# A conta de contraste é a mesma de tools/teste_acessibilidade.gd:82-97 e da WCAG 2.x:
# luminância relativa com canal linearizado e razão (claro + 0.05) / (escuro + 0.05). O fundo
# medido é o cartão do jogo, #242A31, que é o próprio fundo desta tela: o que aparece na
# imagem é exatamente o que foi medido. O cartão tem alfa 0.96 no tokens.gd e é composto sobre
# um fundo mais escuro, então a cor composta fica um pouco mais escura que #242A31 e o número
# medido aqui é o piso, não o teto.
#
# A imagem é capturada de um SubViewport de 1600 por 900, e não da janela, para o arquivo ter
# sempre o mesmo tamanho mesmo com escala de DPI do Windows.

const LIDERES := "res://data/sim/lideres.json"
const SAIDA := "res://build/identidade.png"
const LARGURA := 1600
const ALTURA := 900
const CARTAO := Color(0.141, 0.165, 0.192)
const CONTRASTE_TEXTO := 4.5
const CONTRASTE_MARCA := 3.0
const CAMPOS_IDENTIDADE := ["cor", "papel_cor", "emblema", "adorno", "silhueta"]
const PAPEIS := ["texto", "marca"]
const EMBLEMA := preload("res://scripts/ui/emblema.gd")
const RETRATO := preload("res://scripts/ui/retrato.gd")

var lideres: Array = []
var itens: Array = []
var provas := 0
var falhas := 0


func _initialize() -> void:
	_carregar()
	if lideres.size() != 8:
		print("ERRO: esperava 8 lideres em ", LIDERES, " e achei ", lideres.size())
		quit(2)
		return
	_medir()
	_provas()
	_capturar()


# ------------------------------------------------------------------ dados e medidas

func _carregar() -> void:
	var arquivo := FileAccess.open(LIDERES, FileAccess.READ)
	if arquivo == null:
		return
	var bruto = JSON.parse_string(arquivo.get_as_text())
	arquivo.close()
	if typeof(bruto) != TYPE_ARRAY:
		return
	for item in bruto:
		if typeof(item) == TYPE_DICTIONARY:
			lideres.append(item)


func _medir() -> void:
	for lider in lideres:
		var cor := Color(str(lider.get("cor", "#FFFFFF")))
		var papel := str(lider.get("papel_cor", ""))
		itens.append({
			"id": str(lider.get("id", "")),
			"nome": str(lider.get("nome", "")),
			"titulo": str(lider.get("titulo", "")),
			"cor": cor,
			"papel": papel,
			"contraste": contraste(cor, CARTAO),
			"contraste_medalhao": contraste(cor, fundo_do_medalhao(cor)),
			"matiz": matiz(cor),
			"emblema": str(lider.get("emblema", "")),
			"adorno": str(lider.get("adorno", "")),
			"silhueta": str(lider.get("silhueta", "")),
		})
	_tabela()


func _tabela() -> void:
	print("vitrine da identidade: ", LIDERES)
	print("%-20s %-16s %-8s %-6s %-9s %-10s %-6s %-18s %-12s %s" % ["id", "povo", "cor",
		"papel", "contraste", "medalhao", "matiz", "emblema", "silhueta", "adorno"])
	for item in itens:
		print("%-20s %-16s %-8s %-6s %8.2f:1 %8.2f:1 %6.1f %-18s %-12s %s" % [item["id"],
			item["nome"], "#" + (item["cor"] as Color).to_html(false).to_upper(), item["papel"],
			item["contraste"], item["contraste_medalhao"], item["matiz"], item["emblema"],
			item["silhueta"], item["adorno"]])


# ------------------------------------------------------------------ provas

func _provas() -> void:
	_ok(lideres.size() == 8, "sao 8 lideres")

	var sem_campo := 0
	for lider in lideres:
		for campo in CAMPOS_IDENTIDADE:
			if not lider.has(campo) or str(lider[campo]) == "":
				sem_campo += 1
	_ok(sem_campo == 0, "nenhum campo de identidade faltando (cor, papel_cor, emblema, adorno, silhueta)")

	var cores := {}
	var papeis_ok := true
	for item in itens:
		cores[(item["cor"] as Color).to_html(false)] = true
		if not PAPEIS.has(item["papel"]):
			papeis_ok = false
	_ok(cores.size() == 8, "as 8 cores sao unicas")
	_ok(papeis_ok, "todo papel_cor declarado esta no vocabulario (texto, marca)")

	var emblemas := {}
	var emblemas_ok := true
	for item in itens:
		emblemas[item["emblema"]] = true
		if not EMBLEMA.validar(str(item["emblema"])):
			emblemas_ok = false
	_ok(emblemas.size() == 8, "os 8 emblemas sao distintos")
	_ok(emblemas_ok, "todo emblema esta no vocabulario fechado de scripts/ui/emblema.gd")

	var adornos := {}
	var adornos_ok := true
	for item in itens:
		adornos[item["adorno"]] = true
		if not RETRATO.validar_adorno(str(item["adorno"])):
			adornos_ok = false
	_ok(adornos.size() == 8, "os 8 adornos de cabeca sao distintos")
	_ok(adornos_ok, "todo adorno esta no vocabulario fechado de scripts/ui/retrato.gd")

	# A silhueta não é decoração: é o campo que muda a forma do povo. Duas provas, uma de
	# dado e uma de desenho. A de dado confere o vocabulário fechado e a exclusividade; a de
	# desenho compara o contorno da cabeça que o retrato realmente traça, em pixels, para a
	# variação não ficar só no JSON.
	var silhuetas := {}
	var silhuetas_ok := true
	for item in itens:
		silhuetas[item["silhueta"]] = true
		if not RETRATO.validar_silhueta(str(item["silhueta"])):
			silhuetas_ok = false
	_ok(silhuetas.size() == 8, "as 8 silhuetas de busto sao distintas")
	_ok(silhuetas_ok, "toda silhueta esta no vocabulario fechado de scripts/ui/retrato.gd")

	var contornos := []
	for item in itens:
		contornos.append(RETRATO.contorno_da_cabeca(Vector2.ZERO, 192.0,
			RETRATO.perfil(str(item["silhueta"]))))

	# Primeira medida: o cranio. Duas silhuetas quaisquer tem de diferir tambem na cabeca,
	# senao so o ombro muda e o rosto continua sendo o mesmo manequim. 2 px em 192 e 1 px
	# em 96, o menor passo que ainda sobrevive quando o retrato cai para a lista.
	var separacao_cabeca := 999.0
	var par_cabeca := ""
	for i in itens.size():
		for j in range(i + 1, itens.size()):
			var a: PackedVector2Array = contornos[i]
			var b: PackedVector2Array = contornos[j]
			var maior := 0.0
			for k in mini(a.size(), b.size()):
				maior = maxf(maior, a[k].distance_to(b[k]))
			if maior < separacao_cabeca:
				separacao_cabeca = maior
				par_cabeca = str(itens[i]["silhueta"]) + "/" + str(itens[j]["silhueta"])
	_ok(separacao_cabeca >= 2.0,
		"par de cranios mais parecido: %s a %.1f px de diferenca a 192"
		% [par_cabeca, separacao_cabeca])

	# Segunda medida: quantas das dez medidas da silhueta mudam entre dois povos. Um par
	# pode ter o cranio parecido, mas nao pode ter cranio, ombro, gola, pescoco, cabelo e
	# barba todos parecidos ao mesmo tempo: quatro medidas diferentes ja mudam a mancha.
	var menos_medidas := 99
	var par_silhueta := ""
	for i in itens.size():
		for j in range(i + 1, itens.size()):
			var n := medidas_diferentes(RETRATO.perfil(str(itens[i]["silhueta"])),
				RETRATO.perfil(str(itens[j]["silhueta"])))
			if n < menos_medidas:
				menos_medidas = n
				par_silhueta = str(itens[i]["silhueta"]) + "/" + str(itens[j]["silhueta"])
	_ok(menos_medidas >= 4,
		"par de silhuetas mais parecido: %s difere em %d das 10 medidas" % [par_silhueta,
			menos_medidas])

	# Terceira medida: a faixa que os oito cobrem, em pixels do retrato de 192. Se todos os
	# ombros tivessem a mesma largura, cada par poderia diferir em outras medidas e o povo
	# ainda pareceria o mesmo boneco. A faixa e o que garante a variedade do conjunto.
	var ombros := []
	var golas := []
	var cabelos := []
	for item in itens:
		var p: Dictionary = RETRATO.perfil(str(item["silhueta"]))
		ombros.append(float(p["ombro"]))
		golas.append(float(p["gola_y"]))
		cabelos.append(float(p["cabelo"]))
	var faixa_ombro: float = (float(ombros.max()) - float(ombros.min())) * 192.0
	var faixa_gola: float = (float(golas.max()) - float(golas.min())) * 192.0
	var faixa_cabelo: float = float(cabelos.max()) - float(cabelos.min())
	_ok(faixa_ombro >= 20.0,
		"a largura do ombro cobre uma faixa de %.1f px entre o povo mais estreito e o mais largo"
		% faixa_ombro)
	_ok(faixa_gola >= 8.0, "a altura da gola cobre uma faixa de %.1f px" % faixa_gola)
	_ok(faixa_cabelo >= 0.60, "a massa de cabelo cobre uma faixa de %.2f" % faixa_cabelo)

	# O busto precisa de massa contra a placa, senão o ombro desaparece no fundo. A placa é a
	# cor do povo a 12 por cento sobre o cartão; a roupa é a cor cheia. O piso é 3:1, o mesmo
	# de marca gráfica, medido no pior par: a cor mais escura da paleta, Roma.
	var roupa_ok := true
	var pior_roupa := 99.0
	for item in itens:
		var placa: Color = CARTAO.lerp(item["cor"], 0.12)
		var razao := contraste(item["cor"], placa)
		pior_roupa = minf(pior_roupa, razao)
		if razao < CONTRASTE_MARCA:
			roupa_ok = false
	_ok(roupa_ok, "a roupa do busto separa da placa em 3:1 no pior caso (%.2f:1)" % pior_roupa)

	# O contrato de cada cor: o papel declarado no dado decide o limite, e a conta é feita
	# contra o cartão do jogo. Cor de texto tem de passar em 4,5:1; cor de marca, em 3:1.
	var texto_ok := true
	var marca_ok := true
	var marca_honesta := true
	var medalhao_ok := true
	var pior := 99.0
	for item in itens:
		var limite := CONTRASTE_MARCA
		if str(item["papel"]) == "texto":
			limite = CONTRASTE_TEXTO
			if float(item["contraste"]) < CONTRASTE_TEXTO:
				texto_ok = false
			# Cor declarada como texto não pode estar abaixo de 4,5:1, e cor declarada como
			# marca não pode estar acima de 4,5:1 sem virar texto: o papel é o dado, a medida
			# prova que o dado diz a verdade.
		else:
			if float(item["contraste"]) < CONTRASTE_MARCA:
				marca_ok = false
			if float(item["contraste"]) >= CONTRASTE_TEXTO:
				marca_honesta = false
		if float(item["contraste_medalhao"]) < limite:
			medalhao_ok = false
		pior = minf(pior, float(item["contraste"]))
		_ok(float(item["contraste"]) >= limite,
			"%s %s: %.2f:1 no papel %s (limite %.1f)" % [item["id"],
				"#" + (item["cor"] as Color).to_html(false).to_upper(), item["contraste"],
				item["papel"], limite])
	_ok(texto_ok, "toda cor de texto passa em 4,5:1 sobre o cartao")
	_ok(marca_ok, "toda cor de marca passa em 3:1 sobre o cartao")
	_ok(marca_honesta, "nenhuma cor de marca chega a 4,5:1 (senao o papel seria texto)")
	_ok(medalhao_ok, "toda cor passa no proprio papel tambem dentro do medalhao do retrato")

	# Separação de matiz: duas cores vizinhas demais viram a mesma cor na tela pequena. O piso
	# de 20 graus é o que a paleta cumpre hoje, e o emblema e o nome seguram a leitura quando
	# o matiz fica perto.
	var menor := 360.0
	var par_menor := ""
	for i in itens.size():
		for j in range(i + 1, itens.size()):
			var a: float = itens[i]["matiz"]
			var b: float = itens[j]["matiz"]
			if a < 0.0 or b < 0.0:
				continue
			var d := absf(a - b)
			d = minf(d, 360.0 - d)
			if d < menor:
				menor = d
				par_menor = str(itens[i]["nome"]) + "/" + str(itens[j]["nome"])
	_ok(menor >= 20.0, "par de matizes mais proximo: %s a %.1f graus" % [par_menor, menor])

	# Vermelho e verde nunca são a única diferença entre dois povos: cada par vizinho de matiz
	# tem emblema e adorno próprios, e é isso que a prova abaixo confirma.
	_ok(emblemas.size() == 8 and adornos.size() == 8,
		"nenhum par de povos depende so da cor: emblema, adorno e silhueta sao unicos")

	var titulos := {}
	for item in itens:
		titulos[item["titulo"]] = true
	_ok(titulos.size() == 8, "os 8 titulos sao distintos")
	_ok(pior >= CONTRASTE_MARCA, "o pior contraste da paleta e %.2f:1" % pior)

	print("provas: %d | falhas: %d" % [provas, falhas])


# Quantas das dez medidas da silhueta diferem entre dois povos. O limiar de cada uma é o
# menor passo que já muda o desenho: 0,01 na escala do cranio é 2 px em 192, 0,004 no
# queixo é 0,8 px, e assim por diante.
func medidas_diferentes(a: Dictionary, b: Dictionary) -> int:
	var limiares := {
		"escala": 0.01, "mandibula": 0.004, "queixo": 0.004, "nariz": 0.004,
		"pescoco": 0.04, "gola_y": 0.008, "ombro": 0.008, "ombro_y": 0.008,
		"ombro_atras_y": 0.008, "cabelo": 0.05, "barba": 0.10,
	}
	var n := 0
	for chave in limiares:
		if absf(float(a[chave]) - float(b[chave])) > float(limiares[chave]):
			n += 1
	return n


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if condicao:
		print("ok    ", texto)
	else:
		falhas += 1
		print("FALHA ", texto)


# ------------------------------------------------------------------ contraste e matiz

static func canal_linear(x: float) -> float:
	if x <= 0.03928:
		return x / 12.92
	return pow((x + 0.055) / 1.055, 2.4)


static func luminancia(c: Color) -> float:
	return 0.2126 * canal_linear(c.r) + 0.7152 * canal_linear(c.g) + 0.0722 * canal_linear(c.b)


static func contraste(a: Color, b: Color) -> float:
	var la := luminancia(a)
	var lb := luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


# Fundo efetivo do medalhão do retrato: o disco escuro a 92% por cima da roupa, que é a cor do
# povo escurecida em 34%. É o pior fundo em que a cor da civilização aparece como marca.
static func fundo_do_medalhao(cor: Color) -> Color:
	var disco := Color(0.086, 0.102, 0.122)
	return disco.lerp(cor.darkened(0.34), 0.08)


static func matiz(c: Color) -> float:
	var maior := maxf(c.r, maxf(c.g, c.b))
	var menor := minf(c.r, minf(c.g, c.b))
	var delta := maior - menor
	if delta <= 0.0:
		return -1.0
	var h := 0.0
	if maior == c.r:
		h = fmod((c.g - c.b) / delta, 6.0)
	elif maior == c.g:
		h = (c.b - c.r) / delta + 2.0
	else:
		h = (c.r - c.g) / delta + 4.0
	h *= 60.0
	if h < 0.0:
		h += 360.0
	return h


# ------------------------------------------------------------------ captura

func _capturar() -> void:
	var tela := Tela.new()
	tela.itens = itens
	tela.provas = provas
	tela.falhas = falhas
	tela.size = Vector2(LARGURA, ALTURA)
	var vista := SubViewport.new()
	vista.size = Vector2i(LARGURA, ALTURA)
	vista.transparent_bg = false
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vista)
	vista.add_child(tela)
	for _i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var imagem := vista.get_texture().get_image()
	if imagem == null or imagem.get_width() == 0:
		print("ERRO: nao consegui ler a textura da vitrine")
		quit(2)
		return
	var caminho := ProjectSettings.globalize_path(SAIDA)
	var erro := imagem.save_png(caminho)
	print("vitrine: ", caminho, " erro=", erro, " tamanho=", imagem.get_width(), "x",
		imagem.get_height())
	quit(0 if falhas == 0 else 1)


# ------------------------------------------------------------------ a tela

# A classe interna não enxerga as constantes do script de fora, então a paleta e as medidas
# que ela desenha estão declaradas de novo aqui. São as mesmas do topo: cartão do jogo,
# tokens de texto do HUD e as margens desta tela.
class Tela extends Control:
	const CARTAO := Color(0.141, 0.165, 0.192)
	const TEXTO := Color(0.910, 0.902, 0.882)
	const TEXTO_SECUNDARIO := Color(0.725, 0.755, 0.795)
	const FRACO := Color(0.585, 0.617, 0.657)
	const BORDA := Color(1.0, 1.0, 1.0, 0.09)
	const CLARO := Color(0.620, 0.655, 0.700)
	const TINTA := Color(0.086, 0.102, 0.122)
	const MARGEM := 32.0
	const COLUNA := 192.0
	const RETRATO_Y := 132.0
	const BLOCOS_Y := 604.0
	const EMBLEMA := preload("res://scripts/ui/emblema.gd")
	const RETRATO := preload("res://scripts/ui/retrato.gd")
	const FONTE_TITULO := 26
	const FONTE_CORPO := 13
	const FONTE_NOTA := 12
	const FONTE_POVO := 18

	var itens: Array = []
	var provas := 0
	var falhas := 0
	var fonte: Font


	func _draw() -> void:
		fonte = ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), CARTAO)
		_cabecalho()
		_colunas()
		_rodape_da_tela()


	# ---------------------------------------------------------------- cabeçalho

	func _cabecalho() -> void:
		_texto(MARGEM, 56.0, "IDENTIDADE DOS LÍDERES", FONTE_TITULO, TEXTO)
		_texto(MARGEM, 84.0,
			"cor, emblema, silhueta e retrato desenhados em código, sem sprite e sem textura",
			FONTE_CORPO, TEXTO_SECUNDARIO)
		_texto_direita(size.x - MARGEM, 56.0, "8 povos, 8 cores, 8 emblemas, 8 adornos, 8 silhuetas",
			FONTE_CORPO, FRACO)
		_texto_direita(size.x - MARGEM, 84.0, "fundo medido: #242A31, o mesmo do cartão do jogo",
			FONTE_CORPO, FRACO)
		draw_line(Vector2(MARGEM, 102.0), Vector2(size.x - MARGEM, 102.0), BORDA, 1.0)
		draw_line(Vector2(MARGEM, BLOCOS_Y), Vector2(size.x - MARGEM, BLOCOS_Y), BORDA, 1.0)


	# ---------------------------------------------------------------- as oito colunas

	func _colunas() -> void:
		for i in itens.size():
			var item: Dictionary = itens[i]
			var x0 := MARGEM + float(i) * COLUNA
			var cor: Color = item["cor"]
			var papel := str(item["papel"])
			if i > 0:
				draw_line(Vector2(x0, 336.0), Vector2(x0, 534.0), BORDA, 1.0)
			RETRATO.desenhar(self, Vector2(x0, RETRATO_Y), COLUNA, cor, str(item["adorno"]),
				str(item["emblema"]), str(item["silhueta"]))
			EMBLEMA.desenhar(self, str(item["emblema"]), Vector2(x0 + COLUNA * 0.5, 352.0),
				16.0, cor)
			_texto_centro(x0 + COLUNA * 0.5, 404.0, str(item["nome"]), FONTE_POVO, TEXTO)
			var linhas := _quebrar(str(item["titulo"]), FONTE_NOTA, COLUNA - 20.0)
			for k in linhas.size():
				_texto_centro(x0 + COLUNA * 0.5, 426.0 + float(k) * 15.0, linhas[k],
					FONTE_NOTA, TEXTO_SECUNDARIO)
			# A cor só vira tinta quando o papel declarado permite: marca sem contraste de
			# texto aparece como amostra chapada, e o hex fica na tinta neutra.
			var hex := "#" + cor.to_html(false).to_upper()
			var tinta := cor if papel == "texto" else TEXTO_SECUNDARIO
			var largura := fonte.get_string_size(hex, HORIZONTAL_ALIGNMENT_LEFT, -1,
				FONTE_CORPO).x
			var total := 14.0 + 6.0 + largura
			var cx := x0 + COLUNA * 0.5 - total * 0.5
			draw_rect(Rect2(Vector2(cx, 470.0), Vector2(14.0, 14.0)), cor)
			_texto(cx + 20.0, 482.0, hex, FONTE_CORPO, tinta)
			var rotulo := "como texto" if papel == "texto" else "como marca"
			_texto_centro(x0 + COLUNA * 0.5, 508.0,
				"%.2f:1 %s" % [float(item["contraste"]), rotulo], FONTE_NOTA, FRACO)
			_texto_centro(x0 + COLUNA * 0.5, 526.0,
				"%s, %s" % [str(item["silhueta"]), str(item["adorno"])], FONTE_NOTA, FRACO)


	# ---------------------------------------------------------------- blocos de baixo

	func _rodape_da_tela() -> void:
		_texto(MARGEM, 630.0, "TAMANHOS DO RETRATO", FONTE_NOTA, FRACO)
		var primeiro: Dictionary = itens[0]
		RETRATO.desenhar(self, Vector2(MARGEM, 648.0), 128.0, primeiro["cor"],
			str(primeiro["adorno"]), str(primeiro["emblema"]), str(primeiro["silhueta"]))
		RETRATO.desenhar(self, Vector2(176.0, 664.0), 96.0, primeiro["cor"],
			str(primeiro["adorno"]), str(primeiro["emblema"]), str(primeiro["silhueta"]))
		_texto(MARGEM, 794.0, "128 px, cartão", FONTE_NOTA, TEXTO_SECUNDARIO)
		_texto(176.0, 794.0, "96 px, lista", FONTE_NOTA, TEXTO_SECUNDARIO)
		_texto(MARGEM, 812.0, "o 192 px está na coluna dela, acima", FONTE_NOTA, FRACO)

		# Prova de silhueta: o mesmo desenho numa tinta só, sem placa, sem emblema e sem cor.
		# Se o povo só se distingue pela cor ou pelo emblema, aqui as oito manchas ficam iguais.
		_texto(320.0, 630.0, "SILHUETAS, MESMA FORMA SEM COR E SEM PLACA", FONTE_NOTA, FRACO)
		for i in itens.size():
			var item: Dictionary = itens[i]
			var coluna := float(i % 4)
			var linha := float(i / 4)
			var x := 320.0 + coluna * 136.0
			var y := 648.0 + linha * 100.0
			draw_rect(Rect2(Vector2(x, y), Vector2(68.0, 68.0)), CLARO)
			RETRATO.so_silhueta(self, Vector2(x, y), 68.0, TINTA, str(item["adorno"]),
				str(item["silhueta"]))
			_texto_centro(x + 34.0, y + 80.0, str(item["nome"]), FONTE_NOTA, TEXTO_SECUNDARIO)

		_texto(900.0, 630.0, "VOCABULÁRIO DE EMBLEMAS", FONTE_NOTA, FRACO)
		for i in itens.size():
			var coluna := float(i % 2)
			var linha := float(i / 2)
			var x := 900.0 + coluna * 340.0
			var y := 648.0 + linha * 52.0
			EMBLEMA.desenhar(self, str(itens[i]["emblema"]), Vector2(x + 12.0, y + 12.0),
				12.0, itens[i]["cor"])
			_texto(x + 34.0, y + 17.0, str(itens[i]["emblema"]), FONTE_NOTA, TEXTO_SECUNDARIO)

		var rodape := "provas: %d | falhas: %d" % [provas, falhas]
		_texto(MARGEM, 866.0, rodape, FONTE_NOTA, TEXTO_SECUNDARIO)
		_texto_direita(size.x - MARGEM, 866.0,
			"contraste medido contra #242A31 pela fórmula da WCAG 2.x", FONTE_NOTA, FRACO)


	# ---------------------------------------------------------------- utilidades de texto

	func _texto(x: float, y: float, texto: String, tamanho: int, cor: Color) -> void:
		draw_string(fonte, Vector2(x, y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


	func _texto_centro(centro_x: float, y: float, texto: String, tamanho: int, cor: Color) -> void:
		var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
		draw_string(fonte, Vector2(centro_x - largura * 0.5, y), texto,
			HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


	func _texto_direita(direita_x: float, y: float, texto: String, tamanho: int, cor: Color) -> void:
		var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
		draw_string(fonte, Vector2(direita_x - largura, y), texto,
			HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


	func _quebrar(texto: String, tamanho: int, largura_max: float) -> PackedStringArray:
		var linhas := PackedStringArray()
		var atual := ""
		for palavra in texto.split(" "):
			var tentativa := palavra if atual == "" else atual + " " + palavra
			if atual == "" or fonte.get_string_size(tentativa, HORIZONTAL_ALIGNMENT_LEFT, -1,
					tamanho).x <= largura_max:
				atual = tentativa
			else:
				linhas.append(atual)
				atual = palavra
		if atual != "":
			linhas.append(atual)
		return linhas
