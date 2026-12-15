extends SceneTree
# Prova da camada 1: rendimento por terreno, raio de casas, melhor conjunto, rendimento
# da cidade, custos de compra e de cultura, e pureza do módulo.
# Roda sem tela: Godot --headless --path . --script tools/teste_territorio.gd --quit

const TERRITORIO := preload("res://scripts/sim/territorio.gd")
const MAPA := preload("res://scripts/sim/mapa.gd")
const SEMENTE := 20261202
const LARGURA := 34
const ALTURA := 24
const CHAVES := ["comida", "producao", "ouro", "ciencia", "cultura"]
const ZERO := {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0}
# Tabela esperada, a mesma documentada no topo de territorio.gd. O rótulo é ASCII para a
# saída do console não levar acento; o tipo é o nome real que o mapa devolve.
const TABELA := [
	{"rotulo": "agua", "tipo": "água", "comida": 1, "producao": 0, "ouro": 1, "ciencia": 0, "cultura": 0},
	{"rotulo": "planicie", "tipo": "planície", "comida": 2, "producao": 1, "ouro": 0, "ciencia": 0, "cultura": 0},
	{"rotulo": "campo", "tipo": "campo", "comida": 1, "producao": 2, "ouro": 0, "ciencia": 0, "cultura": 0},
	{"rotulo": "floresta", "tipo": "floresta", "comida": 0, "producao": 2, "ouro": 0, "ciencia": 0, "cultura": 1},
	{"rotulo": "colina", "tipo": "colina", "comida": 0, "producao": 3, "ouro": 0, "ciencia": 0, "cultura": 0},
	{"rotulo": "montanha", "tipo": "montanha", "comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0},
]

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 87

var falhas := 0
var provas := 0
var mapa


# Mapa falso só de leitura, para provar a escolha das casas de maior valor com tipos
# conhecidos. Não substitui o mapa real nos testes de integração.
class MapaFalso extends RefCounted:
	var tipos := {}

	func existe(p: Vector2i) -> bool:
		return tipos.has(p)

	func tipo(p: Vector2i) -> String:
		return String(tipos.get(p, ""))


func _initialize() -> void:
	print("== teste do territorio ==")
	mapa = MAPA.new()
	mapa.gerar(SEMENTE, LARGURA, ALTURA)
	_conferir_contrato()
	_conferir_rendimento_terrenos()
	_conferir_raio()
	_conferir_validos()
	_conferir_melhor_conjunto()
	_conferir_melhor_conjunto_mapa_falso()
	_conferir_rendimento_cidade()
	_conferir_casas_trabalhadas()
	_conferir_custos()
	_conferir_pureza()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DO TERRITORIO: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DO TERRITORIO FALHOU")
		quit(1)
	else:
		print("TESTE DO TERRITORIO OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


# Comparação fundo a fundo, tolerante a número: 1 e 1.0 contam como iguais.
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
	return a == b


func _soma(rend: Dictionary) -> int:
	var total := 0
	for chave: String in CHAVES:
		total += int(rend.get(chave, 0))
	return total


func _tipo_da_casa(p: Vector2i) -> String:
	var tipo: String = String(mapa.tipo(p))
	return tipo


func _renda_da_casa(p: Vector2i) -> Dictionary:
	return TERRITORIO.rendimento_do_tile(_tipo_da_casa(p))


# Mesmo desempate do módulo, escrito de novo aqui para o teste não depender dele.
func _valor_maior(a: Dictionary, b: Dictionary) -> bool:
	for chave: String in CHAVES:
		var valor_a := int(a.get(chave, 0))
		var valor_b := int(b.get(chave, 0))
		if valor_a != valor_b:
			return valor_a > valor_b
	return false


# ------------------------------------------------------------------ 1: contrato

func _conferir_contrato() -> void:
	# Nome de função é lei: o módulo tem de expor as oito do contrato.
	var script: GDScript = TERRITORIO
	var nomes: Array = []
	for metodo: Dictionary in script.get_script_method_list():
		nomes.append(String(metodo["name"]))
	for esperado: String in [
		"rendimento_do_tile", "tiles_do_raio", "tiles_validos", "melhor_conjunto",
		"rendimento_da_cidade", "casas_trabalhadas",
		"custo_de_compra_de_tile", "custo_de_expansao_de_cultura",
	]:
		_ok(nomes.has(esperado), "o modulo expoe a funcao " + esperado)

	_ok(int(TERRITORIO.RAIO_INICIAL) == 1, "RAIO_INICIAL vale 1, veio %d" % int(TERRITORIO.RAIO_INICIAL))
	_ok(int(TERRITORIO.RAIO_MAXIMO) == 3, "RAIO_MAXIMO vale 3, veio %d" % int(TERRITORIO.RAIO_MAXIMO))
	_ok(String(script.get_global_name()).is_empty(), "o modulo nao registra class_name")


# ------------------------------------------------------------------ 2: rendimento por terreno

func _conferir_rendimento_terrenos() -> void:
	for caso_bruto in TABELA:
		var caso: Dictionary = caso_bruto
		var tipo := String(caso["tipo"])
		var rotulo := String(caso["rotulo"])
		var esperado := {
			"comida": int(caso["comida"]),
			"producao": int(caso["producao"]),
			"ouro": int(caso["ouro"]),
			"ciencia": int(caso["ciencia"]),
			"cultura": int(caso["cultura"]),
		}
		var rend: Dictionary = TERRITORIO.rendimento_do_tile(tipo)
		_ok(_mesmo(rend, esperado), "rendimento de %s bate com a tabela, veio %s" % [rotulo, str(rend)])
		var tipos_ok := true
		for chave: String in CHAVES:
			if not rend.has(chave) or typeof(rend[chave]) != TYPE_INT:
				tipos_ok = false
		_ok(tipos_ok, "as cinco chaves de %s existem e sao int" % rotulo)

	# Tipo desconhecido, vazio e com caixa diferente devolvem tudo zero.
	_ok(_mesmo(TERRITORIO.rendimento_do_tile("pantano"), ZERO), "tipo desconhecido devolve tudo zero")
	_ok(_mesmo(TERRITORIO.rendimento_do_tile(""), ZERO), "tipo vazio devolve tudo zero")
	_ok(_mesmo(TERRITORIO.rendimento_do_tile("Água"), ZERO), "tipo com caixa diferente devolve tudo zero")

	# Ordem das chaves igual à documentada, para quem lê o dicionário ver a mesma sequência.
	_ok(_mesmo(TERRITORIO.rendimento_do_tile("campo").keys(), CHAVES),
		"as chaves saem na ordem comida, producao, ouro, ciencia, cultura")

	# Mexer no dicionário devolvido não pode contaminar a próxima chamada.
	var mexido: Dictionary = TERRITORIO.rendimento_do_tile("campo")
	mexido["comida"] = 99
	var limpo: Dictionary = TERRITORIO.rendimento_do_tile("campo")
	_ok(int(limpo.get("comida", -1)) == 1,
		"mexer no dicionario devolvido nao contamina a proxima chamada, veio %d" % int(limpo.get("comida", -1)))


# ------------------------------------------------------------------ 3: raio hexagonal

func _conferir_raio() -> void:
	var centro := Vector2i(17, 12)
	for raio: int in [1, 2, 3]:
		var esperado := 1 + 3 * raio * (raio + 1)
		var casas: Array = TERRITORIO.tiles_do_raio(centro, raio)
		_ok(casas.size() == esperado, "raio %d devolve %d casas, veio %d" % [raio, esperado, casas.size()])

	# Ordem determinística: y crescente e, na mesma linha, x crescente.
	var ordem_ok := true
	var ultimo := Vector2i(-9999, -9999)
	for casa_bruta in TERRITORIO.tiles_do_raio(centro, 3):
		var casa: Vector2i = casa_bruta
		if casa.y < ultimo.y or (casa.y == ultimo.y and casa.x <= ultimo.x):
			ordem_ok = false
		ultimo = casa
	_ok(ordem_ok, "a ordem do raio 3 e y crescente e depois x crescente")

	# Duas chamadas iguais devolvem a mesma lista.
	_ok(_mesmo(TERRITORIO.tiles_do_raio(centro, 2), TERRITORIO.tiles_do_raio(centro, 2)),
		"tiles_do_raio devolve a mesma lista duas vezes seguidas")

	var casas_2: Array = TERRITORIO.tiles_do_raio(centro, 2)
	_ok(casas_2.has(centro), "o centro esta dentro do raio 2")
	_ok(not TERRITORIO.tiles_do_raio(centro, 0).has(Vector2i(centro.x + 1, centro.y)),
		"o raio 0 devolve so o centro")

	# Fora do mapa o raio continua sendo o mesmo conjunto: a função não consulta mapa.
	var longe := Vector2i(100, 100)
	_ok((TERRITORIO.tiles_do_raio(longe, 3) as Array).size() == 37,
		"raio 3 fora do mapa ainda devolve 37 casas")


# ------------------------------------------------------------------ 4: filtro do mapa

func _conferir_validos() -> void:
	var centro := Vector2i(17, 12)
	for raio: int in [2, 3]:
		var validas: Array = TERRITORIO.tiles_validos(mapa, centro, raio)
		var todas: Array = TERRITORIO.tiles_do_raio(centro, raio)
		_ok(validas.size() == todas.size(),
			"raio %d no centro do mapa valida todas as %d casas, veio %d" % [raio, todas.size(), validas.size()])

	# Ordem preservada: a lista filtrada é a do raio menos as casas que o mapa não tem.
	var no_canto := Vector2i(0, 0)
	var do_raio: Array = TERRITORIO.tiles_do_raio(no_canto, 1)
	var filtradas: Array = TERRITORIO.tiles_validos(mapa, no_canto, 1)
	var esperadas := [
		Vector2i(0, 0), Vector2i(1, 0),
		Vector2i(0, 1),
	]
	_ok(_mesmo(filtradas, esperadas),
		"no canto 0,0 o raio 1 valida 3 casas na ordem do raio, veio %s" % str(filtradas))
	_ok(do_raio.size() == 7, "o raio 1 do canto continua com 7 casas no papel, veio %d" % do_raio.size())

	_ok((TERRITORIO.tiles_validos(mapa, Vector2i(100, 100), 2) as Array).is_empty(),
		"centro fora do mapa nao valida casa nenhuma")


# ------------------------------------------------------------------ 5: melhor conjunto no mapa real

func _conferir_melhor_conjunto() -> void:
	var centro := Vector2i(17, 12)
	var quantos := 4
	var escolhidas: Array = TERRITORIO.melhor_conjunto(mapa, centro, 2, quantos)
	_ok(escolhidas.size() == quantos, "melhor_conjunto devolve %d casas, veio %d" % [quantos, escolhidas.size()])

	var vistas := {}
	var sem_repetir := true
	for casa_bruta in escolhidas:
		var casa: Vector2i = casa_bruta
		if vistas.has(casa):
			sem_repetir = false
		vistas[casa] = true
	_ok(sem_repetir, "melhor_conjunto nao repete casa")

	var validas: Array = TERRITORIO.tiles_validos(mapa, centro, 2)
	var todas_validas := true
	for casa_bruta in escolhidas:
		if not validas.has(casa_bruta):
			todas_validas = false
	_ok(todas_validas, "todas as casas escolhidas existem no mapa")

	# Nenhuma casa de fora pode valer mais que uma escolhida.
	var maior_fora := false
	for fora_bruta in validas:
		var fora: Vector2i = fora_bruta
		if vistas.has(fora):
			continue
		for dentro_bruta in escolhidas:
			var dentro: Vector2i = dentro_bruta
			if _valor_maior(_renda_da_casa(fora), _renda_da_casa(dentro)):
				maior_fora = true
	_ok(not maior_fora, "nenhuma casa deixada de fora vale mais que uma escolhida")

	_ok(_mesmo(escolhidas, TERRITORIO.melhor_conjunto(mapa, centro, 2, quantos)),
		"melhor_conjunto devolve a mesma lista duas vezes seguidas")

	# quantos maior que o disponível devolve todas as válidas, sem erro.
	_ok((TERRITORIO.melhor_conjunto(mapa, Vector2i(0, 0), 1, 10) as Array).size() == 3,
		"quantos 10 no canto devolve as 3 casas validas")
	_ok((TERRITORIO.melhor_conjunto(mapa, centro, 2, 0) as Array).is_empty(),
		"quantos 0 devolve lista vazia")
	_ok((TERRITORIO.melhor_conjunto(mapa, centro, 2, -3) as Array).is_empty(),
		"quantos negativo devolve lista vazia")


# ------------------------------------------------------------------ 6: melhor conjunto em mapa falso

func _mapa_falso() -> MapaFalso:
	var falso := MapaFalso.new()
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			falso.tipos[Vector2i(x, y)] = "montanha"
	falso.tipos[Vector2i(1, 0)] = "planície"
	falso.tipos[Vector2i(-1, 0)] = "água"
	falso.tipos[Vector2i(0, -1)] = "campo"
	falso.tipos[Vector2i(0, 1)] = "floresta"
	falso.tipos[Vector2i(-1, -1)] = "colina"
	return falso


func _conferir_melhor_conjunto_mapa_falso() -> void:
	var falso := _mapa_falso()
	var centro := Vector2i(0, 0)

	# Comida manda no desempate: planície (2 de comida) ganha de campo e água (1), que
	# empatam em comida e se separam por produção; colina (0 de comida) só vem depois.
	var esperado := [
		Vector2i(1, 0),    # planície 2/1
		Vector2i(0, -1),   # campo 1/2
		Vector2i(-1, 0),   # água 1/0/1
		Vector2i(-1, -1),  # colina 0/3
		Vector2i(0, 1),    # floresta 0/2/0/0/1
	]
	var escolhidas: Array = TERRITORIO.melhor_conjunto(falso, centro, 2, 5)
	_ok(_mesmo(escolhidas, esperado), "o mapa falso entrega a ordem esperada, veio %s" % str(escolhidas))

	# As cinco casas de valor positivo vêm antes de qualquer montanha (valor zero).
	var so_montanha: Array = TERRITORIO.melhor_conjunto(falso, centro, 2, 1)
	_ok(_mesmo(so_montanha, [Vector2i(1, 0)]),
		"com quantos 1 vem a casa de maior comida, veio %s" % str(so_montanha))

	var todas: Array = TERRITORIO.melhor_conjunto(falso, centro, 2, 99)
	_ok(todas.size() == 19, "quantos 99 no mapa falso devolve as 19 casas validas, veio %d" % todas.size())
	var ultima_montanha := true
	for indice: int in range(5, todas.size()):
		var casa: Vector2i = todas[indice]
		if String(falso.tipo(casa)) != "montanha":
			ultima_montanha = false
	_ok(ultima_montanha, "todas as montanhas de valor zero ficam no fim da lista")


# ------------------------------------------------------------------ 7: rendimento da cidade

func _conferir_rendimento_cidade() -> void:
	var centro := Vector2i(17, 12)
	var populacao := 3
	var casas: Array = TERRITORIO.melhor_conjunto(mapa, centro, 2, populacao + 1)
	var manual := {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0}
	for casa_bruta in casas:
		var casa: Vector2i = casa_bruta
		var renda: Dictionary = _renda_da_casa(casa)
		for chave: String in CHAVES:
			manual[chave] = int(manual[chave]) + int(renda.get(chave, 0))

	var da_cidade: Dictionary = TERRITORIO.rendimento_da_cidade(mapa, centro, 2, populacao)
	_ok(_mesmo(da_cidade, manual),
		"rendimento_da_cidade bate com a soma manual, veio %s e esperava %s" % [str(da_cidade), str(manual)])
	_ok(_mesmo(da_cidade.keys(), CHAVES), "rendimento_da_cidade devolve as cinco chaves na ordem")
	_ok(casas.size() == populacao + 1,
		"a cidade trabalha populacao + 1 casas, veio %d com pop %d" % [casas.size(), populacao])

	# População maior nunca rende menos: escolhe um centro onde a soma cresce de fato.
	var centro_que_cresce := Vector2i(-1, -1)
	for y: int in range(ALTURA):
		for x: int in range(LARGURA):
			var p := Vector2i(x, y)
			if centro_que_cresce.x >= 0:
				continue
			var pequeno: Dictionary = TERRITORIO.rendimento_da_cidade(mapa, p, 2, 0)
			var grande: Dictionary = TERRITORIO.rendimento_da_cidade(mapa, p, 2, 3)
			if _soma(grande) > _soma(pequeno):
				centro_que_cresce = p
	_ok(centro_que_cresce.x >= 0, "existe centro onde populacao maior rende mais, veio " + str(centro_que_cresce))
	if centro_que_cresce.x < 0:
		return

	var de_um: Dictionary = TERRITORIO.rendimento_da_cidade(mapa, centro_que_cresce, 2, 0)
	var de_quatro: Dictionary = TERRITORIO.rendimento_da_cidade(mapa, centro_que_cresce, 2, 3)
	_ok(_soma(de_quatro) > _soma(de_um),
		"populacao 3 rende mais que populacao 0, veio %d contra %d" % [_soma(de_quatro), _soma(de_um)])
	var nenhuma_cai := true
	for chave: String in CHAVES:
		if int(de_quatro.get(chave, 0)) < int(de_um.get(chave, 0)):
			nenhuma_cai = false
	_ok(nenhuma_cai, "nenhuma das cinco chaves cai quando a populacao cresce")

	# No mapa falso dá para conferir a conta exata: pop 1 trabalha planície e campo.
	var falso := _mapa_falso()
	_ok(_mesmo(TERRITORIO.rendimento_da_cidade(falso, Vector2i(0, 0), 2, 0),
			{"comida": 2, "producao": 1, "ouro": 0, "ciencia": 0, "cultura": 0}),
		"pop 0 no mapa falso rende so a melhor casa, planicie 2/1")
	_ok(_mesmo(TERRITORIO.rendimento_da_cidade(falso, Vector2i(0, 0), 2, 1),
			{"comida": 3, "producao": 3, "ouro": 0, "ciencia": 0, "cultura": 0}),
		"pop 1 no mapa falso soma planicie e campo, 3/3")


# ------------------------------------------------------------------ 8: casas trabalhadas

func _conferir_casas_trabalhadas() -> void:
	# A lista aberta que o painel da cidade desenha tem de ser exatamente a conta que
	# rendimento_da_cidade soma: mesma quantidade, mesma ordem, mesmo rendimento por casa.
	var centro := Vector2i(10, 10)
	var casas: Array = TERRITORIO.casas_trabalhadas(mapa, centro, 2, 3)
	_ok(casas.size() == 4, "pop 3 abre 4 casas trabalhadas, veio %d" % casas.size())
	if casas.size() != 4:
		return
	var soma := {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0}
	for item in casas:
		var renda: Dictionary = item["rendimento"]
		for chave: String in CHAVES:
			soma[chave] = int(soma[chave]) + int(renda.get(chave, 0))
	_ok(_mesmo(soma, TERRITORIO.rendimento_da_cidade(mapa, centro, 2, 3)),
		"a soma das casas trabalhadas e o rendimento da cidade")
	var casa_da_primeira: Vector2i = casas[0]["casa"]
	_ok(_mesmo(casas[0]["rendimento"], TERRITORIO.rendimento_do_tile(String(mapa.tipo(casa_da_primeira)))),
		"cada casa carrega o rendimento do proprio terreno, comecando pela primeira")
	var melhores: Array = TERRITORIO.melhor_conjunto(mapa, centro, 2, 4)
	var mesma_ordem := melhores.size() == casas.size()
	if mesma_ordem:
		for posicao in range(melhores.size()):
			if melhores[posicao] != casas[posicao]["casa"]:
				mesma_ordem = false
	_ok(mesma_ordem, "a ordem das casas trabalhadas e a de melhor_conjunto")
	# A melhoria entra no rendimento da casa e no total, sem este módulo conhecer a melhoria.
	var primeira: Vector2i = casas[0]["casa"]
	var extras := {primeira: {"producao": 1}}
	var com_extra: Array = TERRITORIO.casas_trabalhadas(mapa, centro, 2, 0, extras)
	_ok(com_extra.size() == 1
		and int(com_extra[0]["rendimento"]["producao"]) == int(casas[0]["rendimento"]["producao"]) + 1,
		"o extra da melhoria soma no rendimento da casa")
	_ok(_mesmo(com_extra[0]["rendimento"], TERRITORIO.rendimento_da_cidade(mapa, centro, 2, 0, extras)),
		"pop 0 com extra rende o que a unica casa trabalhada rende")
	_ok(TERRITORIO.casas_trabalhadas(mapa, centro, -1, 3).is_empty(),
		"raio negativo nao trabalha casa nenhuma")
	_ok(TERRITORIO.casas_trabalhadas(null, centro, 2, 3).is_empty(),
		"mapa nulo nao trabalha casa nenhuma")
	# População maior que o raio devolve o que existe, sem repetir casa e sem estourar.
	var pequeno: Array = TERRITORIO.casas_trabalhadas(mapa, centro, 0, 9)
	_ok(pequeno.size() == 1 and pequeno[0]["casa"] == centro,
		"raio 0 com pop 9 trabalha so o centro, veio %d casas" % pequeno.size())
	var antes: String = mapa.assinatura()
	TERRITORIO.casas_trabalhadas(mapa, centro, 2, 3)
	_ok(antes == mapa.assinatura(), "casas_trabalhadas nao muda a assinatura do mapa")


# ------------------------------------------------------------------ 9: custos

func _conferir_custos() -> void:
	var pontos := [0, 1, 2, 3, 4]
	var compra_anterior := -1
	var compra_sobe := true
	var compra_positiva := true
	var compra_inteira := true
	for n: int in pontos:
		var custo: int = TERRITORIO.custo_de_compra_de_tile(n)
		if custo <= compra_anterior:
			compra_sobe = false
		if custo <= 0:
			compra_positiva = false
		if typeof(custo) != TYPE_INT:
			compra_inteira = false
		compra_anterior = custo
	_ok(compra_sobe, "custo de compra e estritamente crescente em cinco pontos")
	_ok(compra_positiva, "custo de compra nunca e zero nem negativo")
	_ok(compra_inteira, "custo de compra devolve int")

	var cultura_anterior := -1
	var cultura_sobe := true
	var cultura_positiva := true
	var cultura_inteira := true
	for n: int in pontos:
		var custo: int = TERRITORIO.custo_de_expansao_de_cultura(n)
		if custo <= cultura_anterior:
			cultura_sobe = false
		if custo <= 0:
			cultura_positiva = false
		if typeof(custo) != TYPE_INT:
			cultura_inteira = false
		cultura_anterior = custo
	_ok(cultura_sobe, "custo de cultura e estritamente crescente em cinco pontos")
	_ok(cultura_positiva, "custo de cultura nunca e zero nem negativo")
	_ok(cultura_inteira, "custo de cultura devolve int")

	_ok(int(TERRITORIO.custo_de_expansao_de_cultura(0)) < int(TERRITORIO.custo_de_expansao_de_cultura(2)),
		"a primeira expansao custa menos que a terceira")
	_ok(int(TERRITORIO.custo_de_expansao_de_cultura(0)) < int(TERRITORIO.custo_de_compra_de_tile(0)),
		"cultura comeca mais barata que a compra")
	_ok(int(TERRITORIO.custo_de_expansao_de_cultura(4)) > int(TERRITORIO.custo_de_compra_de_tile(4)),
		"cultura termina mais cara que a compra")

	# Entrada negativa conta como zero, sem devolver valor quebrado.
	_ok(int(TERRITORIO.custo_de_compra_de_tile(-5)) == int(TERRITORIO.custo_de_compra_de_tile(0)),
		"compra com entrada negativa vale o mesmo que zero casas")
	_ok(int(TERRITORIO.custo_de_expansao_de_cultura(-5)) == int(TERRITORIO.custo_de_expansao_de_cultura(0)),
		"cultura com entrada negativa vale o mesmo que zero casas")


# ------------------------------------------------------------------ 9: pureza

func _conferir_pureza() -> void:
	var antes := String(mapa.assinatura())
	var centro := Vector2i(17, 12)

	var rendimento_um: Dictionary = TERRITORIO.rendimento_da_cidade(mapa, centro, 3, 5)
	var conjunto_um: Array = TERRITORIO.melhor_conjunto(mapa, centro, 3, 6)
	var validos_um: Array = TERRITORIO.tiles_validos(mapa, centro, 3)
	var rendimento_dois: Dictionary = TERRITORIO.rendimento_da_cidade(mapa, centro, 3, 5)
	var conjunto_dois: Array = TERRITORIO.melhor_conjunto(mapa, centro, 3, 6)
	var validos_dois: Array = TERRITORIO.tiles_validos(mapa, centro, 3)
	var depois := String(mapa.assinatura())

	_ok(_mesmo(rendimento_um, rendimento_dois),
		"rendimento_da_cidade devolve o mesmo resultado com os mesmos argumentos")
	_ok(_mesmo(conjunto_um, conjunto_dois),
		"melhor_conjunto devolve o mesmo resultado com os mesmos argumentos")
	_ok(_mesmo(validos_um, validos_dois),
		"tiles_validos devolve o mesmo resultado com os mesmos argumentos")
	_ok(antes == depois, "a assinatura do mapa nao muda depois das chamadas")

	# A chamada não pode devolver a tabela interna por referência: zerar o dicionário
	# inteiro e depois reler a mesma casa continua dando o valor documentado.
	var da_tabela: Dictionary = TERRITORIO.rendimento_do_tile("colina")
	da_tabela.clear()
	var relido: Dictionary = TERRITORIO.rendimento_do_tile("colina")
	_ok(int(relido.get("producao", -1)) == 3,
		"zerar o dicionario devolvido nao apaga a tabela interna, veio %d" % int(relido.get("producao", -1)))
