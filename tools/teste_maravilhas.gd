extends SceneTree

# Prova do contrato de maravilhas e recursos e da maravilha dentro da partida: as entidades
# maravilha e recurso de data/schema/v2.json, os arquivos data/sim/maravilhas.json e
# data/sim/recursos.json, as checagens cruzadas que tools/validar.gd roda no dado e, no fim, a
# partida de verdade que carrega o catalogo, bloqueia a obra por tecnologia e por corrida, soma
# rendimento, felicidade e Legado, e leva a obra na assinatura e no retrato.
# A primeira metade le o esquema, os dois arquivos de data, o vocabulario de terreno do modelo
# (scripts/sim/mapa.gd), a arvore de tecnologias e a proposta de conteudo; confere o dado real e
# injeta dado ruim nas mesmas funcoes estaticas que o validador chama, para a prova negativa
# provar o validador, e nao uma copia da regra.
# A segunda metade sobe partidas pequenas com JOGO.new() e pergunta a elas pelo mesmo caminho do
# painel: comando entra, estado sai. Nada de tela, nada de esperar quadro.
# Nao abre janela, nao altera arquivo nenhum e imprime so ASCII.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_maravilhas.gd

const VALIDADOR := preload("res://tools/validar.gd")
const MAPA := preload("res://scripts/sim/mapa.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const MARAVILHAS := preload("res://scripts/sim/maravilhas.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")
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
# Partida pequena de proposito: 24x18 e o tamanho pequeno do contrato, e partida sem oponentes
# pedidos nasce com dois donos, que e o que a corrida da maravilha precisa para ter um rival.
const SEMENTE := 20261201
const LARGURA := 24
const ALTURA := 18
const TOTAL_ESPERADO := 59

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
	_conferir_catalogo_da_partida()
	_conferir_tecnologia()
	_conferir_obra_unica()
	_conferir_rendimento_e_felicidade()
	_conferir_legado_e_vitoria()
	_conferir_retrato()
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


# ------------------------------------------------------------------ a maravilha dentro da partida
#
# Daqui para baixo a prova nao confere tabela: sobe uma partida de verdade e pergunta a ela. O
# caminho e o do painel, comando entra e estado sai, e o que se le e o estado do mundo.

func _nova_partida():
	# Partida pequena com o catalogo do disco. `iniciar` recusar aqui seria falha do projeto, e nao
	# da regra que esta prova mede: as provas seguintes falham com motivo, sem derrubar o arquivo.
	var j = JOGO.new()
	var iniciou: bool = j.iniciar(SEMENTE, LARGURA, ALTURA)
	if not iniciou:
		print("FALHOU a partida de %dx%d da prova de integracao nao iniciou" % [LARGURA, ALTURA])
	return j


# Funda a cidade do dono com o colono que a partida deu a ele, pelo mesmo comando que o painel
# manda. -1 quer dizer que nao fundou, e a prova que chamou mostra o motivo.
func _fundar(j, dono: int) -> int:
	var colono: Dictionary = {}
	for bruto in j.unidades:
		var unidade: Dictionary = bruto
		if String(unidade.get("tipo", "")) == "colono" and int(unidade.get("dono", -1)) == dono:
			colono = unidade
			break
	if colono.is_empty():
		return -1
	var casa: Vector2i = colono.tile
	var resposta: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": dono})
	if not bool(resposta.get("ok", false)):
		return -1
	var c: Dictionary = j.cidade_no_tile(casa)
	if c.is_empty():
		return -1
	return int(c.id)


# A tecnologia entra na lista de concluidas do dono, que e a fonte que disponibilidade() le.
# Pesquisar de verdade custaria dezenas de turnos por obra, e o que esta prova mede e o que muda
# DEPOIS da pesquisa, nao quanto custa pesquisar.
func _liberar(j, dono: int, tec_id: String) -> void:
	var de_todos: Dictionary = j.pesquisa
	if not de_todos.has(dono):
		return
	var do_dono: Dictionary = de_todos[dono]
	var prontas: Array = do_dono.get("concluidas", [])
	if not prontas.has(tec_id):
		prontas.append(tec_id)
	do_dono["concluidas"] = prontas


func _enfileirar(j, cidade_id: int, item: String, dono := 0) -> Dictionary:
	return j.executar({"tipo": "produzir", "cidade": cidade_id, "item": item, "jogador": dono})


# A fila da cidade ja tem a obra: adiantar o progresso ao custo inteiro e o que permite fechar a
# maravilha num passo so, sem vinte turnos de producao na prova.
func _pagar_obra(j, cidade_id: int) -> void:
	var c: Dictionary = j.cidade_por_id(cidade_id)
	var fila := String(c.get("fila", ""))
	if fila == "":
		return
	var item: Dictionary = j._item_do_catalogo(fila)
	if item.is_empty():
		return
	c["progresso"] = int(item.custo)


# A producao de um turno desta cidade, pela mesma funcao que abrir_turno chama: a conclusao passa
# pelo caminho de verdade, com a corrida da maravilha resolvida no ponto certo.
func _passo_de_producao(j, cidade_id: int) -> void:
	var c: Dictionary = j.cidade_por_id(cidade_id)
	if c.is_empty():
		return
	j._produzir_cidade(c, [])


# Enfileira, paga e conclui a obra num passo. Devolve se o mundo ficou com a maravilha erguida.
func _erguer_obra(j, cidade_id: int, item: String, dono := 0) -> bool:
	var resposta: Dictionary = _enfileirar(j, cidade_id, item, dono)
	if not bool(resposta.get("ok", false)):
		return false
	_pagar_obra(j, cidade_id)
	_passo_de_producao(j, cidade_id)
	return MARAVILHAS.construida(j.maravilhas, item)


# A ficha crua do arquivo, para a prova comparar o que a partida carregou com o que esta escrito,
# e nao com uma copia da tabela.
func _ficha_do_arquivo(id: String) -> Dictionary:
	for bruto in maravilhas:
		var ficha: Dictionary = bruto
		if String(ficha.get("id", "")) == id:
			return ficha
	return {}


# As linhas de um tipo da lista de producao, por id, para a prova olhar o que interessa sem varrer
# a lista de quarenta e quatro itens em cada conferencia.
func _linhas_do_tipo(lista: Array, tipo: String) -> Dictionary:
	var saida := {}
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var linha: Dictionary = bruto
		if String(linha.get("tipo", "")) == tipo:
			saida[String(linha.get("id", ""))] = linha
	return saida


func _conferir_catalogo_da_partida() -> void:
	var j = _nova_partida()
	var faltando: Array[String] = []
	var erradas: Array[String] = []
	for bruto in maravilhas:
		var ficha: Dictionary = bruto
		var id := String(ficha.get("id", ""))
		if not j.catalogo_maravilhas.has(id):
			faltando.append(id)
			continue
		if MARAVILHAS.custo(j.catalogo_maravilhas, id) != int(ficha.get("custo", -1)):
			erradas.append(id)
	_ok(faltando.is_empty() and erradas.is_empty() and j.catalogo_maravilhas.size() == maravilhas.size(), "a partida nova carrega as 6 maravilhas do arquivo no catalogo, com o custo da ficha", _ascii("faltando=%s custo=%s" % [_j(faltando), _j(erradas)]))
	_ok(j.maravilhas.is_empty(), "a lista de maravilhas do mundo nasce vazia na partida nova", "veio com %d" % j.maravilhas.size())
	var piramides := _ficha_do_arquivo("grandes_piramides")
	var item: Dictionary = j._item_do_catalogo("grandes_piramides")
	_ok(String(item.get("tipo", "")) == "maravilha" and int(item.get("custo", -1)) == int(piramides.get("custo", -2)) and String(item.get("nome", "")) == String(piramides.get("nome", "")), "a fila de producao aceita maravilha: o item sai com tipo maravilha, nome e custo da ficha", _ascii(str(item)))
	var cidade_id := _fundar(j, 0)
	var da_cidade := _linhas_do_tipo(j.opcoes_da_cidade(cidade_id), "maravilha")
	var problemas: Array[String] = []
	for bruto in maravilhas:
		var ficha: Dictionary = bruto
		var id := String(ficha.get("id", ""))
		if not da_cidade.has(id):
			problemas.append(id + " fora da lista")
			continue
		var linha: Dictionary = da_cidade[id]
		if int(linha.get("custo", -1)) != int(ficha.get("custo", -2)):
			problemas.append(id + " custo")
		if int(linha.get("legado", -1)) != MARAVILHAS.pontos_de_legado(j.catalogo_maravilhas, id):
			problemas.append(id + " legado")
		# A linha da tela e a consulta que decide tem de dizer o mesmo motivo: e a prova de que a
		# lista de producao nao guarda uma segunda copia da regra de bloqueio.
		var consulta: Dictionary = j.disponibilidade(cidade_id, id)
		if String(linha.get("bloqueio", "")) != String(consulta.get("motivo", "")):
			problemas.append(id + " bloqueio")
	_ok(da_cidade.size() == maravilhas.size() and problemas.is_empty(), "a lista de producao da cidade traz as 6 maravilhas, com custo e Legado da ficha e o bloqueio igual ao da consulta", _ascii(_j(problemas)))
	var do_dono := _linhas_do_tipo(j.opcoes_producao(0), "maravilha")
	_ok(do_dono.size() == maravilhas.size(), "a lista de producao do dono, sem cidade, tambem traz as 6 maravilhas", "veio com %d" % do_dono.size())


func _conferir_tecnologia() -> void:
	var j = _nova_partida()
	var cidade_id := _fundar(j, 0)
	var ficha := _ficha_do_arquivo("jardins_suspensos")
	var exige := String(ficha.get("requer_tecnologia", ""))
	var nome_da_tecnologia := String(j.tecnologias.get(exige, {}).get("nome", exige))
	var esperado := "exige a tecnologia " + nome_da_tecnologia
	var antes: Dictionary = j.disponibilidade(cidade_id, "jardins_suspensos")
	_ok(not bool(antes.get("pode", true)) and String(antes.get("motivo", "")) == esperado, "sem a pesquisa, a maravilha fica bloqueada e o motivo diz a tecnologia exigida", _ascii("motivo=\"%s\" esperado=\"%s\"" % [String(antes.get("motivo", "")), esperado]))
	_liberar(j, 0, exige)
	var depois: Dictionary = j.disponibilidade(cidade_id, "jardins_suspensos")
	_ok(bool(depois.get("pode", false)) and String(depois.get("motivo", "")) == "", "concluida a tecnologia, a mesma consulta libera a maravilha sem motivo", _ascii(str(depois)))


func _conferir_obra_unica() -> void:
	var j = _nova_partida()
	var minha := _fundar(j, 0)
	var do_rival := _fundar(j, 1)
	var id := "jardins_suspensos"
	_liberar(j, 0, "matematica")
	var assinatura_antes: String = j.assinatura()
	var resposta: Dictionary = _enfileirar(j, minha, id, 0)
	var enfileirou := bool(resposta.get("ok", false)) and String(j.cidade_por_id(minha).get("fila", "")) == id
	_pagar_obra(j, minha)
	_passo_de_producao(j, minha)
	var entrada: Dictionary = MARAVILHAS.erguida(j.maravilhas, id)
	_ok(enfileirou and j.maravilhas.size() == 1 and String(entrada.get("id", "")) == id and int(entrada.get("dono", -1)) == 0 and int(entrada.get("cidade", -1)) == minha and int(entrada.get("turno", -1)) == int(j.turno), "a maravilha enfileirada por comando e concluida no turno entra na lista do mundo com id, dono, cidade e turno", _ascii("resposta=%s lista=%s" % [str(resposta), str(j.maravilhas)]))
	var repetida: Dictionary = j.disponibilidade(minha, id)
	_ok(not bool(repetida.get("pode", true)) and String(repetida.get("motivo", "")) == "já construída por você", "a mesma cidade que ja ergueu consulta de novo e recebe o motivo de ja construida por voce", _ascii(str(repetida)))
	var nome_do_povo: String = j.nome_do_dono(0)
	var do_outro: Dictionary = j.disponibilidade(do_rival, id)
	_ok(do_rival >= 0 and not bool(do_outro.get("pode", true)) and String(do_outro.get("motivo", "")) == "já construída por " + nome_do_povo, "a cidade do outro povo consulta a mesma maravilha e o motivo diz o nome de quem a ergueu", _ascii("rival=%d motivo=\"%s\" povo=\"%s\"" % [do_rival, String(do_outro.get("motivo", "")), nome_do_povo]))
	# Concluir a mesma obra de novo, numa cidade que ja tem a entrada no mundo: a corrida e
	# resolvida antes de a lista crescer, entao o mundo continua com uma entrada so e a fila cai.
	var c: Dictionary = j.cidade_por_id(minha)
	c["fila"] = id
	c["progresso"] = 0
	_pagar_obra(j, minha)
	_passo_de_producao(j, minha)
	_ok(j.maravilhas.size() == 1 and String(c.get("fila", "")) == "" and int(c.get("progresso", -1)) == 0, "fechar a mesma maravilha de novo nao duplica a entrada no mundo e derruba a fila e o progresso", _ascii("lista=%d fila=\"%s\" progresso=%d" % [j.maravilhas.size(), String(c.get("fila", "")), int(c.get("progresso", -1))]))
	var assinatura_depois: String = j.assinatura()
	var linha_da_obra := "%s:0:%d" % [id, minha]
	_ok(not assinatura_antes.contains("maravilhas=") and assinatura_depois.contains("maravilhas=") and assinatura_depois.contains(linha_da_obra), "a assinatura so ganha a linha maravilhas depois da obra, no formato id:dono:cidade", _ascii(assinatura_depois))


func _conferir_rendimento_e_felicidade() -> void:
	var j = _nova_partida()
	var cidade_id := _fundar(j, 0)
	for tec in ["matematica", "teologia", "astronomia"]:
		_liberar(j, 0, String(tec))
	var felicidade_antes: int = j.felicidade_da_cidade(cidade_id)
	# A ciencia do turno passa pela alavanca de diagnostico (jogo.gd, multiplicador_de_ciencia,
	# 1.5 por padrao), entao a conta exata da parcela da maravilha so fecha com ela em 1.0: sem
	# isso a obra de +2 de ciencia aparece como +3 na barra, e a prova mediria a alavanca.
	j.multiplicador_de_ciencia = 1.0
	var renda_antes: Dictionary = j.rendimento(0)
	var ergueu_jardins := _erguer_obra(j, cidade_id, "jardins_suspensos")
	var detalhe: Dictionary = j.cidade_detalhe(cidade_id)
	_ok(ergueu_jardins and j.felicidade_da_cidade(cidade_id) == felicidade_antes + 2 and int(detalhe.get("felicidade_maravilhas", -1)) == 2, "os Jardins Suspensos somam 2 de felicidade na cidade que pagou a obra, na parcela propria", _ascii("antes=%d depois=%d parcela=%s" % [felicidade_antes, j.felicidade_da_cidade(cidade_id), str(detalhe.get("felicidade_maravilhas", -1))]))
	var lista_do_detalhe: Array = detalhe.get("maravilhas", [])
	var achou := false
	for bruto in lista_do_detalhe:
		var obra: Dictionary = bruto
		if String(obra.get("id", "")) == "jardins_suspensos":
			achou = true
	_ok(achou and lista_do_detalhe.size() == 1, "a ficha da cidade lista a obra que ela ergueu no campo maravilhas", _ascii(str(lista_do_detalhe)))
	var ergueu_catedral := _erguer_obra(j, cidade_id, "catedral_notre_dame")
	var detalhe_dois: Dictionary = j.cidade_detalhe(cidade_id)
	var lista_dois: Array = detalhe_dois.get("maravilhas", [])
	_ok(ergueu_catedral and j.felicidade_da_cidade(cidade_id) == felicidade_antes + 4 and int(detalhe_dois.get("felicidade_maravilhas", -1)) == 4 and lista_dois.size() == 2, "Notre Dame soma mais 2 de felicidade, e as duas obras aparecem na parcela da cidade", _ascii("depois=%d parcela=%s" % [j.felicidade_da_cidade(cidade_id), str(detalhe_dois.get("felicidade_maravilhas", -1))]))
	# Antikythera rende ciencia e Notre Dame rende cultura: o rendimento do dono sobe nessas duas
	# chaves e nao no ouro, que nenhuma das seis maravilhas do arquivo rende.
	_erguer_obra(j, cidade_id, "maquina_antikythera")
	var renda_depois: Dictionary = j.rendimento(0)
	_ok(int(renda_depois.ciencia) == int(renda_antes.ciencia) + 2 and int(renda_depois.cultura) == int(renda_antes.cultura) + 2 and int(renda_depois.ouro) == int(renda_antes.ouro), "o rendimento do dono sobe em ciencia e cultura com as obras erguidas e o ouro nao muda", _ascii("antes=%s depois=%s" % [str(renda_antes), str(renda_depois)]))
	# Nenhuma das seis rende ouro, entao a linha do ouro so se prova com uma ficha injetada. A
	# copia do catalogo e local de proposito: o modulo guarda a tabela em cache estatico, e mexer
	# no dicionario compartilhado contaminaria as outras partidas deste arquivo.
	var catalogo_local: Dictionary = j.catalogo_maravilhas.duplicate(true)
	var id_do_ouro := "obra_de_ouro_da_prova"
	catalogo_local[id_do_ouro] = {
		"id": id_do_ouro, "nome": "Obra de ouro da prova", "custo": 100,
		"requer_tecnologia": "matematica",
		"rendimento": {"ouro": 3, "ciencia": 0, "cultura": 0, "producao": 0, "felicidade": 0},
	}
	j.catalogo_maravilhas = catalogo_local
	j.maravilhas.append(MARAVILHAS.entrada_nova(id_do_ouro, 0, cidade_id, int(j.turno)))
	var renda_com_ouro: Dictionary = j.rendimento(0)
	_ok(int(renda_com_ouro.ouro) == int(renda_depois.ouro) + 3 and int(renda_com_ouro.ciencia) == int(renda_depois.ciencia) and int(renda_com_ouro.cultura) == int(renda_depois.cultura), "o ouro da obra entra no rendimento do dono: ficha injetada, porque nenhuma das seis rende ouro", _ascii("antes=%s depois=%s" % [str(renda_depois), str(renda_com_ouro)]))


func _conferir_legado_e_vitoria() -> void:
	var j = _nova_partida()
	var cidade_id := _fundar(j, 0)
	for tec in ["matematica", "teologia"]:
		_liberar(j, 0, String(tec))
	var antes: Dictionary = j.estado_para_vitoria()
	var legado_antes := VITORIA.legado_do_dono(antes, 0)
	var esperado := 0
	for obra in ["jardins_suspensos", "catedral_notre_dame"]:
		_erguer_obra(j, cidade_id, String(obra))
		esperado += MARAVILHAS.pontos_de_legado(j.catalogo_maravilhas, String(obra))
	var depois: Dictionary = j.estado_para_vitoria()
	var legado_depois := VITORIA.legado_do_dono(depois, 0)
	_ok(esperado > 0 and legado_depois == legado_antes + esperado, "o Legado do dono sobe pela soma dos pontos_de_legado das obras que ele ergueu", _ascii("antes=%d depois=%d esperado=%d" % [legado_antes, legado_depois, esperado]))
	var da_vitoria: Array = depois.get("maravilhas", [])
	var problemas: Array[String] = []
	for bruto in da_vitoria:
		if typeof(bruto) != TYPE_DICTIONARY:
			problemas.append("entrada que nao e dicionario")
			continue
		var obra: Dictionary = bruto
		var id := String(obra.get("id", ""))
		if int(obra.get("dono", -1)) != 0:
			problemas.append(id + " dono=" + str(obra.get("dono", -1)))
		if int(obra.get("pontos", -1)) != MARAVILHAS.pontos_de_legado(j.catalogo_maravilhas, id):
			problemas.append(id + " pontos=" + str(obra.get("pontos", -1)))
	_ok(da_vitoria.size() == 2 and problemas.is_empty(), "o retrato da vitoria leva as duas obras com dono e pontos ja calculados pela partida", _ascii(_j(problemas)))


func _conferir_retrato() -> void:
	var j = _nova_partida()
	var cidade_id := _fundar(j, 0)
	_liberar(j, 0, "matematica")
	_enfileirar(j, cidade_id, "jardins_suspensos", 0)
	# A fila ja tem a obra com a conta fechada: quem entrega a maravilha e o avanco do turno, que
	# passa por _produzir_cidade como no jogo, e nao um atalho da prova.
	_pagar_obra(j, cidade_id)
	j.avancar_turno()
	var entrada: Dictionary = MARAVILHAS.erguida(j.maravilhas, "jardins_suspensos")
	var retrato: Dictionary = j.retrato()
	var na_memoria: Array = retrato.get("maravilhas", [])
	var achou := false
	for bruto in na_memoria:
		var obra: Dictionary = bruto
		if String(obra.get("id", "")) == "jardins_suspensos":
			achou = true
	_ok(not entrada.is_empty() and achou and na_memoria.size() == 1, "o retrato da partida guarda a maravilha erguida durante o turno", _ascii("lista=%s retrato=%s" % [str(j.maravilhas), str(na_memoria)]))
	var arquivo: Dictionary = j.retrato_para_arquivo()
	var outro = JOGO.new()
	var carregou: bool = outro.carregar_retrato(arquivo)
	var relida: Dictionary = MARAVILHAS.erguida(outro.maravilhas, "jardins_suspensos")
	var dono_salvo := int(entrada.get("dono", -1))
	var cidade_salva := int(entrada.get("cidade", -1))
	var turno_salvo := int(entrada.get("turno", -1))
	_ok(carregou and outro.maravilhas.size() == 1 and int(relida.get("dono", -2)) == dono_salvo and int(relida.get("cidade", -2)) == cidade_salva and int(relida.get("turno", -2)) == turno_salvo, "carregar o retrato da partida devolve a obra com o mesmo dono, a mesma cidade e o mesmo turno", _ascii("carregou=%s lista=%s esperado=dono %d cidade %d turno %d" % [str(carregou), str(outro.maravilhas), dono_salvo, cidade_salva, turno_salvo]))
	# Save anterior a esta fatia: a chave nao existe, e a ausencia e lista vazia, que e o mundo
	# sem maravilha que aquela partida tinha.
	var anterior: Dictionary = arquivo.duplicate(true)
	anterior.erase("maravilhas")
	var terceiro = JOGO.new()
	var carregou_anterior: bool = terceiro.carregar_retrato(anterior)
	_ok(carregou_anterior and terceiro.maravilhas.is_empty(), "retrato sem a chave maravilhas carrega sem erro e com a lista do mundo vazia", _ascii("carregou=%s lista=%s" % [str(carregou_anterior), str(terceiro.maravilhas)]))
