extends SceneTree
# Prova da gravação e da leitura: envelope, versão, ida e volta, recusas e conferência.
# Roda sem tela: Godot --headless --path . --script tools/teste_salvar.gd --quit
# Contrato: docs/estudio/10-salvar-carregar.md

const SALVAR := preload("res://scripts/sim/salvar.gd")
const PASTA := "res://build/teste_salvar"
const ARQ := PASTA + "/partida.json"

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste do salvar ==")
	_limpar()
	DirAccess.make_dir_recursive_absolute(PASTA)
	_conferir_versao()
	_conferir_montar()
	_conferir_ida_e_volta()
	_conferir_pasta_criada()
	_conferir_arquivo_ausente()
	_conferir_lixo()
	_conferir_versao_diferente()
	_conferir_envelope_sem_estado()
	_conferir_conferir()
	_conferir_caminho_impossivel()
	_limpar()
	_ok(not DirAccess.dir_exists_absolute(PASTA), "a pasta temporaria foi apagada no fim")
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
			{"id": 4, "dono": 0, "nome": "Nínive", "tile": {"x": 9, "y": 7}, "populacao": 1, "vida": 250, "fila": "guerreiro"},
		],
		"pesquisa": {"0": {"atual": "escrita", "acumulado": 3, "concluidas": []}},
		"eventos": ["turno 1: fundação da capital"],
	}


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
	_ok(SALVAR.versao() == 1, "versao() devolve 1, veio %d" % SALVAR.versao())
	_ok(typeof(SALVAR.versao()) == TYPE_INT, "versao() devolve int")
	var todas_estaticas := true
	for metodo: Dictionary in script.get_script_method_list():
		if (int(metodo["flags"]) & METHOD_FLAG_STATIC) == 0:
			todas_estaticas = false
	_ok(todas_estaticas, "todas as funcoes do modulo sao estaticas")


func _conferir_montar() -> void:
	var estado: Dictionary = _estado_exemplo()
	var antes: int = hash(estado)
	var envelope: Dictionary = SALVAR.montar(estado)
	_ok(envelope.size() == 3, "o envelope tem as tres chaves, veio %d" % envelope.size())
	_ok(int(envelope.get("versao", 0)) == 1, "o envelope nasce com versao 1")
	_ok(typeof(envelope.get("estado", null)) == TYPE_DICTIONARY, "o envelope carrega o estado")
	_ok(_mesmo(envelope.get("estado", {}), estado), "o estado do envelope e igual ao recebido")
	_ok(hash(estado) == antes, "montar nao altera o dicionario recebido")
	_ok(_mesmo(estado, _estado_exemplo()), "o estado recebido continua igual depois de montar")
	var gravado_em: String = envelope.get("gravado_em", "")
	_ok(gravado_em.length() == 20 and gravado_em.contains("T") and gravado_em.ends_with("Z"), "gravado_em e ISO 8601 em UTC, veio " + gravado_em)
	var copia: Dictionary = envelope.get("estado", {})
	copia["turno"] = 99
	_ok(int(estado.get("turno", 0)) == 12, "o envelope guarda copia e nao a referencia do estado")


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

	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "ler devolve ok=true, motivo: " + String(lido.get("motivo", "")))
	_ok(String(lido.get("motivo", "x")).is_empty(), "ler com sucesso devolve motivo vazio")
	_ok(lido.size() == 3, "ler devolve exatamente ok, motivo e estado")
	_ok(_mesmo(lido.get("estado", {}), estado), "ida e volta devolve o estado igual ao original")

	var voltado: Dictionary = lido.get("estado", {})
	var unidades_volta: Array = voltado.get("unidades", [])
	var cidades_volta: Array = voltado.get("cidades", [])
	_ok(unidades_volta.size() == 3, "ida e volta preserva as tres unidades, veio %d" % unidades_volta.size())
	_ok(cidades_volta.size() == 1, "ida e volta preserva a cidade, veio %d" % cidades_volta.size())
	var cidade: Dictionary = cidades_volta[0]
	_ok(String(cidade.get("nome", "")) == "Nínive", "ida e volta preserva acento no texto")
	var eventos: Array = voltado.get("eventos", [])
	_ok(String(eventos[0]) == "turno 1: fundação da capital", "ida e volta preserva acento de lista")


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
	var envelope: Dictionary = SALVAR.montar(_estado_exemplo())
	envelope["versao"] = 2
	var caminho: String = PASTA + "/versao2.json"
	var g: Dictionary = SALVAR.gravar(caminho, envelope)
	_ok(bool(g.get("ok", false)), "gravar envelope de versao 2 funciona")
	var r: Dictionary = SALVAR.ler(caminho)
	_ok(not bool(r.get("ok", true)), "envelope de versao diferente e recusado")
	var motivo: String = r.get("motivo", "")
	_ok(motivo.contains("2"), "o motivo da versao diz o numero 2, veio: " + motivo)
	_ok(motivo.contains("1"), "o motivo da versao diz a versao esperada, veio: " + motivo)
	var vazio: Dictionary = r.get("estado", {})
	_ok(vazio.is_empty(), "envelope recusado nao devolve estado")


func _conferir_envelope_sem_estado() -> void:
	var envelope: Dictionary = {"versao": 1, "gravado_em": "2026-12-01T00:00:00Z"}
	var caminho: String = PASTA + "/sem_estado.json"
	_ok(bool(SALVAR.gravar(caminho, envelope).get("ok", false)), "gravar envelope sem estado funciona")
	var r: Dictionary = SALVAR.ler(caminho)
	_ok(not bool(r.get("ok", true)), "envelope sem a chave estado e recusado")
	_ok(String(r.get("motivo", "")).contains("estado"), "o motivo da recusa diz que falta estado")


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

	# O estado lido do disco tem float no lugar de int: conferir precisa aceitar.
	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "o arquivo da ida e volta continua legivel")
	var estado_lido: Dictionary = lido.get("estado", {})
	var conferido: Dictionary = SALVAR.conferir(estado_lido)
	_ok(bool(conferido.get("ok", false)), "conferir aceita estado lido do disco, motivo: " + String(conferido.get("motivo", "")))


func _conferir_caminho_impossivel() -> void:
	# Um arquivo onde deveria existir pasta: criar a pasta falha e nada pode ser gravado.
	var bloqueio: String = PASTA + "/bloqueio.txt"
	_escrever(bloqueio, "nao sou pasta")
	var impossivel: String = bloqueio + "/dentro/dados.json"
	var r: Dictionary = SALVAR.gravar(impossivel, SALVAR.montar(_estado_exemplo()))
	_ok(not bool(r.get("ok", true)), "gravar em caminho impossivel devolve ok=false")
	_ok(not String(r.get("motivo", "")).is_empty(), "caminho impossivel devolve motivo")
	_ok(not FileAccess.file_exists(impossivel), "caminho impossivel nao cria arquivo")
