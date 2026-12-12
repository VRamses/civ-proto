extends SceneTree

# Prova do contrato de maravilhas e recursos: as entidades maravilha e recurso de
# data/schema/v2.json, os arquivos data/sim/maravilhas.json e data/sim/recursos.json, e as
# checagens cruzadas que tools/validar.gd roda no dado.
# Le o esquema, os dois arquivos de data, o vocabulario de terreno do modelo (scripts/sim/mapa.gd),
# a arvore de tecnologias e a proposta de conteudo; confere o dado real e injeta dado ruim nas
# mesmas funcoes estaticas que o validador chama, para a prova negativa provar o validador, e nao
# uma copia da regra.
# Nao roda a simulacao, nao altera arquivo nenhum e imprime so ASCII.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_maravilhas.gd

const VALIDADOR := preload("res://tools/validar.gd")
const MAPA := preload("res://scripts/sim/mapa.gd")
const CAMINHO_MARAVILHAS := "res://data/sim/maravilhas.json"
const CAMINHO_RECURSOS := "res://data/sim/recursos.json"
const CAMINHO_ESQUEMA := "res://data/schema/v2.json"
const CAMINHO_TECNOLOGIAS := "res://data/sim/tecnologias.json"
const CAMINHO_PROPOSTA := "res://data/sim/propostas/conteudo-v1.json"
const ARQUIVO_MARAVILHAS := "data/sim/maravilhas.json"
const ARQUIVO_RECURSOS := "data/sim/recursos.json"
const CHAVES_RENDIMENTO: Array[String] = ["ouro", "ciencia", "cultura", "producao", "felicidade"]
# Recurso tem a sexta chave, comida, que maravilha nao tem: recurso e casa de mapa e pode
# alimentar a cidade, maravilha e edificio erguido e nao rende comida (nota 85).
const CHAVES_RENDIMENTO_RECURSO: Array[String] = ["ouro", "ciencia", "cultura", "producao", "felicidade", "comida"]
# O travessao entra por codigo para este arquivo nao carregar o caractere proibido.
const TRAVESSAO := "\u2014"
const TOTAL_ESPERADO := 37

var provas := 0
var falhas := 0
var maravilhas: Array = []
var recursos: Array = []
var tecnologias: Array = []
var esquema: Dictionary = {}
var proposta: Dictionary = {}


func _initialize() -> void:
	print("== teste das maravilhas e dos recursos ==")
	_carregar()
	_conferir_arquivos()
	_conferir_esquema()
	_conferir_dado_real()
	_conferir_proposta()
	_conferir_formato()
	_provar_maravilha_ruim()
	_provar_recurso_ruim()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ carga e saida

func _carregar() -> void:
	maravilhas = _ler_lista(CAMINHO_MARAVILHAS)
	recursos = _ler_lista(CAMINHO_RECURSOS)
	tecnologias = _ler_lista(CAMINHO_TECNOLOGIAS)
	esquema = _ler_mapa(CAMINHO_ESQUEMA)
	proposta = _ler_mapa(CAMINHO_PROPOSTA)
	_ok(not maravilhas.is_empty() and not recursos.is_empty() and not tecnologias.is_empty() and not esquema.is_empty() and not proposta.is_empty(), "abre os cinco arquivos que a fatia le: maravilhas, recursos, tecnologias, esquema e proposta", "maravilhas=%d recursos=%d tecnologias=%d" % [maravilhas.size(), recursos.size(), tecnologias.size()])


func _ler(caminho: String):
	if not FileAccess.file_exists(caminho):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(caminho))


func _ler_lista(caminho: String) -> Array:
	var bruto = _ler(caminho)
	if typeof(bruto) != TYPE_ARRAY:
		return []
	var saida: Array = bruto
	return saida


func _ler_mapa(caminho: String) -> Dictionary:
	var bruto = _ler(caminho)
	if typeof(bruto) != TYPE_DICTIONARY:
		return {}
	var saida: Dictionary = bruto
	return saida


func _ok(condicao: bool, frase: String, motivo: String = "") -> void:
	provas += 1
	if condicao:
		print("ok    %s" % frase)
	else:
		falhas += 1
		print("FALHOU %s%s" % [frase, (" (" + motivo + ")") if not motivo.is_empty() else ""])


func _relatorio() -> bool:
	# O rodador de suites procura estas duas linhas: a contagem de provas e a de falhas. Sem elas a
	# suite passa aqui e reprova no rodar_testes.cmd, que e onde o portao 1 olha.
	print("provas: %d | falhas: %d" % [provas, falhas])
	if provas != TOTAL_ESPERADO:
		print("FALHOU: a suite rodou %d provas, esperava %d; alguma prova saiu do fluxo" % [provas, TOTAL_ESPERADO])
		return false
	if falhas == 0:
		print("MARAVILHAS OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false


func _j(achados: Array) -> String:
	var textos: Array[String] = []
	for achado in achados:
		textos.append(str(achado))
	return " | ".join(PackedStringArray(textos))


# O console desta suite e ASCII. Mensagem de validador carrega nome acentuado de proposito, entao
# o motivo de falha passa por aqui antes de sair.
func _ascii(texto: String) -> String:
	var saida := ""
	for i in texto.length():
		saida += (texto[i] if texto.unicode_at(i) < 128 else "?")
	return saida


# ------------------------------------------------------------------ dado e esquema

func _maravilha_base() -> Dictionary:
	return {
		"id": "grandes_piramides",
		"nome": "Grandes Pirâmides",
		"custo": 200,
		"requer_tecnologia": "alvenaria",
		"rendimento": {"ouro": 0, "ciencia": 0, "cultura": 0, "producao": 0, "felicidade": 0},
	}


func _recurso_base() -> Dictionary:
	return {
		"id": "trigo",
		"nome": "Trigo",
		"tipo": "bonus",
		"terreno": "planície",
		"raridade": "comum",
		"rendimento": {"ouro": 0, "ciencia": 0, "cultura": 0, "producao": 0, "felicidade": 0, "comida": 0},
	}


func _conjunto_tecnologias() -> Dictionary:
	var conjunto: Dictionary = {}
	for item_variante in tecnologias:
		if typeof(item_variante) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variante
		conjunto[str(item.get("id", ""))] = true
	return conjunto


func _campos(entidade: String) -> Dictionary:
	var entidades: Dictionary = esquema.get("entidades", {})
	var regra: Dictionary = entidades.get(entidade, {})
	var campos: Dictionary = regra.get("campos", {})
	return campos


func _regra_campo(entidade: String, campo: String) -> Dictionary:
	var campos := _campos(entidade)
	var do_campo: Dictionary = campos.get(campo, {})
	return do_campo


func _vocabulario_do_esquema() -> Dictionary:
	var campos := _campos("recurso")
	var tipo: Dictionary = campos.get("tipo", {})
	var terreno: Dictionary = campos.get("terreno", {})
	var raridade: Dictionary = campos.get("raridade", {})
	return {
		"tipo": tipo.get("enum", []),
		"terreno": terreno.get("enum", []),
		"raridade": raridade.get("enum", []),
	}


# ------------------------------------------------------------------ provas positivas

func _conferir_arquivos() -> void:
	_ok(maravilhas.size() == 6, "maravilhas.json tem 6 itens, como a proposta", "veio %d" % maravilhas.size())
	_ok(recursos.size() == 12, "recursos.json tem 12 itens, como a proposta", "veio %d" % recursos.size())
	var ids_ok := true
	var ids_motivo := ""
	for item_variante in maravilhas:
		if typeof(item_variante) != TYPE_DICTIONARY:
			ids_ok = false
			ids_motivo = "item de maravilha que nao e objeto"
			continue
		var item: Dictionary = item_variante
		var achados := VALIDADOR.conferir_id(str(item.get("id", "")), "maravilha", ARQUIVO_MARAVILHAS)
		if not achados.is_empty():
			ids_ok = false
			ids_motivo = _ascii(_j(achados))
	for item_variante in recursos:
		if typeof(item_variante) != TYPE_DICTIONARY:
			ids_ok = false
			ids_motivo = "item de recurso que nao e objeto"
			continue
		var item: Dictionary = item_variante
		var achados := VALIDADOR.conferir_id(str(item.get("id", "")), "recurso", ARQUIVO_RECURSOS)
		if not achados.is_empty():
			ids_ok = false
			ids_motivo = _ascii(_j(achados))
	_ok(ids_ok, "os 18 ids sao ASCII minusculo, como o padrao do esquema exige", ids_motivo)
	var repetidos := VALIDADOR.conferir_ids_repetidos(maravilhas, "maravilha", ARQUIVO_MARAVILHAS)
	repetidos.append_array(VALIDADOR.conferir_ids_repetidos(recursos, "recurso", ARQUIVO_RECURSOS))
	_ok(repetidos.is_empty(), "nenhum id repetido dentro de maravilhas nem dentro de recursos", _ascii(_j(repetidos)))
	var nomes := VALIDADOR.conferir_nomes_repetidos(maravilhas, "maravilha", ARQUIVO_MARAVILHAS)
	nomes.append_array(VALIDADOR.conferir_nomes_repetidos(recursos, "recurso", ARQUIVO_RECURSOS))
	_ok(nomes.is_empty(), "nenhum nome repetido dentro de maravilhas nem dentro de recursos", _ascii(_j(nomes)))
	var com_travessao: Array[String] = []
	for item_variante in maravilhas:
		if typeof(item_variante) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variante
		if str(item.get("nome", "")).contains(TRAVESSAO):
			com_travessao.append(str(item.get("id", "?")))
	for item_variante in recursos:
		if typeof(item_variante) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variante
		if str(item.get("nome", "")).contains(TRAVESSAO):
			com_travessao.append(str(item.get("id", "?")))
	_ok(com_travessao.is_empty(), "nenhum nome de maravilha nem de recurso tem travessao", _ascii(_j(com_travessao)))


func _conferir_esquema() -> void:
	var entidades: Dictionary = esquema.get("entidades", {})
	var maravilha: Dictionary = entidades.get("maravilha", {})
	var recurso: Dictionary = entidades.get("recurso", {})
	_ok(str(maravilha.get("arquivo", "")) == "res://data/sim/maravilhas.json", "o esquema declara a entidade maravilha no arquivo data/sim/maravilhas.json", str(maravilha.get("arquivo", "")))
	_ok(str(recurso.get("arquivo", "")) == "res://data/sim/recursos.json", "o esquema declara a entidade recurso no arquivo data/sim/recursos.json", str(recurso.get("arquivo", "")))
	var faltando: Array[String] = []
	for campo in ["id", "nome", "custo", "requer_tecnologia", "rendimento"]:
		var regra := _regra_campo("maravilha", campo)
		if regra.is_empty() or not bool(regra.get("obrigatorio", false)):
			faltando.append("maravilha." + campo)
	for campo in ["id", "nome", "tipo", "terreno", "raridade", "rendimento"]:
		var regra := _regra_campo("recurso", campo)
		if regra.is_empty() or not bool(regra.get("obrigatorio", false)):
			faltando.append("recurso." + campo)
	_ok(faltando.is_empty(), "o esquema declara os 5 campos da maravilha e os 6 do recurso como obrigatorios", _ascii(_j(faltando)))
	var enum_terreno: Array = _regra_campo("recurso", "terreno").get("enum", [])
	var do_modelo: Array = MAPA.TIPOS
	var mesmo := enum_terreno.size() == do_modelo.size()
	for tipo in do_modelo:
		if not enum_terreno.has(tipo):
			mesmo = false
	for tipo in enum_terreno:
		if not do_modelo.has(tipo):
			mesmo = false
	_ok(mesmo, "o enum de terreno do esquema e exatamente o TIPOS de scripts/sim/mapa.gd, os seis tipos", "esquema e modelo divergem")
	var chaves_maravilha: Array = _regra_campo("maravilha", "rendimento").get("chaves", [])
	var chaves_recurso: Array = _regra_campo("recurso", "rendimento").get("chaves", [])
	var mesmas := chaves_maravilha.size() == CHAVES_RENDIMENTO.size() and chaves_recurso.size() == CHAVES_RENDIMENTO_RECURSO.size()
	for chave in CHAVES_RENDIMENTO:
		if not chaves_maravilha.has(chave):
			mesmas = false
	for chave in CHAVES_RENDIMENTO_RECURSO:
		if not chaves_recurso.has(chave):
			mesmas = false
	var faixa := int(_regra_campo("maravilha", "rendimento").get("min", -1)) == 0 and int(_regra_campo("recurso", "rendimento").get("max", -1)) == 5
	_ok(mesmas and faixa, "o rendimento da maravilha declara as cinco chaves medidas e o do recurso as cinco mais comida, de 0 a 5", "chaves ou faixa divergem")
	var tipos: Array = _regra_campo("recurso", "tipo").get("enum", [])
	var raridades: Array = _regra_campo("recurso", "raridade").get("enum", [])
	var listas_ok := tipos.size() == 3 and raridades.size() == 3
	for valor in ["bonus", "luxo", "estrategico"]:
		if not tipos.has(valor):
			listas_ok = false
	for valor in ["comum", "incomum", "raro"]:
		if not raridades.has(valor):
			listas_ok = false
	_ok(listas_ok, "o esquema declara tipo (bonus, luxo, estrategico) e raridade (comum, incomum, raro)", "enum de tipo ou raridade divergem")


func _conferir_dado_real() -> void:
	var conjunto := _conjunto_tecnologias()
	var achados: Array[String] = []
	for item_variante in maravilhas:
		if typeof(item_variante) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variante
		achados.append_array(VALIDADOR.conferir_maravilha(item, conjunto))
	_ok(achados.is_empty(), "as 6 maravilhas passam nas checagens do validador sem um erro", _ascii(_j(achados)))
	achados.clear()
	var vocabulario := _vocabulario_do_esquema()
	for item_variante in recursos:
		if typeof(item_variante) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variante
		achados.append_array(VALIDADOR.conferir_recurso(item, vocabulario))
	_ok(achados.is_empty(), "os 12 recursos passam nas checagens do validador sem um erro", _ascii(_j(achados)))
	var ids_tech: Array[String] = []
	var sem_tech: Array[String] = []
	for item_variante in maravilhas:
		if typeof(item_variante) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variante
		var tecnologia := str(item.get("requer_tecnologia", ""))
		if not conjunto.has(tecnologia):
			sem_tech.append(tecnologia)
		if not ids_tech.has(tecnologia):
			ids_tech.append(tecnologia)
	_ok(sem_tech.is_empty() and ids_tech.size() == 6, "as 6 tecnologias exigidas pelas maravilhas existem em data/sim/tecnologias.json e sao 6 distintas", _ascii(_j(sem_tech)))
	var renda_ok := true
	var motivo_renda := ""
	for item_variante in maravilhas + recursos:
		if typeof(item_variante) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variante
		var chaves_do_item: Array[String] = CHAVES_RENDIMENTO_RECURSO if recursos.has(item) else CHAVES_RENDIMENTO
		var renda = item.get("rendimento", {})
		if typeof(renda) != TYPE_DICTIONARY:
			renda_ok = false
			motivo_renda = str(item.get("id", "?")) + ": rendimento nao e mapa"
			continue
		var mapa: Dictionary = renda
		if mapa.size() != chaves_do_item.size():
			renda_ok = false
			motivo_renda = "%s: %d chaves, esperado %d" % [str(item.get("id", "?")), mapa.size(), chaves_do_item.size()]
		for chave in mapa.keys():
			var n = mapa[chave]
			var tipo_ok := typeof(n) == TYPE_INT or typeof(n) == TYPE_FLOAT
			var inteiro_ok := tipo_ok and absf(float(n) - roundf(float(n))) <= 0.0001
			if not chaves_do_item.has(str(chave)) or not inteiro_ok or int(n) < 0 or int(n) > 5:
				renda_ok = false
				motivo_renda = "%s.%s = %s" % [str(item.get("id", "?")), str(chave), str(n)]
	_ok(renda_ok, "todo rendimento do dado real tem as chaves da sua entidade, sem sobra e sem falta, com inteiro de 0 a 5", _ascii(motivo_renda))


func _conferir_proposta() -> void:
	var lista_maravilhas: Array = proposta.get("maravilhas", [])
	var lista_recursos: Array = proposta.get("recursos", [])
	var divergencias: Array[String] = []
	for i in mini(maravilhas.size(), lista_maravilhas.size()):
		var nossa: Dictionary = maravilhas[i]
		var dela: Dictionary = lista_maravilhas[i]
		for campo in ["id", "nome", "custo", "requer_tecnologia"]:
			if str(nossa.get(campo, "")) != str(dela.get(campo, "")):
				divergencias.append("%s.%s nosso=\"%s\" proposta=\"%s\"" % [str(nossa.get("id", "?")), campo, str(nossa.get(campo, "")), str(dela.get(campo, ""))])
	_ok(divergencias.is_empty() and maravilhas.size() == 6 and lista_maravilhas.size() == 6, "as 6 maravilhas tem id, nome, custo e requer_tecnologia iguais aos da proposta", _ascii(_j(divergencias)))
	divergencias.clear()
	for i in mini(recursos.size(), lista_recursos.size()):
		var nossa: Dictionary = recursos[i]
		var dela: Dictionary = lista_recursos[i]
		for campo in ["id", "nome", "tipo"]:
			if str(nossa.get(campo, "")) != str(dela.get(campo, "")):
				divergencias.append("%s.%s nosso=\"%s\" proposta=\"%s\"" % [str(nossa.get("id", "?")), campo, str(nossa.get(campo, "")), str(dela.get(campo, ""))])
	_ok(divergencias.is_empty() and recursos.size() == 12 and lista_recursos.size() == 12, "os 12 recursos tem id, nome e tipo iguais aos da proposta", _ascii(_j(divergencias)))


func _conferir_formato() -> void:
	var sem_bom := true
	var motivo_bom := ""
	for caminho in [CAMINHO_MARAVILHAS, CAMINHO_RECURSOS]:
		var arquivo := FileAccess.open(caminho, FileAccess.READ)
		if arquivo == null:
			sem_bom = false
			motivo_bom = caminho
			continue
		var inicio := arquivo.get_buffer(3)
		arquivo.close()
		if inicio.size() >= 3 and inicio[0] == 0xEF and inicio[1] == 0xBB and inicio[2] == 0xBF:
			sem_bom = false
			motivo_bom = caminho
	_ok(sem_bom, "os dois arquivos novos sao UTF-8 sem BOM, como o resto do projeto", _ascii(motivo_bom))
	var formato_ok := true
	var motivo_formato := ""
	for caminho in [CAMINHO_MARAVILHAS, CAMINHO_RECURSOS]:
		var texto := FileAccess.get_file_as_string(caminho)
		if texto.contains("\r") or texto.contains("\t"):
			formato_ok = false
			motivo_formato = caminho + ": CR ou TAB"
			continue
		var conteudo: Array[String] = []
		for linha in texto.split("\n"):
			if not linha.strip_edges().is_empty():
				conteudo.append(str(linha))
		if conteudo.is_empty() or conteudo[0] != "[" or conteudo[conteudo.size() - 1] != "]":
			formato_ok = false
			motivo_formato = caminho + ": raiz"
			continue
		for i in range(1, conteudo.size() - 1):
			if not conteudo[i].begins_with("  {") or conteudo[i].begins_with("   "):
				formato_ok = false
				motivo_formato = caminho + ": linha " + str(i + 1)
	_ok(formato_ok, "os dois arquivos seguem o catalogo: raiz em lista, um item por linha, dois espacos e LF", _ascii(motivo_formato))


# ------------------------------------------------------------------ provas negativas

func _provar_maravilha_ruim() -> void:
	var conjunto := _conjunto_tecnologias()
	var primeiro := _maravilha_base()
	var segundo := _maravilha_base()
	var lista: Array = [primeiro, segundo]
	var achados := VALIDADOR.conferir_ids_repetidos(lista, "maravilha", ARQUIVO_MARAVILHAS)
	_ok(achados.size() == 1 and achados[0].contains(ARQUIVO_MARAVILHAS) and achados[0].contains("grandes_piramides") and achados[0].contains("repetido"), "recusa id de maravilha repetido e a mensagem diz o arquivo, o id e a repeticao", _ascii(_j(achados)))
	var item := _maravilha_base()
	item["id"] = "Grandes_Piramides"
	achados = VALIDADOR.conferir_maravilha(item, conjunto)
	_ok(achados.size() == 1 and achados[0].contains("ASCII"), "recusa id de maravilha com maiuscula e a mensagem diz o padrao ASCII", _ascii(_j(achados)))
	item = _maravilha_base()
	item["custo"] = 0
	achados = VALIDADOR.conferir_maravilha(item, conjunto)
	_ok(achados.size() == 1 and achados[0].contains("custo") and achados[0].contains("positivo"), "recusa maravilha com custo zero e a mensagem diz o campo custo", _ascii(_j(achados)))
	item = _maravilha_base()
	item["custo"] = 200.5
	achados = VALIDADOR.conferir_maravilha(item, conjunto)
	_ok(achados.size() == 1 and achados[0].contains("custo") and achados[0].contains("inteiro"), "recusa maravilha com custo fracionado e a mensagem diz que custo e inteiro", _ascii(_j(achados)))
	item = _maravilha_base()
	item.erase("requer_tecnologia")
	achados = VALIDADOR.conferir_maravilha(item, conjunto)
	_ok(achados.size() == 1 and achados[0].contains("requer_tecnologia"), "recusa maravilha sem o campo requer_tecnologia", _ascii(_j(achados)))
	item = _maravilha_base()
	item["requer_tecnologia"] = "voo_interestelar"
	achados = VALIDADOR.conferir_maravilha(item, conjunto)
	_ok(achados.size() == 1 and achados[0].contains("voo_interestelar"), "recusa maravilha que exige tecnologia inexistente e diz qual e", _ascii(_j(achados)))
	item = _maravilha_base()
	item["rendimento"] = {"ouro": 0, "ciencia": 0, "cultura": 0, "producao": 0, "felicidade": 0, "comida": 1}
	achados = VALIDADOR.conferir_maravilha(item, conjunto)
	_ok(achados.size() == 1 and achados[0].contains("comida") and achados[0].contains("rendimento"), "recusa chave de efeito inventada no rendimento e nomeia a chave comida", _ascii(_j(achados)))
	item = _maravilha_base()
	var renda: Dictionary = item["rendimento"]
	renda["felicidade"] = 9
	achados = VALIDADOR.conferir_maravilha(item, conjunto)
	_ok(achados.size() == 1 and achados[0].contains("felicidade") and achados[0].contains("0..5"), "recusa rendimento fora da faixa 0 a 5 e diz a chave e a faixa", _ascii(_j(achados)))
	item = _maravilha_base()
	item["nome"] = "Grandes Pirâmides" + TRAVESSAO
	achados = VALIDADOR.conferir_maravilha(item, conjunto)
	_ok(achados.size() == 1 and achados[0].contains("travessao"), "recusa nome de maravilha com travessao", _ascii(_j(achados)))
	var terceiro := _maravilha_base()
	terceiro["id"] = "jardins_suspensos"
	var nomes: Array = [_maravilha_base(), terceiro]
	achados = VALIDADOR.conferir_nomes_repetidos(nomes, "maravilha", ARQUIVO_MARAVILHAS)
	_ok(achados.size() == 1 and achados[0].contains("nome") and achados[0].contains("repetido"), "recusa nome de maravilha repetido e diz os dois ids", _ascii(_j(achados)))


func _provar_recurso_ruim() -> void:
	var vocabulario := _vocabulario_do_esquema()
	var item := _recurso_base()
	item["terreno"] = "deserto"
	var achados := VALIDADOR.conferir_recurso(item, vocabulario)
	_ok(achados.size() == 1 and achados[0].contains("terreno") and achados[0].contains("deserto"), "recusa terreno fora dos seis tipos de scripts/sim/mapa.gd e diz qual veio", _ascii(_j(achados)))
	item = _recurso_base()
	item["tipo"] = "lendario"
	achados = VALIDADOR.conferir_recurso(item, vocabulario)
	_ok(achados.size() == 1 and achados[0].contains("tipo") and achados[0].contains("lendario"), "recusa tipo de recurso fora de bonus, luxo e estrategico", _ascii(_j(achados)))
	item = _recurso_base()
	item["raridade"] = "mitica"
	achados = VALIDADOR.conferir_recurso(item, vocabulario)
	_ok(achados.size() == 1 and achados[0].contains("raridade") and achados[0].contains("mitica"), "recusa raridade de recurso fora de comum, incomum e raro", _ascii(_j(achados)))
	item = _recurso_base()
	item["id"] = "Trigo"
	achados = VALIDADOR.conferir_recurso(item, vocabulario)
	_ok(achados.size() == 1 and achados[0].contains("ASCII"), "recusa id de recurso com maiuscula", _ascii(_j(achados)))
	item = _recurso_base()
	item.erase("terreno")
	achados = VALIDADOR.conferir_recurso(item, vocabulario)
	_ok(achados.size() == 1 and achados[0].contains("terreno"), "recusa recurso sem o campo obrigatorio terreno", _ascii(_j(achados)))
	item = _recurso_base()
	var renda: Dictionary = item["rendimento"]
	renda.erase("felicidade")
	achados = VALIDADOR.conferir_recurso(item, vocabulario)
	_ok(achados.size() == 1 and achados[0].contains("sem a chave felicidade"), "recusa rendimento de recurso sem a chave felicidade e diz qual falta", _ascii(_j(achados)))
