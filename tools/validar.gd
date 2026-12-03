extends SceneTree

# Validador de dados do CivProto. Contrato C1.
# Uso: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/validar.gd
# Sai com codigo 0 quando passa e 1 quando encontra erro.

const ESQUEMA := "res://data/schema/v2.json"
const ERAS := ["antiga", "classica", "medieval", "renascentista", "industrial"]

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
	_carregar()
	for nome in listas.keys():
		_conferir_campos(nome)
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
				if n < float(faixa[0]) or n > float(faixa[1]):
					erros.append("%s %s: campo %s com %d fora da faixa %d..%d da era %s" % [nome, ident, campo, int(n), int(faixa[0]), int(faixa[1]), chave])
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
	for a in avisos:
		print("AVISO ", str(a))
	for e in erros:
		print("ERRO  ", str(e))
	if erros.is_empty():
		print("RESULTADO: ok, %d aviso(s)" % avisos.size())
	else:
		print("RESULTADO: %d erro(s), %d aviso(s)" % [erros.size(), avisos.size()])
