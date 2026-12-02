extends SceneTree
# Prova de que a proposta de conteudo v1 esta integrada nos dados em uso: os 12 edificios e
# as 12 unidades entraram, cada edificio foi ligado a tecnologia que declara em
# requer_tecnologia, nenhum item antigo saiu ou mudou de custo, nenhuma tecnologia foi
# inventada e maravilhas e recursos ficaram fora do escopo. Nao altera nada.
# Console 100% ASCII. Exit 0 so com zero falhas.
# Rodar: Godot --headless --path . --script tools/teste_conteudo.gd --quit

const CAMINHO_PROPOSTA := "res://data/sim/propostas/conteudo-v1.json"
const CAMINHO_EDIFICIOS := "res://data/sim/edificios.json"
const CAMINHO_UNIDADES := "res://data/sim/unidades.json"
const CAMINHO_TECNOLOGIAS := "res://data/sim/tecnologias.json"
const CAMINHO_SCHEMA := "res://data/schema/v2.json"
const CAMINHO_SCHEMA_V1 := "res://data/schema/v1.json"
const CHAVES_RENDIMENTO: Array[String] = ["ouro", "ciencia", "cultura", "producao", "felicidade"]
const IDS_ORIGINAIS_ED: Array[String] = [
	"monumento", "celeiro", "biblioteca", "muralha", "mercado", "templo",
	"quartel", "teatro", "oficina", "universidade", "banco", "fabrica",
]
const CUSTOS_ORIGINAIS_ED: Dictionary = {
	"monumento": 20, "celeiro": 40, "biblioteca": 45, "muralha": 60,
	"mercado": 90, "templo": 120, "quartel": 120, "teatro": 150,
	"oficina": 180, "universidade": 180, "banco": 240, "fabrica": 320,
}
const IDS_ORIGINAIS_UN: Array[String] = [
	"guerreiro", "colono", "trabalhador", "arqueiro",
	"lanceiro", "trirreme", "catapulta", "cavaleiro",
]
const CUSTOS_ORIGINAIS_UN: Dictionary = {
	"guerreiro": 15, "colono": 40, "trabalhador": 25, "arqueiro": 40,
	"lanceiro": 55, "trirreme": 70, "catapulta": 90, "cavaleiro": 120,
}
const CUSTOS_AJUSTADOS: Dictionary = {
	"batedor": 15, "caravela": 120, "observatorio": 240, "artilharia": 240,
}

var provas: int = 0
var falhas: int = 0
var proposta: Dictionary = {}
var edificios: Array[Dictionary] = []
var unidades: Array[Dictionary] = []
var tecnologias: Array[Dictionary] = []
var schema: Dictionary = {}
var tech_do_alvo: Dictionary[String, String] = {}
var contagem_do_alvo: Dictionary[String, int] = {}
var total_na_tech: Dictionary[String, int] = {}


func _initialize() -> void:
	print("== teste do conteudo integrado ==")
	if not _carregar():
		print("")
		print("provas: %d | falhas: %d" % [provas, falhas])
		print("CONTEUDO FALHOU")
		quit(1)
		return
	_conferir_tamanhos()
	_conferir_edificios_novos()
	_conferir_unidades_novas()
	_conferir_antigos()
	_conferir_tecnologias()
	_conferir_fora_de_escopo()
	_conferir_contrato()
	_conferir_economia()
	print("")
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("CONTEUDO FALHOU")
		quit(1)
	else:
		print("CONTEUDO OK")
		quit(0)


func _ok(condicao: bool, frase: String, motivo: String = "") -> void:
	provas += 1
	if not condicao:
		falhas += 1
	print(("ok: " if condicao else "FALHOU: ") + frase + ("" if condicao else ": " + motivo))


func _j(partes: Array[String]) -> String:
	return ", ".join(PackedStringArray(partes))


# ------------------------------------------------------------------ carga

func _ler_json(caminho: String) -> Variant:
	if not FileAccess.file_exists(caminho):
		return null
	var texto: String = FileAccess.get_file_as_string(caminho)
	if texto.strip_edges().is_empty():
		return null
	return JSON.parse_string(texto)


func _ler_itens(caminho: String) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var bruto: Variant = _ler_json(caminho)
	if typeof(bruto) != TYPE_ARRAY:
		return saida
	for item_variante: Variant in (bruto as Array):
		if typeof(item_variante) == TYPE_DICTIONARY:
			saida.append(item_variante as Dictionary)
	return saida


func _carregar() -> bool:
	var bruto: Variant = _ler_json(CAMINHO_PROPOSTA)
	if typeof(bruto) != TYPE_DICTIONARY:
		_ok(false, "a proposta abre em json", CAMINHO_PROPOSTA)
		return false
	proposta = bruto as Dictionary
	edificios = _ler_itens(CAMINHO_EDIFICIOS)
	unidades = _ler_itens(CAMINHO_UNIDADES)
	tecnologias = _ler_itens(CAMINHO_TECNOLOGIAS)
	var schema_bruto: Variant = _ler_json(CAMINHO_SCHEMA)
	if typeof(schema_bruto) == TYPE_DICTIONARY:
		schema = schema_bruto as Dictionary
	_ok(edificios.size() > 0 and unidades.size() > 0 and tecnologias.size() > 0, "os tres arquivos em uso abrem", "vazio")
	for tech: Dictionary in tecnologias:
		var ident: String = String(tech.get("id", ""))
		var alvos: Variant = tech.get("desbloqueia", null)
		if typeof(alvos) != TYPE_ARRAY:
			continue
		for alvo_variante: Variant in (alvos as Array):
			var alvo: String = String(alvo_variante)
			tech_do_alvo[alvo] = ident
			contagem_do_alvo[alvo] = int(contagem_do_alvo.get(alvo, 0)) + 1
			total_na_tech[ident] = int(total_na_tech.get(ident, 0)) + 1
	return true


func _lista_da_proposta(nome: String) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var valor: Variant = proposta.get(nome, null)
	if typeof(valor) != TYPE_ARRAY:
		return saida
	for item_variante: Variant in (valor as Array):
		if typeof(item_variante) == TYPE_DICTIONARY:
			saida.append(item_variante as Dictionary)
	return saida


func _item_por_id(itens: Array[Dictionary], ident: String) -> Dictionary:
	for item: Dictionary in itens:
		if String(item.get("id", "")) == ident:
			return item
	var vazio: Dictionary = {}
	return vazio


func _ids(itens: Array[Dictionary]) -> Array[String]:
	var saida: Array[String] = []
	for item: Dictionary in itens:
		saida.append(String(item.get("id", "")))
	return saida


# ------------------------------------------------------------------ tamanhos

func _conferir_tamanhos() -> void:
	var ed: Array[Dictionary] = _lista_da_proposta("edificios")
	var un: Array[Dictionary] = _lista_da_proposta("unidades")
	var mar: Array[Dictionary] = _lista_da_proposta("maravilhas")
	var rec: Array[Dictionary] = _lista_da_proposta("recursos")
	_ok(ed.size() == 12 and un.size() == 12 and mar.size() == 6 and rec.size() == 12,
		"a proposta continua com 12, 12, 6 e 12 itens",
		"edificios=%d unidades=%d maravilhas=%d recursos=%d" % [ed.size(), un.size(), mar.size(), rec.size()])
	_ok(edificios.size() == 24, "edificios.json tem 24 itens", "tem %d" % edificios.size())
	_ok(unidades.size() == 20, "unidades.json tem 20 itens", "tem %d" % unidades.size())
	_ok(tecnologias.size() == 30, "tecnologias.json tem 30 itens", "tem %d" % tecnologias.size())


# ------------------------------------------------------------------ itens novos

func _conferir_edificios_novos() -> void:
	var divergentes: Array[String] = []
	for novo: Dictionary in _lista_da_proposta("edificios"):
		var ident: String = String(novo.get("id", ""))
		var na_base: Dictionary = _item_por_id(edificios, ident)
		if na_base.is_empty():
			divergentes.append(ident + "/ausente")
			continue
		if String(na_base.get("nome", "")) != String(novo.get("nome", "")):
			divergentes.append(ident + "/nome")
		if String(na_base.get("era", "")) != String(novo.get("era", "")):
			divergentes.append(ident + "/era")
		if int(na_base.get("custo", -1)) != int(novo.get("custo", -2)):
			divergentes.append(ident + "/custo")
		var rendimento_novo: Dictionary = novo.get("rendimento", {})
		var rendimento_base: Dictionary = na_base.get("rendimento", {})
		for chave: String in CHAVES_RENDIMENTO:
			if int(rendimento_base.get(chave, -1)) != int(rendimento_novo.get(chave, -2)):
				divergentes.append(ident + "/" + chave)
	_ok(divergentes.is_empty(), "os 12 edificios novos estao nos dados com os campos da proposta", _j(divergentes))

	var com_campo_extra: Array[String] = []
	for novo: Dictionary in _lista_da_proposta("edificios"):
		var ident: String = String(novo.get("id", ""))
		var na_base: Dictionary = _item_por_id(edificios, ident)
		if not na_base.is_empty() and na_base.has("requer_tecnologia"):
			com_campo_extra.append(ident)
	_ok(com_campo_extra.is_empty(),
		"o campo requer_tecnologia da proposta nao foi copiado para os dados em uso",
		_j(com_campo_extra))


func _conferir_unidades_novas() -> void:
	var divergentes: Array[String] = []
	for nova: Dictionary in _lista_da_proposta("unidades"):
		var ident: String = String(nova.get("id", ""))
		var na_base: Dictionary = _item_por_id(unidades, ident)
		if na_base.is_empty():
			divergentes.append(ident + "/ausente")
			continue
		for campo: String in ["nome", "era", "classe"]:
			if String(na_base.get(campo, "")) != String(nova.get(campo, "")):
				divergentes.append(ident + "/" + campo)
		for campo: String in ["custo", "forca", "alcance", "movimento"]:
			if int(na_base.get(campo, -1)) != int(nova.get(campo, -2)):
				divergentes.append(ident + "/" + campo)
	_ok(divergentes.is_empty(), "as 12 unidades novas estao nos dados com os campos da proposta", _j(divergentes))


func _conferir_antigos() -> void:
	var faltando: Array[String] = []
	for ident: String in IDS_ORIGINAIS_ED:
		if _item_por_id(edificios, ident).is_empty():
			faltando.append("edificio/" + ident)
	for ident: String in IDS_ORIGINAIS_UN:
		if _item_por_id(unidades, ident).is_empty():
			faltando.append("unidade/" + ident)
	_ok(faltando.is_empty(), "os 12 edificios e as 8 unidades originais continuam nos dados", _j(faltando))

	var custos: Array[String] = []
	for ident: String in IDS_ORIGINAIS_ED:
		var item: Dictionary = _item_por_id(edificios, ident)
		if not item.is_empty() and int(item.get("custo", -1)) != int(CUSTOS_ORIGINAIS_ED[ident]):
			custos.append("%s=%s" % [ident, str(item.get("custo", -1))])
	for ident: String in IDS_ORIGINAIS_UN:
		var item: Dictionary = _item_por_id(unidades, ident)
		if not item.is_empty() and int(item.get("custo", -1)) != int(CUSTOS_ORIGINAIS_UN[ident]):
			custos.append("%s=%s" % [ident, str(item.get("custo", -1))])
	_ok(custos.is_empty(), "nenhum custo antigo mudou", _j(custos))


# ------------------------------------------------------------------ tecnologia

func _conferir_tecnologias() -> void:
	var sem_lugar: Array[String] = []
	var repetidos: Array[String] = []
	var tech_errada: Array[String] = []
	var fora_do_fim: Array[String] = []
	for novo: Dictionary in _lista_da_proposta("edificios"):
		var ident: String = String(novo.get("id", ""))
		var tech: String = String(novo.get("requer_tecnologia", ""))
		var quantos: int = int(contagem_do_alvo.get(ident, 0))
		if quantos == 0:
			sem_lugar.append(ident)
		elif quantos > 1:
			repetidos.append(ident)
		if quantos == 1 and String(tech_do_alvo.get(ident, "")) != tech:
			tech_errada.append("%s->%s" % [ident, tech])
		if quantos == 1:
			var alvos: Array = _desbloqueia_da(tech)
			if alvos.is_empty() or String(alvos[alvos.size() - 1]) != ident:
				fora_do_fim.append(ident)
	_ok(sem_lugar.is_empty(), "todo edificio novo aparece em um desbloqueia", _j(sem_lugar))
	_ok(repetidos.is_empty(), "nenhum edificio novo aparece em mais de um desbloqueia", _j(repetidos))
	_ok(tech_errada.is_empty(), "cada edificio novo esta no desbloqueia da tecnologia que declara", _j(tech_errada))
	_ok(fora_do_fim.is_empty(), "o edificio novo e o ultimo item do desbloqueia da sua tecnologia", _j(fora_do_fim))

	var unidades_fora: Array[String] = []
	for nova: Dictionary in _lista_da_proposta("unidades"):
		var ident: String = String(nova.get("id", ""))
		if int(contagem_do_alvo.get(ident, 0)) != 0:
			unidades_fora.append(ident)
	_ok(unidades_fora.is_empty(), "unidade sem requer_tecnologia nao ganhou tecnologia inventada", _j(unidades_fora))

	var ganharam: Array[String] = []
	for tech: Dictionary in tecnologias:
		var ident: String = String(tech.get("id", ""))
		if _tech_tem_novo(tech):
			ganharam.append(ident)
	_ok(ganharam.size() == 12, "12 tecnologias ganharam item novo, nem mais nem menos", _j(ganharam))

	var acima_do_teto: Array[String] = []
	var alvo_sem_dono: Array[String] = []
	var ids_base: Array[String] = _ids(edificios)
	ids_base.append_array(_ids(unidades))
	for tech: Dictionary in tecnologias:
		var ident: String = String(tech.get("id", ""))
		var alvos: Array = _desbloqueia_da(ident)
		if alvos.size() > 3:
			acima_do_teto.append("%s=%d" % [ident, alvos.size()])
		for alvo_variante: Variant in alvos:
			if not ids_base.has(String(alvo_variante)):
				alvo_sem_dono.append(String(alvo_variante))
	_ok(acima_do_teto.is_empty(), "nenhuma tecnologia passa de 3 itens em desbloqueia", _j(acima_do_teto))
	_ok(alvo_sem_dono.is_empty(), "desbloqueia so aponta id que existe em edificios ou unidades", _j(alvo_sem_dono))


func _desbloqueia_da(tech_id: String) -> Array:
	for tech: Dictionary in tecnologias:
		if String(tech.get("id", "")) == tech_id:
			var alvos: Variant = tech.get("desbloqueia", null)
			if typeof(alvos) == TYPE_ARRAY:
				return alvos as Array
	return []


func _tech_tem_novo(tech: Dictionary) -> bool:
	var alvos: Variant = tech.get("desbloqueia", null)
	if typeof(alvos) != TYPE_ARRAY:
		return false
	for novo: Dictionary in _lista_da_proposta("edificios"):
		if (alvos as Array).has(String(novo.get("id", ""))):
			return true
	return false


# ------------------------------------------------------------------ fora de escopo

func _conferir_fora_de_escopo() -> void:
	var vazados: Array[String] = []
	for nome: String in ["maravilhas", "recursos"]:
		for item: Dictionary in _lista_da_proposta(nome):
			var ident: String = String(item.get("id", ""))
			if not _item_por_id(edificios, ident).is_empty() or not _item_por_id(unidades, ident).is_empty():
				vazados.append(nome + "/" + ident)
			if int(contagem_do_alvo.get(ident, 0)) != 0:
				vazados.append("desbloqueia/" + ident)
	_ok(vazados.is_empty(), "maravilhas e recursos da proposta ficaram fora dos dados em uso", _j(vazados))


# ------------------------------------------------------------------ contrato

func _conferir_contrato() -> void:
	var teto: int = -1
	if schema.has("entidades"):
		var entidades: Dictionary = schema["entidades"]
		if entidades.has("tecnologia"):
			var tecnologia: Dictionary = entidades["tecnologia"]
			if tecnologia.has("campos"):
				var campos: Dictionary = tecnologia["campos"]
				if campos.has("desbloqueia"):
					var regra: Dictionary = campos["desbloqueia"]
					if regra.has("max_itens"):
						teto = int(regra["max_itens"])
	_ok(teto == 3, "o contrato permite 3 itens em desbloqueia", "max_itens=%d" % teto)

	var custos: Array[String] = []
	for ident_variante: Variant in CUSTOS_AJUSTADOS.keys():
		var ident: String = String(ident_variante)
		var item: Dictionary = _item_por_id(unidades, ident)
		if item.is_empty():
			item = _item_por_id(edificios, ident)
		if item.is_empty():
			custos.append(ident + "/ausente")
			continue
		var valor: int = int(item.get("custo", -1))
		if valor != int(CUSTOS_AJUSTADOS[ident]):
			custos.append("%s=%d" % [ident, valor])
	_ok(custos.is_empty(), "os quatro custos ajustados estao no valor aprovado", _j(custos))

	var bom: Array[String] = []
	for caminho: String in [CAMINHO_PROPOSTA, CAMINHO_EDIFICIOS, CAMINHO_UNIDADES, CAMINHO_TECNOLOGIAS]:
		var texto: String = FileAccess.get_file_as_string(caminho)
		if texto.begins_with("\uFEFF"):
			bom.append(caminho)
	_ok(bom.is_empty(), "nenhum arquivo de dados tem BOM", _j(bom))


# ------------------------------------------------------------------ economia da fase 11

func _conferir_economia() -> void:
	var sem_defesa: Array[String] = []
	var defesa_errada: Array[String] = []
	var manutencao_errada: Array[String] = []
	for item: Dictionary in edificios:
		var ident: String = String(item.get("id", ""))
		if not item.has("defesa") or not item.has("manutencao"):
			sem_defesa.append(ident)
			continue
		var defesa: int = int(item.get("defesa", -1))
		var manutencao: int = int(item.get("manutencao", -1))
		var esperada: int = 0
		if ident == "muralha":
			esperada = 3
		elif ident == "quartel":
			esperada = 2
		if defesa != esperada:
			defesa_errada.append("%s=%d" % [ident, defesa])
		var manutencao_esperada: int = 1 if int(item.get("custo", 0)) > 100 else 0
		if manutencao != manutencao_esperada:
			manutencao_errada.append("%s=%d" % [ident, manutencao])
	_ok(sem_defesa.is_empty(), "todo edificio tem defesa e manutencao no dado", _j(sem_defesa))
	_ok(defesa_errada.is_empty(), "so muralha (3) e quartel (2) defendem", _j(defesa_errada))
	_ok(manutencao_errada.is_empty(), "edificio acima de custo 100 custa 1 de manutencao e o resto custa 0", _j(manutencao_errada))

	var sem_campo: Array[String] = []
	var unidade_errada: Array[String] = []
	for item: Dictionary in unidades:
		var ident: String = String(item.get("id", ""))
		if not item.has("manutencao"):
			sem_campo.append(ident)
			continue
		var classe: String = String(item.get("classe", ""))
		var esperada: int = 0 if classe == "civil" else 1
		if int(item.get("manutencao", -1)) != esperada:
			unidade_errada.append("%s=%s" % [ident, str(item.get("manutencao", -1))])
	_ok(sem_campo.is_empty(), "toda unidade tem manutencao no dado", _j(sem_campo))
	_ok(unidade_errada.is_empty(), "unidade civil custa 0 e militar ou naval custa 1", _j(unidade_errada))

	var regras: Dictionary = {}
	if schema.has("entidades"):
		var entidades: Dictionary = schema["entidades"]
		if entidades.has("edificio") and (entidades["edificio"] as Dictionary).has("campos"):
			regras = (entidades["edificio"] as Dictionary)["campos"]
	var obrigatorio_defesa: bool = false
	var obrigatorio_manutencao: bool = false
	if regras.has("defesa"):
		obrigatorio_defesa = bool((regras["defesa"] as Dictionary).get("obrigatorio", false))
	if regras.has("manutencao"):
		obrigatorio_manutencao = bool((regras["manutencao"] as Dictionary).get("obrigatorio", false))
	_ok(obrigatorio_defesa and obrigatorio_manutencao,
		"o contrato v2 exige defesa e manutencao no edificio",
		"defesa=%s manutencao=%s" % [str(obrigatorio_defesa), str(obrigatorio_manutencao)])

	var v1: Variant = _ler_json(CAMINHO_SCHEMA_V1)
	var v1_limpo: bool = true
	if typeof(v1) == TYPE_DICTIONARY:
		var entidades_v1: Dictionary = (v1 as Dictionary).get("entidades", {})
		if entidades_v1.has("edificio"):
			var campos_v1: Dictionary = (entidades_v1["edificio"] as Dictionary).get("campos", {})
			v1_limpo = not campos_v1.has("defesa") and not campos_v1.has("manutencao")
	_ok(v1_limpo, "o contrato v1 continua sem os campos da economia, porque versao antiga nao muda")