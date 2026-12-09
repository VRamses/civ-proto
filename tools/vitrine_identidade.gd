extends SceneTree
# Vitrine da identidade dos líderes: uma tela de 1600 por 900 com os oito povos e os dezesseis
# líderes em duas fileiras de oito, retrato de 104, nome do povo, título, hex da cor e o
# contraste medido. Salva build/identidade.png e prova, no mesmo processo, o que o documento
# afirma.
#
# Uso: Godot_v4.7.2-stable_win64_console.exe --path <pasta do CivProto> --script res://tools/vitrine_identidade.gd
# Sai com código 0 quando as provas passam, 1 quando alguma falha e 2 quando a raiz, o dado ou a
# gravação falham. Não faz parte do jogo.
#
# O diretório de trabalho não decide nada: a raiz do projeto sai de res://, que é a pasta
# carregada pelo --path, e os dois arquivos abaixo viram caminho absoluto com
# ProjectSettings.globalize_path. Se build/ faltar, ela é criada antes da gravação, porque a
# pasta é gerada (.gitignore:6) e num checkout limpo não existe.
#
# A conta de contraste é a mesma do _contraste de tools/teste_acessibilidade.gd e da WCAG 2.x:
# luminância relativa com canal linearizado e razão (claro + 0.05) / (escuro + 0.05). O fundo
# medido é o cartão do jogo, #242A31, que é o próprio fundo desta tela: o que aparece na
# imagem é exatamente o que foi medido. O cartão tem alfa 0.96 no tokens.gd e é composto sobre
# um fundo mais escuro, então a cor composta fica um pouco mais escura que #242A31 e o número
# medido aqui é o piso, não o teto.
#
# A imagem é capturada de um SubViewport de 1600 por 900, e não da janela, para o arquivo ter
# sempre o mesmo tamanho mesmo com escala de DPI do Windows.

# Caminhos relativos à raiz do projeto, resolvidos uma vez em _resolver_caminhos().
const DADOS := "data/sim/lideres.json"
const IMAGEM := "build/identidade.png"
const LARGURA := 1600
const ALTURA := 900
const CARTAO := Color(0.141, 0.165, 0.192)
const CONTRASTE_TEXTO := 4.5
const CONTRASTE_MARCA := 3.0
const MATIZ_MINIMO := 20.0
const SALTO_MINIMO := 12.0
const LIDERES := 16
const COLUNAS := 8
# A largura da célula de um povo. A classe Tela repete o 192 porque não enxerga as constantes do
# script de fora; a prova do nome mais largo mede contra este número, então os dois têm de bater.
const COLUNA := 192.0
# O retrato que a célula desenha. A classe Tela repete o número porque não enxerga as constantes
# do script de fora; as duas cópias têm de bater, e a prova do crânio mede neste tamanho.
const RETRATO_NA_CELULA := 104.0
const CAMPOS_IDENTIDADE := ["cor", "papel_cor", "emblema", "adorno", "silhueta"]
const PAPEIS := ["texto", "marca"]
const EMBLEMA := preload("res://scripts/ui/emblema.gd")
const RETRATO := preload("res://scripts/ui/retrato.gd")

var lideres: Array = []
var itens: Array = []
var chaves := {}
var provas := 0
var falhas := 0
# Resolvidos uma vez, em caminho absoluto, para o resto do script não depender de como um
# caminho relativo seria interpretado.
var raiz := ""
var caminho_dos_dados := ""
var caminho_da_imagem := ""


func _initialize() -> void:
	if not _resolver_caminhos():
		return
	_carregar()
	if lideres.size() != LIDERES:
		print("ERRO: esperava ", LIDERES, " lideres em ", caminho_dos_dados, " e achei ",
			lideres.size())
		quit(2)
		return
	_agrupar_por_povo()
	_medir()
	_provas()
	_capturar()


# A raiz do projeto vem do motor, não do diretório de trabalho: res:// já foi resolvido no
# carregamento, então rodar o Godot de outra pasta muda o --path e não muda este resultado.
# Devolve false e sai com 2 quando a raiz não existe, que é o caso de um --path errado.
func _resolver_caminhos() -> bool:
	raiz = ProjectSettings.globalize_path("res://")
	if not DirAccess.dir_exists_absolute(raiz):
		print("ERRO: a raiz do projeto nao existe: ", raiz)
		quit(2)
		return false
	caminho_dos_dados = raiz.path_join(DADOS)
	caminho_da_imagem = raiz.path_join(IMAGEM)
	return true


# ------------------------------------------------------------------ dados e medidas

func _carregar() -> void:
	var arquivo := FileAccess.open(caminho_dos_dados, FileAccess.READ)
	if arquivo == null:
		return
	var bruto = JSON.parse_string(arquivo.get_as_text())
	arquivo.close()
	if typeof(bruto) != TYPE_ARRAY:
		return
	for item in bruto:
		if typeof(item) == TYPE_DICTIONARY:
			lideres.append(item)


# As duas fileiras de oito: os dois líderes de um povo caem na mesma coluna, um em cima do
# outro. A chave põe a vez do líder dentro do povo na frente e o posto do povo atrás, então a
# fileira de cima são os primeiros líderes dos oito povos e a de baixo são os segundos. A ordem
# das colunas é a primeira aparição do povo no arquivo, para a tela seguir o dado e não uma
# ordem inventada aqui.
func _agrupar_por_povo() -> void:
	var postos := {}
	var vistos := {}
	for lider in lideres:
		var povo := str(lider.get("povo", ""))
		if not postos.has(povo):
			postos[povo] = postos.size()
		var vez := int(vistos.get(povo, 0))
		vistos[povo] = vez + 1
		chaves[str(lider.get("id", ""))] = vez * COLUNAS + int(postos[povo])
	lideres.sort_custom(_ordem_do_povo)


func _ordem_do_povo(a: Dictionary, b: Dictionary) -> bool:
	var ka: int = chaves.get(str(a.get("id", "")), 999)
	var kb: int = chaves.get(str(b.get("id", "")), 999)
	if ka != kb:
		return ka < kb
	return str(a.get("id", "")) < str(b.get("id", ""))


func _medir() -> void:
	for lider in lideres:
		var cor := Color(str(lider.get("cor", "#FFFFFF")))
		var papel := str(lider.get("papel_cor", ""))
		itens.append({
			"id": str(lider.get("id", "")),
			"nome": str(lider.get("nome", "")),
			"povo": str(lider.get("povo", "")),
			"titulo": str(lider.get("titulo", "")),
			"cor": cor,
			"papel": papel,
			"contraste": contraste(cor, CARTAO),
			"contraste_medalhao": contraste(cor, fundo_do_medalhao(cor)),
			"matiz": matiz(cor),
			"luz": luz(cor),
			"emblema": str(lider.get("emblema", "")),
			"adorno": str(lider.get("adorno", "")),
			"silhueta": str(lider.get("silhueta", "")),
		})
	_tabela()


func _tabela() -> void:
	print("vitrine da identidade: ", caminho_dos_dados)
	print("%-20s %-14s %-16s %-8s %-6s %-9s %-10s %-6s %-18s %-12s %s" % ["id", "povo",
		"nome", "cor", "papel", "contraste", "medalhao", "matiz", "emblema", "silhueta", "adorno"])
	for item in itens:
		print("%-20s %-14s %-16s %-8s %-6s %8.2f:1 %8.2f:1 %6.1f %-18s %-12s %s" % [item["id"],
			item["povo"], item["nome"], "#" + (item["cor"] as Color).to_html(false).to_upper(),
			item["papel"], item["contraste"], item["contraste_medalhao"], item["matiz"],
			item["emblema"], item["silhueta"], item["adorno"]])


# ------------------------------------------------------------------ provas

func _provas() -> void:
	_ok(lideres.size() == LIDERES, "sao %d lideres" % LIDERES)

	var sem_campo := 0
	for lider in lideres:
		for campo in CAMPOS_IDENTIDADE:
			if not lider.has(campo) or str(lider[campo]) == "":
				sem_campo += 1
	_ok(sem_campo == 0, "nenhum campo de identidade faltando (cor, papel_cor, emblema, adorno, silhueta)")

	# O nome do povo é o texto mais largo que não quebra na célula, então ele é o que decide se
	# a coluna transborda. A medida usa a fonte que a tela desenha, no tamanho em que ela
	# desenha, e o limite é a coluna menos 16 px de respiro, 8 de cada lado.
	var fonte := ThemeDB.fallback_font
	var maior_nome := 0.0
	var nome_longo := ""
	for item in itens:
		var largura := fonte.get_string_size(str(item["nome"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		if largura > maior_nome:
			maior_nome = largura
			nome_longo = str(item["nome"])
	_ok(maior_nome <= COLUNA - 16.0,
		"o nome mais largo e %s com %.1f px, e cabe nos %.0f px da celula"
		% [nome_longo, maior_nome, COLUNA - 16.0])

	var cores := {}
	var papeis_ok := true
	for item in itens:
		cores[(item["cor"] as Color).to_html(false)] = true
		if not PAPEIS.has(item["papel"]):
			papeis_ok = false
	_ok(cores.size() == LIDERES, "as %d cores sao unicas" % LIDERES)
	_ok(papeis_ok, "todo papel_cor declarado esta no vocabulario (texto, marca)")

	var emblemas := {}
	var emblemas_ok := true
	for item in itens:
		emblemas[item["emblema"]] = true
		if not EMBLEMA.validar(str(item["emblema"])):
			emblemas_ok = false
	_ok(emblemas.size() == EMBLEMA.FORMAS.size(),
		"as %d formas de emblema aparecem no conjunto" % EMBLEMA.FORMAS.size())
	_ok(emblemas_ok, "todo emblema esta no vocabulario fechado de scripts/ui/emblema.gd")

	var adornos := {}
	var adornos_ok := true
	for item in itens:
		adornos[item["adorno"]] = true
		if not RETRATO.validar_adorno(str(item["adorno"])):
			adornos_ok = false
	_ok(adornos.size() == RETRATO.ADORNOS.size(),
		"os %d adornos de cabeca aparecem no conjunto" % RETRATO.ADORNOS.size())
	_ok(adornos_ok, "todo adorno esta no vocabulario fechado de scripts/ui/retrato.gd")

	# A silhueta não é decoração: é o campo que muda a forma do povo. Duas provas, uma de
	# dado e uma de desenho. A de dado confere o vocabulário fechado e a presença das oito
	# formas; a de desenho compara o contorno da cabeça que o retrato realmente traça, em
	# pixels, para a variação não ficar só no JSON.
	var silhuetas := {}
	var silhuetas_ok := true
	for item in itens:
		silhuetas[item["silhueta"]] = true
		if not RETRATO.validar_silhueta(str(item["silhueta"])):
			silhuetas_ok = false
	_ok(silhuetas.size() == RETRATO.SILHUETAS.size(),
		"as %d silhuetas de busto aparecem no conjunto" % RETRATO.SILHUETAS.size())
	_ok(silhuetas_ok, "toda silhueta esta no vocabulario fechado de scripts/ui/retrato.gd")

	# A exclusividade mudou de lugar: são 8 formas para 16 líderes, então a repetição entre
	# povos é inevitável e permitida. O que não pode repetir é a forma dentro do povo: os dois
	# líderes da mesma nação precisam se distinguir por emblema, adorno e silhueta, os três
	# campos que o retrato desenha. A prova também confere que o par cai na mesma coluna, uma
	# fileira em cima da outra, porque é assim que a tela foi desenhada.
	var grupos := {}
	for i in itens.size():
		var povo := str(itens[i]["povo"])
		if not grupos.has(povo):
			grupos[povo] = []
		grupos[povo].append(i)
	_ok(grupos.size() == COLUNAS, "%d povos, um por coluna" % COLUNAS)
	var povo_ok := true
	var coluna_ok := true
	var pares := 0
	for chave_povo in grupos.keys():
		var indices: Array = grupos[chave_povo]
		if indices.size() != 2:
			povo_ok = false
		for campo in ["emblema", "adorno", "silhueta"]:
			var vistos := {}
			for i in indices:
				var valor := str(itens[i][campo])
				if vistos.has(valor):
					povo_ok = false
				vistos[valor] = true
		if indices.size() == 2:
			pares += 1
			if indices[0] % COLUNAS != indices[1] % COLUNAS or indices[0] / COLUNAS == indices[1] / COLUNAS:
				coluna_ok = false
	_ok(povo_ok,
		"cada povo tem 2 lideres e nenhum repete emblema, adorno ou silhueta dentro do povo")
	_ok(coluna_ok, "os %d pares caem na mesma coluna, um na fileira de cima e um na de baixo" % pares)

	# As medidas de desenho comparam as 8 silhuetas, não os 16 itens: os dois líderes de um
	# povo nunca repetem a silhueta, mas povos diferentes repetem, e comparar o mesmo desenho
	# consigo mesmo daria zero e derrubaria as contas de separação.
	var unicas := []
	for chave in silhuetas.keys():
		unicas.append(str(chave))
	unicas.sort()

	var contornos := []
	for silhueta in unicas:
		contornos.append(RETRATO.contorno_da_cabeca(Vector2.ZERO, RETRATO_NA_CELULA,
			RETRATO.perfil(str(silhueta))))

	# Primeira medida: o crânio. Duas silhuetas quaisquer têm de diferir também na cabeça,
	# senão só o ombro muda e o rosto continua sendo o mesmo manequim. A conta é feita no
	# tamanho em que a célula desenha, para o número ser o da imagem e não o de um tamanho
	# de projeto que ninguém vê.
	var separacao_cabeca := 999.0
	var par_cabeca := ""
	for i in unicas.size():
		for j in range(i + 1, unicas.size()):
			var a: PackedVector2Array = contornos[i]
			var b: PackedVector2Array = contornos[j]
			var maior := 0.0
			for k in mini(a.size(), b.size()):
				maior = maxf(maior, a[k].distance_to(b[k]))
			if maior < separacao_cabeca:
				separacao_cabeca = maior
				par_cabeca = str(unicas[i]) + "/" + str(unicas[j])
	_ok(separacao_cabeca >= 1.5,
		"par de cranios mais parecido: %s a %.1f px de diferenca no retrato de %.0f"
		% [par_cabeca, separacao_cabeca, RETRATO_NA_CELULA])

	# Segunda medida: quantas das onze medidas da silhueta mudam entre duas formas. Um par
	# pode ter o cranio parecido, mas nao pode ter cranio, ombro, gola, pescoco, cabelo e
	# barba todos parecidos ao mesmo tempo: quatro medidas diferentes ja mudam a mancha.
	var menos_medidas := 99
	var par_silhueta := ""
	for i in unicas.size():
		for j in range(i + 1, unicas.size()):
			var n := medidas_diferentes(RETRATO.perfil(str(unicas[i])),
				RETRATO.perfil(str(unicas[j])))
			if n < menos_medidas:
				menos_medidas = n
				par_silhueta = str(unicas[i]) + "/" + str(unicas[j])
	_ok(menos_medidas >= 4,
		"par de silhuetas mais parecido: %s difere em %d das 11 medidas" % [par_silhueta,
			menos_medidas])

	# Terceira medida: a faixa que as oito cobrem, em pixels do retrato que a celula desenha.
	# Se todos os ombros tivessem a mesma largura, cada par poderia diferir em outras medidas e
	# o povo ainda pareceria o mesmo boneco. A faixa e o que garante a variedade do conjunto.
	var ombros := []
	var golas := []
	var cabelos := []
	for silhueta in unicas:
		var p: Dictionary = RETRATO.perfil(str(silhueta))
		ombros.append(float(p["ombro"]))
		golas.append(float(p["gola_y"]))
		cabelos.append(float(p["cabelo"]))
	var faixa_ombro: float = (float(ombros.max()) - float(ombros.min())) * RETRATO_NA_CELULA
	var faixa_gola: float = (float(golas.max()) - float(golas.min())) * RETRATO_NA_CELULA
	var faixa_cabelo: float = float(cabelos.max()) - float(cabelos.min())
	_ok(faixa_ombro >= 12.0,
		"a largura do ombro cobre %.1f px entre o povo mais estreito e o mais largo, no retrato de %.0f"
		% [faixa_ombro, RETRATO_NA_CELULA])
	_ok(faixa_gola >= 5.0, "a altura da gola cobre %.1f px no retrato de %.0f"
		% [faixa_gola, RETRATO_NA_CELULA])
	_ok(faixa_cabelo >= 0.60, "a massa de cabelo cobre uma faixa de %.2f" % faixa_cabelo)

	# O busto precisa de massa contra a placa, senão o ombro desaparece no fundo. A placa é a
	# cor do povo a 12 por cento sobre o cartão; a roupa é a cor cheia. O piso é 3:1, o mesmo
	# de marca gráfica, medido no pior par: general_de_ferro, a cor de Roma.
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

	# Separação de matiz: o validador recusa duas cores a menos de 20 graus de matiz E menos
	# de 12 de L* ao mesmo tempo. Com 16 cores a menor distância cai para 4 graus, então a
	# prova não pode ser "todo par tem 20 graus": é a mesma conta do validador, par a par.
	var menor := 360.0
	var par_menor := ""
	var salto_menor := 0.0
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
				par_menor = str(itens[i]["id"]) + "/" + str(itens[j]["id"])
				salto_menor = absf(float(itens[i]["luz"]) - float(itens[j]["luz"]))
	_ok(menor >= MATIZ_MINIMO or salto_menor >= SALTO_MINIMO,
		"par de matizes mais proximo: %s a %.2f graus, com %.2f de L*" % [par_menor, menor,
			salto_menor])

	# A regra vale para todo par, não só para o mais próximo: a segunda passada conta quantos
	# caem abaixo do piso de matiz e exige L* separado em todos eles.
	var vizinhos := 0
	var pior_salto := 999.0
	var par_pior := ""
	var graus_pior := 0.0
	for i in itens.size():
		for j in range(i + 1, itens.size()):
			var a: float = itens[i]["matiz"]
			var b: float = itens[j]["matiz"]
			if a < 0.0 or b < 0.0:
				continue
			var d := absf(a - b)
			d = minf(d, 360.0 - d)
			if d >= MATIZ_MINIMO:
				continue
			vizinhos += 1
			var salto := absf(float(itens[i]["luz"]) - float(itens[j]["luz"]))
			if salto < pior_salto:
				pior_salto = salto
				par_pior = str(itens[i]["id"]) + "/" + str(itens[j]["id"])
				graus_pior = d
	_ok(vizinhos > 0, "%d pares ficam abaixo de %.0f graus de matiz" % [vizinhos, MATIZ_MINIMO])
	_ok(pior_salto >= SALTO_MINIMO,
		"o par de matiz vizinho mais fraco: %s a %.2f graus e %.2f de L* (piso %.0f)"
		% [par_pior, graus_pior, pior_salto, SALTO_MINIMO])

	var titulos := {}
	for item in itens:
		titulos[item["titulo"]] = true
	_ok(titulos.size() == LIDERES, "os %d titulos sao distintos" % LIDERES)
	_ok(pior >= CONTRASTE_MARCA, "o pior contraste da paleta e %.2f:1" % pior)

	print("provas: %d | falhas: %d" % [provas, falhas])


# Quantas das onze medidas da silhueta diferem entre duas formas. O limiar de cada uma é o
# menor passo que já muda o desenho: 0,01 na escala do cranio é 1 px no retrato de 104, 0,004
# no queixo é 0,4 px, e assim por diante.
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


# L* do CIELAB, a mesma conta de tools/validar.gd: a regra de matiz vizinho exige 12 de
# diferença de luminosidade percebida, e não de razão de contraste.
static func luz(c: Color) -> float:
	var y := luminancia(c)
	if y > 0.008856:
		return 116.0 * pow(y, 1.0 / 3.0) - 16.0
	return 903.3 * y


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
	# A pasta da saída é criada antes de gravar: build/ é gerada (.gitignore:6) e num checkout
	# limpo não existe. Sem isso o save_png falhava e o processo ainda saía com 0.
	DirAccess.make_dir_recursive_absolute(caminho_da_imagem.get_base_dir())
	var erro := imagem.save_png(caminho_da_imagem)
	print("vitrine: ", caminho_da_imagem, " erro=", erro, " tamanho=", imagem.get_width(), "x",
		imagem.get_height())
	if erro != OK:
		print("ERRO: nao consegui gravar a vitrine em ", caminho_da_imagem)
		quit(2)
		return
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
	const COLUNAS := 8
	# O retrato da célula. Tem de ser o mesmo RETRATO_NA_CELULA do topo do arquivo, que é o
	# tamanho em que a prova do crânio mede.
	const RETRATO_NA_CELULA := 104.0
	const LINHA_TOPO := 112.0
	const LINHA_ALTURA := 240.0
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
		_texto_direita(size.x - MARGEM, 56.0,
			"8 povos, 16 líderes, 16 cores, 8 emblemas, 8 adornos, 8 silhuetas", FONTE_CORPO, FRACO)
		_texto_direita(size.x - MARGEM, 84.0, "fundo medido: #242A31, o mesmo do cartão do jogo",
			FONTE_CORPO, FRACO)
		draw_line(Vector2(MARGEM, 102.0), Vector2(size.x - MARGEM, 102.0), BORDA, 1.0)
		draw_line(Vector2(MARGEM, BLOCOS_Y), Vector2(size.x - MARGEM, BLOCOS_Y), BORDA, 1.0)


	# ---------------------------------------------------------------- as oito colunas

	# Duas fileiras de oito. Cada coluna é um povo, com o primeiro líder em cima e o segundo
	# embaixo, na mesma coluna. A célula tem 192 de largura por 240 de altura, e o retrato de
	# 104 fica centralizado nela com 6 px de respiro no topo.
	func _colunas() -> void:
		for i in itens.size():
			var item: Dictionary = itens[i]
			var coluna := i % COLUNAS
			var linha := i / COLUNAS
			var x0 := MARGEM + float(coluna) * COLUNA
			var xc := x0 + COLUNA * 0.5
			var topo := LINHA_TOPO + float(linha) * LINHA_ALTURA
			var cor: Color = item["cor"]
			var papel := str(item["papel"])
			if coluna > 0:
				draw_line(Vector2(x0, 110.0), Vector2(x0, 600.0), BORDA, 1.0)
			RETRATO.desenhar(self, Vector2(x0 + (COLUNA - RETRATO_NA_CELULA) * 0.5, topo + 6.0),
				RETRATO_NA_CELULA, cor, str(item["adorno"]), str(item["emblema"]),
				str(item["silhueta"]), str(item.get("id", "")))
			_texto_centro(xc, topo + 130.0, str(item["nome"]), FONTE_POVO, TEXTO)
			var linhas := _quebrar(str(item["titulo"]), FONTE_NOTA, COLUNA - 20.0)
			for k in linhas.size():
				_texto_centro(xc, topo + 148.0 + float(k) * 15.0, linhas[k],
					FONTE_NOTA, TEXTO_SECUNDARIO)
			# A cor só vira tinta quando o papel declarado permite: marca sem contraste de
			# texto aparece como amostra chapada, e o hex fica na tinta neutra.
			var hex := "#" + cor.to_html(false).to_upper()
			var tinta := cor if papel == "texto" else TEXTO_SECUNDARIO
			var largura := fonte.get_string_size(hex, HORIZONTAL_ALIGNMENT_LEFT, -1,
				FONTE_CORPO).x
			var total := 14.0 + 6.0 + largura
			var cx := xc - total * 0.5
			draw_rect(Rect2(Vector2(cx, topo + 184.0), Vector2(14.0, 14.0)), cor)
			_texto(cx + 20.0, topo + 196.0, hex, FONTE_CORPO, tinta)
			var rotulo := "como texto" if papel == "texto" else "como marca"
			_texto_centro(xc, topo + 212.0,
				"%.2f:1 %s" % [float(item["contraste"]), rotulo], FONTE_NOTA, FRACO)
			_texto_centro(xc, topo + 228.0,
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
		_texto(MARGEM, 812.0, "o 104 px é o de cada célula, acima", FONTE_NOTA, FRACO)

		# Prova de silhueta: o mesmo desenho numa tinta só, sem placa, sem emblema, sem cor e
		# sem adorno. Se o povo só se distingue pela cor, pelo emblema ou pelo chapéu, aqui as
		# oito manchas ficam iguais.
		_texto(320.0, 630.0, "SILHUETAS, MESMA FORMA SEM COR, PLACA E ADORNO", FONTE_NOTA, FRACO)
		var silhuetas_unicas := _unicos("silhueta")
		for i in silhuetas_unicas.size():
			var silhueta := str(silhuetas_unicas[i])
			var coluna := i % 4
			var linha := i / 4
			var x := 320.0 + float(coluna) * 136.0
			var y := 648.0 + float(linha) * 100.0
			draw_rect(Rect2(Vector2(x, y), Vector2(68.0, 68.0)), CLARO)
			RETRATO.so_silhueta(self, Vector2(x, y), 68.0, TINTA, "", silhueta)
			_texto_centro(x + 34.0, y + 80.0, silhueta, FONTE_NOTA, TEXTO_SECUNDARIO)

		# O vocabulário aparece uma vez cada, e não uma vez por líder: são oito formas para
		# dezesseis líderes, então repetir aqui só empurraria o bloco para fora da imagem.
		_texto(900.0, 630.0, "VOCABULÁRIO DE EMBLEMAS", FONTE_NOTA, FRACO)
		var emblemas_unicos := _unicos("emblema")
		for i in emblemas_unicos.size():
			var coluna := i % 2
			var linha := i / 2
			var x := 900.0 + float(coluna) * 340.0
			var y := 648.0 + float(linha) * 52.0
			EMBLEMA.desenhar(self, str(emblemas_unicos[i]), Vector2(x + 12.0, y + 12.0),
				12.0, TEXTO_SECUNDARIO)
			_texto(x + 34.0, y + 17.0, str(emblemas_unicos[i]), FONTE_NOTA, TEXTO_SECUNDARIO)

		var rodape := "provas: %d | falhas: %d" % [provas, falhas]
		_texto(MARGEM, 866.0, rodape, FONTE_NOTA, TEXTO_SECUNDARIO)
		_texto_direita(size.x - MARGEM, 866.0,
			"contraste medido contra #242A31 pela fórmula da WCAG 2.x", FONTE_NOTA, FRACO)


	# Uma vez cada valor de um campo, em ordem, para os blocos de vocabulário não repetirem o
	# que o dado repete de propósito.
	func _unicos(campo: String) -> Array:
		var vistos := {}
		for item in itens:
			vistos[str(item[campo])] = true
		var lista := []
		for chave in vistos.keys():
			lista.append(str(chave))
		lista.sort()
		return lista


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
