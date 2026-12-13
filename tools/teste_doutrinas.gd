extends SceneTree
# Prova do contrato de doutrinas.gd: as dezesseis doutrinas em oito eras, a era certa para escolher, as
# sete maximas, a soma nas chaves fechadas com o teto de 30 por cento de verdade e o texto do painel.
# Modulo puro: nao sobe partida, nao abre janela, nao altera arquivo nenhum e imprime so ASCII.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_doutrinas.gd

const DOUTRINAS := preload("res://scripts/sim/doutrinas.gd")
const CAMINHO_TECNOLOGIAS := "res://data/sim/tecnologias.json"

# O travessao entra por codigo para este arquivo nao carregar o caractere proibido.
const TRAVESSAO := "\u2014"

# As sete eras de escolha mais a antiga, que e a era de abertura: o total das dezesseis cobre as oito.
const ERAS_CRONOLOGICAS: Array[String] = [
	"antiga", "classica", "medieval", "renascentista",
	"industrial", "moderna", "contemporanea", "futuro",
]

# Total esperado de provas: o N e um contrato, nao um acidente da maquina. Uma prova que aborta antes
# de contar nao soma em provas nem em falhas, entao so o total entrega o aborto.
const TOTAL_ESPERADO := 46

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste das doutrinas por era ==")
	_conferir_listas()
	_conferir_tabela()
	_conferir_escolha()
	_conferir_soma()
	_conferir_textos()
	print("")
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ saida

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
		print("DOUTRINAS OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false


# O console desta suite e ASCII. A tabela e o motivo do bloqueio carregam acento de proposito, entao o
# motivo de falha passa por aqui antes de sair.
func _ascii(texto: String) -> String:
	var saida := ""
	for i in texto.length():
		saida += (texto[i] if texto.unicode_at(i) < 128 else "?")
	return saida


func _j(achados: Array) -> String:
	var textos: Array[String] = []
	for achado in achados:
		textos.append(str(achado))
	return " | ".join(PackedStringArray(textos))


# ------------------------------------------------------------------ conferencias

func _conferir_listas() -> void:
	var eras: Array[String] = DOUTRINAS.ERAS
	var do_dado := _eras_do_dado()
	_ok(eras.size() == 8 and _mesma_lista(eras, do_dado), "ERAS tem as oito eras, na ordem cronologica e com o vocabulario de data/sim/tecnologias.json", _ascii(_j(do_dado)))
	var ids: Array[String] = DOUTRINAS.IDS
	_ok(ids.size() == 16, "IDS tem as dezesseis doutrinas", "size=%d" % ids.size())
	_ok(_sem_repeticoes(ids), "IDS nao repete id", _ascii(str(ids)))
	_ok(DOUTRINAS.TABELA.size() == 16, "a tabela tem dezesseis linhas, uma por doutrina", "size=%d" % DOUTRINAS.TABELA.size())
	_ok(_ids_batem_com_tabela(ids), "todo id de IDS existe na tabela e toda linha da tabela esta em IDS", _ascii(_j(_ids_fora_da_tabela(ids))))
	_ok(_ids_em_ascii_minusculo(ids), "os dezesseis ids sao ASCII minusculo com sublinhado, como o resto do dado do projeto", _ascii(str(ids)))
	var problemas: Array[String] = []
	for bruto in eras:
		var era := String(bruto)
		if DOUTRINAS.da_era(era).size() != DOUTRINAS.POR_ERA:
			problemas.append("%s=%d" % [era, DOUTRINAS.da_era(era).size()])
	_ok(problemas.is_empty(), "cada uma das oito eras tem duas doutrinas", _ascii(_j(problemas)))


func _conferir_tabela() -> void:
	var problemas: Array[String] = []
	var com_travessao: Array[String] = []
	for bruto in DOUTRINAS.IDS:
		var id := String(bruto)
		var f := DOUTRINAS.ficha(id)
		if f.is_empty():
			problemas.append(id + ": ficha vazia")
			continue
		if String(f.get("id", "")) != id:
			problemas.append(id + ": id")
		if String(f.get("nome", "")).is_empty():
			problemas.append(id + ": nome")
		if not DOUTRINAS.ERAS.has(String(f.get("era", ""))):
			problemas.append(id + ": era")
		if String(f.get("efeito", "")).is_empty():
			problemas.append(id + ": efeito")
		if typeof(f.get("chaves", null)) != TYPE_DICTIONARY:
			problemas.append(id + ": chaves")
		if String(f.get("nome", "")).contains(TRAVESSAO) or String(f.get("efeito", "")).contains(TRAVESSAO):
			com_travessao.append(id)
	_ok(problemas.is_empty(), "toda ficha tem id, nome, era da lista, efeito em prosa e chaves em dicionario", _ascii(_j(problemas)))
	_ok(com_travessao.is_empty(), "nenhum nome nem efeito carrega travessao, como manda a regra da casa", _ascii(_j(com_travessao)))
	var fora: Array[String] = []
	for bruto in DOUTRINAS.IDS:
		var f := DOUTRINAS.ficha(String(bruto))
		var chaves: Dictionary = f.get("chaves", {})
		for chave_variante in chaves.keys():
			if not DOUTRINAS.CHAVES.has(String(chave_variante)):
				fora.append("%s/%s" % [bruto, str(chave_variante)])
	_ok(fora.is_empty(), "nenhuma ficha usa chave fora do vocabulario fechado de dezoito chaves", _ascii(_j(fora)))
	_ok(DOUTRINAS.ficha("nao_existe").is_empty(), "ficha de id que nao existe e dicionario vazio", _ascii(str(DOUTRINAS.ficha("nao_existe"))))
	var lida := DOUTRINAS.ficha("legado_da_rede")
	var chaves_lidas: Dictionary = lida.get("chaves", {})
	chaves_lidas["ciencia_pct"] = 999
	var relida := DOUTRINAS.ficha("legado_da_rede")
	var chaves_relidas: Dictionary = relida.get("chaves", {})
	_ok(int(chaves_relidas.get("ciencia_pct", 0)) == 10, "mutar a ficha devolvida nao risca a tabela do modulo", "ciencia_pct=%d" % int(chaves_relidas.get("ciencia_pct", 0)))
	var montada: Array[String] = []
	for bruto in DOUTRINAS.ERAS:
		for id in DOUTRINAS.da_era(String(bruto)):
			montada.append(id)
	_ok(_mesma_lista(montada, DOUTRINAS.IDS), "IDS e a concatenacao das eras em ordem: duas doutrinas por era, na era da posicao", _ascii(str(montada)))
	_ok(DOUTRINAS.MAXIMAS == 7 and DOUTRINAS.TETO_DE_EFEITO == 30, "as constantes da nota batem: sete maximas e teto de 30 por cento", "maximas=%d teto=%d" % [DOUTRINAS.MAXIMAS, DOUTRINAS.TETO_DE_EFEITO])


func _conferir_escolha() -> void:
	_ok(DOUTRINAS.bloqueio("legado_da_academia", "renascentista", []).is_empty() and DOUTRINAS.pode_escolher("legado_da_academia", "renascentista", []), "doutrina da era atual pode ser escolhida", _ascii(DOUTRINAS.bloqueio("legado_da_academia", "renascentista", [])))
	_ok(DOUTRINAS.bloqueio("culto_da_pedra", "classica", []) == "exige a era Antiga", "doutrina da era antiga nao abre na classica e o motivo nomeia a era", _ascii(DOUTRINAS.bloqueio("culto_da_pedra", "classica", [])))
	_ok(DOUTRINAS.bloqueio("legado_orbital", "classica", []) == "exige a era Futuro", "doutrina do futuro nao abre adiantada", _ascii(DOUTRINAS.bloqueio("legado_orbital", "classica", [])))
	_ok(not DOUTRINAS.pode_escolher("legado_orbital", "classica", []), "pode_escolher diz nao para a era errada", "")
	_ok(DOUTRINAS.bloqueio("legado_da_rede", "contemporanea", ["legado_da_rede"]) == "ja escolhida", "doutrina ja escolhida acusa repetida", _ascii(DOUTRINAS.bloqueio("legado_da_rede", "contemporanea", ["legado_da_rede"])))
	_ok(not DOUTRINAS.pode_escolher("legado_da_rede", "contemporanea", ["legado_da_rede"]), "pode_escolher diz nao para a repetida", "")
	var sete: Array[String] = [
		"culto_da_pedra", "legado_do_forum", "legado_da_guilda", "legado_da_academia",
		"legado_da_forja", "legado_da_radio", "legado_do_reator",
	]
	_ok(DOUTRINAS.bloqueio("legado_da_rede", "contemporanea", sete) == "as sete ja foram escolhidas", "com sete doutrinas escolhidas a oitava e barrada pelo teto de escolhas", _ascii(DOUTRINAS.bloqueio("legado_da_rede", "contemporanea", sete)))
	_ok(not DOUTRINAS.pode_escolher("legado_da_rede", "contemporanea", sete), "pode_escolher diz nao com as sete escolhidas", "")
	var seis: Array[String] = [
		"culto_da_pedra", "legado_do_forum", "legado_da_guilda",
		"legado_da_academia", "legado_da_forja", "legado_da_radio",
	]
	_ok(DOUTRINAS.bloqueio("legado_do_reator", "contemporanea", seis).is_empty(), "com seis escolhidas a setima ainda pode, e o teto nao antecipa", _ascii(DOUTRINAS.bloqueio("legado_do_reator", "contemporanea", seis)))
	_ok(DOUTRINAS.bloqueio("nao_existe", "classica", []) == "doutrina que nao existe", "id que nao existe acusa doutrina inexistente", _ascii(DOUTRINAS.bloqueio("nao_existe", "classica", [])))
	_ok(not DOUTRINAS.pode_escolher("nao_existe", "classica", []), "pode_escolher diz nao para id que nao existe", "")
	_ok(DOUTRINAS.da_era("nao_existe").is_empty(), "era que nao existe devolve lista vazia", _ascii(str(DOUTRINAS.da_era("nao_existe"))))
	_ok(DOUTRINAS.nome_da_era("classica") == "Clássica" and DOUTRINAS.nome_da_era("era_nova") == "Era Nova", "nome de era sai acentuado e era nova cai em capitalizado", _ascii(DOUTRINAS.nome_da_era("classica") + "/" + DOUTRINAS.nome_da_era("era_nova")))
	_ok(DOUTRINAS.nome("legado_da_rede") == "Legado da Rede" and DOUTRINAS.era_de("legado_da_rede") == "contemporanea" and DOUTRINAS.era_de("nao_existe") == "", "nome e era saem da tabela e id que nao existe devolve vazio", _ascii(DOUTRINAS.nome("legado_da_rede") + "/" + DOUTRINAS.era_de("legado_da_rede")))
	_ok(DOUTRINAS.quantas_escolhidas(["legado_da_rede", "legado_da_rede", "nao_existe"]) == 1, "a contagem das escolhidas nao conta a mesma doutrina duas vezes nem id invalido", "escolhidas=%d" % DOUTRINAS.quantas_escolhidas(["legado_da_rede", "legado_da_rede", "nao_existe"]))


func _conferir_soma() -> void:
	var zero := _zeros()
	_ok(_mesmo_efeito(DOUTRINAS.soma_dos_efeitos([]), zero), "escolhida vazia soma zero em todas as chaves fechadas", _ascii(str(DOUTRINAS.soma_dos_efeitos([]))))
	var duas := _zeros()
	duas["ciencia_pct"] = 10
	duas["movimento_naval"] = 1
	duas["movimento_embarcado"] = 1
	_ok(_mesmo_efeito(DOUTRINAS.soma_dos_efeitos(["legado_da_academia", "legado_do_estaleiro"]), duas), "duas doutrinas somam ciencia 10, movimento naval 1 e movimento embarcado 1", _ascii(str(DOUTRINAS.soma_dos_efeitos(["legado_da_academia", "legado_do_estaleiro"]))))
	var tres := _zeros()
	tres["ciencia_pct"] = 30
	tres["felicidade_na_capital"] = 1
	_ok(_mesmo_efeito(DOUTRINAS.soma_dos_efeitos(["legado_da_academia", "legado_da_rede", "legado_orbital"]), tres), "tres doutrinas chegam ao teto exato de 30 por cento de ciencia e o teto nao corta o que esta dentro", _ascii(str(DOUTRINAS.soma_dos_efeitos(["legado_da_academia", "legado_da_rede", "legado_orbital"]))))
	var quatro := _zeros()
	quatro["ciencia_pct"] = 30
	_ok(_mesmo_efeito(DOUTRINAS.soma_dos_efeitos(["legado_da_rede", "legado_da_rede", "legado_da_rede", "legado_da_rede"]), quatro), "teto de verdade: quatro doutrinas de ciencia 10 somariam 40 e saem 30", _ascii(str(DOUTRINAS.soma_dos_efeitos(["legado_da_rede", "legado_da_rede", "legado_da_rede", "legado_da_rede"]))))
	var producao := _zeros()
	producao["producao_pct"] = 30
	_ok(_mesmo_efeito(DOUTRINAS.soma_dos_efeitos(["legado_da_forja", "legado_da_forja", "legado_da_forja", "legado_da_forja"]), producao), "o teto pega qualquer chave de porcentagem: producao 40 sai 30", _ascii(str(DOUTRINAS.soma_dos_efeitos(["legado_da_forja", "legado_da_forja", "legado_da_forja", "legado_da_forja"]))))
	var ouro_plano := _zeros()
	ouro_plano["ouro_por_cidade"] = 8
	_ok(_mesmo_efeito(DOUTRINAS.soma_dos_efeitos(["legado_da_fusao", "legado_da_fusao", "legado_da_fusao", "legado_da_fusao"]), ouro_plano), "chave plana nao tem teto: quatro doutrinas de ouro 2 por cidade somam 8", _ascii(str(DOUTRINAS.soma_dos_efeitos(["legado_da_fusao", "legado_da_fusao", "legado_da_fusao", "legado_da_fusao"]))))
	var vinte := _zeros()
	vinte["ciencia_pct"] = 20
	_ok(_mesmo_efeito(DOUTRINAS.soma_dos_efeitos(["legado_da_rede", "legado_da_rede"]), vinte), "soma que fica abaixo do teto sai inteira: 10 com 10 dao 20", _ascii(str(DOUTRINAS.soma_dos_efeitos(["legado_da_rede", "legado_da_rede"]))))
	_ok(_mesmo_efeito(DOUTRINAS.soma_dos_efeitos(["nao_existe"]), zero), "id que nao existe e ignorado na soma", _ascii(str(DOUTRINAS.soma_dos_efeitos(["nao_existe"]))))
	var soma := DOUTRINAS.soma_dos_efeitos(["legado_do_reator", "legado_da_rede"])
	var fechada := true
	for bruto in DOUTRINAS.CHAVES:
		if not soma.has(String(bruto)):
			fechada = false
	_ok(fechada and soma.size() == DOUTRINAS.CHAVES.size(), "o dicionario somado traz as dezoito chaves fechadas, nem uma a mais", _ascii(str(soma.keys())))


func _conferir_textos() -> void:
	_ok(DOUTRINAS.texto_do_efeito([]) == "", "sem doutrina, o texto do painel e vazio", _ascii(DOUTRINAS.texto_do_efeito([])))
	_ok(DOUTRINAS.texto_do_efeito(["legado_da_academia"]) == "+10% de ciência", "percentual positivo sai com sinal de mais e acentuado", _ascii(DOUTRINAS.texto_do_efeito(["legado_da_academia"])))
	_ok(DOUTRINAS.texto_do_efeito(["legado_do_estaleiro"]) == "+1 de movimento naval, +1 de movimento embarcado", "duas chaves planas saem na ordem fechada, separadas por virgula", _ascii(DOUTRINAS.texto_do_efeito(["legado_do_estaleiro"])))
	_ok(DOUTRINAS.texto_do_efeito(["legado_do_reator"]) == "+10% de produção, +1 de felicidade em cada cidade", "a mesma doutrina com percentual e plano mostra os dois", _ascii(DOUTRINAS.texto_do_efeito(["legado_do_reator"])))
	_ok(DOUTRINAS.texto_do_efeito(["legado_da_rede", "legado_da_rede", "legado_da_rede", "legado_da_rede"]) == "+30% de ciência", "o texto mostra a soma ja com o teto, e nao 40", _ascii(DOUTRINAS.texto_do_efeito(["legado_da_rede", "legado_da_rede", "legado_da_rede", "legado_da_rede"])))
	_ok(DOUTRINAS.texto_do_efeito(["legado_da_fusao", "legado_da_fusao", "legado_da_fusao", "legado_da_fusao"]) == "+8 de ouro em cada cidade", "chave plana sai sem teto, com o valor somado", _ascii(DOUTRINAS.texto_do_efeito(["legado_da_fusao", "legado_da_fusao", "legado_da_fusao", "legado_da_fusao"])))
	_ok(DOUTRINAS.texto_do_efeito(["nao_existe"]) == "", "id que nao existe nao inventa texto", _ascii(DOUTRINAS.texto_do_efeito(["nao_existe"])))
	_ok(DOUTRINAS.texto_do_efeito(["legado_da_academia", "legado_da_rede"]) == "+20% de ciência", "duas doutrinas na mesma chave saem somadas no texto", _ascii(DOUTRINAS.texto_do_efeito(["legado_da_academia", "legado_da_rede"])))


# ------------------------------------------------------------------ apoio

func _zeros() -> Dictionary:
	var saida := {}
	for bruto in DOUTRINAS.CHAVES:
		saida[String(bruto)] = 0
	return saida


func _mesmo_efeito(a: Dictionary, b: Dictionary) -> bool:
	for bruto in DOUTRINAS.CHAVES:
		if int(a.get(String(bruto), 0)) != int(b.get(String(bruto), 0)):
			return false
	return true


# As eras na ordem em que data/sim/tecnologias.json as apresenta: e o vocabulario que a nota manda usar.
func _eras_do_dado() -> Array[String]:
	var saida: Array[String] = []
	if not FileAccess.file_exists(CAMINHO_TECNOLOGIAS):
		return saida
	var bruto := FileAccess.get_file_as_string(CAMINHO_TECNOLOGIAS)
	var lista = JSON.parse_string(bruto)
	if typeof(lista) != TYPE_ARRAY:
		return saida
	for item_variante in lista:
		if typeof(item_variante) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variante
		var era := String(item.get("era", "")).strip_edges()
		if era.is_empty() or saida.has(era):
			continue
		saida.append(era)
	return saida


func _mesma_lista(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if str(a[i]) != str(b[i]):
			return false
	return true


func _sem_repeticoes(ids: Array[String]) -> bool:
	var vistas := {}
	for bruto in ids:
		var id := String(bruto)
		if vistas.has(id):
			return false
		vistas[id] = true
	return true


func _ids_em_ascii_minusculo(ids: Array[String]) -> bool:
	for bruto in ids:
		var id := String(bruto)
		if id.is_empty():
			return false
		for i in id.length():
			var codigo := id.unicode_at(i)
			var letra := codigo >= 97 and codigo <= 122
			var sublinhado := codigo == 95
			if not (letra or sublinhado):
				return false
	return true


func _ids_fora_da_tabela(ids: Array[String]) -> Array[String]:
	var problemas: Array[String] = []
	for bruto in ids:
		if not DOUTRINAS.TABELA.has(String(bruto)):
			problemas.append(String(bruto))
	for chave in DOUTRINAS.TABELA.keys():
		if not ids.has(String(chave)):
			problemas.append("sobra: " + String(chave))
	return problemas


func _ids_batem_com_tabela(ids: Array[String]) -> bool:
	return _ids_fora_da_tabela(ids).is_empty()
