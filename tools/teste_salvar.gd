extends SceneTree
# Prova da gravação e da leitura: envelope, versão, migração da v1 para a v2 e da v2 para a v3,
# ida e volta, memória da névoa, recusas, conferência e o ciclo completo de uma partida real
# com território.
# Roda sem tela: Godot --headless --path . --script tools/teste_salvar.gd --quit
# Contrato: docs/estudio/10-salvar-carregar.md

const SALVAR := preload("res://scripts/sim/salvar.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
# user:// para a suíte não deixar arquivo temporário dentro do projeto.
const PASTA := "user://teste_salvar"
const ARQ := PASTA + "/partida.json"
# Pasta da versão antiga da suíte, apagada na limpeza para não sobrar nada em build/.
const PASTA_NO_PROJETO := "res://build/teste_salvar"
const SEMENTE := 20261202

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste do salvar ==")
	_limpar()
	DirAccess.make_dir_recursive_absolute(PASTA)
	_conferir_versao()
	_conferir_montar()
	_conferir_migrar()
	_conferir_ida_e_volta()
	_conferir_envelope_v1()
	_conferir_pasta_criada()
	_conferir_arquivo_ausente()
	_conferir_lixo()
	_conferir_versao_diferente()
	_conferir_envelope_sem_estado()
	_conferir_conferir()
	_conferir_caminho_impossivel()
	_conferir_partida_real()
	_conferir_arquivo_v1_territorio()
	_conferir_arquivo_v2_sem_nevoa()
	_limpar()
	_ok(not DirAccess.dir_exists_absolute(PASTA), "a pasta temporaria em user:// foi apagada no fim")
	_ok(not DirAccess.dir_exists_absolute(PASTA_NO_PROJETO), "o projeto nao guarda pasta temporaria da suite")
	print("")
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DO SALVAR FALHOU")
		quit(1)
	else:
		print("TESTE DO SALVAR OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _estado_exemplo() -> Dictionary:
	# Estado no formato do retrato de jogo.gd, mas com tile em {x, y},
	# que é como o JSON guarda a casa. Acentuação de propósito, para provar UTF-8.
	return {
		"semente": 20261201,
		"turno": 12,
		"jogadores": [
			{"id": 0, "nome": "Jogador", "ouro": 20},
			{"id": 1, "nome": "Rival", "ouro": 18},
		],
		"unidades": [
			{"id": 1, "dono": 0, "tipo": "guerreiro", "tile": {"x": 8, "y": 5}, "movimentos": 2, "vida": 100, "forca": 10},
			{"id": 2, "dono": 0, "tipo": "colono", "tile": {"x": 7, "y": 6}, "movimentos": 3, "vida": 100, "forca": 5},
			{"id": 3, "dono": 1, "tipo": "guerreiro", "tile": {"x": 21, "y": 14}, "movimentos": 1, "vida": 80, "forca": 12},
		],
		"cidades": [
			{
				"id": 4, "dono": 0, "nome": "Nínive", "tile": {"x": 9, "y": 7},
				"populacao": 1, "vida": 250, "fila": "guerreiro",
				"tiles": [{"x": 9, "y": 7}, {"x": 10, "y": 7}, {"x": 9, "y": 8}],
				"raio": 1, "cultura_gasta": 4,
			},
		],
		"pesquisa": {"0": {"atual": "escrita", "acumulado": 3, "concluidas": []}},
		"eventos": ["turno 1: fundação da capital"],
	}


# Estado no formato da versão 1: a cidade não conhecia território nenhum.
func _estado_v1() -> Dictionary:
	var estado: Dictionary = _estado_exemplo()
	for cidade_bruta in estado["cidades"]:
		var cidade: Dictionary = cidade_bruta
		cidade.erase("tiles")
		cidade.erase("raio")
		cidade.erase("cultura_gasta")
	return estado


# Comparação fundo a fundo tolerante a número: o JSON devolve 12 como 12.0.
func _mesmo(a: Variant, b: Variant) -> bool:
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		var da: Dictionary = a
		var db: Dictionary = b
		if da.size() != db.size():
			return false
		for chave in da.keys():
			if not db.has(chave):
				return false
			if not _mesmo(da[chave], db[chave]):
				return false
		return true
	if typeof(a) == TYPE_ARRAY and typeof(b) == TYPE_ARRAY:
		var la: Array = a
		var lb: Array = b
		if la.size() != lb.size():
			return false
		for indice in range(la.size()):
			if not _mesmo(la[indice], lb[indice]):
				return false
		return true
	if _numero(a) and _numero(b):
		return is_equal_approx(float(a), float(b))
	return a == b


func _numero(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


func _escrever(caminho: String, texto: String) -> void:
	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return
	arquivo.store_string(texto)
	arquivo.close()


# Apaga só a pasta da suíte: build/ guarda o executável exportado e não pode ir junto.
func _limpar() -> void:
	_apagar(PASTA)
	_apagar(PASTA_NO_PROJETO)


func _apagar(caminho: String) -> void:
	if not DirAccess.dir_exists_absolute(caminho):
		return
	var pasta: DirAccess = DirAccess.open(caminho)
	if pasta == null:
		return
	pasta.list_dir_begin()
	var nomes: Array = []
	var nome: String = pasta.get_next()
	while nome != "":
		nomes.append(nome)
		nome = pasta.get_next()
	pasta.list_dir_end()
	for n: String in nomes:
		var filho: String = caminho + "/" + n
		if DirAccess.dir_exists_absolute(filho):
			_apagar(filho)
		else:
			DirAccess.remove_absolute(filho)
	DirAccess.remove_absolute(caminho)


func _conferir_versao() -> void:
	var script: GDScript = SALVAR
	_ok(String(script.get_global_name()) == "Salvar", "o modulo registra class_name Salvar")
	_ok(SALVAR.versao() == 3, "versao() devolve 3, veio %d" % SALVAR.versao())
	_ok(typeof(SALVAR.versao()) == TYPE_INT, "versao() devolve int")
	_ok(SALVAR.VERSAO_MINIMA == 1, "VERSAO_MINIMA vale 1, veio %d" % SALVAR.VERSAO_MINIMA)
	_ok(typeof(SALVAR.VERSAO_MINIMA) == TYPE_INT, "VERSAO_MINIMA e int")
	_ok(SALVAR.versao() > SALVAR.VERSAO_MINIMA, "a versao atual e maior que a minima que a leitura aceita")
	var todas_estaticas := true
	var nomes: Array = []
	for metodo: Dictionary in script.get_script_method_list():
		if (int(metodo["flags"]) & METHOD_FLAG_STATIC) == 0:
			todas_estaticas = false
		nomes.append(String(metodo["name"]))
	_ok(todas_estaticas, "todas as funcoes do modulo sao estaticas")
	_ok(nomes.has("migrar"), "o modulo expoe a funcao migrar")


func _conferir_montar() -> void:
	var estado: Dictionary = _estado_exemplo()
	var antes: int = hash(estado)
	var envelope: Dictionary = SALVAR.montar(estado)
	_ok(envelope.size() == 3, "o envelope tem as tres chaves, veio %d" % envelope.size())
	_ok(int(envelope.get("versao", 0)) == 3, "o envelope nasce com versao 3")
	_ok(int(envelope.get("versao", 0)) == SALVAR.versao(), "a versao do envelope e a de versao()")
	_ok(typeof(envelope.get("estado", null)) == TYPE_DICTIONARY, "o envelope carrega o estado")
	_ok(_mesmo(envelope.get("estado", {}), estado), "o estado do envelope e igual ao recebido")
	_ok(hash(estado) == antes, "montar nao altera o dicionario recebido")
	_ok(_mesmo(estado, _estado_exemplo()), "o estado recebido continua igual depois de montar")
	var gravado_em: String = envelope.get("gravado_em", "")
	_ok(gravado_em.length() == 20 and gravado_em.contains("T") and gravado_em.ends_with("Z"), "gravado_em e ISO 8601 em UTC, veio " + gravado_em)
	var copia: Dictionary = envelope.get("estado", {})
	copia["turno"] = 99
	_ok(int(estado.get("turno", 0)) == 12, "o envelope guarda copia e nao a referencia do estado")


func _conferir_migrar() -> void:
	var v1: Dictionary = _estado_v1()
	var antes: int = hash(v1)
	var migrado: Dictionary = SALVAR.migrar(v1, 1)
	_ok(not is_same(v1, migrado), "migrar(1) devolve um dicionario novo")
	_ok(hash(v1) == antes, "migrar(1) nao altera o dicionario recebido")
	var original: Dictionary = v1["cidades"][0]
	_ok(not original.has("raio"), "a cidade original continua sem raio")
	_ok(not original.has("cultura_gasta"), "a cidade original continua sem cultura_gasta")
	_ok(not original.has("tiles"), "a cidade original continua sem tiles")

	var cidades: Array = migrado.get("cidades", [])
	_ok(cidades.size() == 1, "migrar(1) mantem a cidade, veio %d" % cidades.size())
	var cidade: Dictionary = cidades[0]
	_ok(int(cidade.get("raio", -1)) == 1, "migrar(1) acrescenta raio 1, veio %d" % int(cidade.get("raio", -1)))
	_ok(int(cidade.get("cultura_gasta", -1)) == 0, "migrar(1) acrescenta cultura_gasta 0")
	_ok(not cidade.has("tiles"), "migrar(1) deixa tiles como estava, sem inventar territorio")
	_ok(_mesmo(migrado.get("unidades", []), v1.get("unidades", [])), "migrar(1) preserva as unidades")
	_ok(_mesmo(migrado.get("pesquisa", {}), v1.get("pesquisa", {})), "migrar(1) preserva a pesquisa")
	_ok(int(migrado.get("turno", 0)) == 12, "migrar(1) preserva o turno")

	# Duplicata profunda: mexer no resultado não pode contaminar a origem.
	cidade["nome"] = "Outra"
	cidade["raio"] = 3
	_ok(String(original.get("nome", "")) == "Nínive", "mexer na cidade migrada nao mexe no original")
	_ok(not original.has("raio"), "acrescentar raio na migrada nao cria raio no original")

	# Versão 2 para 3: cópia igual, mas não o mesmo objeto, e sem inventar a memória da névoa.
	var v2: Dictionary = _estado_exemplo()
	var copia: Dictionary = SALVAR.migrar(v2, 2)
	_ok(_mesmo(copia, v2), "migrar(2) devolve copia igual ao estado")
	_ok(not is_same(copia, v2), "migrar(2) devolve um dicionario novo")
	_ok(not copia.has("explorado"), "migrar(2) nao inventa o explorado que o arquivo nao guardava")
	_ok(not is_same(copia["cidades"], v2["cidades"]), "a copia da v2 tambem separa a lista de cidades")
	copia["turno"] = 99
	var copia_cidade: Dictionary = copia["cidades"][0]
	copia_cidade["nome"] = "Outra"
	var original_v2: Dictionary = v2["cidades"][0]
	_ok(int(v2.get("turno", 0)) == 12, "mexer na copia da v2 nao altera o turno original")
	_ok(String(original_v2.get("nome", "")) == "Nínive", "mexer na copia da v2 nao altera a cidade original")

	# Versão desconhecida: duplicata, sem tocar no estado.
	var estranha_zero: Dictionary = SALVAR.migrar(v1, 0)
	_ok(_mesmo(estranha_zero, v1), "migrar(0) devolve o estado igual, sem mexer")
	_ok(not is_same(estranha_zero, v1), "migrar(0) devolve um dicionario novo")
	var estranha_nove: Dictionary = SALVAR.migrar(v1, 9)
	_ok(_mesmo(estranha_nove, v1), "migrar(9) devolve o estado igual, sem mexer")
	_ok(not (estranha_nove["cidades"][0] as Dictionary).has("raio"), "migrar(9) nao completa o raio")


func _conferir_ida_e_volta() -> void:
	var estado: Dictionary = _estado_exemplo()
	var envelope: Dictionary = SALVAR.montar(estado)
	var r: Dictionary = SALVAR.gravar(ARQ, envelope)
	_ok(bool(r.get("ok", false)), "gravar devolve ok=true, motivo: " + String(r.get("motivo", "")))
	_ok(String(r.get("motivo", "x")).is_empty(), "gravar com sucesso devolve motivo vazio")
	_ok(FileAccess.file_exists(ARQ), "o arquivo existe depois de gravar")

	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(ARQ)
	_ok(bytes.size() > 3, "o arquivo tem conteudo")
	_ok(not (bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF), "o arquivo foi gravado sem BOM")

	var texto: String = FileAccess.get_file_as_string(ARQ)
	_ok(texto.contains("\n\t"), "o JSON foi gravado indentado com tabulacao")
	_ok(JSON.parse_string(texto) != null, "o texto gravado e JSON valido")
	_ok(texto.contains("\"estado\"") and texto.contains("\"versao\""), "o arquivo guarda o envelope, nao o estado solto")
	_ok(texto.contains("\"tiles\""), "o arquivo v3 guarda o territorio da cidade")

	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "ler devolve ok=true, motivo: " + String(lido.get("motivo", "")))
	_ok(String(lido.get("motivo", "x")).is_empty(), "ler com sucesso devolve motivo vazio")
	_ok(lido.size() == 4, "ler devolve ok, motivo, estado e versao_origem, veio %d" % lido.size())
	_ok(int(lido.get("versao_origem", -1)) == 3, "ler um envelope v3 devolve versao_origem 3, veio %d" % int(lido.get("versao_origem", -1)))
	_ok(typeof(lido.get("versao_origem", null)) == TYPE_INT, "versao_origem e int")
	_ok(lido.has("ok") and lido.has("estado"), "o chamador antigo continua achando ok e estado")
	_ok(_mesmo(lido.get("estado", {}), estado), "ida e volta devolve o estado igual ao original")

	var voltado: Dictionary = lido.get("estado", {})
	var unidades_volta: Array = voltado.get("unidades", [])
	var cidades_volta: Array = voltado.get("cidades", [])
	_ok(unidades_volta.size() == 3, "ida e volta preserva as tres unidades, veio %d" % unidades_volta.size())
	_ok(cidades_volta.size() == 1, "ida e volta preserva a cidade, veio %d" % cidades_volta.size())
	if cidades_volta.is_empty():
		return
	var cidade: Dictionary = cidades_volta[0]
	_ok(String(cidade.get("nome", "")) == "Nínive", "ida e volta preserva acento no texto")
	var casas: Array = cidade.get("tiles", [])
	_ok(casas.size() == 3, "ida e volta preserva as casas da cidade, veio %d" % casas.size())
	_ok(not casas.is_empty() and _mesmo(casas[0], {"x": 9, "y": 7}), "a casa guardada e {x, y}, veio " + str(casas[0] if not casas.is_empty() else "nada"))
	_ok(int(cidade.get("raio", -1)) == 1, "ida e volta preserva o raio")
	_ok(int(cidade.get("cultura_gasta", -1)) == 4, "ida e volta preserva a cultura gasta")
	var eventos: Array = voltado.get("eventos", [])
	_ok(not eventos.is_empty() and String(eventos[0]) == "turno 1: fundação da capital", "ida e volta preserva acento de lista")


func _conferir_envelope_v1() -> void:
	var estado: Dictionary = _estado_v1()
	var envelope: Dictionary = {
		"versao": 1,
		"gravado_em": "2026-12-01T00:00:00Z",
		"estado": estado,
	}
	var caminho: String = PASTA + "/versao1.json"
	_ok(bool(SALVAR.gravar(caminho, envelope).get("ok", false)), "gravar envelope v1 montado a mao funciona")

	var lido: Dictionary = SALVAR.ler(caminho)
	_ok(bool(lido.get("ok", false)), "ler envelope v1 devolve ok=true, motivo: " + String(lido.get("motivo", "")))
	_ok(int(lido.get("versao_origem", -1)) == 1, "ler envelope v1 devolve versao_origem 1, veio %d" % int(lido.get("versao_origem", -1)))
	var voltado: Dictionary = lido.get("estado", {})
	_ok(not voltado.is_empty(), "ler envelope v1 devolve o estado")
	_ok(_mesmo(voltado.get("unidades", []), estado.get("unidades", [])), "a leitura da v1 preserva as unidades")
	var cidades: Array = voltado.get("cidades", [])
	_ok(cidades.size() == 1, "a leitura da v1 mantem a cidade, veio %d" % cidades.size())
	if cidades.is_empty():
		return
	var cidade: Dictionary = cidades[0]
	_ok(int(cidade.get("raio", -1)) == 1, "a leitura da v1 completa o raio com 1, veio %d" % int(cidade.get("raio", -1)))
	_ok(int(cidade.get("cultura_gasta", -1)) == 0, "a leitura da v1 completa a cultura gasta com 0")
	_ok(not cidade.has("tiles"), "a leitura da v1 nao inventa tiles na cidade")
	var conferido: Dictionary = SALVAR.conferir(voltado)
	_ok(bool(conferido.get("ok", false)), "conferir aceita o estado que veio da v1, motivo: " + String(conferido.get("motivo", "")))


func _conferir_pasta_criada() -> void:
	var caminho: String = PASTA + "/sub/mais/dados.json"
	var r: Dictionary = SALVAR.gravar(caminho, SALVAR.montar(_estado_exemplo()))
	_ok(bool(r.get("ok", false)), "gravar cria a pasta que falta, motivo: " + String(r.get("motivo", "")))
	_ok(DirAccess.dir_exists_absolute(PASTA + "/sub/mais"), "a pasta intermediaria existe")
	var lido: Dictionary = SALVAR.ler(caminho)
	_ok(bool(lido.get("ok", false)), "o arquivo da pasta nova pode ser lido")


func _conferir_arquivo_ausente() -> void:
	var r: Dictionary = SALVAR.ler(PASTA + "/nao_existe.json")
	_ok(not bool(r.get("ok", true)), "arquivo ausente devolve ok=false")
	_ok(not String(r.get("motivo", "")).is_empty(), "arquivo ausente devolve motivo")
	var vazio: Dictionary = r.get("estado", {})
	_ok(vazio.is_empty(), "arquivo ausente devolve estado vazio")
	_ok(int(r.get("versao_origem", -1)) == 0, "arquivo ausente devolve versao_origem 0")


func _conferir_lixo() -> void:
	_escrever(PASTA + "/lixo.txt", "isto nao e JSON")
	var r: Dictionary = SALVAR.ler(PASTA + "/lixo.txt")
	_ok(not bool(r.get("ok", true)), "texto que nao e JSON devolve ok=false")
	_ok(String(r.get("motivo", "")).contains("JSON"), "o motivo diz que o texto nao e JSON")

	_escrever(PASTA + "/lista.json", "[1, 2, 3]")
	var l: Dictionary = SALVAR.ler(PASTA + "/lista.json")
	_ok(not bool(l.get("ok", true)), "JSON que nao e objeto devolve ok=false")
	_ok(String(l.get("motivo", "")).contains("objeto"), "o motivo diz que o JSON nao e objeto")

	_escrever(PASTA + "/vazio.txt", "")
	var v: Dictionary = SALVAR.ler(PASTA + "/vazio.txt")
	_ok(not bool(v.get("ok", true)), "arquivo vazio devolve ok=false")


func _conferir_versao_diferente() -> void:
	# Acima da atual continua recusado, dizendo a versão encontrada e a esperada.
	var futura: Dictionary = SALVAR.montar(_estado_exemplo())
	futura["versao"] = 4
	var caminho_futura: String = PASTA + "/versao4.json"
	var g: Dictionary = SALVAR.gravar(caminho_futura, futura)
	_ok(bool(g.get("ok", false)), "gravar envelope de versao 4 funciona")
	var r: Dictionary = SALVAR.ler(caminho_futura)
	_ok(not bool(r.get("ok", true)), "envelope de versao acima da atual e recusado")
	var motivo: String = r.get("motivo", "")
	_ok(motivo.contains("4"), "o motivo da versao diz o numero encontrado 4, veio: " + motivo)
	_ok(motivo.contains("3"), "o motivo da versao diz a versao esperada 3, veio: " + motivo)
	var vazio: Dictionary = r.get("estado", {})
	_ok(vazio.is_empty(), "envelope recusado nao devolve estado")
	_ok(int(r.get("versao_origem", -1)) == 4, "a recusa informa a versao encontrada, veio %d" % int(r.get("versao_origem", -1)))

	var zero: Dictionary = SALVAR.montar(_estado_v1())
	zero["versao"] = 0
	var caminho_zero: String = PASTA + "/versao0.json"
	_ok(bool(SALVAR.gravar(caminho_zero, zero).get("ok", false)), "gravar envelope de versao 0 funciona")
	var r_zero: Dictionary = SALVAR.ler(caminho_zero)
	_ok(not bool(r_zero.get("ok", true)), "envelope de versao 0 e recusado")
	_ok(String(r_zero.get("motivo", "")).contains("0"), "o motivo da versao zero diz o numero, veio: " + String(r_zero.get("motivo", "")))

	var negativa: Dictionary = SALVAR.montar(_estado_v1())
	negativa["versao"] = -1
	var caminho_negativa: String = PASTA + "/versao_negativa.json"
	SALVAR.gravar(caminho_negativa, negativa)
	_ok(not bool(SALVAR.ler(caminho_negativa).get("ok", true)), "envelope de versao negativa e recusado")

	var texto: Dictionary = SALVAR.montar(_estado_exemplo())
	texto["versao"] = "2"
	var caminho_texto: String = PASTA + "/versao_texto.json"
	SALVAR.gravar(caminho_texto, texto)
	_ok(not bool(SALVAR.ler(caminho_texto).get("ok", true)), "envelope com versao em texto e recusado")


func _conferir_envelope_sem_estado() -> void:
	var envelope: Dictionary = {"versao": 2, "gravado_em": "2026-12-01T00:00:00Z"}
	var caminho: String = PASTA + "/sem_estado.json"
	_ok(bool(SALVAR.gravar(caminho, envelope).get("ok", false)), "gravar envelope sem estado funciona")
	var r: Dictionary = SALVAR.ler(caminho)
	_ok(not bool(r.get("ok", true)), "envelope sem a chave estado e recusado")
	_ok(String(r.get("motivo", "")).contains("estado"), "o motivo da recusa diz que falta estado")
	_ok(int(r.get("versao_origem", -1)) == 2, "a recusa sem estado ainda informa a versao do arquivo")


func _conferir_conferir() -> void:
	var bom: Dictionary = SALVAR.conferir(_estado_exemplo())
	_ok(bool(bom.get("ok", false)), "conferir aceita estado bom, motivo: " + String(bom.get("motivo", "")))
	_ok(String(bom.get("motivo", "x")).is_empty(), "conferir aceita com motivo vazio")

	var sem_turno: Dictionary = _estado_exemplo()
	sem_turno.erase("turno")
	var r_turno: Dictionary = SALVAR.conferir(sem_turno)
	_ok(not bool(r_turno.get("ok", true)), "conferir recusa estado sem a chave turno")
	_ok(String(r_turno.get("motivo", "")).contains("turno"), "o motivo da recusa diz turno")

	var turno_texto: Dictionary = _estado_exemplo()
	turno_texto["turno"] = "doze"
	_ok(not bool(SALVAR.conferir(turno_texto).get("ok", true)), "conferir recusa turno que nao e numero")

	var sem_unidades: Dictionary = _estado_exemplo()
	sem_unidades.erase("unidades")
	var r_unidades: Dictionary = SALVAR.conferir(sem_unidades)
	_ok(not bool(r_unidades.get("ok", true)), "conferir recusa estado sem a chave unidades")
	_ok(String(r_unidades.get("motivo", "")).contains("unidades"), "o motivo da recusa diz unidades")

	var unidades_objeto: Dictionary = _estado_exemplo()
	unidades_objeto["unidades"] = {}
	_ok(not bool(SALVAR.conferir(unidades_objeto).get("ok", true)), "conferir recusa unidades que nao sao lista")

	var sem_cidades: Dictionary = _estado_exemplo()
	sem_cidades.erase("cidades")
	var r_cidades: Dictionary = SALVAR.conferir(sem_cidades)
	_ok(not bool(r_cidades.get("ok", true)), "conferir recusa estado sem a chave cidades")
	_ok(String(r_cidades.get("motivo", "")).contains("cidades"), "o motivo da recusa diz cidades")

	var unidade_sem_id: Dictionary = _estado_exemplo()
	unidade_sem_id["unidades"] = [{"tile": {"x": 1, "y": 2}}]
	var r_id: Dictionary = SALVAR.conferir(unidade_sem_id)
	_ok(not bool(r_id.get("ok", true)), "conferir recusa unidade sem id")
	_ok(String(r_id.get("motivo", "")).contains("id"), "o motivo da recusa diz id")

	var unidade_sem_tile: Dictionary = _estado_exemplo()
	unidade_sem_tile["unidades"] = [{"id": 1}]
	var r_tile: Dictionary = SALVAR.conferir(unidade_sem_tile)
	_ok(not bool(r_tile.get("ok", true)), "conferir recusa unidade sem tile")
	_ok(String(r_tile.get("motivo", "")).contains("tile"), "o motivo da recusa diz tile")

	var tile_curto: Dictionary = _estado_exemplo()
	tile_curto["unidades"] = [{"id": 1, "tile": {"x": 1}}]
	_ok(not bool(SALVAR.conferir(tile_curto).get("ok", true)), "conferir recusa tile com um numero so")

	# Território da cidade: tiles, raio e cultura_gasta.
	var v1: Dictionary = SALVAR.conferir(_estado_v1())
	_ok(bool(v1.get("ok", false)), "conferir aceita cidade sem tiles, do formato v1, motivo: " + String(v1.get("motivo", "")))

	var cidade_objeto: Dictionary = _estado_exemplo()
	cidade_objeto["cidades"] = ["Nínive"]
	var r_cidade: Dictionary = SALVAR.conferir(cidade_objeto)
	_ok(not bool(r_cidade.get("ok", true)), "conferir recusa cidade que nao e objeto")
	_ok(String(r_cidade.get("motivo", "")).contains("cidade"), "o motivo da recusa diz cidade")

	var tiles_objeto: Dictionary = _estado_exemplo()
	tiles_objeto["cidades"] = [{"id": 4, "tiles": {"x": 9, "y": 7}}]
	var r_tiles: Dictionary = SALVAR.conferir(tiles_objeto)
	_ok(not bool(r_tiles.get("ok", true)), "conferir recusa tiles que nao e lista")
	_ok(String(r_tiles.get("motivo", "")).contains("tiles"), "o motivo da recusa diz tiles")

	var casa_ruim: Dictionary = _estado_exemplo()
	casa_ruim["cidades"] = [{"id": 4, "tiles": [{"x": 9, "y": 7}, {"x": 9}]}]
	var r_casa: Dictionary = SALVAR.conferir(casa_ruim)
	_ok(not bool(r_casa.get("ok", true)), "conferir recusa casa com um numero so")
	_ok(String(r_casa.get("motivo", "")).contains("casa"), "o motivo da recusa diz casa")

	var casa_array: Dictionary = _estado_exemplo()
	casa_array["cidades"] = [{"id": 4, "tiles": [[9, 7], [10, 7]]}]
	_ok(bool(SALVAR.conferir(casa_array).get("ok", false)), "conferir aceita casa em lista de dois numeros")

	var casa_vetor: Dictionary = _estado_exemplo()
	casa_vetor["cidades"] = [{"id": 4, "tiles": [Vector2i(9, 7)]}]
	_ok(bool(SALVAR.conferir(casa_vetor).get("ok", false)), "conferir aceita casa em Vector2i")

	var raio_negativo: Dictionary = _estado_exemplo()
	raio_negativo["cidades"] = [{"id": 4, "tiles": [], "raio": -1}]
	var r_raio: Dictionary = SALVAR.conferir(raio_negativo)
	_ok(not bool(r_raio.get("ok", true)), "conferir recusa raio negativo")
	_ok(String(r_raio.get("motivo", "")).contains("raio"), "o motivo da recusa diz raio")

	var raio_texto: Dictionary = _estado_exemplo()
	raio_texto["cidades"] = [{"id": 4, "raio": "1"}]
	_ok(not bool(SALVAR.conferir(raio_texto).get("ok", true)), "conferir recusa raio que nao e numero")

	var raio_valido: Dictionary = _estado_exemplo()
	raio_valido["cidades"] = [{"id": 4, "tiles": [], "raio": 2, "cultura_gasta": 18}]
	_ok(bool(SALVAR.conferir(raio_valido).get("ok", false)), "conferir aceita raio 2 e cultura gasta 18")

	var cultura_negativa: Dictionary = _estado_exemplo()
	cultura_negativa["cidades"] = [{"id": 4, "cultura_gasta": -4}]
	var r_cultura: Dictionary = SALVAR.conferir(cultura_negativa)
	_ok(not bool(r_cultura.get("ok", true)), "conferir recusa cultura_gasta negativa")
	_ok(String(r_cultura.get("motivo", "")).contains("cultura_gasta"), "o motivo da recusa diz cultura_gasta")

	var cultura_texto: Dictionary = _estado_exemplo()
	cultura_texto["cidades"] = [{"id": 4, "cultura_gasta": "muita"}]
	_ok(not bool(SALVAR.conferir(cultura_texto).get("ok", true)), "conferir recusa cultura_gasta que nao e numero")

	# O estado lido do disco tem float no lugar de int: conferir precisa aceitar.
	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "o arquivo da ida e volta continua legivel")
	var estado_lido: Dictionary = lido.get("estado", {})
	var conferido: Dictionary = SALVAR.conferir(estado_lido)
	_ok(bool(conferido.get("ok", false)), "conferir aceita estado lido do disco, motivo: " + String(conferido.get("motivo", "")))

	var do_disco: Dictionary = _estado_exemplo()
	do_disco["cidades"] = [{"id": 4, "tiles": [{"x": 9.0, "y": 7.0}], "raio": 2.0, "cultura_gasta": 4.0}]
	_ok(bool(SALVAR.conferir(do_disco).get("ok", false)), "conferir aceita raio e cultura em float inteiro")


func _conferir_caminho_impossivel() -> void:
	# Um arquivo onde deveria existir pasta: criar a pasta falha e nada pode ser gravado.
	var bloqueio: String = PASTA + "/bloqueio.txt"
	_escrever(bloqueio, "nao sou pasta")
	var impossivel: String = bloqueio + "/dentro/dados.json"
	var r: Dictionary = SALVAR.gravar(impossivel, SALVAR.montar(_estado_exemplo()))
	_ok(not bool(r.get("ok", true)), "gravar em caminho impossivel devolve ok=false")
	_ok(not String(r.get("motivo", "")).is_empty(), "caminho impossivel devolve motivo")
	_ok(not FileAccess.file_exists(impossivel), "caminho impossivel nao cria arquivo")


# Partida de verdade: funda a capital, compre uma casa vizinha, grave, leia e carregue.
func _conferir_partida_real() -> void:
	var jogo = JOGO.new()
	var iniciou: bool = jogo.iniciar(SEMENTE, 34, 24)
	_ok(iniciou, "a partida real inicia com a semente %d" % SEMENTE)
	if not iniciou:
		return
	var cidade_id: int = _fundar(jogo, 0)
	_ok(cidade_id > 0, "a capital foi fundada, cidade %d" % cidade_id)
	if cidade_id <= 0:
		return
	var centro: Vector2i = jogo.cidade_por_id(cidade_id).tile
	_ok(jogo.tiles_da_cidade(cidade_id).size() == 7, "a cidade nasce com as 7 casas do raio 1")

	# Sem chutar: a casa alvo sai de vizinhos do território, e só compra com ouro suficiente.
	var alvo := Vector2i(-1, -1)
	var preco := 0
	for tentativa in range(80):
		var livres: Array = _livres_vizinhas(jogo, cidade_id)
		var preco_agora: int = jogo.preco_do_tile(cidade_id)
		var ouro_agora: int = int(jogo.jogador(0).get("ouro", 0))
		if not livres.is_empty() and ouro_agora >= preco_agora:
			alvo = livres[0]
			preco = preco_agora
			break
		if not bool(jogo.executar({"tipo": "turno"}).get("ok", false)):
			break
	_ok(alvo.x >= 0, "achei casa livre vizinha e ouro para comprar em " + str(alvo))
	if alvo.x < 0:
		return
	_ok(jogo.cidade_do_tile(alvo) < 0, "a casa escolhida ainda nao tem dono")
	_ok(preco > 0 and preco == jogo.preco_do_tile(cidade_id), "o preco da casa veio do proprio jogo, veio %d" % preco)

	var casas_antes: int = jogo.tiles_da_cidade(cidade_id).size()
	var ouro_antes: int = int(jogo.jogador(0).get("ouro", 0))
	var compra: Dictionary = jogo.executar({"tipo": "comprar_tile", "cidade": cidade_id, "alvo": alvo, "jogador": 0})
	_ok(bool(compra.get("ok", false)), "comprar_tile na casa vizinha funciona, motivo: " + String(compra.get("motivo", "")))
	if not bool(compra.get("ok", false)):
		return
	_ok(jogo.tiles_da_cidade(cidade_id).size() == casas_antes + 1, "a cidade ficou com uma casa a mais")
	_ok(int(jogo.jogador(0).get("ouro", 0)) == ouro_antes - preco, "a compra descontou o preco do ouro")
	_ok(jogo.cidade_do_tile(alvo) == cidade_id, "a casa comprada pertence a cidade, veio %d" % jogo.cidade_do_tile(alvo))
	_ok(jogo.dono_do_tile(alvo) == 0, "a casa comprada pertence ao jogador 0, veio %d" % jogo.dono_do_tile(alvo))

	# O placar de cultura é um campo novo: tem que ir e voltar do arquivo, e save antigo
	# sem ele tem que carregar usando o saldo, sem perder a partida.
	jogo.jogadores[0]["cultura_total"] = 777
	var assinatura_antes: String = jogo.assinatura()
	var estado: Dictionary = jogo.retrato_para_arquivo()
	_ok(typeof(estado.get("cidades", null)) == TYPE_ARRAY, "o retrato da partida tem a lista de cidades")
	_ok(int(estado.get("largura", 0)) == 34 and int(estado.get("altura", 0)) == 24, "o retrato da partida guarda o tamanho do mapa")
	var r_gravar: Dictionary = SALVAR.gravar(ARQ, SALVAR.montar(estado))
	_ok(bool(r_gravar.get("ok", false)), "gravar a partida real funciona, motivo: " + String(r_gravar.get("motivo", "")))
	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "ler a partida real funciona, motivo: " + String(lido.get("motivo", "")))
	_ok(int(lido.get("versao_origem", -1)) == 3, "a partida real foi lida como versao 3, veio %d" % int(lido.get("versao_origem", -1)))
	var estado_lido: Dictionary = lido.get("estado", {})
	var conferido: Dictionary = SALVAR.conferir(estado_lido)
	_ok(bool(conferido.get("ok", false)), "conferir aceita a partida real lida do disco, motivo: " + String(conferido.get("motivo", "")))

	var novo = JOGO.new()
	var carregou: bool = novo.carregar_retrato(estado_lido)
	_ok(carregou, "carregar_retrato aceita o estado gravado da partida real")
	if not carregou:
		return
	_ok(novo.cidade_do_tile(alvo) == cidade_id, "depois de carregar, a casa comprada e da mesma cidade, veio %d" % novo.cidade_do_tile(alvo))
	_ok(novo.dono_do_tile(alvo) == 0, "depois de carregar, a casa comprada e do mesmo dono, veio %d" % novo.dono_do_tile(alvo))
	_ok(novo.cidade_do_tile(centro) == cidade_id, "depois de carregar, o centro continua da cidade")
	_ok(novo.tiles_da_cidade(cidade_id).size() == casas_antes + 1, "depois de carregar, a cidade mantem as casas")
	_ok(novo.assinatura() == assinatura_antes, "a assinatura da partida sobrevive ao ciclo de salvar e carregar")
	_ok(int(novo.jogador(0).get("cultura_total", -1)) == 777, "o placar de cultura vai e volta pelo arquivo, veio %d" % int(novo.jogador(0).get("cultura_total", -1)))

	# Névoa de guerra: a memória do mapa vai e volta pelo arquivo. O visível de agora não
	# precisa ir, porque ele sai da posição das peças quando o retrato volta.
	var exploradas_antes: int = jogo.casas_exploradas()
	var visiveis_antes: int = jogo.casas_visiveis()
	_ok(exploradas_antes > 0, "a partida explorou alguma casa, veio %d" % exploradas_antes)
	_ok(exploradas_antes >= visiveis_antes, "o explorado nunca e menor que o visivel, veio %d e %d" % [exploradas_antes, visiveis_antes])
	var explorado_bruto: Variant = estado.get("explorado", null)
	_ok(typeof(explorado_bruto) == TYPE_ARRAY, "o retrato da partida carrega o explorado como lista")
	_ok((explorado_bruto as Array).size() == exploradas_antes, "o explorado do arquivo tem o mesmo tamanho do jogo, veio %d" % (explorado_bruto as Array).size())
	_ok(typeof((explorado_bruto as Array)[0]) == TYPE_DICTIONARY, "cada casa do explorado virou objeto para o JSON")
	_ok(novo.casas_exploradas() == exploradas_antes, "depois de carregar, o explorado tem o mesmo tamanho, veio %d" % novo.casas_exploradas())
	_ok(novo.casas_visiveis() == visiveis_antes, "depois de carregar, a visao do momento e a mesma, veio %d" % novo.casas_visiveis())

	# Save de antes do campo: sem o placar, ele nasce do saldo em vez de zerar.
	var antigo: Dictionary = estado.duplicate(true)
	for j in antigo.get("jogadores", []):
		if int(j.get("id", -1)) == 0:
			j.erase("cultura_total")
	var saldo_do_zero := int((antigo.get("jogadores", []) as Array)[0].get("cultura", 0))
	var sem_placar = JOGO.new()
	var carregou_antigo: bool = sem_placar.carregar_retrato(antigo)
	_ok(carregou_antigo, "carregar retrato sem o placar de cultura funciona")
	_ok(int(sem_placar.jogador(0).get("cultura_total", -1)) == saldo_do_zero,
		"sem o placar no arquivo, ele começa no saldo (%d)" % saldo_do_zero)


# Arquivo no formato v1 simulado a partir de uma partida real, com o centro no meio do mapa.
func _conferir_arquivo_v1_territorio() -> void:
	var jogo = JOGO.new()
	var iniciou: bool = jogo.iniciar(SEMENTE, 34, 24)
	_ok(iniciou, "a partida do arquivo v1 inicia com a semente %d" % SEMENTE)
	if not iniciou:
		return
	var cidade_id: int = _fundar(jogo, 0)
	_ok(cidade_id > 0, "a cidade do arquivo v1 foi fundada, cidade %d" % cidade_id)
	if cidade_id <= 0:
		return
	var centro: Vector2i = jogo.cidade_por_id(cidade_id).tile
	_ok(centro.x > 1 and centro.x < 32 and centro.y > 1 and centro.y < 22, "o centro da cidade esta no meio do mapa, veio " + str(centro))
	_ok(jogo.tiles_da_cidade(cidade_id).size() == 7, "a cidade original tem 7 casas antes de virar v1")

	# A v1 não gravava território: apaga as três chaves de todas as cidades.
	var estado: Dictionary = jogo.retrato_para_arquivo()
	var cidades: Array = estado.get("cidades", [])
	var apagou := not cidades.is_empty()
	for cidade_bruta in cidades:
		var cidade: Dictionary = cidade_bruta
		cidade.erase("tiles")
		cidade.erase("raio")
		cidade.erase("cultura_gasta")
		if cidade.has("tiles") or cidade.has("raio") or cidade.has("cultura_gasta"):
			apagou = false
	_ok(apagou, "o estado simulado nao tem tiles, raio nem cultura_gasta")
	var caminho: String = PASTA + "/partida_v1.json"
	var envelope: Dictionary = {"versao": 1, "gravado_em": "2026-12-01T00:00:00Z", "estado": estado}
	_ok(bool(SALVAR.gravar(caminho, envelope).get("ok", false)), "gravar o arquivo v1 simulado funciona")

	var lido: Dictionary = SALVAR.ler(caminho)
	_ok(bool(lido.get("ok", false)), "ler o arquivo v1 simulado funciona, motivo: " + String(lido.get("motivo", "")))
	_ok(int(lido.get("versao_origem", -1)) == 1, "o arquivo v1 simulado volta como versao_origem 1, veio %d" % int(lido.get("versao_origem", -1)))
	var estado_lido: Dictionary = lido.get("estado", {})
	var cidades_lidas: Array = estado_lido.get("cidades", [])
	_ok(cidades_lidas.size() == 1, "o estado lido da v1 mantem uma cidade, veio %d" % cidades_lidas.size())
	if cidades_lidas.is_empty():
		return
	var cidade_lida: Dictionary = cidades_lidas[0]
	_ok(not cidade_lida.has("tiles"), "a leitura da v1 nao inventa tiles")
	_ok(int(cidade_lida.get("raio", -1)) == 1, "a leitura da v1 completa o raio com 1, veio %d" % int(cidade_lida.get("raio", -1)))
	_ok(int(cidade_lida.get("cultura_gasta", -1)) == 0, "a leitura da v1 completa a cultura gasta com 0")
	var conferido: Dictionary = SALVAR.conferir(estado_lido)
	_ok(bool(conferido.get("ok", false)), "conferir aceita a v1 migrada, motivo: " + String(conferido.get("motivo", "")))

	var novo = JOGO.new()
	var carregou: bool = novo.carregar_retrato(estado_lido)
	_ok(carregou, "carregar_retrato aceita o estado v1 migrado")
	if not carregou:
		return
	var casas: Array = novo.tiles_da_cidade(cidade_id)
	_ok(casas.size() == 7, "a cidade v1 volta com as 7 casas do raio 1, veio %d" % casas.size())
	_ok(novo.cidade_do_tile(centro) == cidade_id, "o centro reconstruido pertence a cidade")
	_ok(novo.dono_do_tile(centro) == 0, "o centro reconstruido e do jogador 0")
	var cidade_volta: Dictionary = novo.cidade_por_id(cidade_id)
	_ok(int(cidade_volta.get("raio", -1)) == 1, "a cidade v1 volta com raio 1, veio %d" % int(cidade_volta.get("raio", -1)))
	_ok(int(cidade_volta.get("cultura_gasta", -1)) == 0, "a cidade v1 volta com cultura_gasta 0")
	var no_mapa := 0
	for casa_bruta in casas:
		var casa: Vector2i = casa_bruta
		if novo.mapa.existe(casa) and novo.cidade_do_tile(casa) == cidade_id:
			no_mapa += 1
	_ok(no_mapa == 7, "as 7 casas existem no mapa e sao da cidade, veio %d" % no_mapa)


# Arquivo no formato v2 simulado, sem a chave "explorado": carregar tem que funcionar e a névoa
# tem que nascer do que a visão do momento cobre, sem inventar mapa visto que o arquivo não tinha.
func _conferir_arquivo_v2_sem_nevoa() -> void:
	var jogo = JOGO.new()
	var iniciou: bool = jogo.iniciar(SEMENTE, 34, 24)
	_ok(iniciou, "a partida do arquivo v2 inicia com a semente %d" % SEMENTE)
	if not iniciou:
		return
	var cidade_id: int = _fundar(jogo, 0)
	_ok(cidade_id > 0, "a cidade do arquivo v2 foi fundada, cidade %d" % cidade_id)
	# Alguns turnos de partida, e o guerreiro andando para longe do centro enquanto couber
	# movimento: a casa que ele deixa para trás continua vista, e a borda que ele ganhou não
	# existia no turno 1. Sem esse passo o explorado empata com o visível.
	for _i in range(3):
		jogo.executar({"tipo": "turno"})
	var centro: Vector2i = jogo.cidade_por_id(cidade_id).tile
	var passos := 0
	for _volta in range(3):
		if jogo.casas_exploradas() > jogo.casas_visiveis():
			break
		passos += _passo_para_longe(jogo, centro)
		jogo.executar({"tipo": "turno"})
	_ok(passos > 0, "o guerreiro andou para longe do centro, passos %d" % passos)
	_ok(jogo.casas_exploradas() > jogo.casas_visiveis(),
		"antes de virar v2 a partida ja viu mais do que enxerga (%d contra %d)" % [jogo.casas_exploradas(), jogo.casas_visiveis()])

	var estado: Dictionary = jogo.retrato_para_arquivo()
	_ok(estado.has("explorado"), "o retrato de agora tem o explorado antes de virar v2")
	estado.erase("explorado")
	_ok(not estado.has("explorado"), "o estado simulado da v2 nao tem explorado")
	var caminho: String = PASTA + "/partida_v2.json"
	var envelope: Dictionary = {"versao": 2, "gravado_em": "2026-12-01T00:00:00Z", "estado": estado}
	_ok(bool(SALVAR.gravar(caminho, envelope).get("ok", false)), "gravar o arquivo v2 simulado funciona")

	var lido: Dictionary = SALVAR.ler(caminho)
	_ok(bool(lido.get("ok", false)), "ler o arquivo v2 simulado funciona, motivo: " + String(lido.get("motivo", "")))
	_ok(int(lido.get("versao_origem", -1)) == 2, "o arquivo v2 simulado volta como versao_origem 2, veio %d" % int(lido.get("versao_origem", -1)))
	var estado_lido: Dictionary = lido.get("estado", {})
	_ok(not estado_lido.has("explorado"), "a leitura da v2 nao inventa a chave explorado")
	var conferido: Dictionary = SALVAR.conferir(estado_lido)
	_ok(bool(conferido.get("ok", false)), "conferir aceita a v2 sem explorado, motivo: " + String(conferido.get("motivo", "")))

	var novo = JOGO.new()
	var carregou: bool = novo.carregar_retrato(estado_lido)
	_ok(carregou, "carregar_retrato aceita o estado v2 sem explorado")
	if not carregou:
		return
	_ok(novo.casas_exploradas() > 0, "a partida v2 volta com alguma casa explorada, veio %d" % novo.casas_exploradas())
	_ok(novo.casas_exploradas() == novo.casas_visiveis(),
		"sem o explorado no arquivo, o explorado vira o visivel do momento (%d contra %d)" % [novo.casas_exploradas(), novo.casas_visiveis()])
	_ok(novo.cidade_do_tile(novo.cidade_por_id(cidade_id).tile) == cidade_id, "a cidade da v2 volta no lugar")


# Anda uma casa com a primeira unidade do jogador 0 que não seja colono, escolhendo a vizinha
# passável e livre mais longe do centro da cidade. Devolve 1 quando andou, 0 quando não deu.
func _passo_para_longe(jogo, centro: Vector2i) -> int:
	for unidade in jogo.unidades:
		if int(unidade.dono) != 0 or String(unidade.tipo) == "colono":
			continue
		var escolhida := Vector2i(-1, -1)
		var melhor := -1
		for vizinha_bruta in jogo.mapa.vizinhos(unidade.tile):
			var vizinha: Vector2i = vizinha_bruta
			if not jogo.mapa.passavel(vizinha) or not jogo.unidade_no_tile(vizinha).is_empty():
				continue
			if not jogo.cidade_no_tile(vizinha).is_empty():
				continue
			var longe: int = jogo._distancia_hex(vizinha, centro)
			if longe > melhor:
				melhor = longe
				escolhida = vizinha
		if escolhida.x < 0:
			continue
		var andou: Dictionary = jogo.executar({"tipo": "mover", "unidade": int(unidade.id), "destino": escolhida})
		if bool(andou.get("ok", false)):
			return 1
	return 0


func _fundar(jogo, dono: int) -> int:
	var colono: Dictionary = {}
	for unidade in jogo.unidades:
		if String(unidade.tipo) == "colono" and int(unidade.dono) == dono:
			colono = unidade
			break
	if colono.is_empty():
		return -1
	var p: Vector2i = colono.tile
	var r: Dictionary = jogo.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": dono})
	if not bool(r.get("ok", false)):
		return -1
	var cidade: Dictionary = jogo.cidade_no_tile(p)
	if cidade.is_empty():
		return -1
	return int(cidade.id)


# Casas encostadas no território da cidade que ainda não têm dono, na mesma ordem
# determinística que o jogo usa para decidir a compra.
func _livres_vizinhas(jogo, cidade_id: int) -> Array:
	var cidade: Dictionary = jogo.cidade_por_id(cidade_id)
	var minhas := {}
	for casa_bruta in cidade.get("tiles", []):
		var casa: Vector2i = casa_bruta
		minhas[casa] = true
	var candidatas := {}
	for casa_bruta in cidade.get("tiles", []):
		var casa: Vector2i = casa_bruta
		for vizinha_bruta in jogo.mapa.vizinhos(casa):
			var vizinha: Vector2i = vizinha_bruta
			if minhas.has(vizinha) or candidatas.has(vizinha):
				continue
			if jogo.cidade_do_tile(vizinha) >= 0:
				continue
			candidatas[vizinha] = true
	var saida: Array = candidatas.keys()
	saida.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	return saida
