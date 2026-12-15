extends SceneTree
# Prova da gravação e da leitura: envelope, versão, migração da v1 para a v2, da v2 para a v3 e da
# v3 para a v4, ida e volta, memória da névoa, rota agendada, recusas, conferência e o ciclo
# completo de uma partida real com território, e também de uma partida de seis donos com povo,
# líder e uma relação por dono no arquivo. Cobre também a lista de salvamentos (T13): os
# envelopes v1 a v3 e o da versão anterior, o arquivo corrompido, o de versão futura, a pasta
# vazia, a que não existe e o apagar de arquivo existente e de arquivo que já sumiu. Cobre ainda o
# arquivo automático do fim do turno (T2): qual dos dois o "Continuar" abre, com empate e arquivo
# ausente, os cinco jeitos de estragar um autosave e a volta exata de um autosave do turno 20.
# Roda sem tela: Godot --headless --path . --script tools/teste_salvar.gd --quit
# Contrato: docs/estudio/10-salvar-carregar.md

const SALVAR := preload("res://scripts/sim/salvar.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")
const IA := preload("res://scripts/sim/ia_rival.gd")
# user:// para a suíte não deixar arquivo temporário dentro do projeto.
const PASTA := "user://teste_salvar"
const ARQ := PASTA + "/partida.json"
# Pasta da versão antiga da suíte, apagada na limpeza para não sobrar nada em build/.
const PASTA_NO_PROJETO := "res://build/teste_salvar"
const SEMENTE := 20261202

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 504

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
	_conferir_gravacao_atomica()
	_conferir_dificuldade_no_arquivo()
	_conferir_partida_real()
	_conferir_partida_de_seis()
	_conferir_arquivo_v1_territorio()
	_conferir_arquivo_v2_sem_nevoa()
	_conferir_arquivo_v3_sem_rota()
	_conferir_rota_no_arquivo()
	_conferir_general_e_cidades_estado_no_arquivo()
	_conferir_motivo_da_parada_no_arquivo()
	_conferir_corrida_de_obras_no_arquivo()
	_conferir_recusa_de_rota()
	_conferir_recusa_de_melhoria()
	_conferir_lista_e_apagar()
	_conferir_arquivo_automatico()
	_limpar()
	_ok(not DirAccess.dir_exists_absolute(PASTA), "a pasta temporaria em user:// foi apagada no fim")
	_ok(not DirAccess.dir_exists_absolute(PASTA_NO_PROJETO), "o projeto nao guarda pasta temporaria da suite")
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DO SALVAR: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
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
		"largura": 34,
		"altura": 24,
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
		"pesquisa": {"0": {"atual": "escrita", "acumulado": 3, "progresso": {"escrita": 2},
			"concluidas": []}},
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
	_ok(SALVAR.versao() == 7, "versao() devolve 7, veio %d" % SALVAR.versao())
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
	_ok(int(envelope.get("versao", 0)) == 7, "o envelope nasce com versao 7")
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
	# v1 também não conhecia rota: a unidade ganha rota vazia, que é unidade parada, e o resto
	# do que a unidade sabia continua igual.
	var unidades_migradas: Array = migrado.get("unidades", [])
	var unidades_origem: Array = v1.get("unidades", [])
	_ok(unidades_migradas.size() == unidades_origem.size(), "migrar(1) mantem as tres unidades, veio %d" % unidades_migradas.size())
	var rota_vazia := true
	var resto_igual := true
	if unidades_migradas.size() == unidades_origem.size():
		for indice in range(unidades_migradas.size()):
			var unidade_migrada: Dictionary = unidades_migradas[indice]
			var unidade_origem: Dictionary = unidades_origem[indice]
			if not unidade_migrada.has("rota") or not (unidade_migrada["rota"] as Array).is_empty():
				rota_vazia = false
			for chave in unidade_origem.keys():
				if not _mesmo(unidade_migrada.get(chave, null), unidade_origem[chave]):
					resto_igual = false
	_ok(rota_vazia, "migrar(1) acrescenta rota vazia em toda unidade")
	_ok(resto_igual, "migrar(1) mantem o resto dos campos das unidades")
	_ok(not (unidades_origem[0] as Dictionary).has("rota"), "migrar(1) nao escreve rota no estado recebido")
	_ok(_mesmo(migrado.get("pesquisa", {}), v1.get("pesquisa", {})), "migrar(1) preserva a pesquisa")
	_ok(int(migrado.get("turno", 0)) == 12, "migrar(1) preserva o turno")

	# Duplicata profunda: mexer no resultado não pode contaminar a origem.
	cidade["nome"] = "Outra"
	cidade["raio"] = 3
	_ok(String(original.get("nome", "")) == "Nínive", "mexer na cidade migrada nao mexe no original")
	_ok(not original.has("raio"), "acrescentar raio na migrada nao cria raio no original")

	# Versão 2 para 3: cópia, sem inventar a memória da névoa, e a rota da v4 nasce vazia. O resto
	# do estado tem de sair igual, campo por campo.
	var v2: Dictionary = _estado_exemplo()
	var copia: Dictionary = SALVAR.migrar(v2, 2)
	_ok(not is_same(copia, v2), "migrar(2) devolve um dicionario novo")
	_ok(not copia.has("explorado"), "migrar(2) nao inventa o explorado que o arquivo nao guardava")
	_ok(_mesmo(copia.get("cidades", []), v2.get("cidades", [])), "migrar(2) devolve as cidades iguais")
	_ok(_mesmo(copia.get("pesquisa", {}), v2.get("pesquisa", {})), "migrar(2) devolve a pesquisa igual")
	_ok(int(copia.get("turno", 0)) == 12, "migrar(2) preserva o turno")
	var unidades_v2: Array = v2.get("unidades", [])
	var unidades_copia: Array = copia.get("unidades", [])
	var copia_rota_vazia: bool = unidades_copia.size() == unidades_v2.size() and not unidades_copia.is_empty()
	if copia_rota_vazia:
		for indice in range(unidades_copia.size()):
			var da_copia: Dictionary = unidades_copia[indice]
			if not (da_copia.get("rota", []) as Array).is_empty():
				copia_rota_vazia = false
	_ok(copia_rota_vazia, "migrar(2) acrescenta rota vazia em toda unidade")
	_ok(not (unidades_v2[0] as Dictionary).has("rota"), "migrar(2) nao escreve rota nas unidades recebidas")
	_ok(not is_same(copia["cidades"], v2["cidades"]), "a copia da v2 tambem separa a lista de cidades")
	copia["turno"] = 99
	var copia_cidade: Dictionary = copia["cidades"][0]
	copia_cidade["nome"] = "Outra"
	var original_v2: Dictionary = v2["cidades"][0]
	_ok(int(v2.get("turno", 0)) == 12, "mexer na copia da v2 nao altera o turno original")
	_ok(String(original_v2.get("nome", "")) == "Nínive", "mexer na copia da v2 nao altera a cidade original")

	# Versão 3 para 4: a v3 já tinha o explorado, e a única coisa que falta é a rota da unidade.
	var v3: Dictionary = _estado_exemplo()
	v3["explorado"] = [{"x": 9, "y": 7}, {"x": 10, "y": 7}]
	var copia_v3: Dictionary = SALVAR.migrar(v3, 3)
	_ok(not is_same(copia_v3, v3), "migrar(3) devolve um dicionario novo")
	_ok((copia_v3.get("explorado", []) as Array).size() == 2, "migrar(3) preserva o explorado da v3")
	var unidades_v3: Array = copia_v3.get("unidades", [])
	var rota_vazia_v3: bool = not unidades_v3.is_empty()
	for indice in range(unidades_v3.size()):
		var da_v3: Dictionary = unidades_v3[indice]
		if not (da_v3.get("rota", []) as Array).is_empty():
			rota_vazia_v3 = false
	_ok(rota_vazia_v3, "migrar(3) acrescenta rota vazia em toda unidade")
	_ok(not ((v3.get("unidades", []) as Array)[0] as Dictionary).has("rota"), "migrar(3) nao escreve rota no estado recebido")

	# Versão 4 para 5: a v4 não tinha melhoria de terreno nem obra em curso. A migração devolve
	# lista vazia e unidade sem obra, que é exatamente o mundo daquelas partidas, e a casa da
	# obra ausente vira (-1, -1), a marca de "sem casa".
	var v4: Dictionary = _estado_exemplo()
	v4["explorado"] = [{"x": 9, "y": 7}]
	_ok(not v4.has("melhorias"), "o estado de prova da v4 nao tem lista de melhorias")
	var copia_v4: Dictionary = SALVAR.migrar(v4, 4)
	_ok(not is_same(copia_v4, v4), "migrar(4) devolve um dicionario novo")
	_ok(copia_v4.has("melhorias") and (copia_v4["melhorias"] as Array).is_empty(),
		"migrar(4) acrescenta a lista de melhorias vazia")
	var unidades_v4: Array = copia_v4.get("unidades", [])
	_ok(unidades_v4.size() == 3, "migrar(4) mantem as tres unidades, veio %d" % unidades_v4.size())
	var todas_sem_obra := not unidades_v4.is_empty()
	var casa_da_obra_vazia := not unidades_v4.is_empty()
	for indice in range(unidades_v4.size()):
		var da_v4: Dictionary = unidades_v4[indice]
		if String(da_v4.get("obra_id", "?")) != "" or int(da_v4.get("obra_turnos", -1)) != 0:
			todas_sem_obra = false
		if not _mesmo(da_v4.get("obra_casa", null), {"x": -1, "y": -1}):
			casa_da_obra_vazia = false
	_ok(todas_sem_obra, "migrar(4) deixa toda unidade sem obra em curso")
	_ok(casa_da_obra_vazia, "migrar(4) marca a casa da obra como vazia em -1,-1")
	_ok(not ((v4.get("unidades", []) as Array)[0] as Dictionary).has("obra_id"),
		"migrar(4) nao escreve obra nas unidades recebidas")
	_ok(_mesmo(copia_v4.get("explorado", []), v4.get("explorado", [])), "migrar(4) preserva o explorado da v4")
	_ok(bool(SALVAR.conferir(copia_v4).get("ok", false)),
		"conferir aceita o estado v4 migrado: " + String(SALVAR.conferir(copia_v4).get("motivo", "")))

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
	_ok(texto.contains("\"tiles\""), "o arquivo guarda o territorio da cidade")

	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "ler devolve ok=true, motivo: " + String(lido.get("motivo", "")))
	_ok(String(lido.get("motivo", "x")).is_empty(), "ler com sucesso devolve motivo vazio")
	_ok(lido.size() == 4, "ler devolve ok, motivo, estado e versao_origem, veio %d" % lido.size())
	_ok(int(lido.get("versao_origem", -1)) == 7, "ler um envelope v7 devolve versao_origem 7, veio %d" % int(lido.get("versao_origem", -1)))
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
	# A versão 6 grava a sobra por nó da pesquisa: o mapa tem que ir e voltar inteiro.
	var pesquisa_volta: Dictionary = voltado.get("pesquisa", {})
	var dono_volta: Dictionary = pesquisa_volta.get(0, pesquisa_volta.get("0", {}))
	_ok(typeof(dono_volta.get("progresso", null)) == TYPE_DICTIONARY,
		"o dono da pesquisa volta com o mapa de sobras")
	_ok(int((dono_volta.get("progresso", {}) as Dictionary).get("escrita", 0)) == 2,
		"a sobra de 2 na escrita vai e volta pelo arquivo, veio %s"
			% str((dono_volta.get("progresso", {}) as Dictionary).get("escrita", "nada")))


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
	# A v1 não tinha rota: as unidades voltam iguais em tudo, com rota vazia a mais.
	var unidades_voltadas: Array = voltado.get("unidades", [])
	var unidades_v1: Array = estado.get("unidades", [])
	var v1_preservada: bool = unidades_voltadas.size() == unidades_v1.size()
	if v1_preservada:
		for indice in range(unidades_voltadas.size()):
			var da_volta: Dictionary = unidades_voltadas[indice]
			var da_v1: Dictionary = unidades_v1[indice]
			if not (da_volta.get("rota", null) is Array) or not (da_volta["rota"] as Array).is_empty():
				v1_preservada = false
			for chave in da_v1.keys():
				if not _mesmo(da_volta.get(chave, null), da_v1[chave]):
					v1_preservada = false
	_ok(v1_preservada, "a leitura da v1 preserva as unidades e completa a rota vazia")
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
	futura["versao"] = 8
	var caminho_futura: String = PASTA + "/versao8.json"
	var g: Dictionary = SALVAR.gravar(caminho_futura, futura)
	_ok(bool(g.get("ok", false)), "gravar envelope de versao 8 funciona")
	var r: Dictionary = SALVAR.ler(caminho_futura)
	_ok(not bool(r.get("ok", true)), "envelope de versao acima da atual e recusado")
	var motivo: String = r.get("motivo", "")
	_ok(motivo.contains("8"), "o motivo da versao diz o numero encontrado 8, veio: " + motivo)
	_ok(motivo.contains("7"), "o motivo da versao diz a versao esperada 7, veio: " + motivo)
	var vazio: Dictionary = r.get("estado", {})
	_ok(vazio.is_empty(), "envelope recusado nao devolve estado")
	_ok(int(r.get("versao_origem", -1)) == 8, "a recusa informa a versao encontrada, veio %d" % int(r.get("versao_origem", -1)))

	# A v6 é a versão anterior: o envelope continua aceito e a leitura informa de onde veio, para a
	# carga saber que a cidade e a missão podem vir sem as marcas de aviso que a v7 passou a exigir.
	var anterior: Dictionary = SALVAR.montar(_estado_exemplo())
	anterior["versao"] = 6
	var caminho_anterior: String = PASTA + "/versao6.json"
	_ok(bool(SALVAR.gravar(caminho_anterior, anterior).get("ok", false)), "gravar envelope de versao 6 funciona")
	var r_anterior: Dictionary = SALVAR.ler(caminho_anterior)
	_ok(bool(r_anterior.get("ok", false)), "envelope de versao 6 continua aceito")
	_ok(int(r_anterior.get("versao_origem", -1)) == 6,
		"o envelope v6 informa versao_origem 6, veio %d" % int(r_anterior.get("versao_origem", -1)))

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

	# Semente: sem ela a partida carregada não gera o mesmo mapa, então o arquivo não serve.
	var sem_semente: Dictionary = _estado_exemplo()
	sem_semente.erase("semente")
	var r_semente: Dictionary = SALVAR.conferir(sem_semente)
	_ok(not bool(r_semente.get("ok", true)), "conferir recusa estado sem a chave semente")
	_ok(String(r_semente.get("motivo", "")) == "falta semente",
		"o motivo da recusa é próprio da semente: " + String(r_semente.get("motivo", "")))
	var semente_texto: Dictionary = _estado_exemplo()
	semente_texto["semente"] = "20261201"
	_ok(not bool(SALVAR.conferir(semente_texto).get("ok", true)),
		"conferir recusa semente que não é inteiro")

	# Jogadores: a lista de povos é o que diz de quem é cada peça, e a lista de F9 chamava de
	# válido um arquivo que a carga não conseguiria abrir.
	var sem_jogadores: Dictionary = _estado_exemplo()
	sem_jogadores.erase("jogadores")
	var r_jogadores: Dictionary = SALVAR.conferir(sem_jogadores)
	_ok(not bool(r_jogadores.get("ok", true)), "conferir recusa estado sem a chave jogadores")
	_ok(String(r_jogadores.get("motivo", "")) == "falta jogadores",
		"o motivo da recusa é próprio dos jogadores: " + String(r_jogadores.get("motivo", "")))
	var jogadores_texto: Dictionary = _estado_exemplo()
	jogadores_texto["jogadores"] = "Jogador e Rival"
	var r_jogadores_texto: Dictionary = SALVAR.conferir(jogadores_texto)
	_ok(not bool(r_jogadores_texto.get("ok", true)), "conferir recusa jogadores que não são lista")
	_ok(String(r_jogadores_texto.get("motivo", "")) == "jogadores nao e lista",
		"o motivo diz que jogadores não é lista: " + String(r_jogadores_texto.get("motivo", "")))
	var jogadores_vazio: Dictionary = _estado_exemplo()
	jogadores_vazio["jogadores"] = []
	_ok(not bool(SALVAR.conferir(jogadores_vazio).get("ok", true)),
		"conferir recusa lista de jogadores vazia")
	var jogador_sem_id: Dictionary = _estado_exemplo()
	jogador_sem_id["jogadores"] = [{"nome": "Jogador"}]
	var r_jogador_sem_id: Dictionary = SALVAR.conferir(jogador_sem_id)
	_ok(not bool(r_jogador_sem_id.get("ok", true)), "conferir recusa jogador sem id")
	_ok(String(r_jogador_sem_id.get("motivo", "")) == "jogador 1 sem id",
		"o motivo diz qual jogador ficou sem id: " + String(r_jogador_sem_id.get("motivo", "")))
	var jogador_id_texto: Dictionary = _estado_exemplo()
	jogador_id_texto["jogadores"] = [{"id": "zero"}]
	_ok(not bool(SALVAR.conferir(jogador_id_texto).get("ok", true)),
		"conferir recusa id de jogador que não é inteiro")
	var jogador_repetido: Dictionary = _estado_exemplo()
	jogador_repetido["jogadores"] = [{"id": 0}, {"id": 0}]
	var r_repetido: Dictionary = SALVAR.conferir(jogador_repetido)
	_ok(not bool(r_repetido.get("ok", true)), "conferir recusa id de jogador repetido")
	_ok(String(r_repetido.get("motivo", "")).contains("repete o id 0"),
		"o motivo diz qual id se repetiu: " + String(r_repetido.get("motivo", "")))
	var vivo_texto: Dictionary = _estado_exemplo()
	vivo_texto["jogadores"] = [{"id": 0, "vivo": "sim"}]
	_ok(not bool(SALVAR.conferir(vivo_texto).get("ok", true)),
		"conferir recusa vivo que não é booleano")
	var vivo_bom: Dictionary = _estado_exemplo()
	vivo_bom["jogadores"] = [{"id": 0, "vivo": true}, {"id": 1, "vivo": false}]
	_ok(bool(SALVAR.conferir(vivo_bom).get("ok", false)), "conferir aceita vivo booleano nos jogadores")

	# Mapa: o tamanho com que a partida volta. É conferido na versão de hoje, porque só o
	# formato atual guarda largura e altura; arquivo antigo não tinha de onde tirá-las.
	var sem_largura: Dictionary = _estado_exemplo()
	sem_largura.erase("largura")
	var r_largura: Dictionary = SALVAR.conferir(sem_largura)
	_ok(not bool(r_largura.get("ok", true)), "conferir recusa estado sem a chave largura")
	_ok(String(r_largura.get("motivo", "")) == "falta largura",
		"o motivo da recusa é próprio da largura: " + String(r_largura.get("motivo", "")))
	var sem_altura: Dictionary = _estado_exemplo()
	sem_altura.erase("altura")
	var r_altura: Dictionary = SALVAR.conferir(sem_altura)
	_ok(not bool(r_altura.get("ok", true)), "conferir recusa estado sem a chave altura")
	_ok(String(r_altura.get("motivo", "")) == "falta altura",
		"o motivo da recusa é próprio da altura: " + String(r_altura.get("motivo", "")))
	var largura_texto: Dictionary = _estado_exemplo()
	largura_texto["largura"] = "trinta e quatro"
	_ok(not bool(SALVAR.conferir(largura_texto).get("ok", true)),
		"conferir recusa largura que não é inteiro")
	var largura_zero: Dictionary = _estado_exemplo()
	largura_zero["largura"] = 0
	_ok(not bool(SALVAR.conferir(largura_zero).get("ok", true)), "conferir recusa largura zero")
	var altura_um: Dictionary = _estado_exemplo()
	altura_um["altura"] = 1
	_ok(not bool(SALVAR.conferir(altura_um).get("ok", true)), "conferir recusa altura 1")
	var mapa_grande: Dictionary = _estado_exemplo()
	mapa_grande["largura"] = 44
	mapa_grande["altura"] = 30
	_ok(bool(SALVAR.conferir(mapa_grande).get("ok", false)), "conferir aceita o mapa 44 por 30")
	var v3_sem_mapa: Dictionary = _estado_exemplo()
	v3_sem_mapa.erase("largura")
	v3_sem_mapa.erase("altura")
	_ok(bool(SALVAR.conferir(v3_sem_mapa, 3).get("ok", false)),
		"conferir aceita arquivo v3 sem largura e altura, que é o formato que sabia um tamanho só")
	_ok(not bool(SALVAR.conferir(v3_sem_mapa).get("ok", true)),
		"e recusa o mesmo estado apresentado como versão de hoje")


func _conferir_caminho_impossivel() -> void:
	# Um arquivo onde deveria existir pasta: criar a pasta falha e nada pode ser gravado.
	var bloqueio: String = PASTA + "/bloqueio.txt"
	_escrever(bloqueio, "nao sou pasta")
	var impossivel: String = bloqueio + "/dentro/dados.json"
	var r: Dictionary = SALVAR.gravar(impossivel, SALVAR.montar(_estado_exemplo()))
	_ok(not bool(r.get("ok", true)), "gravar em caminho impossivel devolve ok=false")
	_ok(not String(r.get("motivo", "")).is_empty(), "caminho impossivel devolve motivo")
	_ok(not FileAccess.file_exists(impossivel), "caminho impossivel nao cria arquivo")


# Gravação atômica: o texto nasce em .tmp, o save anterior vira .bak e o arquivo do jogador nunca
# fica truncado por uma gravação que falhou. Auditoria de 10/12/2026: era o defeito de risco alto
# do salvar, porque o caminho do save é um só e não havia cópia nenhuma.
func _conferir_gravacao_atomica() -> void:
	var alvo: String = PASTA + "/atomica.json"
	var provisorio: String = alvo + ".tmp"
	var copia: String = SALVAR.caminho_anterior(alvo)
	DirAccess.remove_absolute(alvo)
	DirAccess.remove_absolute(provisorio)
	DirAccess.remove_absolute(copia)

	_ok(copia.ends_with(".bak"), "a copia do save anterior mora ao lado do arquivo, com .bak")

	var res: Dictionary = SALVAR.gravar(alvo, SALVAR.montar(_estado_com_turno(3)))
	_ok(bool(res.get("ok", false)), "a primeira gravacao passa: " + String(res.get("motivo", "")))
	_ok(FileAccess.file_exists(alvo), "o arquivo do save existe depois da primeira gravacao")
	_ok(not FileAccess.file_exists(provisorio), "a provisoria nao fica para tras")
	_ok(not FileAccess.file_exists(copia), "a primeira gravacao nao inventa copia do nada")

	res = SALVAR.gravar(alvo, SALVAR.montar(_estado_com_turno(5)))
	_ok(bool(res.get("ok", false)), "a segunda gravacao passa: " + String(res.get("motivo", "")))
	_ok(FileAccess.file_exists(copia), "a segunda gravacao deixa a copia do save anterior")
	_ok(not FileAccess.file_exists(provisorio), "a provisoria nao fica para tras na segunda gravacao")
	var novo: Dictionary = SALVAR.ler(alvo)
	var velho: Dictionary = SALVAR.ler(copia)
	_ok(bool(novo.get("ok", false)) and int(novo.get("estado", {}).get("turno", 0)) == 5,
		"o arquivo do save guarda o turno novo")
	_ok(bool(velho.get("ok", false)) and int(velho.get("estado", {}).get("turno", 0)) == 3,
		"a copia guarda o turno anterior inteiro e tambem e um save legivel")

	res = SALVAR.gravar(alvo, SALVAR.montar(_estado_com_turno(7)))
	velho = SALVAR.ler(copia)
	_ok(int(velho.get("estado", {}).get("turno", 0)) == 5,
		"a terceira gravacao troca a copia: uma so, sempre a penultima")

	# Gravação que não consegue nem abrir a provisória: o save que já está no disco não pode mudar.
	DirAccess.make_dir_absolute(provisorio)
	res = SALVAR.gravar(alvo, SALVAR.montar(_estado_com_turno(9)))
	_ok(not bool(res.get("ok", false)), "gravar recusa quando a provisoria esta bloqueada")
	novo = SALVAR.ler(alvo)
	_ok(bool(novo.get("ok", false)) and int(novo.get("estado", {}).get("turno", 0)) == 7,
		"o save do jogador sobrevive intacto a uma gravacao que falhou")
	DirAccess.remove_absolute(provisorio)
	_ok(not DirAccess.dir_exists_absolute(provisorio), "a provisoria bloqueada foi liberada")
	res = SALVAR.gravar(alvo, SALVAR.montar(_estado_com_turno(9)))
	novo = SALVAR.ler(alvo)
	_ok(bool(res.get("ok", false)) and int(novo.get("estado", {}).get("turno", 0)) == 9,
		"liberada a provisoria, gravar volta a passar")

	# A cópia não pode aparecer na lista: quem escolhe na tela carregaria o penúltimo por engano.
	var nomes: Array = []
	for item_bruto in SALVAR.listar(PASTA):
		var item: Dictionary = item_bruto
		nomes.append(String(item.get("nome", "")))
	_ok(nomes.has("atomica"), "o save novo aparece na lista, veio " + str(nomes))
	_ok(not nomes.has("atomica.bak"), "a copia do save anterior nao aparece na lista")
	_ok(not nomes.has("atomica.tmp"), "a provisoria nao aparece na lista")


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
	# A sobra por nó da pesquisa, que a v6 passou a gravar, também tem que voltar do arquivo e
	# entrar na assinatura: é estado da partida, não conveniência de tela.
	var escolhida := ""
	for candidata in ["agricultura", "mineracao", "pastoreio"]:
		if jogo.tecnologias_concluidas(0).has(candidata):
			continue
		if bool(jogo.executar({"tipo": "pesquisar", "tecnologia": candidata, "jogador": 0}).get("ok", false)):
			escolhida = candidata
			break
	_ok(escolhida != "", "a partida real aceita escolher uma tecnologia para guardar sobra")
	jogo.estado_pesquisa(0)["acumulado"] = 5
	jogo.executar({"tipo": "cancelar_pesquisa", "jogador": 0})
	_ok(jogo.progresso_pesquisa(escolhida) == 5,
		"a partida real guarda 5 de sobra em %s, veio %d" % [escolhida, jogo.progresso_pesquisa(escolhida)])
	var assinatura_antes: String = jogo.assinatura()
	var estado: Dictionary = jogo.retrato_para_arquivo()
	_ok(typeof(estado.get("cidades", null)) == TYPE_ARRAY, "o retrato da partida tem a lista de cidades")
	_ok(int(estado.get("largura", 0)) == 34 and int(estado.get("altura", 0)) == 24, "o retrato da partida guarda o tamanho do mapa")
	var r_gravar: Dictionary = SALVAR.gravar(ARQ, SALVAR.montar(estado))
	_ok(bool(r_gravar.get("ok", false)), "gravar a partida real funciona, motivo: " + String(r_gravar.get("motivo", "")))
	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "ler a partida real funciona, motivo: " + String(lido.get("motivo", "")))
	_ok(int(lido.get("versao_origem", -1)) == 7, "a partida real foi lida como versao 7, veio %d" % int(lido.get("versao_origem", -1)))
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
	_ok(novo.progresso_pesquisa(escolhida) == 5,
		"a sobra de 5 guardada no nó vai e volta pelo arquivo, veio %d"
			% novo.progresso_pesquisa(escolhida))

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

	# Arquivo da versão 5 para trás não tem o mapa de sobras da pesquisa: carrega com o mapa
	# vazio, que é tudo o que aqueles arquivos sabiam, e não perde a pesquisa em andamento.
	var sem_sobras: Dictionary = estado.duplicate(true)
	var pesquisa_antiga: Dictionary = sem_sobras.get("pesquisa", {})
	var dono_antigo: Dictionary = pesquisa_antiga.get(0, {})
	if dono_antigo.has("progresso"):
		dono_antigo.erase("progresso")
	var velho = JOGO.new()
	var carregou_velho: bool = velho.carregar_retrato(sem_sobras)
	_ok(carregou_velho, "carregar retrato sem o mapa de sobras funciona")
	_ok(velho.progresso_pesquisa(escolhida) == 0,
		"arquivo anterior à v6 volta com o mapa vazio, veio %d"
			% velho.progresso_pesquisa(escolhida))


# Partida de seis donos no arquivo: `povo_jogador`, `lider_jogador`, `oponentes` e `relacoes` têm
# de ir e voltar, senão carregar uma partida de seis mostraria cinco oponentes sem povo, sem
# relação e sem unidade exclusiva. A assinatura sozinha não provaria isso: ela carrega a nação dos
# donos 2 em diante, mas não diz qual é, por isso as provas aqui são campo por campo.
func _conferir_partida_de_seis() -> void:
	var jogo = JOGO.new()
	var pedidos := ["roma", "maias", "estados_unidos", "portugal", "india"]
	var iniciou: bool = jogo.iniciar(SEMENTE, 34, 24, {"oponentes": pedidos})
	_ok(iniciou, "a partida de seis donos inicia para a prova do arquivo")
	if not iniciou:
		return
	_ok(jogo.numero_de_donos() == 6,
		"a partida da prova tem seis donos, veio %d" % jogo.numero_de_donos())
	# Dois turnos: o primeiro faz cada dono da IA fundar, o segundo dá história para as relações
	# não voltarem do arquivo iguais às de fábrica.
	jogo.avancar_turno()
	jogo.avancar_turno()
	# Um turno basta para cada dono da IA fundar a primeira cidade, então o mapa tem de ter pelo
	# menos uma cidade por dono da IA. Sem isso o arquivo estaria guardando uma partida vazia.
	_ok(jogo.cidades.size() >= jogo.numero_de_donos() - 1,
		"os donos da IA fundaram cidade, vieram %d cidades" % jogo.cidades.size())
	var assinatura_antes: String = jogo.assinatura()
	var estado: Dictionary = jogo.retrato_para_arquivo()
	_ok(String(estado.get("povo_jogador", "")) == String(jogo.povo_jogador)
		and String(estado.get("lider_jogador", "")) == String(jogo.lider_jogador),
		"o retrato guarda o povo e o lider do jogador")
	_ok(str(estado.get("oponentes", [])) == str(jogo.oponentes),
		"o retrato guarda os cinco oponentes na ordem, veio %s" % str(estado.get("oponentes", [])))
	# A lista pedida pode perder a nação que saiu para o jogador, então a prova do que foi
	# guardado é contra a partida, não contra o pedido.
	_ok((estado.get("oponentes", []) as Array).size() == 5,
		"o retrato guarda cinco oponentes, veio %d" % (estado.get("oponentes", []) as Array).size())

	var relacoes_do_arquivo: Dictionary = estado.get("relacoes", {})
	var chaves_em_texto := true
	var lideres_gravados := true
	for dono in range(1, 6):
		# Chave de dicionário vira texto no JSON: gravar com inteiro devolveria a relação num
		# campo que o carregamento não acha.
		if not relacoes_do_arquivo.has(str(dono)) or relacoes_do_arquivo.has(dono):
			chaves_em_texto = false
			continue
		var guardada: Dictionary = relacoes_do_arquivo[str(dono)]
		if String(guardada.get("lider", "")) != String(jogo.lider_do_dono(dono)):
			lideres_gravados = false
	_ok(chaves_em_texto, "as relacoes vao para o arquivo com a chave do dono em texto")
	_ok(lideres_gravados, "cada relacao gravada aponta para o lider do dono dela")
	_ok(not relacoes_do_arquivo.has("0") and not relacoes_do_arquivo.has(0),
		"o jogador 0 nao grava relacao consigo mesmo")

	var r_gravar: Dictionary = SALVAR.gravar(ARQ, SALVAR.montar(estado))
	_ok(bool(r_gravar.get("ok", false)),
		"gravar a partida de seis donos funciona, motivo: " + String(r_gravar.get("motivo", "")))
	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)),
		"ler a partida de seis donos funciona, motivo: " + String(lido.get("motivo", "")))
	var estado_lido: Dictionary = lido.get("estado", {})
	var conferido: Dictionary = SALVAR.conferir(estado_lido)
	_ok(bool(conferido.get("ok", false)),
		"conferir aceita a partida de seis donos, motivo: " + String(conferido.get("motivo", "")))

	var novo = JOGO.new()
	var carregou: bool = novo.carregar_retrato(estado_lido)
	_ok(carregou, "carregar_retrato aceita a partida de seis donos")
	if not carregou:
		return
	_ok(novo.numero_de_donos() == 6, "depois de carregar continuam seis donos, veio %d" % novo.numero_de_donos())
	_ok(String(novo.povo_jogador) == String(jogo.povo_jogador),
		"o povo do jogador sobrevive ao arquivo, veio \"%s\"" % String(novo.povo_jogador))
	_ok(String(novo.lider_jogador) == String(jogo.lider_jogador),
		"o lider do jogador sobrevive ao arquivo, veio \"%s\"" % String(novo.lider_jogador))
	_ok(str(novo.oponentes) == str(jogo.oponentes),
		"os oponentes sobrevivem ao arquivo na ordem, veio %s" % str(novo.oponentes))
	_ok(novo.assinatura() == assinatura_antes,
		"a assinatura da partida de seis donos sobrevive ao ciclo de salvar e carregar")
	var todos_com_povo := true
	var todos_com_relacao := true
	for dono in range(1, 6):
		if String(novo.povo_do_dono(dono)) != String(jogo.povo_do_dono(dono)):
			todos_com_povo = false
		var relacao_do_dono: Dictionary = novo.relacao_com(dono)
		var lider_do_dono_novo := String(novo.lider_do_dono(dono))
		if relacao_do_dono.is_empty() or String(relacao_do_dono.get("lider", "")) != lider_do_dono_novo:
			todos_com_relacao = false
	_ok(todos_com_povo, "cada dono da IA volta com a nacao que tinha")
	_ok(todos_com_relacao, "cada dono da IA volta com a relacao e o lider que tinha")

	# Arquivo cortado: sem os campos novos, o carregamento tem de sortear o povo do jogador e
	# completar os oponentes, em vez de devolver seis donos sem povo e sem relação.
	var cortado: Dictionary = estado_lido.duplicate(true)
	cortado.erase("povo_jogador")
	cortado.erase("lider_jogador")
	cortado.erase("oponentes")
	cortado.erase("relacoes")
	var sem_campos = JOGO.new()
	var carregou_cortado: bool = sem_campos.carregar_retrato(cortado)
	_ok(carregou_cortado, "carregar retrato sem os campos novos da partida de seis funciona")
	if not carregou_cortado:
		return
	_ok(sem_campos.numero_de_donos() == 6,
		"o arquivo cortado ainda tem seis donos, veio %d" % sem_campos.numero_de_donos())
	var nacoes_vistas := {}
	var completos := true
	for dono in range(1, 6):
		var nacao_do_dono := String(sem_campos.povo_do_dono(dono))
		var repetida := nacoes_vistas.has(nacao_do_dono)
		if nacao_do_dono == "" or nacao_do_dono == String(sem_campos.povo_jogador) or repetida:
			completos = false
		nacoes_vistas[nacao_do_dono] = true
		if sem_campos.relacao_com(dono).is_empty():
			completos = false
	_ok(completos, "sem os campos novos, todo dono da IA ganha nacao propria e relacao")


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


# A rota agendada é estado de jogo: tem de ir e voltar pelo arquivo na mesma ordem, e a unidade
# tem de continuar a caminhada depois de carregar. Meia caminhada é o caso que interessa, porque
# a rota vazia passaria sem guardar nada.
func _conferir_rota_no_arquivo() -> void:
	var jogo = JOGO.new()
	var iniciou: bool = jogo.iniciar(SEMENTE, 34, 24)
	_ok(iniciou, "a partida da rota no arquivo inicia com a semente %d" % SEMENTE)
	if not iniciou:
		return
	# A rota do jogador, desde a fatia 12, só pisa em casa explorada: esta prova mede a rota
	# atravessando o arquivo, não a fronteira da névoa, e o destino a cinco casas ficaria fora do
	# plano com a memória fechada. A visão do turno não é mexida.
	var todas := {}
	for linha in range(jogo.mapa.altura):
		for coluna in range(jogo.mapa.largura):
			todas[Vector2i(coluna, linha)] = true
	jogo.explorado_do_jogador = todas
	var unidade := {}
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "guerreiro":
			unidade = u
			break
	_ok(not unidade.is_empty(), "existe guerreiro do jogador para a rota no arquivo")
	if unidade.is_empty():
		return
	var id := int(unidade.id)
	var origem: Vector2i = unidade.tile
	var destino := _destino_longe(jogo, origem, 5)
	_ok(destino.x >= 0, "existe destino a cinco casas ou mais para a rota no arquivo, veio " + str(destino))
	if destino.x < 0:
		return
	var ordem: Dictionary = jogo.executar({"tipo": "mover", "unidade": id, "destino": destino})
	_ok(bool(ordem.ok), "a ordem longa e aceita antes de gravar: " + String(ordem.motivo))
	if not bool(ordem.ok):
		return
	var rota_antes: Array[Vector2i] = jogo.rota_da_unidade(id)
	_ok(rota_antes.size() > 1, "antes de gravar a unidade ainda tem caminhada, %d casas" % rota_antes.size())
	var assinatura_antes: String = jogo.assinatura()

	var estado: Dictionary = jogo.retrato_para_arquivo()
	var rota_no_retrato := -1
	for unidade_bruta in estado.get("unidades", []):
		var da_estado: Dictionary = unidade_bruta
		if int(da_estado.get("id", -1)) == id:
			rota_no_retrato = (da_estado.get("rota", []) as Array).size()
	_ok(rota_no_retrato == rota_antes.size() - 1,
		"o retrato guarda as %d casas que faltam, sem repetir a casa atual, veio %d" % [
			rota_antes.size() - 1, rota_no_retrato])
	var texto: String = _escrever_e_ler(ARQ, SALVAR.montar(estado))
	_ok(texto.contains("\"rota\""), "o arquivo gravado leva a chave rota")
	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "ler a partida com rota agendada funciona: " + String(lido.get("motivo", "")))
	var estado_lido: Dictionary = lido.get("estado", {})
	var conferido: Dictionary = SALVAR.conferir(estado_lido)
	_ok(bool(conferido.get("ok", false)), "conferir aceita a rota gravada: " + String(conferido.get("motivo", "")))

	var novo = JOGO.new()
	var carregou: bool = novo.carregar_retrato(estado_lido)
	_ok(carregou, "carregar_retrato aceita a partida com rota agendada")
	if not carregou:
		return
	var rota_depois: Array[Vector2i] = novo.rota_da_unidade(id)
	var mesma_rota: bool = rota_depois.size() == rota_antes.size()
	if mesma_rota:
		for indice in range(rota_depois.size()):
			if rota_depois[indice] != rota_antes[indice]:
				mesma_rota = false
	_ok(mesma_rota, "a rota volta na mesma ordem, casa por casa")
	_ok(novo.assinatura() == assinatura_antes, "a assinatura com rota agendada sobrevive ao ciclo de salvar e carregar")
	# Esta prova e da rota sobrevivendo ao arquivo, nao do transito do mapa: com o barbaro e a
	# cidade-estado das fatias C7 e C8 nascendo no mapa, uma peca parava o guerreiro no meio do
	# trajeto e a prova reprovava sem defeito nenhum no arquivo. Desde que o barbaro da C8 passou
	# a cacar de verdade (13/12/2026), um turno inteiro trazia peca nova para o caminho, entao a
	# caminhada e medida pelo andador da rota, casa a casa, sem passar o turno: o contrato desta
	# prova e o arquivo, nao o transito. O jogo carregado fica so com as pecas do jogador, sem
	# acampamento e sem cidade-estado.
	novo.acampamentos = []
	novo.cidades_estado = []
	for indice in range(novo.unidades.size() - 1, -1, -1):
		if int(novo.unidades[indice].dono) != 0:
			novo.unidades.remove_at(indice)
	novo._recalcular_visao()
	var voltas := 0
	while not novo.rota_da_unidade(id).is_empty() and voltas < 40:
		var peca: Dictionary = novo.unidade_por_id(id)
		if peca.is_empty():
			break
		peca.movimentos = novo._movimento_do_turno(peca)
		novo._andar_pela_rota(peca)
		voltas += 1
	var chegada: Dictionary = novo.unidade_por_id(id)
	_ok(not chegada.is_empty() and chegada.tile == destino,
		"depois de carregar a unidade continua a caminhada ate o destino")
	_ok(novo.rota_da_unidade(id).is_empty(), "depois de chegar nao sobra rota no jogo carregado")

	# Rota estragada no arquivo não pode teletransportar a unidade: o passo torto é cortado, e a
	# caminhada que sobra é só a que encosta casa a casa na anterior.
	var estragado: Dictionary = jogo.retrato_para_arquivo()
	for unidade_bruta in estragado.get("unidades", []):
		var da_estado: Dictionary = unidade_bruta
		if int(da_estado.get("id", -1)) != id:
			continue
		var rota_estragada: Array = da_estado.get("rota", [])
		rota_estragada.append({"x": 0, "y": 0})
	var outro = JOGO.new()
	var carregou_estragado: bool = outro.carregar_retrato(estragado)
	_ok(carregou_estragado, "carregar_retrato aceita a rota estragada, cortando o passo torto")
	if carregou_estragado:
		var rota_cortada: Array[Vector2i] = outro.rota_da_unidade(id)
		_ok(rota_cortada.size() == rota_antes.size(),
			"a rota estragada descarta so o passo torto do fim, veio com %d casas de %d" % [
				rota_cortada.size(), rota_antes.size()])
		_ok(not rota_cortada.is_empty() and rota_cortada[0] == outro.unidade_por_id(id).tile,
			"a rota cortada continua comecando na casa da unidade")


# General das grandes pessoas e cidades-estado no arquivo. As duas coisas são estado de partida que
# ficava de fora do retrato até 13/12/2026: o general carregava com a casa sentinela (a assinatura do
# autoteste pegou) e as oito cidades-estado voltavam inexistentes, com a amizade, as avistadas e as
# missões perdidas. A prova monta as duas no jogo de verdade, grava, lê e compara casa por casa.
func _conferir_general_e_cidades_estado_no_arquivo() -> void:
	var jogo = JOGO.new()
	var iniciou: bool = jogo.iniciar(SEMENTE, 34, 24)
	_ok(iniciou, "a partida do general e da cidade-estado inicia com a semente %d" % SEMENTE)
	if not iniciou:
		return
	# Quarenta turnos para a grande pessoa nascer pelo caminho de verdade; se ela não veio, a prova
	# planta a ficha do general na mão, no mesmo formato que o jogo grava.
	for volta in range(40):
		jogo.executar({"tipo": "turno"})
	var dono := 0
	if not jogo.grandes.has(dono):
		jogo.grandes[dono] = {"pontos": {"artista": 0, "cientista": 0, "general": 0},
			"nascidos": {"artista": 0, "cientista": 0, "general": 0},
			"disponiveis": [], "generais": [], "sequencia": 0}
	var casa_do_general := Vector2i(-1, -1)
	for unidade_bruta in jogo.unidades:
		var do_jogador: Dictionary = unidade_bruta
		if int(do_jogador.dono) == dono:
			casa_do_general = do_jogador.tile
			break
	if (jogo.grandes[dono] as Dictionary).get("generais", []).is_empty():
		jogo.grandes[dono]["generais"].append(
			{"tipo": "general", "turno": int(jogo.turno), "tile": casa_do_general})
	else:
		var general_existente: Dictionary = jogo.grandes[dono]["generais"][0]
		casa_do_general = general_existente.tile
	_ok(not (jogo.grandes[dono] as Dictionary).get("generais", []).is_empty(),
		"a partida da prova tem general para a casa sobreviver ao arquivo")

	_ok(jogo.cidades_estado.size() == 8, "a partida da prova tem as oito cidades-estado, veio %d" %
		jogo.cidades_estado.size())
	if jogo.cidades_estado.is_empty():
		return
	var ce_id := int((jogo.cidades_estado[0] as Dictionary).get("id", 1))
	jogo.ce_conhecidas[ce_id] = true
	jogo._mudar_influencia_da_ce(dono, ce_id, 12.0)
	jogo.ce_missoes[ce_id] = {"tipo": "acampamento", "progresso": 3, "concluida": false}
	var influencia_antes: Dictionary = jogo.ce_influencia.duplicate(true)
	var conhecidas_antes: Dictionary = jogo.ce_conhecidas.duplicate(true)
	var missoes_antes: String = var_to_str(jogo.ce_missoes)
	var ce_antes: Dictionary = (jogo.cidades_estado[0] as Dictionary).duplicate(true)
	var guarnicao_antes := int(ce_antes.get("guarnicao", -1))
	var assinatura_antes: String = jogo.assinatura()

	var caminho: String = PASTA + "/partida_general_ce.json"
	var gravou: Dictionary = SALVAR.gravar(caminho, SALVAR.montar(jogo.retrato_para_arquivo()))
	_ok(bool(gravou.get("ok", false)), "gravar a partida com general e cidade-estado funciona")
	var lido: Dictionary = SALVAR.ler(caminho)
	_ok(bool(lido.get("ok", false)), "ler a partida com general e cidade-estado funciona: "
		+ String(lido.get("motivo", "")))
	var novo = JOGO.new()
	var carregou: bool = novo.carregar_retrato(Dictionary(lido.get("estado", {})))
	_ok(carregou, "carregar_retrato aceita a partida com general e cidade-estado")
	if not carregou:
		return

	var general_novo := {}
	var generais_novos: Array = (novo.grandes.get(dono, {}) as Dictionary).get("generais", [])
	if not generais_novos.is_empty():
		general_novo = generais_novos[0]
	_ok(not general_novo.is_empty() and general_novo.get("tile", Vector2i(-1, -1)) == casa_do_general,
		"a casa do general volta a mesma depois de carregar, veio %s de %s" % [
			str(general_novo.get("tile", "nada")), str(casa_do_general)])
	_ok(novo.assinatura() == assinatura_antes,
		"a assinatura com general e cidade-estado sobrevive ao ciclo de salvar e carregar")

	_ok(novo.cidades_estado.size() == jogo.cidades_estado.size(),
		"as oito cidades-estado voltam depois de carregar, vieram %d" % novo.cidades_estado.size())
	var ce_depois: Dictionary = novo.ce_por_id(ce_id)
	_ok(not ce_depois.is_empty() and ce_depois.get("tile", Vector2i(-1, -1))
			== ce_antes.get("tile", Vector2i(-1, -1)),
		"a casa da cidade-estado volta a mesma")
	_ok(not ce_depois.is_empty() and (ce_depois.get("territorio", []) as Array).size()
			== (ce_antes.get("territorio", []) as Array).size(),
		"o territorio da cidade-estado volta com as mesmas %d casas" %
			(ce_antes.get("territorio", []) as Array).size())
	_ok(novo.ce_influencia == influencia_antes,
		"a influencia do jogador sobre a cidade-estado volta igual")
	_ok(novo.ce_conhecidas == conhecidas_antes, "as cidades-estado avistadas voltam iguais")
	_ok(var_to_str(novo.ce_missoes) == missoes_antes,
		"a missao em curso volta com o progresso e a conclusao")
	_ok(not ce_depois.is_empty() and int(ce_depois.get("guarnicao", -1)) == guarnicao_antes
			and (guarnicao_antes < 0 or not novo.unidade_por_id(guarnicao_antes).is_empty()),
		"a guarnicao da cidade-estado volta apontando para a peca carregada")


# Arquivo no formato v3 simulado, sem a chave "rota" nas unidades: carrega, e toda unidade volta
# parada, que é o comportamento certo para quem foi salvo antes de a rota existir.
func _conferir_arquivo_v3_sem_rota() -> void:
	var jogo = JOGO.new()
	var iniciou: bool = jogo.iniciar(SEMENTE, 34, 24)
	_ok(iniciou, "a partida do arquivo v3 inicia com a semente %d" % SEMENTE)
	if not iniciou:
		return
	var estado: Dictionary = jogo.retrato_para_arquivo()
	var tirou_rota := true
	for unidade_bruta in estado.get("unidades", []):
		var da_estado: Dictionary = unidade_bruta
		da_estado.erase("rota")
		if da_estado.has("rota"):
			tirou_rota = false
	_ok(tirou_rota, "o estado simulado da v3 nao tem rota nenhuma")
	var caminho: String = PASTA + "/partida_v3.json"
	var envelope: Dictionary = {"versao": 3, "gravado_em": "2026-12-01T00:00:00Z", "estado": estado}
	_ok(bool(SALVAR.gravar(caminho, envelope).get("ok", false)), "gravar o arquivo v3 simulado funciona")

	var lido: Dictionary = SALVAR.ler(caminho)
	_ok(bool(lido.get("ok", false)), "ler o arquivo v3 simulado funciona: " + String(lido.get("motivo", "")))
	_ok(int(lido.get("versao_origem", -1)) == 3, "o arquivo v3 simulado volta como versao_origem 3, veio %d" % int(lido.get("versao_origem", -1)))
	var estado_lido: Dictionary = lido.get("estado", {})
	var todas_vazias := true
	for unidade_bruta in estado_lido.get("unidades", []):
		var da_lido: Dictionary = unidade_bruta
		if not (da_lido.get("rota", null) is Array) or not (da_lido["rota"] as Array).is_empty():
			todas_vazias = false
	_ok(todas_vazias, "a leitura da v3 completa rota vazia em toda unidade")
	var conferido: Dictionary = SALVAR.conferir(estado_lido)
	_ok(bool(conferido.get("ok", false)), "conferir aceita a v3 migrada: " + String(conferido.get("motivo", "")))

	var novo = JOGO.new()
	var carregou: bool = novo.carregar_retrato(estado_lido)
	_ok(carregou, "carregar_retrato aceita o estado v3 migrado")
	if not carregou:
		return
	var todas_paradas := true
	for u in novo.unidades:
		if not novo.rota_da_unidade(int(u.id)).is_empty():
			todas_paradas = false
	_ok(todas_paradas, "depois de carregar o arquivo v3 toda unidade esta parada")


# A conferência recusa rota de formato torto, e continua aceitando arquivo antigo sem rota.
func _conferir_recusa_de_rota() -> void:
	var sem_rota: Dictionary = _estado_exemplo()
	_ok(bool(SALVAR.conferir(sem_rota).get("ok", false)), "conferir aceita estado antigo sem rota nenhuma")

	var nao_e_lista: Dictionary = _estado_exemplo()
	(nao_e_lista["unidades"][0] as Dictionary)["rota"] = "norte"
	var r1: Dictionary = SALVAR.conferir(nao_e_lista)
	_ok(not bool(r1.get("ok", true)), "conferir recusa rota que nao e lista")
	_ok(String(r1.get("motivo", "")) == "rota da unidade 1 nao e lista",
		"o motivo da rota diz qual unidade, veio \"%s\"" % String(r1.get("motivo", "")))

	var passo_torto: Dictionary = _estado_exemplo()
	(passo_torto["unidades"][0] as Dictionary)["rota"] = [{"x": 8, "y": 6}, {"x": 9}, {"x": 10, "y": 6}]
	var r2: Dictionary = SALVAR.conferir(passo_torto)
	_ok(not bool(r2.get("ok", true)), "conferir recusa passo de rota sem duas coordenadas")
	_ok(String(r2.get("motivo", "")) == "passo 2 da rota da unidade 1 nao tem dois numeros",
		"o motivo do passo diz o passo e a unidade, veio \"%s\"" % String(r2.get("motivo", "")))

	var boa: Dictionary = _estado_exemplo()
	(boa["unidades"][0] as Dictionary)["rota"] = [{"x": 8, "y": 6}, {"x": 9, "y": 6}]
	_ok(bool(SALVAR.conferir(boa).get("ok", false)), "conferir aceita rota bem formada")


# A conferência recusa melhoria e obra de formato torto, e continua aceitando arquivo sem as
# chaves, que é o arquivo de antes da v5. Casa torta ou id vazio poria a casa errada rendendo,
# e obra negativa voltaria turno ao trabalhador pelas costas dele.
func _conferir_recusa_de_melhoria() -> void:
	var sem_melhoria: Dictionary = _estado_exemplo()
	_ok(bool(SALVAR.conferir(sem_melhoria).get("ok", false)), "conferir aceita estado antigo sem melhoria nenhuma")

	var boa: Dictionary = _estado_exemplo()
	boa["melhorias"] = ["3,4:fazenda"]
	_ok(bool(SALVAR.conferir(boa).get("ok", false)), "conferir aceita melhoria erguida bem formada")

	var nao_e_lista: Dictionary = _estado_exemplo()
	nao_e_lista["melhorias"] = "fazenda"
	var r1: Dictionary = SALVAR.conferir(nao_e_lista)
	_ok(not bool(r1.get("ok", true)), "conferir recusa melhorias que nao sao lista")
	_ok(String(r1.get("motivo", "")) == "melhorias nao e lista",
		"o motivo da lista diz o que faltou, veio \"%s\"" % String(r1.get("motivo", "")))

	var sem_id: Dictionary = _estado_exemplo()
	sem_id["melhorias"] = ["3,4:fazenda", "5,6"]
	var r2: Dictionary = SALVAR.conferir(sem_id)
	_ok(not bool(r2.get("ok", true)), "conferir recusa melhoria sem id")
	_ok(String(r2.get("motivo", "")) == "melhoria 2 nao e casa e id em texto",
		"o motivo da melhoria diz qual item, veio \"%s\"" % String(r2.get("motivo", "")))

	var numero: Dictionary = _estado_exemplo()
	numero["melhorias"] = [7]
	_ok(not bool(SALVAR.conferir(numero).get("ok", true)), "conferir recusa melhoria que nao e texto")

	var obra_id: Dictionary = _estado_exemplo()
	(obra_id["unidades"][0] as Dictionary)["obra_id"] = 3
	var r3: Dictionary = SALVAR.conferir(obra_id)
	_ok(not bool(r3.get("ok", true)), "conferir recusa obra_id que nao e texto")
	_ok(String(r3.get("motivo", "")) == "obra_id da unidade 1 nao e texto",
		"o motivo do obra_id diz qual unidade, veio \"%s\"" % String(r3.get("motivo", "")))

	var turnos: Dictionary = _estado_exemplo()
	(turnos["unidades"][0] as Dictionary)["obra_turnos"] = -1
	_ok(not bool(SALVAR.conferir(turnos).get("ok", true)), "conferir recusa obra_turnos negativo")
	_ok(String(SALVAR.conferir(turnos).get("motivo", "")) == "obra_turnos da unidade 1 nao e inteiro nao negativo",
		"o motivo dos turnos diz qual unidade, veio \"%s\"" % String(SALVAR.conferir(turnos).get("motivo", "")))

	var casa_torta: Dictionary = _estado_exemplo()
	(casa_torta["unidades"][0] as Dictionary)["obra_casa"] = {"x": 1}
	_ok(not bool(SALVAR.conferir(casa_torta).get("ok", true)), "conferir recusa obra_casa sem as duas coordenadas")
	_ok(String(SALVAR.conferir(casa_torta).get("motivo", "")) == "obra_casa da unidade 1 nao tem dois numeros",
		"o motivo da casa diz qual unidade, veio \"%s\"" % String(SALVAR.conferir(casa_torta).get("motivo", "")))

	var em_obra: Dictionary = _estado_exemplo()
	var unidade_em_obra: Dictionary = em_obra["unidades"][0]
	unidade_em_obra["obra_id"] = "fazenda"
	unidade_em_obra["obra_turnos"] = 3
	unidade_em_obra["obra_casa"] = {"x": 8, "y": 5}
	_ok(bool(SALVAR.conferir(em_obra).get("ok", false)),
		"conferir aceita obra em curso bem formada: " + String(SALVAR.conferir(em_obra).get("motivo", "")))


# O motivo da parada é o que o painel mostra quando a caminhada é interrompida no meio do turno. Ele
# é estado de jogo como a rota: vai e volta pelo arquivo, e arquivo antigo sem o campo volta com
# motivo vazio em vez de lixo. Antes da fase 18 a parada acontecia calada e o painel não tinha o quê.
func _conferir_motivo_da_parada_no_arquivo() -> void:
	var jogo = JOGO.new()
	var iniciou: bool = jogo.iniciar(SEMENTE, 34, 24)
	_ok(iniciou, "a partida do motivo da parada inicia com a semente %d" % SEMENTE)
	if not iniciou:
		return
	var unidade := {}
	for u in jogo.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "guerreiro":
			unidade = u
			break
	_ok(not unidade.is_empty(), "existe guerreiro do jogador para o motivo da parada")
	if unidade.is_empty():
		return
	var id := int(unidade.id)
	# Rota que sai do mapa: no turno a caminhada é revalidada, não acha destino e para com motivo.
	unidade.rota = [Vector2i(9999, 9999)]
	jogo.executar({"tipo": "turno"})
	var motivo: String = jogo.motivo_da_parada(id)
	_ok(motivo == "o destino saiu do mapa",
		"a caminhada sem destino para com motivo na unidade, veio \"%s\"" % motivo)
	_ok(jogo.rota_da_unidade(id).is_empty(), "a parada com motivo limpa a rota, veio %s" % str(jogo.rota_da_unidade(id)))
	if motivo == "":
		return

	var estado: Dictionary = jogo.retrato_para_arquivo()
	var motivo_no_retrato := ""
	for unidade_bruta in estado.get("unidades", []):
		var da_estado: Dictionary = unidade_bruta
		if int(da_estado.get("id", -1)) == id:
			motivo_no_retrato = String(da_estado.get("motivo_parada", ""))
	_ok(motivo_no_retrato == motivo, "o retrato guarda o motivo da parada, veio \"%s\"" % motivo_no_retrato)
	var assinatura_antes: String = jogo.assinatura()
	var texto: String = _escrever_e_ler(ARQ, SALVAR.montar(estado))
	_ok(texto.contains("\"motivo_parada\""), "o arquivo gravado leva a chave motivo_parada")
	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "ler a partida com motivo de parada funciona: " + String(lido.get("motivo", "")))
	var estado_lido: Dictionary = lido.get("estado", {})
	_ok(bool(SALVAR.conferir(estado_lido).get("ok", false)),
		"conferir aceita o motivo de parada gravado: " + String(SALVAR.conferir(estado_lido).get("motivo", "")))
	var novo = JOGO.new()
	var carregou: bool = novo.carregar_retrato(estado_lido)
	_ok(carregou, "carregar_retrato aceita a partida com motivo de parada")
	if not carregou:
		return
	_ok(novo.motivo_da_parada(id) == motivo,
		"o motivo da parada volta do arquivo, veio \"%s\"" % novo.motivo_da_parada(id))
	_ok(novo.assinatura() == assinatura_antes, "a assinatura com motivo de parada sobrevive ao ciclo de salvar e carregar")

	# Arquivo antigo sem o campo: motivo vazio em toda unidade, sem quebrar a leitura.
	var antigo: Dictionary = jogo.retrato_para_arquivo()
	for unidade_bruta in antigo.get("unidades", []):
		var da_antigo: Dictionary = unidade_bruta
		da_antigo.erase("motivo_parada")
	var velho = JOGO.new()
	var carregou_velho: bool = velho.carregar_retrato(antigo)
	_ok(carregou_velho, "carregar_retrato aceita arquivo antigo sem motivo de parada")
	if not carregou_velho:
		return
	var todos_limpos := true
	for u in velho.unidades:
		if velho.motivo_da_parada(int(u.id)) != "":
			todos_limpos = false
	_ok(todos_limpos, "o arquivo antigo volta com motivo de parada vazio em toda unidade")


func _conferir_corrida_de_obras_no_arquivo() -> void:
	# A regra da vitória por construção é da partida, e não do jogo: se ela não fosse para o
	# arquivo, a partida salva voltava medindo tecnologia e a corrida começava do zero.
	var jogo = JOGO.new()
	var opcoes := {"vitoria_construcao": true,
		"obras_da_vitoria": ["universidade", "observatorio"]}
	_ok(bool(jogo.iniciar(SEMENTE, 34, 24, opcoes)), "a partida da corrida de obras inicia")
	_ok(jogo.vitoria_por_construcao, "a partida nasce com a regra ligada")
	_ok(jogo.obras_da_vitoria == ["universidade", "observatorio"],
		"e com a corrida pedida, veio %s" % str(jogo.obras_da_vitoria))

	var estado: Dictionary = jogo.retrato_para_arquivo()
	_ok(bool(estado.get("vitoria_construcao", false)), "o retrato de arquivo leva a regra ligada")
	_ok(estado.get("obras_da_vitoria", []) == ["universidade", "observatorio"],
		"e leva a corrida pedida, veio %s" % str(estado.get("obras_da_vitoria", [])))

	var texto: String = _escrever_e_ler(ARQ, SALVAR.montar(estado))
	_ok(texto.contains("\"vitoria_construcao\""), "o arquivo gravado leva a chave vitoria_construcao")
	_ok(texto.contains("\"obras_da_vitoria\""), "e leva a chave obras_da_vitoria")

	var lido: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido.get("ok", false)), "ler a partida com corrida funciona: " + String(lido.get("motivo", "")))
	var estado_lido: Dictionary = lido.get("estado", {})
	_ok(bool(SALVAR.conferir(estado_lido).get("ok", false)),
		"conferir aceita a corrida gravada: " + String(SALVAR.conferir(estado_lido).get("motivo", "")))
	var novo = JOGO.new()
	var carregou: bool = novo.carregar_retrato(estado_lido)
	_ok(carregou, "carregar_retrato aceita a partida com corrida")
	if not carregou:
		return
	_ok(novo.vitoria_por_construcao, "a regra da construção volta ligada do arquivo")
	_ok(novo.obras_da_vitoria == ["universidade", "observatorio"],
		"a corrida pedida volta do arquivo, veio %s" % str(novo.obras_da_vitoria))
	_ok(novo.obras_da_corrida().size() == 2, "e a corrida resolvida da partida carregada tem as duas")
	_ok(novo.estado_para_vitoria().get("vitoria_construcao", false),
		"e o retrato de vitoria dela continua no modo construção")
	_ok(novo.assinatura() == jogo.assinatura(), "a assinatura sobrevive ao ciclo com corrida")

	# A assinatura não cobre a regra, e é bom que a prova saiba disso: ela confere o campo, e
	# não a assinatura, senão passaria verde com o campo perdido.
	var outro_modo = JOGO.new()
	outro_modo.iniciar(SEMENTE, 34, 24)
	_ok(outro_modo.assinatura() == jogo.assinatura(),
		"a assinatura é a mesma nos dois modos, então ela não é a prova da regra")

	# Arquivo antigo, sem nenhuma das duas chaves: volta no modo de tecnologias, com a corrida
	# padrão, e sem quebrar a leitura.
	var antigo: Dictionary = jogo.retrato_para_arquivo()
	antigo.erase("vitoria_construcao")
	antigo.erase("obras_da_vitoria")
	var velho = JOGO.new()
	var carregou_velho: bool = velho.carregar_retrato(antigo)
	_ok(carregou_velho, "carregar_retrato aceita arquivo antigo sem a regra da construção")
	if not carregou_velho:
		return
	_ok(not velho.vitoria_por_construcao, "o arquivo antigo volta no modo de tecnologias")
	_ok(velho.obras_da_vitoria.is_empty(), "e sem corrida pedida, que não existia no arquivo antigo")
	_ok(velho.obras_da_corrida().size() == outro_modo.obras_da_corrida().size(),
		"e a corrida resolvida cai na padrão, com %d obras" % outro_modo.obras_da_corrida().size())

	# Corrida com id fora do catálogo não entra nem vindo do arquivo: a partida não pode pedir
	# obra que o motor não tem.
	var torto: Dictionary = jogo.retrato_para_arquivo()
	torto["obras_da_vitoria"] = ["universidade", "nao_existe", "universidade"]
	var com_torto = JOGO.new()
	_ok(com_torto.carregar_retrato(torto), "carregar_retrato aceita corrida com id estranho")
	_ok(com_torto.obras_da_vitoria == ["universidade"],
		"o id fora do catálogo é descartado ao carregar, veio %s" % str(com_torto.obras_da_vitoria))

	# O modelo da cultura também é da partida: sem ele no arquivo, a partida salva no modelo de
	# 900 voltaria medindo influência e o placar acumulado deixaria de fechar a vitória.
	var em_900 = JOGO.new()
	_ok(bool(em_900.iniciar(SEMENTE, 34, 24, {"modelo_vitoria": VITORIA.MODELO_CULTURA_900})),
		"a partida do modelo de 900 inicia")
	_ok(em_900.modelo_de_vitoria == VITORIA.MODELO_CULTURA_900,
		"a partida novo prende o modelo de 900 pedido, veio %s" % em_900.modelo_de_vitoria)
	var estado_900: Dictionary = em_900.retrato_para_arquivo()
	_ok(String(estado_900.get("modelo_de_vitoria", "")) == VITORIA.MODELO_CULTURA_900,
		"o retrato de arquivo leva o modelo da cultura")
	_escrever_e_ler(ARQ, SALVAR.montar(estado_900))
	var lido_900: Dictionary = SALVAR.ler(ARQ)
	_ok(bool(lido_900.get("ok", false)),
		"ler a partida do modelo de 900 funciona: " + String(lido_900.get("motivo", "")))
	var voltou_900 = JOGO.new()
	_ok(voltou_900.carregar_retrato(lido_900.get("estado", {})),
		"carregar_retrato aceita a partida do modelo de 900")
	_ok(voltou_900.modelo_de_vitoria == VITORIA.MODELO_CULTURA_900,
		"o modelo de 900 volta do arquivo, veio %s" % voltou_900.modelo_de_vitoria)
	_ok(String(voltou_900.estado_para_vitoria().get("modelo", "")) == VITORIA.MODELO_CULTURA_900,
		"e o retrato de vitoria dela segue no modelo de 900")

	# Arquivo antigo, sem o campo, e arquivo com modelo inventado: os dois caem no modelo ligado
	# no JSON, que é o de hoje, em vez de deixar a partida sem régua de cultura.
	var sem_modelo: Dictionary = em_900.retrato_para_arquivo()
	sem_modelo.erase("modelo_de_vitoria")
	var antigo_modelo = JOGO.new()
	_ok(antigo_modelo.carregar_retrato(sem_modelo),
		"carregar_retrato aceita arquivo antigo sem o modelo da cultura")
	_ok(antigo_modelo.modelo_de_vitoria == VITORIA.modelo_ativo({}),
		"o arquivo antigo volta no modelo ligado no JSON, veio %s" % antigo_modelo.modelo_de_vitoria)
	var inventado: Dictionary = em_900.retrato_para_arquivo()
	inventado["modelo_de_vitoria"] = "modelo_que_nao_existe"
	var com_inventado = JOGO.new()
	_ok(com_inventado.carregar_retrato(inventado),
		"carregar_retrato aceita arquivo com modelo inventado")
	_ok(com_inventado.modelo_de_vitoria == VITORIA.modelo_ativo({}),
		"o modelo inventado cai no ligado no JSON, veio %s" % com_inventado.modelo_de_vitoria)


# Grava e devolve o texto do arquivo, para provar o que foi escrito sem abrir caminho novo.
func _escrever_e_ler(caminho: String, envelope: Dictionary) -> String:
	var gravou: Dictionary = SALVAR.gravar(caminho, envelope)
	_ok(bool(gravou.get("ok", false)), "gravar o envelope funciona: " + String(gravou.get("motivo", "")))
	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return ""
	return arquivo.get_as_text()


# Primeira casa livre a pelo menos essa distância hexagonal da origem: o destino longo, sem
# depender de coordenada fixa que um ajuste de mapa invalidaria.
func _destino_longe(jogo, origem: Vector2i, distancia: int) -> Vector2i:
	for linha in range(int(jogo.mapa.altura)):
		for coluna in range(int(jogo.mapa.largura)):
			var p := Vector2i(coluna, linha)
			if _hex_distancia(origem, p) < distancia:
				continue
			if not jogo.mapa.passavel(p):
				continue
			if not jogo.unidade_no_tile(p).is_empty():
				continue
			if not jogo.cidade_no_tile(p).is_empty():
				continue
			return p
	return Vector2i(-9999, -9999)


# Distância hexagonal na axial, a mesma regra de território.tiles_do_raio:
# max(|dx|, |dy|, |dx + dy|).
func _hex_distancia(a: Vector2i, b: Vector2i) -> int:
	var dx := b.x - a.x
	var dy := b.y - a.y
	return maxi(absi(dx), maxi(absi(dy), absi(dx + dy)))


# ------------------------------------------------------------------ lista de salvamentos (T13)

func _conferir_lista_e_apagar() -> void:
	# A tela de salvamentos lê a pasta sem abrir partida. A prova monta uma pasta com os quatro
	# envelopes aceitos, um de versão futura, um corrompido, um com estado incompleto, um arquivo
	# que não é salvamento e uma subpasta com nome de arquivo: tudo o que a tela pode encontrar.
	var pasta: String = PASTA + "/lista"
	DirAccess.make_dir_recursive_absolute(pasta)

	var base_v1: Dictionary = _estado_v1()
	base_v1["turno"] = 6
	var gravou := true
	gravou = _gravar_para_lista(pasta + "/partida.json", 7, "2026-12-04T18:00:00Z", _estado_com_turno(24)) and gravou
	gravou = _gravar_para_lista(pasta + "/v3.json", 3, "2026-12-03T18:00:00Z", _estado_com_turno(18)) and gravou
	gravou = _gravar_para_lista(pasta + "/v2.json", 2, "2026-12-02T18:00:00Z", _estado_com_turno(12)) and gravou
	gravou = _gravar_para_lista(pasta + "/v1.json", 1, "2026-12-01T18:00:00Z", base_v1) and gravou
	gravou = _gravar_para_lista(pasta + "/futuro.json", SALVAR.versao() + 5,
		"2026-12-05T18:00:00Z", _estado_com_turno(30)) and gravou
	# Estado com versão aceita e sem turno: a leitura passa, a conferência recusa, e a lista tem de
	# mostrar o motivo em vez de prometer um carregamento que falharia.
	gravou = _gravar_para_lista(pasta + "/incompleto.json", SALVAR.versao(),
		"2026-11-30T18:00:00Z", {"unidades": [], "cidades": []}) and gravou
	_escrever(pasta + "/quebrado.json", "{ isto nao e JSON")
	_escrever(pasta + "/anotacao.txt", "isto nao e um salvamento")
	DirAccess.make_dir_recursive_absolute(pasta + "/pasta.json")
	_ok(gravou and FileAccess.file_exists(pasta + "/quebrado.json"),
		"a pasta da prova foi montada com os arquivos de salvamento")

	var itens: Array = SALVAR.listar(pasta)
	_ok(itens.size() == 7, "a lista traz os sete arquivos de salvamento, veio %d" % itens.size())
	_ok(typeof(itens) == TYPE_ARRAY, "listar devolve Array")
	var nomes: Array = []
	for item_bruto in itens:
		var item: Dictionary = item_bruto
		nomes.append(String(item.get("nome", "")))
	var esperados := ["futuro", "partida", "v3", "v2", "v1", "incompleto", "quebrado"]
	_ok(str(nomes) == str(esperados),
		"a lista vem do mais novo para o mais antigo, sem o .txt e sem a subpasta: " + str(nomes))

	var chaves := ["caminho", "nome", "gravado_em", "versao", "turno", "civilizacao", "tamanho", "valido", "motivo"]
	var completos := true
	for item_bruto in itens:
		var item: Dictionary = item_bruto
		for chave in chaves:
			if not item.has(chave):
				completos = false
	_ok(completos, "todo item da lista tem as nove chaves do contrato")

	var partida: Dictionary = _achado(itens, "partida")
	_ok(bool(partida.get("valido", false)), "o envelope v7 de agora entra valido: " + String(partida.get("motivo", "")))
	_ok(int(partida.get("versao", 0)) == 7, "o item do v7 diz a versao 7, veio %d" % int(partida.get("versao", 0)))
	_ok(int(partida.get("turno", 0)) == 24, "o item do v7 diz o turno 24, veio %d" % int(partida.get("turno", 0)))
	_ok(String(partida.get("civilizacao", "")) == "Jogador",
		"o item diz a civilizacao do jogador que gravou, veio \"%s\"" % String(partida.get("civilizacao", "")))
	_ok(String(partida.get("gravado_em", "")) == "2026-12-04T18:00:00Z",
		"o item guarda a data do envelope como ela foi gravada, veio \"%s\"" % String(partida.get("gravado_em", "")))
	_ok(String(partida.get("nome", "")) == "partida", "o nome do item e o arquivo sem a extensao")
	_ok(String(partida.get("caminho", "")).ends_with("partida.json"), "o item traz o caminho completo do arquivo")
	_ok(int(partida.get("tamanho", 0)) > 0, "o item traz o tamanho do arquivo em bytes")

	var v3: Dictionary = _achado(itens, "v3")
	var v2: Dictionary = _achado(itens, "v2")
	var v1: Dictionary = _achado(itens, "v1")
	_ok(bool(v3.get("valido", false)) and int(v3.get("versao", 0)) == 3 and int(v3.get("turno", 0)) == 18,
		"o envelope v3 entra valido, com a versao 3 e o turno 18")
	_ok(bool(v2.get("valido", false)) and int(v2.get("versao", 0)) == 2 and int(v2.get("turno", 0)) == 12,
		"o envelope v2 entra valido, com a versao 2 e o turno 12")
	_ok(bool(v1.get("valido", false)) and int(v1.get("versao", 0)) == 1 and int(v1.get("turno", 0)) == 6,
		"o envelope v1 entra valido, com a versao 1 e o turno 6")

	var futuro: Dictionary = _achado(itens, "futuro")
	_ok(not bool(futuro.get("valido", false)), "o arquivo de versao futura entra invalido")
	_ok(int(futuro.get("versao", 0)) == SALVAR.versao() + 5,
		"o arquivo futuro ainda diz a versao que declarou, veio %d" % int(futuro.get("versao", 0)))
	var motivo_futuro := String(futuro.get("motivo", ""))
	_ok(motivo_futuro.contains("esperada entre"),
		"o motivo do arquivo futuro diz a faixa aceita: " + motivo_futuro)

	var quebrado: Dictionary = _achado(itens, "quebrado")
	_ok(not bool(quebrado.get("valido", false)), "o arquivo corrompido entra invalido")
	_ok(String(quebrado.get("motivo", "")) == "texto nao e JSON",
		"o motivo do arquivo corrompido e o da leitura: " + String(quebrado.get("motivo", "")))
	_ok(int(quebrado.get("versao", 0)) == 0 and int(quebrado.get("turno", 0)) == 0
			and String(quebrado.get("gravado_em", "")) == "" and String(quebrado.get("civilizacao", "")) == "",
		"o arquivo corrompido nao inventa versao, turno, data nem civilizacao")
	_ok(int(quebrado.get("tamanho", 0)) > 0, "o arquivo corrompido ainda informa o tamanho")

	var incompleto: Dictionary = _achado(itens, "incompleto")
	_ok(not bool(incompleto.get("valido", false)), "o arquivo com estado incompleto entra invalido")
	_ok(String(incompleto.get("motivo", "")) == "falta turno",
		"o motivo do arquivo incompleto e o da conferencia: " + String(incompleto.get("motivo", "")))

	# Pasta vazia, pasta que não existe e caminho em branco: lista vazia, nunca erro.
	var vazia: String = PASTA + "/lista_vazia"
	DirAccess.make_dir_recursive_absolute(vazia)
	_ok(SALVAR.listar(vazia).is_empty(), "pasta vazia devolve lista vazia")
	var ausente: String = PASTA + "/nunca_existiu"
	_ok(SALVAR.listar(ausente).is_empty(), "pasta que nao existe devolve lista vazia")
	_ok(not DirAccess.dir_exists_absolute(ausente), "listar nao cria a pasta que nao existe")
	_ok(SALVAR.listar("").is_empty(), "caminho vazio devolve lista vazia")
	_ok(SALVAR.listar("   ").is_empty(), "caminho so com espacos devolve lista vazia")

	# Apagar: o arquivo existente some e a lista encolhe; o que já não existe responde sem erro.
	var caminho_v3 := String(v3.get("caminho", ""))
	var apagou: Dictionary = SALVAR.apagar(caminho_v3)
	_ok(bool(apagou.get("ok", false)), "apagar o arquivo existente funciona: " + String(apagou.get("motivo", "")))
	_ok(not FileAccess.file_exists(caminho_v3), "o arquivo apagado nao esta mais no disco")
	var depois: Array = SALVAR.listar(pasta)
	_ok(depois.size() == 6, "a lista encolhe para seis depois do apagar, veio %d" % depois.size())
	_ok(_achado(depois, "v3").is_empty(), "o arquivo apagado nao aparece mais na lista")
	var de_novo: Dictionary = SALVAR.apagar(caminho_v3)
	_ok(not bool(de_novo.get("ok", false)), "apagar de novo o mesmo arquivo nao e erro, e aviso")
	_ok(String(de_novo.get("motivo", "")).contains("nao existe"),
		"o motivo do arquivo que ja sumiu diz que ele nao existe: " + String(de_novo.get("motivo", "")))
	var sem_caminho: Dictionary = SALVAR.apagar("")
	_ok(not bool(sem_caminho.get("ok", false)) and String(sem_caminho.get("motivo", "")) == "caminho vazio",
		"apagar com caminho vazio devolve ok falso e motivo")
	var pasta_com_nome_de_arquivo: String = pasta + "/pasta.json"
	var em_pasta: Dictionary = SALVAR.apagar(pasta_com_nome_de_arquivo)
	_ok(not bool(em_pasta.get("ok", false)), "apagar nao aceita pasta com nome de arquivo")
	_ok(DirAccess.dir_exists_absolute(pasta_com_nome_de_arquivo), "a subpasta com nome de arquivo continua no disco")

	# Povo da partida: o arquivo guarda o id do líder escolhido, e a lista mostra o nome do povo
	# do catálogo em vez do nome interno "Jogador". O catálogo é lido aqui para a prova não chutar
	# id nem nome, e o mesmo estado sem líder confere o caminho de arquivo antigo.
	var catalogo: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sim/lideres.json"))
	var lider_da_prova := ""
	var povo_esperado := ""
	if typeof(catalogo) == TYPE_ARRAY and not (catalogo as Array).is_empty():
		var primeiro: Dictionary = (catalogo as Array)[0]
		lider_da_prova = String(primeiro.get("id", ""))
		povo_esperado = String(primeiro.get("nome", ""))
	var pasta_povos: String = PASTA + "/povos"
	DirAccess.make_dir_recursive_absolute(pasta_povos)
	var com_lider: Dictionary = _estado_com_turno(9)
	com_lider["lider"] = lider_da_prova
	var sem_lider: Dictionary = _estado_com_turno(8)
	sem_lider.erase("lider")
	var gravou_povos: bool = _gravar_para_lista(pasta_povos + "/com_lider.json", SALVAR.versao(),
		"2026-12-04T19:00:00Z", com_lider)
	gravou_povos = _gravar_para_lista(pasta_povos + "/sem_lider.json", SALVAR.versao(),
		"2026-12-04T18:00:00Z", sem_lider) and gravou_povos
	_ok(gravou_povos, "a pasta da prova do povo foi gravada")
	var itens_povo: Array = SALVAR.listar(pasta_povos)
	var do_povo: Dictionary = _achado(itens_povo, "com_lider")
	_ok(not povo_esperado.is_empty() and String(do_povo.get("civilizacao", "")) == povo_esperado,
		"a lista mostra o povo do lider gravado, esperado \"%s\", veio \"%s\"" % [
			povo_esperado, String(do_povo.get("civilizacao", ""))])
	var do_nome_interno: Dictionary = _achado(itens_povo, "sem_lider")
	_ok(String(do_nome_interno.get("civilizacao", "")) == "Jogador",
		"arquivo sem lider cai no nome do jogador, veio \"%s\"" % String(do_nome_interno.get("civilizacao", "")))


func _conferir_arquivo_automatico() -> void:
	# O autosave é um envelope igual ao do F5, num arquivo separado, e o "Continuar" abre o mais
	# novo dos dois. A prova cobre a escolha do mais novo (com empate e arquivo ausente), os cinco
	# jeitos de estragar um autosave e a volta exata de um autosave do turno 20.
	var pasta: String = PASTA + "/automatico"
	DirAccess.make_dir_recursive_absolute(pasta)
	var manual: String = pasta + "/partida.json"
	var automatico: String = pasta + "/autosave.json"
	var gravou_manual: bool = _gravar_para_lista(manual, SALVAR.versao(),
		"2026-12-04T18:00:00Z", _estado_com_turno(24))
	var gravou_automatico: bool = _gravar_para_lista(automatico, SALVAR.versao(),
		"2026-12-04T19:00:00Z", _estado_com_turno(25))
	_ok(gravou_manual and gravou_automatico,
		"os dois arquivos da escolha do mais novo foram gravados")
	_ok(SALVAR.mais_novo_entre(manual, automatico) == automatico,
		"com o autosave mais novo, Continuar abre o autosave")
	_ok(SALVAR.mais_novo_entre(automatico, manual) == automatico,
		"a escolha nao depende da ordem dos argumentos")
	gravou_automatico = _gravar_para_lista(automatico, SALVAR.versao(),
		"2026-12-04T17:00:00Z", _estado_com_turno(23))
	_ok(gravou_automatico, "o autosave foi regravado com data mais antiga")
	_ok(SALVAR.mais_novo_entre(manual, automatico) == manual,
		"com o F5 mais novo, Continuar abre o save do jogador")
	# Empate: no mesmo segundo vale o save do jogador, que é a escolha explícita dele.
	gravou_automatico = _gravar_para_lista(automatico, SALVAR.versao(),
		"2026-12-04T18:00:00Z", _estado_com_turno(24))
	_ok(gravou_automatico and SALVAR.mais_novo_entre(manual, automatico) == manual,
		"no mesmo segundo dos dois, a escolha e o save do jogador")
	_ok(SALVAR.mais_novo_entre(manual, pasta + "/nunca_existiu.json") == manual,
		"arquivo que nao existe perde a escolha para o que existe")
	_ok(SALVAR.mais_novo_entre(pasta + "/nunca_existiu.json", automatico) == automatico,
		"e perde tambem quando e o primeiro da chamada")
	_ok(SALVAR.mais_novo_entre(pasta + "/um.json", pasta + "/dois.json") == pasta + "/um.json",
		"sem nenhum dos dois a escolha e o caminho do save do jogador, o primeiro da chamada")
	_ok(SALVAR.mais_novo_entre("", automatico) == automatico
			and SALVAR.mais_novo_entre(manual, "") == manual,
		"caminho em branco nao vira escolha")

	# Quatro jeitos de estragar o mesmo autosave: a leitura passa (o JSON existe e a versao e
	# aceita) e quem recusa e a conferencia, cada um com o motivo proprio. O quinto e o texto
	# cortado no meio, que nem chega a ser JSON.
	var bom: Dictionary = _estado_com_turno(20)
	var tortos: Array = []
	var sem_largura: Dictionary = bom.duplicate(true)
	sem_largura.erase("largura")
	tortos.append(["falta largura", sem_largura])
	var jogadores_como_texto: Dictionary = bom.duplicate(true)
	jogadores_como_texto["jogadores"] = "Jogador e Rival"
	tortos.append(["jogadores nao e lista", jogadores_como_texto])
	var tile_torto: Dictionary = bom.duplicate(true)
	var unidades_tortas: Array = (tile_torto.get("unidades", []) as Array).duplicate(true)
	if not unidades_tortas.is_empty():
		var primeira: Dictionary = unidades_tortas[0]
		primeira["tile"] = {"x": 3}
	tile_torto["unidades"] = unidades_tortas
	tortos.append(["tile da unidade 1 nao tem dois numeros", tile_torto])
	var sem_semente: Dictionary = bom.duplicate(true)
	sem_semente.erase("semente")
	tortos.append(["falta semente", sem_semente])
	var indice_do_torto := 0
	for torto_bruto in tortos:
		var torto: Array = torto_bruto
		indice_do_torto += 1
		var caminho: String = pasta + "/torto_%d.json" % indice_do_torto
		_ok(_gravar_para_lista(caminho, SALVAR.versao(), "2026-12-04T20:00:00Z", torto[1]),
			"o arquivo torto %d foi gravado no disco" % indice_do_torto)
		var lido: Dictionary = SALVAR.ler(caminho)
		_ok(bool(lido.get("ok", false)),
			"a leitura do arquivo torto %d passa: quem recusa e a conferencia" % indice_do_torto)
		var conferido: Dictionary = SALVAR.conferir(lido.get("estado", {}),
			int(lido.get("versao_origem", SALVAR.versao())))
		_ok(not bool(conferido.get("ok", true)),
			"a conferencia recusa o arquivo torto %d" % indice_do_torto)
		_ok(String(conferido.get("motivo", "")) == String(torto[0]),
			"o motivo do arquivo torto %d e proprio: %s" % [indice_do_torto,
				String(conferido.get("motivo", ""))])
	var texto: String = FileAccess.get_file_as_string(automatico)
	_escrever(pasta + "/torto_5.json", texto.substr(0, texto.length() / 2))
	var lido_cortado: Dictionary = SALVAR.ler(pasta + "/torto_5.json")
	_ok(not bool(lido_cortado.get("ok", true)), "a leitura recusa o texto cortado no meio")
	_ok(String(lido_cortado.get("motivo", "")) == "texto nao e JSON",
		"e o motivo e o da leitura: " + String(lido_cortado.get("motivo", "")))

	# Autosave do turno 20: uma partida de verdade jogada até lá, gravada no arquivo automático e
	# carregada numa simulação nova, que tem de voltar exatamente igual.
	var jogo = JOGO.new()
	_ok(bool(jogo.iniciar(SEMENTE, 34, 24)), "a partida da prova do autosave inicia")
	var jogou_ate_20 := true
	var voltas_do_turno := 0
	while int(jogo.turno) < 20 and voltas_do_turno < 40:
		voltas_do_turno += 1
		if not bool(jogo.executar({"tipo": "turno"}).get("ok", false)):
			jogou_ate_20 = false
			break
	_ok(jogou_ate_20 and int(jogo.turno) == 20,
		"a partida de prova chegou ao turno 20, veio no turno %d" % int(jogo.turno))
	var estado_20: Dictionary = jogo.retrato_para_arquivo()
	_ok(bool(SALVAR.gravar(automatico, SALVAR.montar(estado_20)).get("ok", false)),
		"o autosave do turno 20 foi gravado no arquivo automatico")
	var lido_20: Dictionary = SALVAR.ler(automatico)
	_ok(bool(lido_20.get("ok", false)), "o autosave do turno 20 le de volta")
	_ok(int(lido_20.get("estado", {}).get("turno", -1)) == 20,
		"o autosave lido esta no turno 20, veio %s"
			% str(lido_20.get("estado", {}).get("turno", "nada")))
	_ok(bool(SALVAR.conferir(lido_20.get("estado", {}),
			int(lido_20.get("versao_origem", 0))).get("ok", false)),
		"a conferencia aceita o autosave do turno 20")
	var volta = JOGO.new()
	_ok(volta.carregar_retrato(lido_20.get("estado", {})),
		"o autosave do turno 20 abre numa simulacao nova")
	_ok(int(volta.turno) == 20, "a simulacao carregada esta no turno 20")
	_ok(volta.assinatura() == jogo.assinatura(),
		"o autosave do turno 20 devolve exatamente a partida que foi gravada")


func _conferir_dificuldade_no_arquivo() -> void:
	# A dificuldade nasce no normal, e a assinatura só ganha a linha dela quando não é o normal.
	# Sem esta prova a partida nova saía com a dificuldade vazia, escrevia "dificuldade=" na
	# assinatura e o retrato carregado assinava diferente do que foi gravado, quebrando todas as
	# provas de ida e volta desta suíte de uma vez.
	var normal = JOGO.new()
	normal.iniciar(SEMENTE, 34, 24)
	_ok(String(normal.dificuldade_do_rival) == IA.DIFICULDADE_NORMAL,
		"a partida nova nasce no normal, veio \"%s\"" % String(normal.dificuldade_do_rival))
	_ok(not normal.assinatura().contains("dificuldade="),
		"partida no normal nao escreve linha de dificuldade na assinatura")
	var normal_volta = JOGO.new()
	_ok(normal_volta.carregar_retrato(normal.retrato_para_arquivo()),
		"a partida no normal carrega de volta")
	_ok(normal_volta.assinatura() == normal.assinatura(),
		"e a partida no normal assina igual depois de carregar")

	# Na dificuldade dura a linha existe e tem de sobreviver ao arquivo: carregar uma partida
	# dura como normal mudaria o plano do rival no meio do jogo.
	var dura = JOGO.new()
	dura.iniciar(SEMENTE, 34, 24, {"dificuldade": IA.DIFICULDADE_DURA})
	_ok(String(dura.dificuldade_do_rival) == IA.DIFICULDADE_DURA,
		"a partida pedida como dura guarda a dificuldade, veio \"%s\"" % String(dura.dificuldade_do_rival))
	_ok(dura.assinatura().contains("dificuldade=" + IA.DIFICULDADE_DURA),
		"partida dura escreve a linha da dificuldade na assinatura")
	var dura_volta = JOGO.new()
	_ok(dura_volta.carregar_retrato(dura.retrato_para_arquivo()),
		"a partida dura carrega de volta")
	_ok(String(dura_volta.dificuldade_do_rival) == IA.DIFICULDADE_DURA,
		"a dificuldade dura volta do arquivo, veio \"%s\"" % String(dura_volta.dificuldade_do_rival))
	_ok(dura_volta.assinatura() == dura.assinatura(), "a partida dura assina igual depois de carregar")


# Grava um envelope de versão escolhida para a prova da lista e diz se deu certo.
func _gravar_para_lista(caminho: String, versao: int, gravado_em: String, estado: Dictionary) -> bool:
	var envelope: Dictionary = {"versao": versao, "gravado_em": gravado_em, "estado": estado.duplicate(true)}
	return bool(SALVAR.gravar(caminho, envelope).get("ok", false))


func _estado_com_turno(turno: int) -> Dictionary:
	var estado: Dictionary = _estado_exemplo()
	estado["turno"] = turno
	return estado


# Item da lista pelo nome do arquivo sem extensão; vazio quando não está lá.
func _achado(itens: Array, nome: String) -> Dictionary:
	for item_bruto in itens:
		var item: Dictionary = item_bruto
		if String(item.get("nome", "")) == nome:
			return item
	return {}

