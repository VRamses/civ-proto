extends SceneTree
# Valida a proposta de conteudo novo (data/sim/propostas/conteudo-v1.json) contra os
# dados em uso. Nao altera nada. Console 100% ASCII. Exit 0 so com zero falhas.
# Uso: Godot --headless --path . --script tools/validar_proposta.gd --quit

const CAMINHO_PROPOSTA := "res://data/sim/propostas/conteudo-v1.json"
const CAMINHO_EDIFICIOS := "res://data/sim/edificios.json"
const CAMINHO_UNIDADES := "res://data/sim/unidades.json"
const CAMINHO_TECNOLOGIAS := "res://data/sim/tecnologias.json"
const LISTAS: Array[String] = ["edificios", "unidades", "maravilhas", "recursos"]
const TAMANHOS: Dictionary = {"edificios": 12, "unidades": 12, "maravilhas": 6, "recursos": 12}
const CAMPOS_TEXTO: Array[String] = ["nome", "efeito", "descricao"]
const CAMPOS_EXTRA: Array[String] = ["requer_tecnologia"]
const PADRAO_ID := "^[a-z][a-z0-9_]*$"
const LIMITE_TEXTO := 80
const TRAVESSAO := "\u2014"

var provas: int = 0
var falhas: int = 0
var fora_de_formato: int = 0
var padrao_id: RegEx = null
var proposta: Dictionary = {}
var lista_ed: Array[Dictionary] = []
var lista_un: Array[Dictionary] = []
var lista_mar: Array[Dictionary] = []
var lista_rec: Array[Dictionary] = []
var campos_ed: Dictionary[String, bool] = {}
var campos_un: Dictionary[String, bool] = {}
var ids_em_uso: Dictionary[String, bool] = {}
var tecnologias: Dictionary[String, String] = {}
var desbloqueios: Dictionary[String, bool] = {}
var desbloqueia_contagem: Dictionary[String, int] = {}
var desbloqueia_da_tech: Dictionary[String, String] = {}
var ids_ed: Dictionary[String, bool] = {}
var ids_un: Dictionary[String, bool] = {}
var sobrepostos: Array[String] = []
var custo_min: int = 0
var custo_max: int = 0


func _initialize() -> void:
	print("== validacao da proposta de conteudo ==")
	padrao_id = RegEx.new()
	padrao_id.compile(PADRAO_ID)
	if not _carregar_uso():
		_ok(false, "le os tres arquivos em uso", "edificios, unidades ou tecnologias invalidos")
		_relatorio()
		quit(1)
		return
	_ok(true, "le os tres arquivos em uso")
	if not _carregar_proposta():
		_relatorio()
		quit(1)
		return
	_provar_estrutura(); _provar_ids(); _provar_campos(); _provar_tecnologias()
	_provar_numeros(); _provar_textos(); _provar_integrada()
	_relatorio()
	quit(0 if falhas == 0 else 1)
func _ok(condicao: bool, frase: String, motivo: String = "") -> void:
	provas += 1
	if not condicao:
		falhas += 1
	print(("ok: " if condicao else "FALHOU: ") + frase + ("" if condicao else ": " + motivo))
func _j(partes: Array[String]) -> String:
	return ", ".join(PackedStringArray(partes))
func _ler_json(caminho: String) -> Variant:
	if not FileAccess.file_exists(caminho): return null
	var texto: String = FileAccess.get_file_as_string(caminho)
	if texto.strip_edges().is_empty(): return null
	return JSON.parse_string(texto)
func _ler_itens(caminho: String) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var bruto: Variant = _ler_json(caminho)
	if typeof(bruto) != TYPE_ARRAY: return saida
	for item_variante: Variant in (bruto as Array):
		if typeof(item_variante) == TYPE_DICTIONARY: saida.append(item_variante as Dictionary)
	return saida
func _carregar_uso() -> bool:
	var eds: Array[Dictionary] = _ler_itens(CAMINHO_EDIFICIOS)
	var uns: Array[Dictionary] = _ler_itens(CAMINHO_UNIDADES)
	var tcs: Array[Dictionary] = _ler_itens(CAMINHO_TECNOLOGIAS)
	if eds.is_empty() or uns.is_empty() or tcs.is_empty(): return false
	for item: Dictionary in eds:
		_anotar(item, campos_ed, ids_em_uso)
		_anotar(item, campos_ed, ids_ed)
		var custo: Variant = item.get("custo", null)
		if not _e_inteiro(custo): continue
		var numero: int = int(custo)
		custo_min = numero if custo_min == 0 else mini(custo_min, numero)
		custo_max = maxi(custo_max, numero)
	for item: Dictionary in uns:
		_anotar(item, campos_un, ids_em_uso)
		_anotar(item, campos_un, ids_un)
	for item: Dictionary in tcs:
		var ident: String = String(item.get("id", ""))
		if ident.is_empty(): continue
		tecnologias[ident] = String(item.get("era", ""))
		var alvos: Variant = item.get("desbloqueia", null)
		if typeof(alvos) != TYPE_ARRAY: continue
		for alvo_variante: Variant in (alvos as Array):
			var alvo: String = String(alvo_variante)
			desbloqueios[alvo] = true
			desbloqueia_contagem[alvo] = int(desbloqueia_contagem.get(alvo, 0)) + 1
			desbloqueia_da_tech[alvo] = ident
	return ids_em_uso.size() > 0 and tecnologias.size() > 0
func _anotar(item: Dictionary, campos: Dictionary[String, bool], ids: Dictionary[String, bool]) -> void:
	for chave_variante: Variant in item.keys(): campos[String(chave_variante)] = true
	var ident: String = String(item.get("id", ""))
	if not ident.is_empty(): ids[ident] = true
func _carregar_proposta() -> bool:
	var bruto: Variant = _ler_json(CAMINHO_PROPOSTA)
	if typeof(bruto) != TYPE_DICTIONARY:
		_ok(false, "abre a proposta em json", "arquivo ausente ou json invalido")
		return false
	_ok(true, "abre a proposta em json")
	proposta = bruto as Dictionary
	lista_ed = _lista_da_proposta("edificios"); lista_un = _lista_da_proposta("unidades")
	lista_mar = _lista_da_proposta("maravilhas"); lista_rec = _lista_da_proposta("recursos")
	_ok(fora_de_formato == 0, "todo item das listas e objeto json", "%d itens fora de formato" % fora_de_formato)
	return true
func _lista_da_proposta(nome: String) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var valor: Variant = proposta.get(nome, null)
	if typeof(valor) != TYPE_ARRAY: return saida
	for item_variante: Variant in (valor as Array):
		if typeof(item_variante) == TYPE_DICTIONARY: saida.append(item_variante as Dictionary)
		else: fora_de_formato += 1
	return saida
func _itens(nome: String) -> Array[Dictionary]:
	if nome == "edificios": return lista_ed
	if nome == "unidades": return lista_un
	if nome == "maravilhas": return lista_mar
	if nome == "recursos": return lista_rec
	var vazio: Array[Dictionary] = []
	return vazio
func _todos() -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	for nome: String in LISTAS:
		for item: Dictionary in _itens(nome):
			saida.append(item)
	return saida
func _provar_estrutura() -> void:
	var ausentes: Array[String] = []
	var medidas: Array[String] = []
	for nome: String in LISTAS:
		if not proposta.has(nome): ausentes.append(nome)
		elif _itens(nome).size() != int(TAMANHOS[nome]): medidas.append("%s=%d" % [nome, _itens(nome).size()])
	_ok(ausentes.is_empty(), "as quatro chaves existem na proposta", "faltam: " + _j(ausentes))
	_ok(medidas.is_empty(), "as listas tem 12, 12, 6 e 12 itens", "tamanhos: " + _j(medidas))
func _provar_ids() -> void:
	var vistos: Dictionary[String, bool] = {}
	var repetidos: Array[String] = []
	var ruins: Array[String] = []
	var fora: Array[String] = []
	for nome: String in LISTAS:
		for item: Dictionary in _itens(nome):
			var ident: String = String(item.get("id", ""))
			if padrao_id.search(ident) == null: ruins.append(ident)
			if vistos.has(ident): repetidos.append(ident)
			else: vistos[ident] = true
			if nome == "edificios" and not ids_ed.has(ident): fora.append(ident)
			if nome == "unidades" and not ids_un.has(ident): fora.append(ident)
			if tecnologias.has(ident) and not sobrepostos.has(ident): sobrepostos.append(ident)
	_ok(ruins.is_empty(), "todo id e snake_case ascii", _j(ruins))
	_ok(repetidos.is_empty(), "ids nao repetem entre as quatro listas", _j(repetidos))
	_ok(fora.is_empty(), "todo id de edificio e unidade da proposta ja esta nos dados em uso", _j(fora))
func _provar_campos() -> void:
	var ed: Array[String] = _extras(lista_ed, campos_ed)
	_ok(ed.is_empty(), "campos dos edificios sao subconjunto dos campos em uso", _j(ed))
	var un: Array[String] = _extras(lista_un, campos_un)
	_ok(un.is_empty(), "campos das unidades sao subconjunto dos campos em uso", _j(un))
func _extras(itens: Array[Dictionary], campos: Dictionary[String, bool]) -> Array[String]:
	var extras: Array[String] = []
	for item: Dictionary in itens:
		for chave_variante: Variant in item.keys():
			var chave: String = String(chave_variante)
			if not campos.has(chave) and not CAMPOS_EXTRA.has(chave): extras.append("%s/%s" % [String(item.get("id", "?")), chave])
	return extras
func _provar_tecnologias() -> void:
	var nao_texto: Array[String] = []
	var ausentes: Array[String] = []
	for nome: String in LISTAS:
		for item: Dictionary in _itens(nome):
			if not item.has("requer_tecnologia"): continue
			var rotulo: String = "%s/%s" % [nome, String(item.get("id", "?"))]
			var valor: Variant = item["requer_tecnologia"]
			if typeof(valor) != TYPE_STRING: nao_texto.append(rotulo)
			elif not tecnologias.has(String(valor)): ausentes.append("%s->%s" % [rotulo, String(valor)])
	_ok(nao_texto.is_empty(), "requer_tecnologia e texto", _j(nao_texto))
	_ok(ausentes.is_empty(), "todo requer_tecnologia existe em tecnologias.json", _j(ausentes))
func _fora_faixa(itens: Array[Dictionary], campo: String, minimo: int, maximo: int) -> Array[String]:
	var ruins: Array[String] = []
	for item: Dictionary in itens:
		if not item.has(campo): continue
		var valor: Variant = item[campo]
		if not _e_inteiro(valor) or int(valor) < minimo or int(valor) > maximo: ruins.append("%s/%s" % [String(item.get("id", "?")), str(valor)])
	return ruins
func _provar_numeros() -> void:
	var custo: Array[String] = _fora_faixa(_todos(), "custo", 1, 2147483647)
	_ok(custo.is_empty(), "custo e inteiro maior que zero", _j(custo))
	var teto: int = custo_max * 3
	var faixa: Array[String] = _fora_faixa(lista_ed, "custo", custo_min, teto)
	_ok(faixa.is_empty(), "custo de edificio entre %d e %d" % [custo_min, teto], _j(faixa))
	var forca: Array[String] = _fora_faixa(_todos(), "forca", 5, 30)
	_ok(forca.is_empty(), "forca das unidades entre 5 e 30", _j(forca))
	var mov: Array[String] = _fora_faixa(_todos(), "movimento", 1, 4)
	_ok(mov.is_empty(), "movimento das unidades entre 1 e 4", _j(mov))
func _provar_textos() -> void:
	var nao_texto: Array[String] = []
	var travessoes: Array[String] = []
	var vazios: Array[String] = []
	var longos: Array[String] = []
	for nome: String in LISTAS:
		for item: Dictionary in _itens(nome):
			for campo: String in CAMPOS_TEXTO:
				if not item.has(campo): continue
				var rotulo: String = "%s/%s/%s" % [nome, String(item.get("id", "?")), campo]
				var valor: Variant = item[campo]
				var texto: String = str(valor) if typeof(valor) == TYPE_STRING else ""
				if typeof(valor) != TYPE_STRING: nao_texto.append(rotulo)
				elif texto.contains(TRAVESSAO): travessoes.append(rotulo)
				elif texto.strip_edges().is_empty(): vazios.append(rotulo)
				elif texto.length() > LIMITE_TEXTO: longos.append("%s (%d)" % [rotulo, texto.length()])
	_ok(nao_texto.is_empty(), "campos de texto sao textos", _j(nao_texto))
	_ok(travessoes.is_empty(), "nenhum texto contem travessao U+2014", _j(travessoes))
	_ok(vazios.is_empty(), "nenhum texto esta vazio", _j(vazios))
	_ok(longos.is_empty(), "nenhum texto passa de 80 caracteres", _j(longos))
func _provar_integrada() -> void:
	# A proposta ja esta nos dados em uso: cada item que declara requer_tecnologia tem de
	# aparecer em exatamente um desbloqueia, e no da tecnologia declarada. Item sem
	# requer_tecnologia (as unidades) nao pode ganhar tecnologia inventada, entao fica fora.
	_ok(desbloqueios.size() > 0, "desbloqueia lido de tecnologias.json", "lista vazia")
	var sem_lugar: Array[String] = []
	var repetidos: Array[String] = []
	var tech_errada: Array[String] = []
	for item: Dictionary in lista_ed:
		var ident: String = String(item.get("id", ""))
		var tech: String = String(item.get("requer_tecnologia", ""))
		var quantos: int = int(desbloqueia_contagem.get(ident, 0))
		if quantos == 0: sem_lugar.append(ident)
		elif quantos > 1: repetidos.append(ident)
		if quantos == 1 and tech != "" and String(desbloqueia_da_tech.get(ident, "")) != tech:
			tech_errada.append("%s->%s" % [ident, tech])
	var fora: Array[String] = []
	for item: Dictionary in lista_un:
		var ident: String = String(item.get("id", ""))
		if int(desbloqueia_contagem.get(ident, 0)) != 0: fora.append(ident)
	_ok(sem_lugar.is_empty(), "todo edificio novo aparece em um desbloqueia", _j(sem_lugar))
	_ok(repetidos.is_empty(), "nenhum id novo aparece em mais de um desbloqueia", _j(repetidos))
	_ok(tech_errada.is_empty(), "cada edificio novo esta no desbloqueia da tecnologia declarada", _j(tech_errada))
	_ok(fora.is_empty(), "unidade sem requer_tecnologia nao ganhou tecnologia inventada", _j(fora))
func _relatorio() -> void:
	var techs: Dictionary[String, bool] = {}
	var eras: Array[String] = []
	for item: Dictionary in lista_ed:
		var tech: String = String(item.get("requer_tecnologia", ""))
		if tech.is_empty(): continue
		techs[tech] = true
		var era: String = String(tecnologias.get(tech, ""))
		if not era.is_empty() and not eras.has(era): eras.append(era)
	for nome: String in ["unidades", "maravilhas", "recursos"]:
		for item: Dictionary in _itens(nome):
			var tech: String = String(item.get("requer_tecnologia", ""))
			if not tech.is_empty(): techs[tech] = true
	eras.sort()
	print("contagem por lista: edificios=%d unidades=%d maravilhas=%d recursos=%d\ntecnologias distintas referenciadas: %d" % [lista_ed.size(), lista_un.size(), lista_mar.size(), lista_rec.size(), techs.size()])
	print("eras das tecnologias dos edificios: " + _j(eras))
	if not sobrepostos.is_empty():
		print("nota: ids de conteudo iguais a ids de tecnologia (espacos distintos): " + _j(sobrepostos))
	print("proposta: %d edificios em %d eras, %d unidades, %d maravilhas, %d recursos (integrada nos dados em uso)" % [lista_ed.size(), eras.size(), lista_un.size(), lista_mar.size(), lista_rec.size()])
	print("provas: %d | falhas: %d" % [provas, falhas])
	print("PROPOSTA VALIDA OK" if falhas == 0 else "PROPOSTA INVALIDA: %d falhas" % falhas)
func _e_inteiro(valor: Variant) -> bool:
	var tipo: int = typeof(valor)
	if tipo == TYPE_INT: return true
	if tipo == TYPE_FLOAT: return float(valor) == floor(float(valor))
	return false
