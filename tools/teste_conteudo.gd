extends SceneTree
# Prova de que a proposta de conteúdo v1 está integrada nos dados em uso: os 12 edifícios e
# as 12 unidades entraram, cada edifício foi ligado à tecnologia que declara em
# requer_tecnologia, nenhum item antigo saiu ou mudou de custo, nenhuma tecnologia foi
# inventada e maravilhas e recursos ficaram fora do escopo.
# A fase 17 acrescenta as provas do desbloqueio por pesquisa e do porto: todo requisito de
# edifício aponta para tecnologia que existe, todo edifício de era não antiga tem requisito,
# nenhum de era antiga tem (e o conjunto liberado no início não fica vazio), toda unidade
# naval exige costa e nenhuma terrestre, nenhum json de data/sim tem chave duplicada (o
# conferidor é provado antes, num texto sintético) e o esquema declara os dois campos novos.
# A fase 18 acrescenta a tecnologia das unidades: elas saíram do bolo do turno 1 e passaram a ser
# liberadas pela lista da tecnologia que as nomeia, então toda unidade do catálogo aparece em
# exatamente um desbloqueia, e batedor, colono e guerreiro não aparecem em nenhum, porque são as
# três de largada.
# Não altera nada. Console 100% ASCII: os textos impressos aqui não têm acento.
# Rodar: Godot --headless --path . --script tools/teste_conteudo.gd --quit

const CAMINHO_PROPOSTA := "res://data/sim/propostas/conteudo-v1.json"
const CAMINHO_EDIFICIOS := "res://data/sim/edificios.json"
const CAMINHO_UNIDADES := "res://data/sim/unidades.json"
const CAMINHO_TECNOLOGIAS := "res://data/sim/tecnologias.json"
const CAMINHO_SCHEMA := "res://data/schema/v2.json"
const CAMINHO_SCHEMA_V1 := "res://data/schema/v1.json"
const CAMINHO_DATA_SIM := "res://data/sim"
const CHAVES_RENDIMENTO: Array[String] = ["ouro", "ciencia", "cultura", "producao", "felicidade"]
# Todo json que mora em data/sim hoje. Se um arquivo novo aparecer, ele também é varrido; a
# lista existe para a prova não passar por acidente quando um destes sumir do disco.
const JSON_CONHECIDOS: Array[String] = [
	"res://data/sim/edificios.json",
	"res://data/sim/lideres.json",
	"res://data/sim/tecnologias.json",
	"res://data/sim/unidades.json",
	"res://data/sim/propostas/conteudo-v1.json",
]
# O requisito de pesquisa de cada edifício de era não antiga, conferido contra o que o
# arquivo de tecnologias já declara em desbloqueia. O Banco depende de banca, e banca vem de
# comercio; a Universidade depende de imprensa, a tecnologia de conhecimento da era dela.
const REQUISITOS_ESPERADOS: Dictionary = {
	"mercado": "comercio",
	"templo": "filosofia",
	"quartel": "burocracia",
	"teatro": "artes",
	"oficina": "mecanica",
	"universidade": "imprensa",
	"banco": "banca",
	"fabrica": "maquina_a_vapor",
	"forja": "metalurgia",
	"porto": "navegacao",
	"academia": "filosofia",
	"aqueduto": "engenharia",
	"catedral": "teologia",
	"imprensa": "imprensa",
	"observatorio": "astronomia",
	"estacao_ferroviaria": "ferrovia",
	"nave": "matematica",
}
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
# A unidade de largada não aparece em nenhuma lista "desbloqueia" de tecnologia, e é isso que a
# deixa produzível no turno 1. A lista é fechada de propósito: se a linha de uma tecnologia for
# apagada por engano, a prova abaixo acusa em vez de a unidade cair de graça na produção.
const UNIDADES_DE_LARGADA: Array[String] = ["batedor", "colono", "guerreiro"]
# Decisão do dono no turno 52 (07/12/2026): quatro edifícios de era antiga que nasciam liberados
# passam a exigir a tecnologia que já os listava. A regra antiga ("era antiga não tem requisito")
# virava mentira no painel de pesquisa, que prometia liberar Mina de Ouro, Olaria, Escola de
# Escribas e Biblioteca no turno 1. No turno 54 o dono fez o mesmo com Granja e Muralha, para as
# cartas de Agricultura e Alvenaria voltarem a prometer algo que o jogador não tem. Sobram de
# largada na era antiga só Monumento e Celeiro.
const ANTIGOS_GATEADOS: Dictionary = {
	"mina_ouro": "mineracao",
	"olaria": "ceramica",
	"escola_escribas": "escrita",
	"biblioteca": "escrita",
	"granja": "agricultura",
	"muralha": "alvenaria",
}
# Edifícios que o jogador pode construir no turno 1, sem tecnologia nenhuma.
# Decisão do dono no turno 54: Granja passa a esperar Agricultura e Muralha espera Alvenaria,
# então só Monumento e Celeiro nascem na mão do jogador.
const EDIFICIOS_DE_LARGADA: Array[String] = ["monumento", "celeiro"]

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 61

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
	_conferir_descricoes()
	_conferir_unidades_novas()
	_conferir_antigos()
	_conferir_tecnologias()
	_conferir_fora_de_escopo()
	_conferir_contrato()
	_conferir_economia()
	_conferir_requisitos()
	_conferir_costa()
	_conferir_chaves()
	_conferir_esquema_novo()
	_conferir_inicio()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: CONTEUDO: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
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
	_ok(edificios.size() == 35, "edificios.json tem 35 itens", "tem %d" % edificios.size())
	_ok(unidades.size() == 26, "unidades.json tem 26 itens", "tem %d" % unidades.size())
	_ok(tecnologias.size() == 48, "tecnologias.json tem 48 itens", "tem %d" % tecnologias.size())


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

	# A proposta é a origem do conteúdo: os oito edifícios novos de era não antiga têm de
	# carregar o mesmo requer_tecnologia que ela declara. Os quatro de era antiga nasciam
	# liberados; o turno 52 mandou quatro deles para trás da tecnologia que já os listava,
	# então a era antiga passou a ter requisito exatamente nos nomes de ANTIGOS_GATEADOS.
	var com_requisito_divergente: Array[String] = []
	var antigo_com_requisito: Array[String] = []
	var gateado_sem_requisito: Array[String] = []
	for novo: Dictionary in _lista_da_proposta("edificios"):
		var ident: String = String(novo.get("id", ""))
		var na_base: Dictionary = _item_por_id(edificios, ident)
		if na_base.is_empty():
			continue
		var tech_da_proposta: String = String(novo.get("requer_tecnologia", ""))
		var tech_na_base: String = String(na_base.get("requer_tecnologia", ""))
		if String(novo.get("era", "")) == "antiga":
			if ANTIGOS_GATEADOS.has(ident):
				if tech_na_base != String(ANTIGOS_GATEADOS[ident]):
					gateado_sem_requisito.append("%s->%s" % [ident, tech_na_base])
			elif not tech_na_base.is_empty():
				antigo_com_requisito.append(ident)
		elif tech_da_proposta != tech_na_base:
			com_requisito_divergente.append("%s->%s" % [ident, tech_na_base])
	var motivo_novos: Array[String] = []
	motivo_novos.append_array(com_requisito_divergente)
	motivo_novos.append_array(antigo_com_requisito)
	motivo_novos.append_array(gateado_sem_requisito)
	_ok(com_requisito_divergente.is_empty() and antigo_com_requisito.is_empty() and gateado_sem_requisito.is_empty(),
		"os edificios novos de era nao antiga carregam o requer_tecnologia da proposta, e na antiga so os quatro gateados",
		_j(motivo_novos))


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
		# A proposta lista doze edifícios novos, e a Granja é um deles. Depois da decisão do dono
		# no turno 54 ela voltou a ser promessa de verdade, porque passou a exigir Agricultura.
		# Quem nasce construível não é entrega de pesquisa: por isso a isenção continua aqui,
		# valendo só para Monumento e Celeiro.
		if EDIFICIOS_DE_LARGADA.has(ident):
			continue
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

	# Mudança de decisão (turno 51): até aqui a unidade não tinha tecnologia nenhuma e esta
	# prova garantia isso, porque a lista "desbloqueia" era só de edifício. O preço era o
	# mosqueteiro aparecer na produção do turno 1. Agora a unidade é liberada pela lista da
	# tecnologia, que já era o dado do painel de pesquisa, e o que esta prova exige é o
	# contrário: toda unidade do catálogo aparece em uma única lista, ou é de largada.
	var unidades_sem_lista: Array[String] = []
	var unidades_repetidas: Array[String] = []
	for unidade: Dictionary in unidades:
		var ident: String = String(unidade.get("id", ""))
		if UNIDADES_DE_LARGADA.has(ident):
			continue
		var quantas: int = int(contagem_do_alvo.get(ident, 0))
		if quantas == 0:
			unidades_sem_lista.append(ident)
		elif quantas > 1:
			unidades_repetidas.append(ident)
	_ok(unidades_sem_lista.is_empty(),
		"toda unidade fora da largada aparece em um desbloqueia", _j(unidades_sem_lista))
	_ok(unidades_repetidas.is_empty(),
		"nenhuma unidade aparece em mais de um desbloqueia", _j(unidades_repetidas))
	var largada_no_dado: Array[String] = []
	for unidade: Dictionary in unidades:
		var ident: String = String(unidade.get("id", ""))
		if int(contagem_do_alvo.get(ident, 0)) == 0:
			largada_no_dado.append(ident)
	largada_no_dado.sort()
	_ok(" ".join(largada_no_dado) == " ".join(UNIDADES_DE_LARGADA),
		"so as tres unidades de largada ficam fora de desbloqueia, veio \"%s\"" % " ".join(largada_no_dado))

	var ganharam: Array[String] = []
	for tech: Dictionary in tecnologias:
		var ident: String = String(tech.get("id", ""))
		if _tech_tem_novo(tech):
			ganharam.append(ident)
	# A conta certa não é um número fixo: é a lista das tecnologias que o próprio
	# "requer_tecnologia" da proposta aponta, sem contar os edifícios de largada. Assim a prova
	# continua valendo se alguém mover um presente de tecnologia, e não vira um 12 decorado que
	# quebra quando o dono muda o conjunto de largada.
	var esperadas: Array[String] = []
	for novo: Dictionary in _lista_da_proposta("edificios"):
		var ident_novo: String = String(novo.get("id", ""))
		if EDIFICIOS_DE_LARGADA.has(ident_novo):
			continue
		var tech_esperada: String = String(novo.get("requer_tecnologia", ""))
		if tech_esperada != "" and not esperadas.has(tech_esperada):
			esperadas.append(tech_esperada)
	esperadas.sort()
	ganharam.sort()
	_ok(ganharam == esperadas,
		"as tecnologias que ganharam item novo sao as do requer_tecnologia da proposta, veio %s" % _j(ganharam))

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
	# Maravilha continua fora dos dados em uso até a fatia A2: ela não pode aparecer como
	# edifício, como unidade nem como alvo de tecnologia antes de existir o item de produção
	# com pré-requisito e custo. Recurso saiu desta lista na fatia A1 (ele já é catálogo em uso,
	# data/sim/recursos.json), mas continua com a regra de nunca virar item de produção: recurso
	# não se constrói, se acha no mapa.
	var vazados: Array[String] = []
	for item: Dictionary in _lista_da_proposta("maravilhas"):
		var ident: String = String(item.get("id", ""))
		if not _item_por_id(edificios, ident).is_empty() or not _item_por_id(unidades, ident).is_empty():
			vazados.append("maravilhas/" + ident)
		if int(contagem_do_alvo.get(ident, 0)) != 0:
			vazados.append("desbloqueia/" + ident)
	_ok(vazados.is_empty(), "maravilhas da proposta ficaram fora dos dados em uso", _j(vazados))

	var recursos_na_producao: Array[String] = []
	for item: Dictionary in _lista_da_proposta("recursos"):
		var ident: String = String(item.get("id", ""))
		if not _item_por_id(edificios, ident).is_empty() or not _item_por_id(unidades, ident).is_empty():
			recursos_na_producao.append(ident)
		if int(contagem_do_alvo.get(ident, 0)) != 0:
			recursos_na_producao.append("desbloqueia/" + ident)
	_ok(recursos_na_producao.is_empty(), "recurso não é item de produção nem alvo de tecnologia", _j(recursos_na_producao))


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


# ------------------------------------------------------------------ desbloqueio por pesquisa

# A regra do modelo (fase 17) só vai olhar o campo; aqui se prova que o dado está pronto para
# ela: o id existe no arquivo de tecnologias, todo edifício fora da era antiga tem requisito,
# e na era antiga o requisito aparece só nos quatro que o turno 52 gateou, apontando para a
# tecnologia que já os listava.
func _conferir_requisitos() -> void:
	var techs: Array[String] = _ids(tecnologias)
	var fora: Array[String] = []
	for item: Dictionary in edificios:
		if not item.has("requer_tecnologia"):
			continue
		var ident: String = String(item.get("id", ""))
		var tech: String = String(item.get("requer_tecnologia", ""))
		if tech.is_empty() or not techs.has(tech):
			fora.append("%s->%s" % [ident, tech])
	_ok(fora.is_empty(), "todo requer_tecnologia de edificio aponta para id existente em tecnologias", _j(fora))

	var sem_requisito: Array[String] = []
	var antigo_com_requisito: Array[String] = []
	var antigo_da_decisao_errada: Array[String] = []
	for item: Dictionary in edificios:
		var ident: String = String(item.get("id", ""))
		if String(item.get("era", "")) == "antiga":
			if item.has("requer_tecnologia"):
				antigo_com_requisito.append(ident)
				if ANTIGOS_GATEADOS.has(ident):
					if String(item.get("requer_tecnologia", "")) != String(ANTIGOS_GATEADOS[ident]):
						antigo_da_decisao_errada.append("%s->%s" % [ident, String(item.get("requer_tecnologia", ""))])
				else:
					antigo_da_decisao_errada.append(ident + "/sem decisao")
		# A regra existe para nada de era tardia nascer liberado. A Utopia é a exceção pedida:
		# ela não espera tecnologia, espera influência, e o portão dela é o `requisito_vitoria`
		# que o esquema só aceita com um valor e que a prova acima restringe à própria Utopia.
		elif not item.has("requer_tecnologia") and not item.has("requisito_vitoria"):
			sem_requisito.append(ident)
	_ok(sem_requisito.is_empty(),
		"todo edificio de era nao antiga tem requer_tecnologia ou requisito de vitoria",
		_j(sem_requisito))
	antigo_com_requisito.sort()
	var esperados: Array[String] = []
	for ident_variante: Variant in ANTIGOS_GATEADOS.keys():
		esperados.append(String(ident_variante))
	esperados.sort()
	_ok(antigo_com_requisito == esperados,
		"na era antiga, so os quatro edificios da decisao do turno 52 tem requer_tecnologia",
		"veio=%s esperado=%s" % [_j(antigo_com_requisito), _j(esperados)])
	_ok(antigo_da_decisao_errada.is_empty(),
		"cada edificio antigo gateado aponta para a tecnologia que o listava",
		_j(antigo_da_decisao_errada))

	var unicas: Array[String] = []
	var sem_marca: Array[String] = []
	var custo_do_esquema: Dictionary = _regra_do_esquema("edificio", "custo")
	var faixas_do_esquema: Dictionary = custo_do_esquema.get("faixas", {})
	var teto_da_peca: int = int(custo_do_esquema.get("teto_peca_unica", 0))
	for item: Dictionary in edificios:
		var ident: String = String(item.get("id", ""))
		if not bool(item.get("peca_unica", false)):
			continue
		unicas.append(ident)
		var era: String = String(item.get("era", ""))
		var faixa: Array = faixas_do_esquema.get(era, [])
		if faixa.size() == 2 and (int(item.get("custo", 0)) <= int(faixa[1]) or int(item.get("custo", 0)) > teto_da_peca):
			sem_marca.append("%s/%d" % [ident, int(item.get("custo", 0))])
	_ok(unicas == ["nave", "utopia"] and sem_marca.is_empty(),
		"so a nave e a utopia sao peca unica, e o custo das duas passa do teto da era sem passar do teto da peca",
		"unicas=%s fora=%s" % [str(unicas), str(sem_marca)])

	# A Utopia é a obra que fecha a corrida da cultura, e o requisito dela é o único campo do
	# catálogo que fala de vitória: sem ele no JSON o motor teria de saber o id "utopia" de
	# cor, e o dado deixaria de mandar na regra.
	var com_requisito_de_vitoria: Array[String] = []
	for item: Dictionary in edificios:
		if item.has("requisito_vitoria"):
			com_requisito_de_vitoria.append(String(item.get("id", "")))
	_ok(com_requisito_de_vitoria == ["utopia"],
		"so a utopia declara requisito_vitoria no catalogo",
		_j(com_requisito_de_vitoria))
	var campo_do_requisito: Dictionary = _regra_do_esquema("edificio", "requisito_vitoria")
	_ok(String(campo_do_requisito.get("tipo", "")) == "texto"
			and bool(campo_do_requisito.get("obrigatorio", true)) == false
			and String(campo_do_requisito.get("description", "")).length() >= 20,
		"o esquema declara requisito_vitoria como texto opcional e descrito",
		_j([String(campo_do_requisito.get("tipo", "")), str(campo_do_requisito.get("obrigatorio", true))]))
	var valores_do_requisito: Array[String] = []
	for bruto_valor: Variant in campo_do_requisito.get("enum", []):
		valores_do_requisito.append(String(bruto_valor))
	_ok(valores_do_requisito == ["dominante_com_todos"],
		"o esquema so aceita o requisito de influencia que o motor sabe cobrar",
		_j(valores_do_requisito))

	var fora_das_obras: Array[String] = []
	var ids_edificios: Array[String] = _ids(edificios)
	for item: Dictionary in edificios:
		if not item.has("requer_edificios"):
			continue
		var ident: String = String(item.get("id", ""))
		var bruto: Variant = item.get("requer_edificios", [])
		var pedidas: Array = bruto as Array if typeof(bruto) == TYPE_ARRAY else []
		if pedidas.is_empty():
			fora_das_obras.append(ident + "/vazio")
		for pedido_variante: Variant in pedidas:
			var pedido: String = String(pedido_variante)
			if pedido == ident or not ids_edificios.has(pedido):
				fora_das_obras.append("%s->%s" % [ident, pedido])
	_ok(fora_das_obras.is_empty(), "todo requer_edificios aponta para outro edificio do catalogo, sem auto-referencia", _j(fora_das_obras))

	var errados: Array[String] = []
	for ident_variante: Variant in REQUISITOS_ESPERADOS.keys():
		var ident: String = String(ident_variante)
		var item: Dictionary = _item_por_id(edificios, ident)
		if item.is_empty():
			errados.append(ident + "/ausente")
			continue
		var veio: String = String(item.get("requer_tecnologia", ""))
		if veio != String(REQUISITOS_ESPERADOS[ident]):
			errados.append("%s->%s" % [ident, veio])
	_ok(errados.is_empty(), "cada edificio nao antigo exige a tecnologia prevista, com o Banco em banca", _j(errados))

	var banca: Dictionary = _item_por_id(tecnologias, "banca")
	var requer_da_banca: Array = []
	if not banca.is_empty():
		var bruto: Variant = banca.get("requer", [])
		if typeof(bruto) == TYPE_ARRAY:
			requer_da_banca = bruto as Array
	var banco: Dictionary = _item_por_id(edificios, "banco")
	var requisito_do_banco: String = String(banco.get("requer_tecnologia", ""))
	_ok(requer_da_banca.has("comercio") and requisito_do_banco == "banca",
		"o Banco depende do comercio, porque banca exige comercio",
		"banca.requer=%s banco=%s" % [str(requer_da_banca), requisito_do_banco])

	var fora_do_desbloqueia: Array[String] = []
	for item: Dictionary in edificios:
		if not item.has("requer_tecnologia"):
			continue
		var ident: String = String(item.get("id", ""))
		var tech: String = String(item.get("requer_tecnologia", ""))
		if not _desbloqueia_da(tech).has(ident):
			fora_do_desbloqueia.append("%s/%s" % [ident, tech])
	_ok(fora_do_desbloqueia.is_empty(), "todo edificio com requisito esta no desbloqueia da tecnologia que declara", _j(fora_do_desbloqueia))


# ------------------------------------------------------------------ costa

# A segunda regra do modelo: unidade com precisa_costa só entra na cidade que tem água
# vizinha. A prova garante que toda naval tem o campo verdadeiro e nenhuma terrestre tem.
func _conferir_costa() -> void:
	var navais: int = 0
	var navais_sem: Array[String] = []
	var navais_falsos: Array[String] = []
	var terrestres_com: Array[String] = []
	for item: Dictionary in unidades:
		var ident: String = String(item.get("id", ""))
		if String(item.get("classe", "")) == "naval":
			navais += 1
			if not item.has("precisa_costa"):
				navais_sem.append(ident)
			elif typeof(item["precisa_costa"]) != TYPE_BOOL or not bool(item["precisa_costa"]):
				navais_falsos.append(ident)
		elif item.has("precisa_costa"):
			terrestres_com.append(ident)
	var problema: Array[String] = []
	problema.append_array(navais_sem)
	problema.append_array(navais_falsos)
	_ok(navais == 3 and problema.is_empty(),
		"toda unidade naval (3) tem precisa_costa verdadeiro",
		"navais=%d problema=%s" % [navais, _j(problema)])
	_ok(terrestres_com.is_empty(), "nenhuma unidade terrestre tem precisa_costa", _j(terrestres_com))


# ------------------------------------------------------------------ chave duplicada em json

# JSON com chave repetida é conteúdo inválido mesmo quando o leitor aceita e fica com a última.
# O conferidor é escrito aqui, sem biblioteca nova: varre o texto, guarda o que já viu em cada
# objeto e compara. Antes de valer para os dados, ele é provado em dois textos sintéticos, um
# com a repetição e outro com a mesma chave em objetos diferentes (que é legal).
func _conferir_chaves() -> void:
	var repetida: Array[String] = _chaves_duplicadas("{\"a\": 1, \"a\": 2}", "sintetico")
	_ok(repetida.size() == 1, "o conferidor acusa chave repetida num objeto", _j(repetida))
	var aceita: Array[String] = _chaves_duplicadas("{\"a\": {\"b\": 1, \"c\": [{\"d\": 2}, {\"d\": 3}]}, \"e\": \"x:y\"}", "sintetico")
	_ok(aceita.is_empty(), "o conferidor aceita a mesma chave em objetos distintos e dois pontos dentro de texto", _j(aceita))

	var arquivos: Array[String] = []
	_arquivos_json(CAMINHO_DATA_SIM, arquivos)
	arquivos.sort()
	var faltando: Array[String] = []
	for caminho: String in JSON_CONHECIDOS:
		if not arquivos.has(caminho):
			faltando.append(caminho.trim_prefix("res://"))
	var duplicadas: Array[String] = []
	for caminho: String in arquivos:
		duplicadas.append_array(_chaves_duplicadas(FileAccess.get_file_as_string(caminho), caminho.trim_prefix("res://")))
	_ok(faltando.is_empty() and arquivos.size() >= JSON_CONHECIDOS.size(),
		"o conferidor varre os cinco json conhecidos de data/sim",
		"varridos=%d faltando=%s" % [arquivos.size(), _j(faltando)])
	_ok(duplicadas.is_empty(), "nenhum json de data/sim tem chave duplicada em objeto", _j(duplicadas))


func _chaves_duplicadas(texto: String, rotulo: String) -> Array[String]:
	var achados: Array[String] = []
	var tipos: Array[String] = []
	var vistos: Array[Dictionary] = []
	var espera_chave: Array[bool] = []
	var i: int = 0
	var linha: int = 1
	while i < texto.length():
		var c: String = texto[i]
		if c == "\"":
			var j: int = i + 1
			var chave: String = ""
			while j < texto.length():
				var d: String = texto[j]
				if d == "\\":
					chave += texto.substr(j, 2)
					j += 2
					continue
				if d == "\"":
					break
				chave += d
				j += 1
			var e_chave: bool = not tipos.is_empty() \
				and tipos[tipos.size() - 1] == "objeto" \
				and espera_chave[espera_chave.size() - 1]
			if e_chave:
				var do_nivel: Dictionary = vistos[vistos.size() - 1]
				if do_nivel.has(chave):
					achados.append("%s:%d repete \"%s\" (antes na linha %d)" % [rotulo, linha, chave, int(do_nivel[chave])])
				else:
					do_nivel[chave] = linha
				espera_chave[espera_chave.size() - 1] = false
			i = j + 1
			continue
		match c:
			"{":
				tipos.append("objeto")
				vistos.append({})
				espera_chave.append(true)
			"[":
				tipos.append("lista")
				vistos.append({})
				espera_chave.append(false)
			"}", "]":
				if not tipos.is_empty():
					tipos.pop_back()
					vistos.pop_back()
					espera_chave.pop_back()
			",":
				if not tipos.is_empty():
					espera_chave[espera_chave.size() - 1] = tipos[tipos.size() - 1] == "objeto"
			":":
				if not tipos.is_empty():
					espera_chave[espera_chave.size() - 1] = false
			"\n":
				linha += 1
		i += 1
	return achados


func _arquivos_json(pasta: String, saida: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(pasta)
	if dir == null:
		return
	for nome: String in dir.get_files():
		if nome.ends_with(".json"):
			saida.append(pasta.path_join(nome))
	for nome: String in dir.get_directories():
		_arquivos_json(pasta.path_join(nome), saida)


# ------------------------------------------------------------------ esquema

func _regra_do_esquema(entidade: String, campo: String) -> Dictionary:
	var entidades: Dictionary = schema.get("entidades", {})
	var regra: Dictionary = entidades.get(entidade, {})
	var campos: Dictionary = regra.get("campos", {})
	return campos.get(campo, {})


# Os dois campos novos são opcionais, então o esquema precisa declará-los (senão o validador
# acusa campo desconhecido) e o tipo tem de existir. A prova também confere que a declaração
# não afrouxou campo que já era obrigatório.
func _conferir_esquema_novo() -> void:
	var edificio: Dictionary = _regra_do_esquema("edificio", "requer_tecnologia")
	_ok(not edificio.is_empty()
		and String(edificio.get("tipo", "")) == "texto"
		and not bool(edificio.get("obrigatorio", true))
		and String(edificio.get("description", "")).length() >= 20,
		"o esquema declara requer_tecnologia opcional de texto no edificio",
		"tipo=%s obrigatorio=%s" % [str(edificio.get("tipo", "")), str(edificio.get("obrigatorio", ""))])

	var requer_edificios: Dictionary = _regra_do_esquema("edificio", "requer_edificios")
	_ok(not requer_edificios.is_empty()
		and String(requer_edificios.get("tipo", "")) == "lista_texto"
		and not bool(requer_edificios.get("obrigatorio", true))
		and String(requer_edificios.get("ref", "")) == "edificio"
		and String(requer_edificios.get("description", "")).length() >= 20,
		"o esquema declara requer_edificios opcional de lista no edificio",
		"tipo=%s ref=%s" % [str(requer_edificios.get("tipo", "")), str(requer_edificios.get("ref", ""))])

	var unidade: Dictionary = _regra_do_esquema("unidade", "precisa_costa")
	_ok(not unidade.is_empty()
		and String(unidade.get("tipo", "")) == "logico"
		and not bool(unidade.get("obrigatorio", true))
		and String(unidade.get("description", "")).length() >= 20,
		"o esquema declara precisa_costa opcional logico na unidade",
		"tipo=%s obrigatorio=%s" % [str(unidade.get("tipo", "")), str(unidade.get("obrigatorio", ""))])

	var regra_do_custo: Dictionary = _regra_do_esquema("edificio", "custo")
	var peca_unica: Dictionary = _regra_do_esquema("edificio", "peca_unica")
	var faixas: Dictionary = regra_do_custo.get("faixas", {})
	var faixa_industrial: Array = faixas.get("industrial", [])
	var teto_de_peca: int = int(regra_do_custo.get("teto_peca_unica", 0))
	_ok(not peca_unica.is_empty()
		and String(peca_unica.get("tipo", "")) == "logico"
		and not bool(peca_unica.get("obrigatorio", true))
		and String(peca_unica.get("description", "")).length() >= 20
		and faixa_industrial.size() == 2
		and teto_de_peca > int(faixa_industrial[1]),
		"o esquema declara peca_unica opcional logica e um teto de custo maior que o da era industrial",
		"tipo=%s teto=%d industrial=%s" % [str(peca_unica.get("tipo", "")), teto_de_peca, str(faixa_industrial)])

	var tipos_brutos: Variant = schema.get("tipos_validos", [])
	var tipos: Array = []
	if typeof(tipos_brutos) == TYPE_ARRAY:
		tipos = tipos_brutos as Array
	var tipos_ok: bool = tipos.has("logico") and tipos.has("texto") and tipos.has("inteiro") \
		and tipos.has("lista_texto") and tipos.has("mapa_inteiro")
	var custo: Dictionary = _regra_do_esquema("edificio", "custo")
	var nome: Dictionary = _regra_do_esquema("edificio", "nome")
	var manutencao_unidade: Dictionary = _regra_do_esquema("unidade", "manutencao")
	_ok(tipos_ok
		and bool(custo.get("obrigatorio", false))
		and bool(nome.get("obrigatorio", false))
		and bool(manutencao_unidade.get("obrigatorio", false)),
		"o esquema nao afrouxou os campos obrigatorios de edificio e unidade",
		"tipos=%s" % str(tipos))


func _conferir_descricoes() -> void:
	# O feedback do amigo pediu explicação para a felicidade e para o que cada construção
	# entrega. A frase mora no catálogo, uma por edifício, e o painel da cidade a mostra na
	# dica do ponteiro: sem texto aqui, a linha do rendimento fica sem o porquê.
	var sem_texto := 0
	var fora_de_tamanho := 0
	var sem_ponto := 0
	var com_quebra := 0
	var erradas: Array[String] = []
	var vistas := {}
	for item: Dictionary in edificios:
		var id: String = String(item.get("id", ""))
		var texto: String = String(item.get("descricao", "")).strip_edges()
		if texto == "":
			sem_texto += 1
			continue
		if texto.length() < 20 or texto.length() > 140:
			fora_de_tamanho += 1
		if not texto.ends_with("."):
			sem_ponto += 1
		if texto.contains("\n") or texto.contains("\t"):
			com_quebra += 1
		if vistas.has(texto):
			erradas.append(id)
		vistas[texto] = id
		var baixo: String = texto.to_lower()
		var renda_bruta: Variant = item.get("rendimento", {})
		if renda_bruta is Dictionary and int((renda_bruta as Dictionary).get("felicidade", 0)) > 0 \
				and not baixo.contains("felicidade"):
			erradas.append(id)
		if int(item.get("defesa", 0)) > 0 and not baixo.contains("defesa"):
			erradas.append(id)
		if int(item.get("manutencao", 0)) > 0 and not baixo.contains("manutenção"):
			erradas.append(id)
	_ok(sem_texto == 0, "todo edificio do catalogo tem descricao, %d sem" % sem_texto)
	_ok(fora_de_tamanho == 0, "toda descricao tem entre 20 e 140 letras, %d fora" % fora_de_tamanho)
	_ok(sem_ponto == 0, "toda descricao fecha com ponto final, %d sem" % sem_ponto)
	_ok(com_quebra == 0, "nenhuma descricao tem quebra de linha, %d com" % com_quebra)
	_ok(erradas.is_empty(),
		"descricao unica e coerente com felicidade, defesa e manutencao: %s" % _j(erradas))


# ------------------------------------------------------------------ o que nasce liberado

# A regra é "ausência de requer_tecnologia significa liberado desde o início". Até o turno 52
# isso coincidia com a era antiga inteira; agora a era antiga tem quatro gateados e o conjunto
# de largada é uma lista fechada, para que apagar uma linha por engano acuse em vez de deixar
# o começo da partida sem construção ou com construção de graça.
func _conferir_inicio() -> void:
	var liberados: Array[String] = []
	for item: Dictionary in edificios:
		var ident: String = String(item.get("id", ""))
		# A Utopia não tem tecnologia e também não nasce liberada: o portão dela é a
		# influência, então ela fica fora das duas listas.
		if not item.has("requer_tecnologia") and not item.has("requisito_vitoria"):
			liberados.append(ident)
	liberados.sort()
	var esperados: Array[String] = EDIFICIOS_DE_LARGADA.duplicate()
	esperados.sort()
	var iguais: bool = liberados.size() == esperados.size()
	if iguais:
		for k: int in liberados.size():
			if liberados[k] != esperados[k]:
				iguais = false
				break
	_ok(iguais and liberados.size() > 0,
		"o conjunto de edificios liberados no inicio e exatamente o de largada, e nao esta vazio",
		"liberados=%s esperado=%s" % [_j(liberados), _j(esperados)])
