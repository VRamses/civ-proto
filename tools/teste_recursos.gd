extends SceneTree
# Prova da camada de recurso: tabela, vocabulário, sorteio determinístico, regras de onde nasce,
# rendimento por casa e felicidade do luxo.
# Roda sem tela: Godot --headless --path . --script tools/teste_recursos.gd --quit

const RECURSOS := preload("res://scripts/sim/recursos.gd")
const MAPA := preload("res://scripts/sim/mapa.gd")
const TERRITORIO := preload("res://scripts/sim/territorio.gd")

const SEMENTE := 20261212
const LARGURA := 34
const ALTURA := 24
const SEMENTE_DO_OUTRO := 20261211
const LARGURA_DO_OUTRO := 44
const ALTURA_DO_OUTRO := 30

# As cinco chaves da casa, na ordem de territorio.gd. A felicidade do luxo não entra na casa.
const CHAVES := ["comida", "producao", "ouro", "ciencia", "cultura"]

# Tabela esperada, escrita de novo aqui de propósito: se data/sim/recursos.json mudar sem esta
# tabela mudar, a prova vermelha é o aviso. comida/producao/ouro/ciencia/cultura e felicidade.
const ESPERADO := [
	{"id": "trigo", "tipo": "bonus", "terreno": "planície", "raridade": "comum",
		"comida": 1, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0, "felicidade": 0},
	{"id": "pedra", "tipo": "bonus", "terreno": "colina", "raridade": "comum",
		"comida": 0, "producao": 1, "ouro": 0, "ciencia": 0, "cultura": 0, "felicidade": 0},
	{"id": "peixe", "tipo": "bonus", "terreno": "água", "raridade": "comum",
		"comida": 1, "producao": 0, "ouro": 1, "ciencia": 0, "cultura": 0, "felicidade": 0},
	{"id": "veio_de_ouro", "tipo": "luxo", "terreno": "colina", "raridade": "incomum",
		"comida": 0, "producao": 0, "ouro": 1, "ciencia": 0, "cultura": 0, "felicidade": 1},
	{"id": "prata", "tipo": "luxo", "terreno": "colina", "raridade": "incomum",
		"comida": 0, "producao": 0, "ouro": 2, "ciencia": 0, "cultura": 0, "felicidade": 1},
	{"id": "gemas", "tipo": "luxo", "terreno": "floresta", "raridade": "incomum",
		"comida": 0, "producao": 0, "ouro": 1, "ciencia": 0, "cultura": 1, "felicidade": 1},
	{"id": "ferro", "tipo": "estrategico", "terreno": "colina", "raridade": "raro",
		"comida": 0, "producao": 1, "ouro": 0, "ciencia": 0, "cultura": 0, "felicidade": 0},
	{"id": "cavalos", "tipo": "estrategico", "terreno": "campo", "raridade": "raro",
		"comida": 0, "producao": 1, "ouro": 0, "ciencia": 0, "cultura": 0, "felicidade": 0},
	{"id": "carvao", "tipo": "estrategico", "terreno": "colina", "raridade": "raro",
		"comida": 0, "producao": 2, "ouro": 0, "ciencia": 0, "cultura": 0, "felicidade": 0},
	{"id": "especiarias", "tipo": "luxo", "terreno": "floresta", "raridade": "incomum",
		"comida": 1, "producao": 0, "ouro": 1, "ciencia": 0, "cultura": 0, "felicidade": 1},
	{"id": "marfim", "tipo": "luxo", "terreno": "campo", "raridade": "incomum",
		"comida": 0, "producao": 0, "ouro": 1, "ciencia": 0, "cultura": 0, "felicidade": 1},
	{"id": "petroleo", "tipo": "estrategico", "terreno": "planície", "raridade": "raro",
		"comida": 0, "producao": 1, "ouro": 1, "ciencia": 0, "cultura": 0, "felicidade": 0},
]

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
const TOTAL_ESPERADO := 215

var falhas := 0
var provas := 0
var catalogo: Dictionary = {}
var mapa
var mapa_do_outro


func _initialize() -> void:
	print("== teste dos recursos ==")
	catalogo = RECURSOS.carregar()
	mapa = MAPA.new()
	mapa.gerar(SEMENTE, LARGURA, ALTURA)
	mapa_do_outro = MAPA.new()
	mapa_do_outro.gerar(SEMENTE_DO_OUTRO, LARGURA_DO_OUTRO, ALTURA_DO_OUTRO)
	_conferir_contrato()
	_conferir_tabela()
	_conferir_vocabulario()
	_conferir_contagem()
	_conferir_colocacao()
	_conferir_determinismo()
	_conferir_rendimento()
	_conferir_pureza()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DOS RECURSOS: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DOS RECURSOS FALHOU")
		quit(1)
	else:
		print("TESTE DOS RECURSOS OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


# ------------------------------------------------------------------ 1: contrato

func _conferir_contrato() -> void:
	var script: GDScript = RECURSOS
	var nomes: Array = []
	for metodo: Dictionary in script.get_script_method_list():
		nomes.append(String(metodo["name"]))
	for esperado: String in [
		"carregar", "carregar_de", "ids", "tem", "nome", "tipo", "terreno", "raridade",
		"eh_luxo", "rendimento", "felicidade", "da_casa", "quantos", "colocar",
	]:
		_ok(nomes.has(esperado), "o modulo expoe a funcao " + esperado)
	_ok(String(script.get_global_name()).is_empty(), "o modulo nao registra class_name")
	_ok(RECURSOS.CHAVES.size() == 5, "CHAVES tem as cinco chaves da casa")
	_ok(String(RECURSOS.CHAVES[0]) == "comida", "a primeira chave e comida, a ordem de territorio")
	_ok(RECURSOS.TIPOS.size() == 3, "TIPOS tem bonus, luxo e estrategico")
	_ok(RECURSOS.RARIDADES.size() == 3, "RARIDADES tem comum, incomum e raro")
	_ok(String(RECURSOS.TERRENO_SEM_RECURSO) == "montanha",
		"nenhum recurso nasce em montanha, a casa que nao se trabalha")
	var iguais := RECURSOS.TERRENOS.size() == MAPA.TIPOS.size()
	if iguais:
		for posicao in range(MAPA.TIPOS.size()):
			if String(RECURSOS.TERRENOS[posicao]) != String(MAPA.TIPOS[posicao]):
				iguais = false
	_ok(iguais, "os seis terrenos do modulo sao os tipos de mapa.gd, na mesma ordem")


# ------------------------------------------------------------------ 2: tabela

func _conferir_tabela() -> void:
	_ok(catalogo.size() == ESPERADO.size(),
		"a tabela carrega os %d recursos, veio %d" % [ESPERADO.size(), catalogo.size()])
	var lista: Array = RECURSOS.ids(catalogo)
	_ok(lista.size() == catalogo.size(), "ids devolve uma chave por recurso")
	for ficha_variante in ESPERADO:
		var ficha: Dictionary = ficha_variante
		var recurso_id := String(ficha.id)
		_ok(RECURSOS.tem(catalogo, recurso_id), "a tabela tem o recurso " + recurso_id)
		_ok(String(RECURSOS.tipo(catalogo, recurso_id)) == String(ficha.tipo),
			"o tipo de %s e %s" % [recurso_id, String(ficha.tipo)])
		_ok(String(RECURSOS.terreno(catalogo, recurso_id)) == String(ficha.terreno),
			"o terreno de %s e %s" % [recurso_id, String(ficha.terreno)])
		_ok(String(RECURSOS.raridade(catalogo, recurso_id)) == String(ficha.raridade),
			"a raridade de %s e %s" % [recurso_id, String(ficha.raridade)])
		_ok(not String(RECURSOS.nome(catalogo, recurso_id)).is_empty(),
			"o recurso %s tem nome para o painel" % recurso_id)
		var renda: Dictionary = RECURSOS.rendimento(catalogo, recurso_id)
		var certo := true
		for chave: String in CHAVES:
			if int(renda.get(chave, -1)) != int(ficha.get(chave, -2)):
				certo = false
		_ok(certo, "o rendimento de %s bate com a tabela da prova" % recurso_id)
		_ok(RECURSOS.felicidade(catalogo, recurso_id) == int(ficha.felicidade),
			"a felicidade de %s e %d" % [recurso_id, int(ficha.felicidade)])
		_ok(_soma(renda) > 0 or int(ficha.felicidade) > 0,
			"o recurso %s nao e enfeite: rende casa ou felicidade" % recurso_id)


# ------------------------------------------------------------------ 3: vocabulário

func _conferir_vocabulario() -> void:
	var luxos := 0
	var por_terreno := {}
	for recurso_id: String in RECURSOS.ids(catalogo):
		var tipo := RECURSOS.tipo(catalogo, recurso_id)
		var terreno := RECURSOS.terreno(catalogo, recurso_id)
		_ok(RECURSOS.TIPOS.has(tipo), "o tipo de %s esta no vocabulario fechado" % recurso_id)
		_ok(RECURSOS.TERRENOS.has(terreno), "o terreno de %s esta nos seis tipos do mapa" % recurso_id)
		_ok(RECURSOS.RARIDADES.has(RECURSOS.raridade(catalogo, recurso_id)),
			"a raridade de %s esta no vocabulario fechado" % recurso_id)
		if RECURSOS.eh_luxo(catalogo, recurso_id):
			luxos += 1
		por_terreno[terreno] = int(por_terreno.get(terreno, 0)) + 1
	_ok(luxos == 5, "sao cinco luxos na tabela, veio %d" % luxos)
	_ok(not por_terreno.has(RECURSOS.TERRENO_SEM_RECURSO),
		"nenhum recurso da tabela aponta para montanha")
	_ok(int(por_terreno.get("colina", 0)) == 5, "cinco recursos nascem em colina")
	_ok(int(por_terreno.get("floresta", 0)) == 2, "dois recursos nascem em floresta")
	_ok(int(por_terreno.get("campo", 0)) == 2, "dois recursos nascem em campo")
	_ok(int(por_terreno.get("planície", 0)) == 2, "dois recursos nascem em planicie")
	_ok(int(por_terreno.get("água", 0)) == 1, "um recurso nasce em agua")
	var da_colina: Array = RECURSOS.da_casa(catalogo, "colina")
	_ok(da_colina.size() == 5, "da_casa(colina) devolve os cinco da colina, veio %d" % da_colina.size())
	_ok(RECURSOS.da_casa(catalogo, RECURSOS.TERRENO_SEM_RECURSO).is_empty(),
		"da_casa(montanha) e vazio: nada nasce onde nao se trabalha")
	_ok(RECURSOS.da_casa(catalogo, "vazio").is_empty(), "terreno desconhecido nao devolve recurso")
	_ok(RECURSOS.rendimento(catalogo, "nao_existe").size() == 5, "id desconhecido devolve as cinco chaves")
	_ok(_soma(RECURSOS.rendimento(catalogo, "nao_existe")) == 0, "id desconhecido rende zero")
	_ok(RECURSOS.felicidade(catalogo, "nao_existe") == 0, "id desconhecido nao da felicidade")
	_ok(not RECURSOS.tem(catalogo, "nao_existe"), "tem() nega id fora da tabela")
	_ok(RECURSOS.carregar_de("res://data/sim/nao_existe.json").is_empty(),
		"carregar_de caminho inexistente devolve vazio")
	_ok(RECURSOS.carregar_de("").is_empty(), "carregar_de caminho vazio devolve vazio")


# ------------------------------------------------------------------ 4: contagem

func _conferir_contagem() -> void:
	var total := LARGURA * ALTURA
	_ok(RECURSOS.quantos(catalogo, "trigo", total) == 10,
		"recurso comum ocupa 10 casas de 816, veio %d" % RECURSOS.quantos(catalogo, "trigo", total))
	_ok(RECURSOS.quantos(catalogo, "prata", total) == 7,
		"recurso incomum ocupa 7 casas de 816, veio %d" % RECURSOS.quantos(catalogo, "prata", total))
	_ok(RECURSOS.quantos(catalogo, "ferro", total) == 4,
		"recurso raro ocupa 4 casas de 816, veio %d" % RECURSOS.quantos(catalogo, "ferro", total))
	_ok(RECURSOS.quantos(catalogo, "trigo", 10) >= 1,
		"mapa pequeno ainda ganha uma copia de cada recurso")
	_ok(RECURSOS.quantos(catalogo, "nao_existe", total) == 0, "raridade desconhecida nao coloca nada")
	var soma_dos_alvos := 0
	for recurso_id: String in RECURSOS.ids(catalogo):
		soma_dos_alvos += RECURSOS.quantos(catalogo, recurso_id, total)
	_ok(soma_dos_alvos == 81, "os doze recursos somam 81 casas de 816, veio %d" % soma_dos_alvos)


# ------------------------------------------------------------------ 5: colocação

func _conferir_colocacao() -> void:
	var quantos: int = mapa.recursos_colocados()
	_ok(quantos > 0, "o mapa ganhou recurso, veio %d casas" % quantos)
	_ok(quantos == mapa.recursos.size(), "recursos_colocados conta o mapa inteiro")
	_ok(quantos <= 81, "o mapa nao passa do alvo da tabela, veio %d" % quantos)
	var fora_do_terreno := 0
	var em_montanha := 0
	var sem_ficha := 0
	var por_recurso := {}
	for casa_variante in mapa.recursos.keys():
		var casa: Vector2i = casa_variante
		var recurso_id := String(mapa.recursos[casa])
		if not catalogo.has(recurso_id):
			sem_ficha += 1
			continue
		if String(mapa.tipo(casa)) != RECURSOS.terreno(catalogo, recurso_id):
			fora_do_terreno += 1
		if String(mapa.tipo(casa)) == RECURSOS.TERRENO_SEM_RECURSO:
			em_montanha += 1
		por_recurso[recurso_id] = int(por_recurso.get(recurso_id, 0)) + 1
	_ok(sem_ficha == 0, "toda casa colocada tem ficha na tabela, faltaram %d" % sem_ficha)
	_ok(fora_do_terreno == 0, "todo recurso nasceu no terreno da ficha, erradas %d" % fora_do_terreno)
	_ok(em_montanha == 0, "nenhum recurso nasceu em montanha, erradas %d" % em_montanha)
	var todos_aparecem := true
	var algum_acima_do_alvo := ""
	for recurso_id: String in RECURSOS.ids(catalogo):
		var quantas := int(por_recurso.get(recurso_id, 0))
		if quantas <= 0:
			todos_aparecem = false
		if quantas > RECURSOS.quantos(catalogo, recurso_id, LARGURA * ALTURA):
			algum_acima_do_alvo = recurso_id
	_ok(todos_aparecem, "todo recurso da tabela apareceu no mapa desta semente")
	_ok(algum_acima_do_alvo.is_empty(),
		"nenhum recurso passou do proprio alvo, passou " + algum_acima_do_alvo)
	var vizinhos_iguais := 0
	for casa_variante in mapa.recursos.keys():
		var casa: Vector2i = casa_variante
		var recurso_id := String(mapa.recursos[casa])
		for vizinho_variante in mapa.vizinhos(casa):
			var vizinho: Vector2i = vizinho_variante
			if vizinho.y < casa.y or (vizinho.y == casa.y and vizinho.x < casa.x):
				continue
			if String(mapa.recursos.get(vizinho, "")) == recurso_id:
				vizinhos_iguais += 1
	_ok(vizinhos_iguais == 0, "duas copias do mesmo recurso nunca sao vizinhas, pares %d" % vizinhos_iguais)
	var outro_quantos: int = mapa_do_outro.recursos_colocados()
	_ok(outro_quantos > 0, "o mapa 44x30 tambem ganhou recurso, veio %d" % outro_quantos)
	var certo_no_outro := true
	for casa_variante in mapa_do_outro.recursos.keys():
		var casa: Vector2i = casa_variante
		var recurso_id := String(mapa_do_outro.recursos[casa])
		if String(mapa_do_outro.tipo(casa)) != RECURSOS.terreno(catalogo, recurso_id):
			certo_no_outro = false
	_ok(certo_no_outro, "no mapa 44x30 todo recurso esta no terreno da ficha")
	_ok(RECURSOS.colocar({}, mapa).is_empty(), "tabela vazia nao coloca nada")
	_ok(RECURSOS.colocar(catalogo, null).is_empty(), "mapa nulo nao coloca nada")


# ------------------------------------------------------------------ 6: determinismo

func _conferir_determinismo() -> void:
	var primeira: String = mapa.assinatura_dos_recursos()
	var segunda: String = mapa.assinatura_dos_recursos()
	_ok(primeira == segunda, "a assinatura da camada nao muda entre duas leituras")
	var repetido = MAPA.new()
	repetido.gerar(SEMENTE, LARGURA, ALTURA)
	_ok(repetido.assinatura_dos_recursos() == primeira,
		"a mesma semente gera a mesma camada de recurso em outro mapa")
	var outro = MAPA.new()
	outro.gerar(SEMENTE + 1, LARGURA, ALTURA)
	_ok(outro.assinatura_dos_recursos() != primeira, "semente diferente gera camada diferente")
	_ok(primeira.begins_with("recursos:%d:%dx%d" % [SEMENTE, LARGURA, ALTURA]),
		"a assinatura comeca pela semente e pelo tamanho")
	var mapa_novo = MAPA.new()
	mapa_novo.gerar(SEMENTE, LARGURA, ALTURA)
	var camada_um: String = mapa_novo.assinatura_dos_recursos()
	mapa_novo.gerar(SEMENTE + 7, LARGURA, ALTURA)
	var camada_dois: String = mapa_novo.assinatura_dos_recursos()
	_ok(camada_dois != camada_um, "gerar de novo com outra semente troca a camada")
	mapa_novo.gerar(SEMENTE, LARGURA, ALTURA)
	_ok(mapa_novo.assinatura_dos_recursos() == camada_um,
		"voltar para a semente antiga devolve a mesma camada no mapa reaproveitado")


# ------------------------------------------------------------------ 7: rendimento e acesso

func _conferir_rendimento() -> void:
	var com_recurso: Vector2i = _primeira_casa_com_recurso(mapa)
	_ok(com_recurso != Vector2i(-1, -1), "existe ao menos uma casa com recurso para conferir")
	if com_recurso == Vector2i(-1, -1):
		return
	var recurso_id: String = mapa.recurso(com_recurso)
	_ok(not recurso_id.is_empty(), "recurso() devolve o id da casa")
	_ok(mapa.tem_recurso(com_recurso), "tem_recurso confirma a casa ocupada")
	_ok(mapa.nome_do_recurso(com_recurso) == RECURSOS.nome(catalogo, recurso_id),
		"nome_do_recurso segue a tabela")
	_ok(_mesmo(mapa.rendimento_do_recurso(com_recurso), RECURSOS.rendimento(catalogo, recurso_id)),
		"rendimento_do_recurso segue a tabela")
	var limpa: Vector2i = _primeira_casa_sem_recurso(mapa)
	_ok(limpa != Vector2i(-1, -1), "existe ao menos uma casa limpa para conferir")
	if limpa != Vector2i(-1, -1):
		_ok(mapa.recurso(limpa).is_empty(), "casa limpa devolve id vazio")
		_ok(not mapa.tem_recurso(limpa), "tem_recurso nega a casa limpa")
		_ok(mapa.nome_do_recurso(limpa).is_empty(), "casa limpa nao tem nome de recurso")
		_ok(_soma(mapa.rendimento_do_recurso(limpa)) == 0, "casa limpa rende zero de recurso")
	# O que a casa rende de verdade é terreno mais recurso, e a soma tem de bater com a conta
	# que o jogo faz: comida do trigo em planície é 3, produção da colina com pedra é 4.
	var casa_do_trigo: Vector2i = _casa_do_recurso(mapa, "trigo")
	if casa_do_trigo != Vector2i(-1, -1):
		var base: Dictionary = TERRITORIO.rendimento_do_tile(String(mapa.tipo(casa_do_trigo)))
		var extra: Dictionary = mapa.rendimento_do_recurso(casa_do_trigo)
		_ok(int(base.get("comida", 0)) + int(extra.get("comida", 0)) == 3,
			"planicie com trigo rende 3 de comida")
	var casa_da_pedra: Vector2i = _casa_do_recurso(mapa, "pedra")
	if casa_da_pedra != Vector2i(-1, -1):
		var base_pedra: Dictionary = TERRITORIO.rendimento_do_tile(String(mapa.tipo(casa_da_pedra)))
		var extra_pedra: Dictionary = mapa.rendimento_do_recurso(casa_da_pedra)
		_ok(int(base_pedra.get("producao", 0)) + int(extra_pedra.get("producao", 0)) == 4,
			"colina com pedra rende 4 de producao")
	var casa_do_ouro: Vector2i = _casa_do_recurso(mapa, "veio_de_ouro")
	if casa_do_ouro != Vector2i(-1, -1):
		_ok(RECURSOS.felicidade(catalogo, String(mapa.recurso(casa_do_ouro))) == 1,
			"a casa do ouro da um de felicidade para a cidade")
	_ok(RECURSOS.felicidade(catalogo, "ferro") == 0, "estrategico nao da felicidade")
	_ok(RECURSOS.felicidade(catalogo, "trigo") == 0, "bonus nao da felicidade")


# ------------------------------------------------------------------ 8: pureza

func _conferir_pureza() -> void:
	var antes: String = mapa.assinatura()
	mapa.recursos_colocados()
	mapa.recurso(Vector2i(0, 0))
	mapa.rendimento_do_recurso(Vector2i(0, 0))
	_ok(mapa.assinatura() == antes, "ler a camada de recurso nao muda o terreno")
	var renda: Dictionary = mapa.rendimento_do_recurso(_primeira_casa_com_recurso(mapa))
	renda.clear()
	var relida: Dictionary = mapa.rendimento_do_recurso(_primeira_casa_com_recurso(mapa))
	var soma := _soma(relida)
	var original := 0
	var com_recurso: Vector2i = _primeira_casa_com_recurso(mapa)
	if com_recurso != Vector2i(-1, -1):
		original = _soma(RECURSOS.rendimento(catalogo, String(mapa.recurso(com_recurso))))
	_ok(soma == original, "zerar o dicionario devolvido nao apaga a tabela interna")
	var catalogo_um: Dictionary = RECURSOS.carregar()
	var catalogo_dois: Dictionary = RECURSOS.carregar()
	_ok(_mesmo(catalogo_um, catalogo_dois), "carregar() devolve a mesma tabela nas duas chamadas")
	var lista_um: Array = RECURSOS.ids(catalogo_um)
	var lista_dois: Array = RECURSOS.ids(catalogo_dois)
	_ok(_mesmo(lista_um, lista_dois), "a ordem dos ids nao muda entre carregamentos")


# ------------------------------------------------------------------ auxiliares

func _soma(rend: Dictionary) -> int:
	var total := 0
	for chave: String in CHAVES:
		total += int(rend.get(chave, 0))
	return total


func _primeira_casa_com_recurso(alvo) -> Vector2i:
	for linha in range(int(alvo.altura)):
		for coluna in range(int(alvo.largura)):
			var casa := Vector2i(coluna, linha)
			if alvo.tem_recurso(casa):
				return casa
	return Vector2i(-1, -1)


func _primeira_casa_sem_recurso(alvo) -> Vector2i:
	for linha in range(int(alvo.altura)):
		for coluna in range(int(alvo.largura)):
			var casa := Vector2i(coluna, linha)
			if not alvo.tem_recurso(casa):
				return casa
	return Vector2i(-1, -1)


func _casa_do_recurso(alvo, recurso_id: String) -> Vector2i:
	for casa_variante in alvo.recursos.keys():
		var casa: Vector2i = casa_variante
		if String(alvo.recursos[casa]) == recurso_id:
			return casa
	return Vector2i(-1, -1)


func _mesmo(a, b) -> bool:
	if typeof(a) != typeof(b):
		return false
	if a is Dictionary:
		if a.size() != b.size():
			return false
		for chave in a.keys():
			if not b.has(chave):
				return false
			if not _mesmo(a[chave], b[chave]):
				return false
		return true
	if a is Array:
		if a.size() != b.size():
			return false
		for posicao in range(a.size()):
			if not _mesmo(a[posicao], b[posicao]):
				return false
		return true
	return a == b
