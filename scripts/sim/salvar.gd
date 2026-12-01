class_name Salvar
extends RefCounted
# Gravação e leitura da partida em JSON versionado, sem conhecer jogo.gd.
# Formato do envelope e limites: docs/estudio/10-salvar-carregar.md
# Carregado por preload: const SALVAR := preload("res://scripts/sim/salvar.gd")

const VERSAO := 1


# Versão do formato. Sobe quando um campo do estado muda de significado.
static func versao() -> int:
	return VERSAO


# Embrulha o estado num envelope novo. O estado recebido fica intocado.
static func montar(estado: Dictionary) -> Dictionary:
	return {
		"versao": versao(),
		"gravado_em": Time.get_datetime_string_from_system(true, false) + "Z",
		"estado": estado.duplicate(true),
	}


# Grava o envelope em JSON indentado, UTF-8 sem BOM. Nunca deixa erro subir.
static func gravar(caminho: String, envelope: Dictionary) -> Dictionary:
	if caminho.strip_edges().is_empty():
		return {"ok": false, "motivo": "caminho vazio"}

	var pasta: String = caminho.get_base_dir()
	if not pasta.is_empty() and not DirAccess.dir_exists_absolute(pasta):
		if _bloqueada_por_arquivo(pasta):
			return {"ok": false, "motivo": "a pasta " + pasta + " esta bloqueada por um arquivo"}
		var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
		if erro_pasta != OK and not DirAccess.dir_exists_absolute(pasta):
			return {"ok": false, "motivo": "nao consegui criar a pasta " + pasta}

	# JSON.stringify devolve vazio quando o envelope tem tipo que não vira JSON,
	# como Vector2i. A leitura de volta confirma que o texto é JSON de verdade.
	var texto: String = JSON.stringify(envelope, "\t")
	if texto.is_empty() or JSON.parse_string(texto) == null:
		return {"ok": false, "motivo": "o envelope nao vira JSON valido"}

	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return {"ok": false, "motivo": "nao consegui abrir para escrita: " + caminho}
	arquivo.store_string(texto + "\n")
	var erro_escrita: Error = arquivo.get_error()
	arquivo.close()
	if erro_escrita != OK:
		return {"ok": false, "motivo": "falha ao escrever: %d" % int(erro_escrita)}
	return {"ok": true, "motivo": ""}


# Lê o arquivo e devolve o estado do envelope, com o motivo da recusa quando não dá.
static func ler(caminho: String) -> Dictionary:
	if caminho.strip_edges().is_empty():
		return _recusa("caminho vazio")
	if not FileAccess.file_exists(caminho):
		return _recusa("arquivo nao existe: " + caminho)

	var bruto: String = FileAccess.get_file_as_string(caminho)
	if bruto.is_empty() and FileAccess.get_open_error() != OK:
		return _recusa("nao consegui ler o arquivo: " + caminho)
	if bruto.strip_edges().is_empty():
		return _recusa("arquivo vazio")

	# Instância em vez de JSON.parse_string: a falha vira código, sem erro no console.
	var json: JSON = JSON.new()
	if json.parse(bruto) != OK:
		return _recusa("texto nao e JSON")
	var dados: Variant = json.data
	if typeof(dados) != TYPE_DICTIONARY:
		return _recusa("JSON nao e um objeto")
	var envelope: Dictionary = dados

	if not envelope.has("versao"):
		return _recusa("envelope sem a chave versao")
	if not _numero(envelope.get("versao", null)):
		return _recusa("versao nao e numero")
	var encontrada: int = int(envelope.get("versao", 0))
	if encontrada != versao():
		return _recusa("versao %d, esperada %d" % [encontrada, versao()])

	if not envelope.has("estado"):
		return _recusa("envelope sem a chave estado")
	var estado: Variant = envelope.get("estado", null)
	if typeof(estado) != TYPE_DICTIONARY:
		return _recusa("estado nao e um objeto")
	var dicionario: Dictionary = estado
	return {"ok": true, "motivo": "", "estado": dicionario.duplicate(true)}


# Confere o mínimo que o jogo precisa para abrir uma partida salva.
static func conferir(estado: Dictionary) -> Dictionary:
	if not estado.has("turno"):
		return _motivo("falta turno")
	if not _inteiro(estado.get("turno", null)):
		return _motivo("turno nao e inteiro")

	if not estado.has("unidades"):
		return _motivo("falta unidades")
	if typeof(estado.get("unidades", null)) != TYPE_ARRAY:
		return _motivo("unidades nao e lista")
	if not estado.has("cidades"):
		return _motivo("falta cidades")
	if typeof(estado.get("cidades", null)) != TYPE_ARRAY:
		return _motivo("cidades nao e lista")

	var unidades: Array = estado["unidades"]
	for indice in range(unidades.size()):
		var posicao: int = indice + 1
		if typeof(unidades[indice]) != TYPE_DICTIONARY:
			return _motivo("unidade %d nao e objeto" % posicao)
		var unidade: Dictionary = unidades[indice]
		if not unidade.has("id"):
			return _motivo("unidade %d sem id" % posicao)
		if not _numero(unidade.get("id", null)):
			return _motivo("id da unidade %d nao e numero" % posicao)
		if not unidade.has("tile"):
			return _motivo("unidade %d sem tile" % posicao)
		if not _tile(unidade.get("tile", null)):
			return _motivo("tile da unidade %d nao tem dois numeros" % posicao)

	return {"ok": true, "motivo": ""}


static func _recusa(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo, "estado": {}}


# Sobe a pasta procurando um arquivo no caminho: nesse caso nem tenta criar.
static func _bloqueada_por_arquivo(pasta: String) -> bool:
	var atual: String = pasta
	while not atual.is_empty():
		if DirAccess.dir_exists_absolute(atual):
			return false
		if FileAccess.file_exists(atual):
			return true
		var acima: String = atual.get_base_dir()
		if acima == atual or acima.is_empty():
			return false
		atual = acima
	return false


static func _motivo(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo}


static func _numero(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


# JSON não guarda int: 12 volta como 12.0. Float com parte fracionária zero
# continua sendo inteiro para a leitura de arquivo.
static func _inteiro(v: Variant) -> bool:
	if typeof(v) == TYPE_INT:
		return true
	if typeof(v) != TYPE_FLOAT:
		return false
	var valor: float = float(v)
	return is_finite(valor) and valor == floor(valor)


static func _tile(v: Variant) -> bool:
	if typeof(v) == TYPE_VECTOR2I or typeof(v) == TYPE_VECTOR2:
		return true
	if typeof(v) == TYPE_ARRAY:
		var par: Array = v
		return par.size() == 2 and _numero(par[0]) and _numero(par[1])
	if typeof(v) == TYPE_DICTIONARY:
		var casa: Dictionary = v
		return casa.has("x") and casa.has("y") and _numero(casa.get("x", null)) and _numero(casa.get("y", null))
	return false
