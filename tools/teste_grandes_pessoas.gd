extends SceneTree

# Prova do contrato das grandes pessoas: os tres tipos e o rodizio, o PGP por turno derivado do
# rendimento real de data/sim/edificios.json e de data/sim/maravilhas.json, o limiar de 60 e a dobra
# ate o teto de 5, o acumulo com excedente descartado, o bonus de consumo com as chaves fechadas, a
# unidade do tipo (vazia porque o dado nao tem grande pessoa) e o formato do proprio modulo.
# A prova negativa e de verdade: as mesmas funcoes estaticas que o jogo chama recebem o valor logo
# abaixo do limite, a chave fora do contrato e o tipo inexistente, e devolvem o corte, e nao uma copia
# da regra escrita aqui dentro.
# Nao abre janela, nao altera arquivo nenhum e imprime so ASCII.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_grandes_pessoas.gd

const GRANDES := preload("res://scripts/sim/grandes_pessoas.gd")
const DOURADA := preload("res://scripts/sim/dourada.gd")
const CAMINHO_DO_MODULO := "res://scripts/sim/grandes_pessoas.gd"
const CAMINHO_EDIFICIOS := "res://data/sim/edificios.json"
const CAMINHO_MARAVILHAS := "res://data/sim/maravilhas.json"
const CAMINHO_UNIDADES := "res://data/sim/unidades.json"
# O travessao entra por codigo para este arquivo nao carregar o caractere proibido.
const TRAVESSAO := "\u2014"
const TOTAL_ESPERADO := 61

var provas := 0
var falhas := 0
var edificios: Array = []
var maravilhas: Array = []
var unidades: Array = []


func _initialize() -> void:
	print("== teste das grandes pessoas ==")
	_carregar()
	_conferir_constantes()
	_conferir_edificios()
	_conferir_edificios_divergentes()
	_conferir_maravilhas()
	_conferir_pontos_do_turno()
	_conferir_acumular()
	_conferir_limiar()
	_conferir_rodizio()
	_conferir_unidade()
	_conferir_bonus()
	_conferir_textos()
	_conferir_general()
	_conferir_formato()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ carga e saida

func _carregar() -> void:
	edificios = _ler_lista(CAMINHO_EDIFICIOS)
	maravilhas = _ler_lista(CAMINHO_MARAVILHAS)
	unidades = _ler_lista(CAMINHO_UNIDADES)
	_ok(edificios.size() == 35 and maravilhas.size() == 6 and unidades.size() == 26, "abre edificios.json com 35 predios, maravilhas.json com 6 obras e unidades.json com 26 unidades", "edificios=%d maravilhas=%d unidades=%d" % [edificios.size(), maravilhas.size(), unidades.size()])


func _ler_lista(caminho: String) -> Array:
	if not FileAccess.file_exists(caminho):
		return []
	var bruto = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if typeof(bruto) != TYPE_ARRAY:
		return []
	var saida: Array = bruto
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
		print("GRANDES PESSOAS OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false


# O console desta suite e ASCII: mensagem de falha com texto do modulo passa por aqui antes de sair.
func _ascii(texto: String) -> String:
	var saida := ""
	for i in texto.length():
		saida += (texto[i] if texto.unicode_at(i) < 128 else "?")
	return saida


# A ficha crua do arquivo, para a prova medir o dado real em vez de uma copia da tabela.
func _ficha_do_arquivo(lista: Array, id: String) -> Dictionary:
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var ficha: Dictionary = bruto
		if String(ficha.get("id", "")) == id:
			return ficha
	return {}


# ------------------------------------------------------------------ constantes

func _conferir_constantes() -> void:
	var ordem_ok: bool = GRANDES.TIPOS.size() == 3 and GRANDES.TIPOS[0] == "cientista" and GRANDES.TIPOS[1] == "general" and GRANDES.TIPOS[2] == "artista"
	_ok(ordem_ok, "os tres tipos sao cientista, general e artista, nessa ordem", _ascii(str(GRANDES.TIPOS)))
	_ok(GRANDES.PONTOS_POR_CIDADE == 60, "a primeira grande pessoa do tipo na cidade custa 60 PGP", "veio %d" % GRANDES.PONTOS_POR_CIDADE)
	_ok(GRANDES.LIMITE_POR_TIPO == 5, "o teto e de 5 grandes pessoas do mesmo tipo por cidade", "veio %d" % GRANDES.LIMITE_POR_TIPO)
	var chaves_ok: bool = GRANDES.CHAVES_DE_PONTO.size() == 2 and GRANDES.CHAVES_DE_PONTO.has("cultura") and GRANDES.CHAVES_DE_PONTO.has("ciencia") and String(GRANDES.PONTO_DA_CHAVE.get("cultura", "")) == "artista" and String(GRANDES.PONTO_DA_CHAVE.get("ciencia", "")) == "cientista"
	_ok(chaves_ok, "so cultura e ciencia geram PGP, e o mapa manda cultura para artista e ciencia para cientista", "")
	var fechadas: bool = GRANDES.CHAVES_DO_BONUS.size() == 5 and GRANDES.CHAVES_DO_BONUS.has("tipo") and GRANDES.CHAVES_DO_BONUS.has("chave") and GRANDES.CHAVES_DO_BONUS.has("valor") and GRANDES.CHAVES_DO_BONUS.has("raio") and GRANDES.CHAVES_DO_BONUS.has("consome")
	_ok(fechadas, "o bonus de consumo tem as cinco chaves fechadas: tipo, chave, valor, raio e consome", _ascii(str(GRANDES.CHAVES_DO_BONUS)))


# ------------------------------------------------------------------ predios

func _conferir_edificios() -> void:
	# A coluna "PGP por turno" da tabela da nota 84, linha por linha, medida contra o dado real.
	var esperado := {
		"monumento": {"artista": 1, "cientista": 0},
		"templo": {"artista": 1, "cientista": 0},
		"teatro": {"artista": 1, "cientista": 0},
		"catedral": {"artista": 2, "cientista": 0},
		"imprensa": {"artista": 1, "cientista": 1},
		"escola_escribas": {"artista": 1, "cientista": 1},
		"biblioteca": {"artista": 0, "cientista": 1},
		"academia": {"artista": 0, "cientista": 1},
		"universidade": {"artista": 0, "cientista": 2},
		"observatorio": {"artista": 0, "cientista": 2},
		"laboratorio_orbital": {"artista": 0, "cientista": 2},
		"hospital": {"artista": 0, "cientista": 1},
		"porto_espacial": {"artista": 0, "cientista": 1},
	}
	var problemas: Array[String] = []
	for id_variante in esperado.keys():
		var id_do_esperado := String(id_variante)
		var ficha := _ficha_do_arquivo(edificios, id_do_esperado)
		if ficha.is_empty():
			problemas.append(id_do_esperado + " nao esta no arquivo")
			continue
		var pontos_da_tabela := GRANDES.pontos_da_ficha(ficha)
		var dela: Dictionary = esperado[id_do_esperado]
		if int(pontos_da_tabela.get("artista", -1)) != int(dela.get("artista", -2)) or int(pontos_da_tabela.get("cientista", -1)) != int(dela.get("cientista", -2)):
			problemas.append("%s veio %s" % [id_do_esperado, str(pontos_da_tabela)])
	_ok(problemas.is_empty() and esperado.size() == 13, "os 13 predios da tabela da nota rendem o PGP ja calculado nela", _ascii(" | ".join(PackedStringArray(problemas))))
	var tecnica := GRANDES.pontos_da_ficha(_ficha_do_arquivo(edificios, "escola_tecnica"))
	var laboratorio := GRANDES.pontos_da_ficha(_ficha_do_arquivo(edificios, "laboratorio"))
	var minimo_ok := int(tecnica.get("artista", -1)) == 1 and int(tecnica.get("cientista", -1)) == 2 and int(laboratorio.get("artista", -1)) == 1 and int(laboratorio.get("cientista", -1)) == 2
	_ok(minimo_ok, "escola_tecnica e laboratorio rendem 1 de artista pela regra do minimo 1, parcela que a tabela da nota omite", _ascii("tecnica=%s laboratorio=%s" % [str(tecnica), str(laboratorio)]))
	var zero_ok := true
	for id in ["celeiro", "muralha", "mercado", "granja"]:
		var pontos := GRANDES.pontos_da_ficha(_ficha_do_arquivo(edificios, String(id)))
		if int(pontos.get("artista", -1)) != 0 or int(pontos.get("cientista", -1)) != 0:
			zero_ok = false
	_ok(zero_ok, "predio sem cultura e sem ciencia nao gera PGP nenhum", "")
	var do_ouro := GRANDES.pontos_da_ficha({"id": "prova_do_ouro", "rendimento": {"ouro": 9, "ciencia": 0, "cultura": 0, "producao": 0, "felicidade": 0}})
	_ok(int(do_ouro.get("artista", -1)) == 0 and int(do_ouro.get("cientista", -1)) == 0, "ouro nao gera grande pessoa: a chave fica fora da conta", _ascii(str(do_ouro)))
	var do_negativo := GRANDES.pontos_da_ficha({"id": "prova_do_negativo", "rendimento": {"ouro": 0, "ciencia": -2, "cultura": -3, "producao": 0, "felicidade": 0}})
	_ok(int(do_negativo.get("artista", -1)) == 0 and int(do_negativo.get("cientista", -1)) == 0, "rendimento negativo nao vira PGP negativo nem aciona o minimo 1", _ascii(str(do_negativo)))
	var sem_renda := GRANDES.pontos_da_ficha({"id": "prova_sem_renda", "nome": "Sem renda"})
	_ok(int(sem_renda.get("artista", -1)) == 0 and int(sem_renda.get("cientista", -1)) == 0, "ficha sem o campo rendimento devolve zeros em vez de quebrar", _ascii(str(sem_renda)))


# A tabela da nota tem 15 linhas, e a regra escrita aplicada ao arquivo inteiro atinge 16 predios:
# utopia, peca unica de vitoria com cultura 2, nao aparece na tabela e rende 1 de artista. As duas
# divergencias de artista (escola_tecnica e laboratorio) ficam na prova do minimo, acima, e a utopia
# fica aqui, para a decisao nao sumir dentro de uma lista de erro.
func _conferir_edificios_divergentes() -> void:
	var com_pgp: Array[String] = []
	for bruto in edificios:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var ficha: Dictionary = bruto
		var pontos := GRANDES.pontos_da_ficha(ficha)
		if int(pontos.get("artista", 0)) + int(pontos.get("cientista", 0)) > 0:
			com_pgp.append(String(ficha.get("id", "")))
	var utopia := GRANDES.pontos_da_ficha(_ficha_do_arquivo(edificios, "utopia"))
	var utopia_ok := int(utopia.get("artista", -1)) == 1 and int(utopia.get("cientista", -1)) == 0
	_ok(com_pgp.size() == 16 and com_pgp.has("utopia") and utopia_ok, "a regra aplicada aos 35 predios atinge 16, e nao os 15 da tabela: utopia, peca unica com cultura 2, rende 1 de artista e a tabela a omite", _ascii(str(com_pgp)))
	_ok(not com_pgp.has("nave") and not com_pgp.has("arranha_ceu") and not com_pgp.has("domo"), "a conta nao vaza para predio sem cultura e sem ciencia, como a Nave, o Arranha-Ceu e o Domo", _ascii(str(com_pgp)))


# ------------------------------------------------------------------ maravilhas

func _conferir_maravilhas() -> void:
	var antikythera := GRANDES.pontos_da_ficha(_ficha_do_arquivo(maravilhas, "maquina_antikythera"))
	_ok(int(antikythera.get("cientista", -1)) == 1 and int(antikythera.get("artista", -1)) == 0, "a Maquina de Antikythera, ciencia 2, rende 1 de cientista", _ascii(str(antikythera)))
	var oxford := GRANDES.pontos_da_ficha(_ficha_do_arquivo(maravilhas, "universidade_oxford"))
	_ok(int(oxford.get("cientista", -1)) == 1, "a Universidade de Oxford, ciencia 2, rende 1 de cientista", _ascii(str(oxford)))
	var notre_dame := GRANDES.pontos_da_ficha(_ficha_do_arquivo(maravilhas, "catedral_notre_dame"))
	_ok(int(notre_dame.get("artista", -1)) == 1, "Notre Dame, cultura 2, rende 1 de artista", _ascii(str(notre_dame)))
	var sem_ciencia := true
	for id in ["grandes_piramides", "farol_alexandria"]:
		var pontos := GRANDES.pontos_da_ficha(_ficha_do_arquivo(maravilhas, String(id)))
		if int(pontos.get("artista", -1)) != 0 or int(pontos.get("cientista", -1)) != 0:
			sem_ciencia = false
	_ok(sem_ciencia, "maravilha sem cultura e sem ciencia, como as Piramides e o Farol, rende zero", "")
	var jardins := GRANDES.pontos_da_ficha(_ficha_do_arquivo(maravilhas, "jardins_suspensos"))
	_ok(int(jardins.get("artista", -1)) == 0 and int(jardins.get("cientista", -1)) == 0, "felicidade de maravilha nao gera grande pessoa: os Jardins Suspensos rendem zero", _ascii(str(jardins)))


# ------------------------------------------------------------------ PGP do turno

func _conferir_pontos_do_turno() -> void:
	var lista: Array = [
		_ficha_do_arquivo(edificios, "monumento"),
		_ficha_do_arquivo(edificios, "biblioteca"),
		_ficha_do_arquivo(maravilhas, "maquina_antikythera"),
	]
	_ok(GRANDES.pontos_do_turno(lista, []) == 3, "monumento, biblioteca e Antikythera somam 3 PGP no turno", "veio %d" % GRANDES.pontos_do_turno(lista, []))
	var por_tipo := GRANDES.pontos_do_turno_por_tipo(lista, [])
	var tipo_ok := int(por_tipo.get("artista", -1)) == 1 and int(por_tipo.get("cientista", -1)) == 2 and int(por_tipo.get("general", -1)) == 0
	_ok(tipo_ok, "a mesma cidade rende 1 de artista, 2 de cientista e 0 de general, porque general nao tem predio", _ascii(str(por_tipo)))
	var vazio := GRANDES.pontos_do_turno_por_tipo([], [])
	_ok(GRANDES.pontos_do_turno([], []) == 0 and int(vazio.get("artista", -1)) == 0 and int(vazio.get("cientista", -1)) == 0 and int(vazio.get("general", -1)) == 0, "cidade sem lista devolve zero e o dicionario por tipo todo zerado", _ascii(str(vazio)))
	var com_lixo: Array = [_ficha_do_arquivo(edificios, "monumento"), "texto solto", 7, null]
	_ok(GRANDES.pontos_do_turno(com_lixo, []) == 1, "item de lista que nao e dicionario e ignorado, e nao derruba a conta", "veio %d" % GRANDES.pontos_do_turno(com_lixo, []))
	var predio_e_obra: Array = [_ficha_do_arquivo(edificios, "monumento")]
	var obra: Array = [_ficha_do_arquivo(maravilhas, "catedral_notre_dame")]
	_ok(GRANDES.pontos_do_turno(predio_e_obra, obra) == 2, "predios e maravilhas entram na mesma soma, sem lista separada", "veio %d" % GRANDES.pontos_do_turno(predio_e_obra, obra))


# ------------------------------------------------------------------ acumular

func _conferir_acumular() -> void:
	var abaixo := GRANDES.acumular(0, 59)
	_ok(int(abaixo.get("pontos", -1)) == 59 and not bool(abaixo.get("nasceu", true)), "com 59 de 60 PGP a grande pessoa ainda nao nasce e o acumulado fica em 59", _ascii(str(abaixo)))
	var exato := GRANDES.acumular(0, 60)
	_ok(int(exato.get("pontos", -1)) == 0 and bool(exato.get("nasceu", false)), "chegando exato em 60 a grande pessoa nasce e o acumulado zera", _ascii(str(exato)))
	var passou := GRANDES.acumular(50, 10)
	_ok(bool(passou.get("nasceu", false)) and int(passou.get("pontos", -1)) == 0, "50 mais 10 tambem fecha 60 e nasce", _ascii(str(passou)))
	var quase := GRANDES.acumular(50, 9)
	_ok(not bool(quase.get("nasceu", true)) and int(quase.get("pontos", -1)) == 59, "50 mais 9 para em 59 e nao nasce", _ascii(str(quase)))
	var um_so := GRANDES.acumular(59, 1)
	_ok(bool(um_so.get("nasceu", false)) and int(um_so.get("pontos", -1)) == 0, "59 mais 1 e o ultimo ponto do limiar e nasce", _ascii(str(um_so)))
	var excedente := GRANDES.acumular(0, 61)
	_ok(bool(excedente.get("nasceu", false)) and int(excedente.get("pontos", -1)) == 0, "61 descarta o excedente em vez de guardar 1 para a proxima", _ascii(str(excedente)))
	var parado := GRANDES.acumular(0, 0)
	_ok(not bool(parado.get("nasceu", true)) and int(parado.get("pontos", -1)) == 0, "turno sem PGP nao nasce ninguem e o acumulado fica em zero", _ascii(str(parado)))
	var negativo := GRANDES.acumular(0, -5)
	_ok(not bool(negativo.get("nasceu", true)) and int(negativo.get("pontos", -1)) == 0, "PGP gerado negativo nao anda para tras e nao nasce", _ascii(str(negativo)))
	var primeiro := GRANDES.acumular(0, 30)
	var segundo := GRANDES.acumular(int(primeiro.get("pontos", -1)), 29)
	var terceiro := GRANDES.acumular(int(segundo.get("pontos", -1)), 1)
	_ok(int(primeiro.get("pontos", -1)) == 30 and int(segundo.get("pontos", -1)) == 59 and bool(terceiro.get("nasceu", false)), "tres turnos de 30, 29 e 1 acumulam 30, 59 e o nascimento no terceiro", "%d, %d" % [int(primeiro.get("pontos", -1)), int(segundo.get("pontos", -1))])
	var segunda_do_tipo := GRANDES.acumular_com_limiar(0, 119, 120)
	var segunda_exata := GRANDES.acumular_com_limiar(0, 120, 120)
	_ok(not bool(segunda_do_tipo.get("nasceu", true)) and bool(segunda_exata.get("nasceu", false)), "com limiar 120, 119 PGP nao nasce e 120 nasce: a segunda do tipo custa o dobro", "")


# ------------------------------------------------------------------ limiar

func _conferir_limiar() -> void:
	_ok(GRANDES.limiar(0) == 60, "a primeira do tipo na cidade custa 60 PGP", "veio %d" % GRANDES.limiar(0))
	var serie_ok := GRANDES.limiar(1) == 120 and GRANDES.limiar(2) == 240 and GRANDES.limiar(3) == 480 and GRANDES.limiar(4) == 960
	_ok(serie_ok, "as seguintes dobram: 120, 240, 480 e 960", "%d, %d, %d, %d" % [GRANDES.limiar(1), GRANDES.limiar(2), GRANDES.limiar(3), GRANDES.limiar(4)])
	_ok(GRANDES.limiar(5) == 960, "acima do teto de 5 o limiar nao dobra de novo e fica em 960", "veio %d" % GRANDES.limiar(5))
	_ok(GRANDES.limiar(-1) == 60, "numero negativo nao abaixa o limiar da primeira", "veio %d" % GRANDES.limiar(-1))


# ------------------------------------------------------------------ rodizio

func _conferir_rodizio() -> void:
	var tres_ok := GRANDES.tipo_da_vez(0) == "cientista" and GRANDES.tipo_da_vez(1) == "general" and GRANDES.tipo_da_vez(2) == "artista"
	_ok(tres_ok, "o rodizio comeca em cientista, general e artista", _ascii("%s, %s, %s" % [GRANDES.tipo_da_vez(0), GRANDES.tipo_da_vez(1), GRANDES.tipo_da_vez(2)]))
	_ok(GRANDES.tipo_da_vez(3) == "cientista" and GRANDES.tipo_da_vez(6) == "cientista", "a quarta e a setima voltam ao cientista, que e o rodizio de tres", "")
	_ok(GRANDES.tipo_da_vez(-1) == "artista", "sequencia negativa cai no ultimo tipo, sem indice negativo", "veio %s" % GRANDES.tipo_da_vez(-1))
	var sempre_valido := true
	for sequencia in 30:
		if not GRANDES.TIPOS.has(GRANDES.tipo_da_vez(sequencia)):
			sempre_valido = false
	_ok(sempre_valido, "em 30 nascimentos o tipo devolvido e sempre um dos tres, e nunca texto vazio", "")


# ------------------------------------------------------------------ unidade

func _conferir_unidade() -> void:
	var vazias_ok := true
	for tipo in GRANDES.TIPOS:
		if not GRANDES.unidade_do_tipo(String(tipo)).is_empty():
			vazias_ok = false
	_ok(vazias_ok, "os tres tipos devolvem string vazia: o dado nao tem unidade de grande pessoa", "")
	var nenhuma_no_dado := true
	for bruto in unidades:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var unidade: Dictionary = bruto
		if GRANDES.TIPOS.has(String(unidade.get("id", ""))):
			nenhuma_no_dado = false
	_ok(nenhuma_no_dado, "nenhuma das 26 unidades de unidades.json tem id de grande pessoa, entao vazio e o dado e nao esquecimento", "")
	_ok(GRANDES.unidade_do_tipo("profeta").is_empty(), "tipo que nao existe devolve vazio, sem inventar unidade", "")


# ------------------------------------------------------------------ bonus de consumo

func _conferir_bonus() -> void:
	var cientista := GRANDES.bonus_do_consumo("cientista")
	var cientista_ok := String(cientista.get("tipo", "")) == "pesquisa" and String(cientista.get("chave", "")) == "ciencia" and int(cientista.get("valor", -1)) == 6 and int(cientista.get("raio", -1)) == 0 and bool(cientista.get("consome", false))
	_ok(cientista_ok, "o cientista consome e entrega a pesquisa de 6 turnos de ciencia", _ascii(str(cientista)))
	var artista := GRANDES.bonus_do_consumo("artista")
	var artista_ok := String(artista.get("tipo", "")) == "era_dourada" and int(artista.get("valor", -1)) == DOURADA.TURNOS and DOURADA.TURNOS == 10 and bool(artista.get("consome", false))
	_ok(artista_ok, "o artista consome e entrega a era dourada de 10 turnos, o mesmo numero de dourada.gd", _ascii(str(artista)))
	var general := GRANDES.bonus_do_consumo("general")
	var general_ok := String(general.get("tipo", "")) == "aura" and String(general.get("chave", "")) == "forca" and int(general.get("valor", -1)) == 15 and int(general.get("raio", -1)) == 2 and not bool(general.get("consome", true))
	_ok(general_ok, "o general nao e consumido e entrega a aura de 15 por cento num raio de 2", _ascii(str(general)))
	var fechado := true
	for tipo in GRANDES.TIPOS:
		var bonus := GRANDES.bonus_do_consumo(String(tipo))
		if bonus.size() != GRANDES.CHAVES_DO_BONUS.size():
			fechado = false
		for chave in GRANDES.CHAVES_DO_BONUS:
			if not bonus.has(String(chave)):
				fechado = false
	_ok(fechado, "os tres bonus saem com as cinco chaves fechadas e nenhuma a mais", "")
	_ok(GRANDES.bonus_do_consumo("profeta").is_empty(), "tipo inexistente devolve dicionario vazio, e nao um bonus default", "")


# ------------------------------------------------------------------ texto

func _conferir_textos() -> void:
	_ok(GRANDES.texto_do_nascimento("cientista") == "Nasceu um grande cientista", "o texto do nascimento do cientista esta em portugues", _ascii(GRANDES.texto_do_nascimento("cientista")))
	_ok(GRANDES.texto_do_nascimento("general") == "Nasceu um grande general", "o texto do nascimento do general esta em portugues", _ascii(GRANDES.texto_do_nascimento("general")))
	_ok(GRANDES.texto_do_nascimento("artista") == "Nasceu um grande artista", "o texto do nascimento do artista esta em portugues", _ascii(GRANDES.texto_do_nascimento("artista")))
	_ok(GRANDES.texto_do_nascimento("profeta").is_empty(), "tipo inexistente nao ganha texto de nascimento", "")
	var distintos := true
	var vistos: Array[String] = []
	for tipo in GRANDES.TIPOS:
		var texto := GRANDES.texto_do_nascimento(String(tipo))
		if texto.is_empty() or texto.contains(TRAVESSAO) or vistos.has(texto):
			distintos = false
		vistos.append(texto)
	_ok(distintos and vistos.size() == 3, "os tres textos sao distintos, nao vazios e sem travessao", "")


# ------------------------------------------------------------------ general

func _conferir_general() -> void:
	var ok := GRANDES.pontos_do_general(4) == 4 and GRANDES.pontos_do_general(0) == 0 and GRANDES.pontos_do_general(-3) == 0
	_ok(ok, "o general rende 1 PGP por XP de combate e XP negativo nao desconta", "%d, %d, %d" % [GRANDES.pontos_do_general(4), GRANDES.pontos_do_general(0), GRANDES.pontos_do_general(-3)])


# ------------------------------------------------------------------ formato

func _conferir_formato() -> void:
	var arquivo := FileAccess.open(CAMINHO_DO_MODULO, FileAccess.READ)
	var sem_bom := false
	var inicio := PackedByteArray()
	if arquivo != null:
		inicio = arquivo.get_buffer(3)
		arquivo.close()
	var texto := FileAccess.get_file_as_string(CAMINHO_DO_MODULO)
	if inicio.size() < 3:
		sem_bom = not texto.is_empty()
	else:
		sem_bom = not (inicio[0] == 0xEF and inicio[1] == 0xBB and inicio[2] == 0xBF)
	_ok(sem_bom, "o modulo e UTF-8 sem BOM", "")
	_ok(not texto.contains("\r"), "o modulo usa fim de linha LF, sem CR", "")
	var estrutura_ok := texto.begins_with("extends RefCounted") and texto.contains("static func ") and not texto.contains("class_name")
	_ok(estrutura_ok, "o modulo e RefCounted estatico, sem class_name e sem no", "")
	_ok(not texto.contains(TRAVESSAO), "o modulo nao carrega travessao em comentario nem em texto", "")
	var tem_tab := false
	for linha in texto.split("\n"):
		if String(linha).begins_with("\t"):
			tem_tab = true
	_ok(tem_tab, "o modulo usa TAB na indentacao", "")
