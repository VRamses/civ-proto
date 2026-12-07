extends SceneTree

# Validador de dados do CivProto. Contrato C1.
# Uso: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/validar.gd
# Sai com codigo 0 quando passa e 1 quando encontra erro.

const ESQUEMA := "res://data/schema/v2.json"
# A ordem das eras nao vem do esquema: o esquema so enumera os nomes. Quem confere se um
# `requer` aponta para era posterior usa esta lista, entao era nova entra aqui e nao so no
# enum da faixa de custo.
const ERAS := ["antiga", "classica", "medieval", "renascentista", "industrial", "moderna", "contemporanea", "futuro"]

# Identidade dos lideres e dos povos (cor, papel, emblema, adorno, silhueta). As listas fechadas
# vem dos proprios desenhadores, para nao existir uma segunda copia do vocabulario aqui.
const EMBLEMA := preload("res://scripts/ui/emblema.gd")
const RETRATO := preload("res://scripts/ui/retrato.gd")
const PAPEIS_DE_COR := ["texto", "marca"]
const FUNDO_DO_CARTAO := Color(0.141, 0.165, 0.192)
const FUNDO_DO_MEDALHAO := Color(0.086, 0.102, 0.122)
const CONTRASTE_TEXTO := 4.5
const CONTRASTE_GRAFICO := 3.0
const MATIZ_MINIMO := 20.0
var identidade_injetada := false

var erros: Array = []
var avisos: Array = []
var regras: Dictionary = {}
var listas: Dictionary = {}
var ids: Dictionary = {}

func _initialize() -> void:
	var bruto = _ler(ESQUEMA)
	if typeof(bruto) != TYPE_DICTIONARY:
		print("ERRO: nao consegui ler o esquema em ", ESQUEMA)
		quit(1)
		return
	regras = bruto.get("entidades", {})
	_injetar_identidade()
	_carregar()
	for nome in listas.keys():
		_conferir_campos(nome)
	_conferir_identidade()
	_conferir_defesa()
	_conferir_referencias()
	_conferir_grafo()
	_relatorio()
	quit(1 if erros.size() > 0 else 0)

func _ler(caminho: String):
	if not FileAccess.file_exists(caminho):
		return null
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return null
	var texto := arquivo.get_as_text()
	arquivo.close()
	return JSON.parse_string(texto)

func _carregar() -> void:
	for nome in regras.keys():
		var regra: Dictionary = regras[nome]
		var caminho := str(regra.get("arquivo", ""))
		var dados = _ler(caminho)
		if dados == null:
			avisos.append("%s: sem arquivo em %s" % [nome, caminho])
			continue
		if typeof(dados) != TYPE_ARRAY:
			erros.append("%s: a raiz do arquivo precisa ser uma lista" % nome)
			continue
		listas[nome] = dados
		var mapa := {}
		for i in dados.size():
			var item = dados[i]
			if typeof(item) != TYPE_DICTIONARY:
				erros.append("%s[%d]: o item precisa ser um objeto" % [nome, i])
				continue
			var ident := str(item.get("id", ""))
			if ident == "":
				erros.append("%s[%d]: sem id" % [nome, i])
			elif mapa.has(ident):
				erros.append("%s: id repetido \"%s\"" % [nome, ident])
			else:
				mapa[ident] = true
		ids[nome] = mapa


# Enquanto data/schema/v2.json nao declarar os campos de identidade, o validador injeta as
# regras na memoria. Sem isso o esquema trata cor, papel_cor, emblema, adorno e silhueta como
# campo desconhecido: o dado novo entra no jogo sem conferencia nenhuma e ainda polui o relatorio.
# O povo repete as tres regras de cor e emblema, mas nao tem adorno nem silhueta: quem desenha o
# busto e o lider, e o povo e a nacao.
func _injetar_identidade() -> void:
	_injetar_identidade_em("lider", {
		"adorno": {"obrigatorio": true, "tipo": "texto", "enum": RETRATO.ADORNOS},
		"silhueta": {"obrigatorio": true, "tipo": "texto", "enum": RETRATO.SILHUETAS.keys()},
	})
	_injetar_identidade_em("povo", {})

func _injetar_identidade_em(nome: String, extras: Dictionary) -> void:
	if not regras.has(nome):
		return
	var regra: Dictionary = regras[nome]
	var campos: Dictionary = regra.get("campos", {})
	if campos.has("cor") and campos.has("emblema"):
		return
	campos["cor"] = {"obrigatorio": true, "tipo": "texto", "padrao": "^#[0-9A-F]{6}$"}
	campos["papel_cor"] = {"obrigatorio": true, "tipo": "texto", "enum": PAPEIS_DE_COR}
	campos["emblema"] = {"obrigatorio": true, "tipo": "texto", "enum": EMBLEMA.FORMAS}
	for campo in extras:
		campos[campo] = extras[campo]
	regra["campos"] = campos
	regras[nome] = regra
	identidade_injetada = true

func _conferir_campos(nome: String) -> void:
	var campos: Dictionary = regras[nome].get("campos", {})
	var dados: Array = listas[nome]
	for i in dados.size():
		var item: Dictionary = dados[i]
		var ident := str(item.get("id", "?"))
		for campo in item.keys():
			if not campos.has(campo):
				avisos.append("%s %s: campo desconhecido \"%s\"" % [nome, str(ident), str(campo)])
		for campo in campos.keys():
			var regra: Dictionary = campos[campo]
			if not item.has(campo):
				if bool(regra.get("obrigatorio", false)):
					erros.append("%s %s: falta o campo %s" % [nome, str(ident), str(campo)])
				continue
			_conferir_valor(nome, str(ident), str(campo), item[campo], regra, item)

func _conferir_valor(nome: String, ident: String, campo: String, valor, regra: Dictionary, item: Dictionary) -> void:
	var tipo := str(regra.get("tipo", "texto"))
	if not _tipo_ok(valor, tipo):
		erros.append("%s %s: campo %s com tipo errado" % [nome, ident, campo])
		return
	if tipo == "texto":
		if regra.has("padrao"):
			var re := RegEx.new()
			if re.compile(str(regra["padrao"])) != OK or re.search(str(valor)) == null:
				erros.append("%s %s: campo %s fora do padrao" % [nome, ident, campo])
		if regra.has("enum"):
			var lista: Array = regra["enum"]
			if not lista.has(valor):
				erros.append("%s %s: campo %s com valor \"%s\" fora da lista" % [nome, ident, campo, str(valor)])
		if regra.has("min") and str(valor).length() < int(regra["min"]):
			erros.append("%s %s: campo %s mais curto que %d" % [nome, ident, campo, int(regra["min"])])
		if regra.has("max") and str(valor).length() > int(regra["max"]):
			erros.append("%s %s: campo %s mais longo que %d" % [nome, ident, campo, int(regra["max"])])
	elif tipo == "inteiro":
		var n := float(valor)
		if absf(n - roundf(n)) > 0.0001:
			erros.append("%s %s: campo %s precisa ser inteiro" % [nome, ident, campo])
			return
		if regra.has("min") and n < float(regra["min"]):
			erros.append("%s %s: campo %s abaixo de %d" % [nome, ident, campo, int(regra["min"])])
		if regra.has("max") and n > float(regra["max"]):
			erros.append("%s %s: campo %s acima de %d" % [nome, ident, campo, int(regra["max"])])
		if regra.has("faixa_por"):
			var chave := str(item.get(str(regra["faixa_por"]), ""))
			var faixas: Dictionary = regra.get("faixas", {})
			if not faixas.has(chave):
				erros.append("%s %s: campo %s sem faixa para \"%s\"" % [nome, ident, campo, chave])
			else:
				var faixa: Array = faixas[chave]
				var topo: float = float(faixa[1])
				if regra.has("teto_peca_unica") and bool(item.get("peca_unica", false)):
					topo = float(regra["teto_peca_unica"])
				if n < float(faixa[0]) or n > topo:
					erros.append("%s %s: campo %s com %d fora da faixa %d..%d da era %s" % [nome, ident, campo, int(n), int(faixa[0]), int(topo), chave])
	elif tipo == "lista_texto":
		var lista: Array = valor
		if regra.has("max_itens") and lista.size() > int(regra["max_itens"]):
			erros.append("%s %s: campo %s com %d itens, maximo %d" % [nome, ident, campo, lista.size(), int(regra["max_itens"])])
		var vistos := {}
		for v in lista:
			if vistos.has(v):
				erros.append("%s %s: campo %s repete \"%s\"" % [nome, ident, campo, str(v)])
			vistos[v] = true
	elif tipo == "mapa_inteiro":
		var mapa: Dictionary = valor
		var chaves: Array = regra.get("chaves", [])
		for chave in chaves:
			if not mapa.has(chave):
				erros.append("%s %s: campo %s sem a chave %s" % [nome, ident, campo, str(chave)])
				continue
			var n := float(mapa[chave])
			if absf(n - roundf(n)) > 0.0001:
				erros.append("%s %s: %s.%s precisa ser inteiro" % [nome, ident, campo, str(chave)])
			elif regra.has("min") and n < float(regra["min"]):
				erros.append("%s %s: %s.%s abaixo de %d" % [nome, ident, campo, str(chave), int(regra["min"])])
			elif regra.has("max") and n > float(regra["max"]):
				erros.append("%s %s: %s.%s acima de %d" % [nome, ident, campo, str(chave), int(regra["max"])])
		for chave in mapa.keys():
			if not chaves.has(chave):
				avisos.append("%s %s: %s com chave extra \"%s\"" % [nome, ident, campo, str(chave)])

func _tipo_ok(valor, tipo: String) -> bool:
	match tipo:
		"texto":
			return typeof(valor) == TYPE_STRING
		"inteiro":
			return typeof(valor) == TYPE_FLOAT or typeof(valor) == TYPE_INT
		"lista_texto":
			if typeof(valor) != TYPE_ARRAY:
				return false
			for v in valor:
				if typeof(v) != TYPE_STRING:
					return false
			return true
		"mapa_inteiro":
			if typeof(valor) != TYPE_DICTIONARY:
				return false
			for k in valor.keys():
				var v = valor[k]
				if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
					return false
			return true
		"logico":
			return typeof(valor) == TYPE_BOOL
	return false

func _conferir_referencias() -> void:
	for nome in listas.keys():
		var campos: Dictionary = regras[nome].get("campos", {})
		for campo in campos.keys():
			var regra: Dictionary = campos[campo]
			if not regra.has("ref"):
				continue
			var alvos: Array = []
			var alvo = regra["ref"]
			if typeof(alvo) == TYPE_STRING:
				alvos = [alvo]
			elif typeof(alvo) == TYPE_ARRAY:
				alvos = alvo
			for item in listas[nome]:
				# O contrato referencia id em lista (requer, desbloqueia) e em texto único
				# (requer_tecnologia), então um valor de texto vira lista de um item só.
				var valores = item.get(campo, null)
				if valores == null:
					continue
				if typeof(valores) == TYPE_STRING:
					valores = [valores]
				if typeof(valores) != TYPE_ARRAY:
					continue
				for v in valores:
					var achou := false
					for nome_alvo in alvos:
						if ids.has(nome_alvo) and ids[nome_alvo].has(str(v)):
							achou = true
					if not achou:
						erros.append("%s %s: %s aponta para \"%s\", que nao existe" % [nome, str(item.get("id", "?")), campo, str(v)])

func _conferir_grafo() -> void:
	for nome in listas.keys():
		var checagens: Array = regras[nome].get("checagens", [])
		if checagens.has("sem_ciclo_em_requer"):
			_conferir_ciclo(nome)
		if checagens.has("era_nao_regride"):
			_conferir_era(nome)

func _conferir_ciclo(nome: String) -> void:
	var pendente := {}
	for item in listas[nome]:
		var reqs := []
		for r in item.get("requer", []):
			if ids[nome].has(str(r)):
				reqs.append(str(r))
		pendente[str(item.get("id", ""))] = reqs
	var mudou := true
	while mudou:
		mudou = false
		for chave in pendente.keys():
			var livre := true
			for r in pendente[chave]:
				if pendente.has(r):
					livre = false
			if livre:
				pendente.erase(chave)
				mudou = true
	if pendente.size() > 0:
		erros.append("%s: ciclo em requer, sobram %s" % [nome, str(pendente.keys())])

# A defesa e a manutencao sao o que a fase 11 tirou do codigo e pos no dado. O esquema ja
# confere presenca e faixa; aqui ficam as duas contas de que o jogo depende, porque era o
# numero escrito a mao em scripts/sim/jogo.gd antes de o campo existir.
func _conferir_defesa() -> void:
	if not listas.has("edificio"):
		return
	var defesa_de := {}
	for item in listas["edificio"]:
		defesa_de[str(item.get("id", ""))] = int(item.get("defesa", 0))
	if int(defesa_de.get("muralha", 0)) != 3:
		erros.append("edificio muralha: defesa precisa ser 3, veio %d" % int(defesa_de.get("muralha", 0)))
	if int(defesa_de.get("quartel", 0)) != 2:
		erros.append("edificio quartel: defesa precisa ser 2, veio %d" % int(defesa_de.get("quartel", 0)))
	if int(defesa_de.get("muralha", 0)) + int(defesa_de.get("quartel", 0)) != 5:
		erros.append("edificio: muralha mais quartel precisam somar 5 de defesa")


# Identidade dos lideres: as contas de que a tela depende e que nenhum esquema de campo sozinho
# pega. Contraste e medido contra #242A31, o cartao do jogo, e contra o disco escuro do medalhao
# do retrato, que e um fundo pior que o cartao. Cor nunca e o unico portador: dentro de um povo,
# emblema, adorno e silhueta precisam ser distintos, e cada povo tem pelo menos dois lideres.
# Dois lideres de matiz vizinho precisam de luminosidade separada. A repeticao entre povos e
# permitida de proposito: sao oito formas para dezesseis lideres, e a forma separa dois lideres
# do mesmo povo, nao dois povos entre si.
func _conferir_identidade() -> void:
	if not listas.has("lider"):
		return
	var cores := {}
	var grupos := {}
	var matizes: Array = []
	var luzes: Array = []
	for item in listas["lider"]:
		var ident := str(item.get("id", "?"))
		var povo := str(item.get("povo", ""))
		if povo != "":
			if not grupos.has(povo):
				grupos[povo] = []
			grupos[povo].append(item)
		var cor := str(item.get("cor", ""))
		if cor == "":
			continue
		if cores.has(cor):
			erros.append("lider: cor %s repetida em %s e %s" % [cor, str(cores[cor]), ident])
			continue
		cores[cor] = ident
		var papel := str(item.get("papel_cor", ""))
		var tinta := Color.from_string(cor, Color.MAGENTA)
		var limite := CONTRASTE_TEXTO if papel == "texto" else CONTRASTE_GRAFICO
		var razao := _contraste(tinta, FUNDO_DO_CARTAO)
		if razao < limite:
			erros.append("lider %s: cor %s com %.2f:1 no papel %s, minimo %.1f:1" % [ident, cor, razao, papel, limite])
		if papel == "marca" and razao >= CONTRASTE_TEXTO:
			erros.append("lider %s: cor %s passa em %.2f:1 e por isso o papel precisa ser texto, nao marca" % [ident, cor, razao])
		var razao_medalhao := _contraste(tinta, _fundo_do_medalhao(tinta))
		if razao_medalhao < CONTRASTE_GRAFICO:
			erros.append("lider %s: cor %s com %.2f:1 no disco do medalhao, minimo %.1f:1" % [ident, cor, razao_medalhao, CONTRASTE_GRAFICO])
		matizes.append(_matiz(tinta))
		luzes.append(_luz(tinta))
	for povo in grupos.keys():
		var grupo: Array = grupos[povo]
		if grupo.size() < 2:
			erros.append("povo %s: %d lider, o minimo sao 2" % [povo, grupo.size()])
		for campo in ["emblema", "adorno", "silhueta"]:
			var vistos := {}
			for item in grupo:
				var valor := str(item.get(campo, ""))
				if valor == "":
					continue
				var lider_id := str(item.get("id", "?"))
				if vistos.has(valor):
					erros.append("povo %s: %s \"%s\" repetido em %s e %s" % [povo, campo, valor, str(vistos[valor]), lider_id])
				else:
					vistos[valor] = lider_id
	for i in matizes.size():
		for j in range(i + 1, matizes.size()):
			var distancia: float = absf(float(matizes[i]) - float(matizes[j]))
			distancia = minf(distancia, 360.0 - distancia)
			var salto: float = absf(float(luzes[i]) - float(luzes[j]))
			if distancia < MATIZ_MINIMO and salto < 12.0:
				erros.append("lider: dois povos a %.1f graus de matiz e %.1f de luz, sem diferenca suficiente" % [distancia, salto])

func _canal(valor: float) -> float:
	if valor <= 0.03928:
		return valor / 12.92
	return pow((valor + 0.055) / 1.055, 2.4)

func _luminancia(tinta: Color) -> float:
	return 0.2126 * _canal(tinta.r) + 0.7152 * _canal(tinta.g) + 0.0722 * _canal(tinta.b)

func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

func _fundo_do_medalhao(tinta: Color) -> Color:
	return FUNDO_DO_MEDALHAO.lerp(tinta.darkened(0.34), 0.08)

func _matiz(tinta: Color) -> float:
	return fposmod(tinta.h * 360.0, 360.0)

# L* do CIELAB, para comparar luminosidade percebida e nao so a razao de contraste.
func _luz(tinta: Color) -> float:
	var y := _luminancia(tinta)
	if y > 0.008856:
		return 116.0 * pow(y, 1.0 / 3.0) - 16.0
	return 903.3 * y

func _conferir_era(nome: String) -> void:
	var era_de := {}
	for item in listas[nome]:
		era_de[str(item.get("id", ""))] = str(item.get("era", ""))
	for item in listas[nome]:
		var atual := ERAS.find(str(item.get("era", "")))
		for r in item.get("requer", []):
			var alvo := str(r)
			if era_de.has(alvo):
				var outra := ERAS.find(str(era_de[alvo]))
				if outra > atual:
					erros.append("%s %s: requer \"%s\", de era posterior" % [nome, str(item.get("id", "?")), alvo])

func _relatorio() -> void:
	print("validador de dados v2")
	if listas.is_empty():
		print("nenhum arquivo de dados encontrado")
	for nome in regras.keys():
		if listas.has(nome):
			print("%s: %d itens" % [nome, listas[nome].size()])
		else:
			print("%s: sem arquivo (aviso)" % nome)
	if identidade_injetada:
		print("nota: o esquema ainda nao declara cor, papel_cor, emblema, adorno e silhueta do lider")
		print("      nem cor, papel_cor e emblema do povo; essas oito regras, a exclusividade")
		print("      dentro do povo e as contas de contraste foram conferidas aqui na memoria.")
	for a in avisos:
		print("AVISO ", str(a))
	for e in erros:
		print("ERRO  ", str(e))
	if erros.is_empty():
		print("RESULTADO: ok, %d aviso(s)" % avisos.size())
	else:
		print("RESULTADO: %d erro(s), %d aviso(s)" % [erros.size(), avisos.size()])
