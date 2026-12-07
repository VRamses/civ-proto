extends SceneTree
# Prova da construção da visão da fase 15: distância hex, alcance por raio, bônus de batedor
# e de altitude, teto do raio, união de origens, memória do explorado, cobre e escondidas.
# Roda sem tela: Godot --headless --path . --script tools/teste_visao.gd --quit

const VISAO := preload("res://scripts/sim/visao.gd")
# A regra pura não conhece a grade, então o centro pode ser qualquer casa e as provas não
# precisam gerar mapa: é por isso que este teste não preload de mapa.gd.
const CENTRO := Vector2i(17, 12)
# Vizinhos na axial, leste, nordeste, noroeste, oeste, sudoeste, sudeste.
const VIZINHOS := [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 150

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da visao ==")
	_conferir_contrato()
	_conferir_distancia()
	_conferir_alcance()
	_conferir_raio()
	_conferir_visivel()
	_conferir_fundir()
	_conferir_cobre()
	_conferir_escondidas()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA VISAO: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA VISAO FALHOU")
		quit(1)
	else:
		print("TESTE DA VISAO OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


# Conjunto de casas no mesmo formato que o módulo usa: chave é a casa e o valor é true.
func _conjunto_de(casas: Array) -> Dictionary:
	var conjunto := {}
	for casa_bruta in casas:
		var casa: Vector2i = casa_bruta
		conjunto[casa] = true
	return conjunto


# Comparação por chave, sem olhar o valor: aqui o dicionário é conjunto, e true é só o
# valor combinado. Escrita à mão para a prova não depender do operador de igualdade.
func _mesmo_conjunto(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for chave in a.keys():
		if not b.has(chave):
			return false
	return true


# Ordem estável do contrato: y crescente e, dentro da linha, x crescente.
func _ordem_ok(casas: Array) -> bool:
	var ultimo := Vector2i(-999999, -999999)
	for casa_bruta in casas:
		var casa: Vector2i = casa_bruta
		if casa.y < ultimo.y or (casa.y == ultimo.y and casa.x <= ultimo.x):
			return false
		ultimo = casa
	return true


# ------------------------------------------------------------------ 1: contrato

func _conferir_contrato() -> void:
	# Nome de função é lei: o módulo tem de expor exatamente as oito do contrato.
	var script: GDScript = VISAO
	var nomes: Array = []
	for metodo: Dictionary in script.get_script_method_list():
		nomes.append(String(metodo["name"]))
	for esperado: String in [
		"distancia", "alcance", "raio_de", "raio_da_cidade",
		"visivel", "fundir", "cobre", "escondidas",
	]:
		_ok(nomes.has(esperado), "o modulo expoe a funcao " + esperado)

	_ok(int(VISAO.RAIO_DA_UNIDADE) == 2, "RAIO_DA_UNIDADE vale 2, veio %d" % int(VISAO.RAIO_DA_UNIDADE))
	_ok(int(VISAO.RAIO_DA_CIDADE) == 2, "RAIO_DA_CIDADE vale 2, veio %d" % int(VISAO.RAIO_DA_CIDADE))
	_ok(int(VISAO.BONUS_DO_BATEDOR) == 1, "BONUS_DO_BATEDOR vale 1, veio %d" % int(VISAO.BONUS_DO_BATEDOR))
	_ok(int(VISAO.BONUS_DA_ALTITUDE) == 1, "BONUS_DA_ALTITUDE vale 1, veio %d" % int(VISAO.BONUS_DA_ALTITUDE))
	_ok(int(VISAO.NIVEL_QUE_AUMENTA) == 3, "NIVEL_QUE_AUMENTA vale 3, veio %d" % int(VISAO.NIVEL_QUE_AUMENTA))
	_ok(int(VISAO.RAIO_MAXIMO) == 4, "RAIO_MAXIMO vale 4, veio %d" % int(VISAO.RAIO_MAXIMO))
	_ok(String(script.get_global_name()).is_empty(), "o modulo nao registra class_name")


# ------------------------------------------------------------------ 2: distância

func _conferir_distancia() -> void:
	_ok(int(VISAO.distancia(CENTRO, CENTRO)) == 0, "distancia da casa para ela mesma e zero")
	_ok(typeof(VISAO.distancia(CENTRO, CENTRO)) == TYPE_INT, "distancia devolve int")

	for direcao_bruta in VIZINHOS:
		var direcao: Vector2i = direcao_bruta
		_ok(int(VISAO.distancia(CENTRO, CENTRO + direcao)) == 1,
			"distancia 1 para o vizinho " + str(direcao))

	# Simetria em pares de linhas e colunas diferentes, inclusive com dq mais dr negativo.
	var pares := [
		[Vector2i(0, 0), Vector2i(3, -1)],
		[Vector2i(5, 2), Vector2i(-2, 7)],
		[Vector2i(17, 12), Vector2i(0, 0)],
		[Vector2i(-4, -9), Vector2i(2, 5)],
		[Vector2i(100, 100), Vector2i(97, 104)],
	]
	for par_bruto in pares:
		var par: Array = par_bruto
		var a: Vector2i = par[0]
		var b: Vector2i = par[1]
		_ok(int(VISAO.distancia(a, b)) == int(VISAO.distancia(b, a)),
			"distancia e simetrica entre " + str(a) + " e " + str(b))

	# Pares conhecidos, com a conta escrita à mão, para a fórmula não ser aprovada só por
	# concordar consigo mesma.
	var conhecidos := [
		{"a": Vector2i(0, 0), "b": Vector2i(2, -1), "d": 2},
		{"a": Vector2i(0, 0), "b": Vector2i(3, -1), "d": 3},
		{"a": Vector2i(1, 1), "b": Vector2i(4, 2), "d": 4},
		{"a": Vector2i(0, 0), "b": Vector2i(-1, -1), "d": 2},
		{"a": Vector2i(-2, 3), "b": Vector2i(2, -3), "d": 6},
	]
	for caso_bruto in conhecidos:
		var caso: Dictionary = caso_bruto
		var a: Vector2i = caso["a"]
		var b: Vector2i = caso["b"]
		var esperado := int(caso["d"])
		_ok(int(VISAO.distancia(a, b)) == esperado,
			"distancia entre %s e %s vale %d, veio %d" % [str(a), str(b), esperado, int(VISAO.distancia(a, b))])

	# A mesma conta que a fórmula, só que escrita como max(|dq|, |dr|, |dq + dr|): as duas
	# formas são a distância hexagonal na axial, e concordar nos cinco pares prova que a
	# fórmula do projeto não é outra coisa.
	for par_bruto in pares:
		var par: Array = par_bruto
		var a: Vector2i = par[0]
		var b: Vector2i = par[1]
		var dq := b.x - a.x
		var dr := b.y - a.y
		var do_max := maxi(absi(dq), maxi(absi(dr), absi(dq + dr)))
		_ok(int(VISAO.distancia(a, b)) == do_max,
			"a formula bate com max(|dq|, |dr|, |dq + dr|) entre %s e %s" % [str(a), str(b)])


# ------------------------------------------------------------------ 3: alcance

func _conferir_alcance() -> void:
	var zero: Array = VISAO.alcance(CENTRO, 0)
	_ok(zero.size() == 1, "raio 0 devolve 1 casa, veio %d" % zero.size())
	_ok(zero == [CENTRO], "raio 0 devolve exatamente o centro, veio " + str(zero))
	_ok((VISAO.alcance(CENTRO, -1) as Array).is_empty(), "raio -1 devolve lista vazia")
	_ok((VISAO.alcance(CENTRO, -5) as Array).is_empty(), "raio -5 devolve lista vazia")

	var esperados := [[1, 7], [2, 19], [3, 37]]
	for caso_bruto in esperados:
		var caso: Array = caso_bruto
		var raio := int(caso[0])
		var quantas := int(caso[1])
		var casas: Array = VISAO.alcance(CENTRO, raio)
		_ok(casas.size() == quantas, "raio %d devolve %d casas, veio %d" % [raio, quantas, casas.size()])
		_ok(casas.size() == 1 + 3 * raio * (raio + 1),
			"raio %d fecha com 1 + 3r(r + 1) casas" % raio)

	var casas_2: Array = VISAO.alcance(CENTRO, 2)
	var casas_3: Array = VISAO.alcance(CENTRO, 3)

	_ok(casas_2.has(CENTRO), "o centro esta no proprio alcance do raio 2")

	# Todas as casas devolvidas estão dentro do raio, e a casa logo além da borda não entra:
	# prova nos dois sentidos, que é o que o contrato exige para presença.
	var dentro_ok := true
	for casa_bruta in casas_3:
		var casa: Vector2i = casa_bruta
		if int(VISAO.distancia(CENTRO, casa)) > 3:
			dentro_ok = false
	_ok(dentro_ok, "todas as casas do raio 3 estao a distancia 3 ou menos")
	for raio: int in [1, 2, 3]:
		_ok(not (VISAO.alcance(CENTRO, raio) as Array).has(CENTRO + Vector2i(raio + 1, 0)),
			"a casa a distancia %d fica fora do raio %d" % [raio + 1, raio])

	# Sem repetição e em ordem estável, que é o que deixa a lista do alcance pronta para a
	# vista sem ordenação extra.
	var vistos := {}
	var repetida := false
	for casa_bruta in casas_3:
		var casa: Vector2i = casa_bruta
		if vistos.has(casa):
			repetida = true
		vistos[casa] = true
	_ok(not repetida, "o raio 3 nao repete casa")
	_ok(vistos.size() == casas_3.size(), "o raio 3 tem 37 casas distintas")
	_ok(_ordem_ok(casas_3), "o raio 3 sai em y crescente e depois x crescente")
	_ok(casas_2[0] == CENTRO + Vector2i(0, -2),
		"a primeira casa do raio 2 e a de cima na mesma coluna, veio " + str(casas_2[0]))
	_ok(casas_2[casas_2.size() - 1] == CENTRO + Vector2i(0, 2),
		"a ultima casa do raio 2 e a de baixo na mesma coluna, veio " + str(casas_2[casas_2.size() - 1]))

	var tipos_ok := true
	for casa_bruta in casas_2:
		if typeof(casa_bruta) != TYPE_VECTOR2I:
			tipos_ok = false
	_ok(tipos_ok, "o alcance devolve Vector2i, nao par de numeros")

	_ok(VISAO.alcance(CENTRO, 2) == casas_2, "alcance devolve a mesma lista duas vezes seguidas")

	# A regra não consulta mapa: o mesmo raio longe da grade continua valendo.
	_ok((VISAO.alcance(Vector2i(100, 100), 3) as Array).size() == 37,
		"raio 3 fora da grade ainda devolve 37 casas")


# ------------------------------------------------------------------ 4: raio por tipo e altitude

func _conferir_raio() -> void:
	_ok(int(VISAO.raio_de("batedor", 0)) == 3, "batedor no chao enxerga 3, veio %d" % int(VISAO.raio_de("batedor", 0)))
	_ok(int(VISAO.raio_de("batedor", 2)) == 3, "batedor no nivel 2 ainda enxerga 3, veio %d" % int(VISAO.raio_de("batedor", 2)))
	_ok(int(VISAO.raio_de("batedor", 3)) == 4, "batedor na altitude enxerga 4, veio %d" % int(VISAO.raio_de("batedor", 3)))
	_ok(int(VISAO.raio_de("batedor", 9)) == 4, "batedor na altitude nao passa do teto 4, veio %d" % int(VISAO.raio_de("batedor", 9)))

	_ok(int(VISAO.raio_de("guerreiro", 0)) == 2, "guerreiro no chao enxerga 2, veio %d" % int(VISAO.raio_de("guerreiro", 0)))
	_ok(int(VISAO.raio_de("guerreiro", 2)) == 2, "guerreiro no nivel 2 enxerga 2, veio %d" % int(VISAO.raio_de("guerreiro", 2)))
	_ok(int(VISAO.raio_de("guerreiro", 3)) == 3, "guerreiro na altitude enxerga 3, veio %d" % int(VISAO.raio_de("guerreiro", 3)))
	_ok(int(VISAO.raio_de("guerreiro", 4)) == 3, "guerreiro no nivel 4 enxerga 3, veio %d" % int(VISAO.raio_de("guerreiro", 4)))
	_ok(int(VISAO.raio_de("guerreiro", -1)) == 2, "nivel negativo nao tira visao do guerreiro, veio %d" % int(VISAO.raio_de("guerreiro", -1)))

	# Tipo vazio é a cidade: não pode ganhar bônus de batedor nem por engano.
	_ok(int(VISAO.raio_de("", 0)) == 2, "tipo vazio no chao enxerga 2, veio %d" % int(VISAO.raio_de("", 0)))
	_ok(int(VISAO.raio_de("", 3)) == 3, "tipo vazio na altitude enxerga 3, veio %d" % int(VISAO.raio_de("", 3)))
	_ok(int(VISAO.raio_de("", 3)) == int(VISAO.raio_de("guerreiro", 3)),
		"o tipo vazio se comporta como unidade comum na altitude")
	_ok(int(VISAO.raio_de("arqueiro", 0)) == 2, "tipo desconhecido no chao enxerga 2, veio %d" % int(VISAO.raio_de("arqueiro", 0)))
	_ok(int(VISAO.raio_de("Batedor", 0)) == 2, "tipo com caixa diferente nao ganha o bonus, veio %d" % int(VISAO.raio_de("Batedor", 0)))

	_ok(int(VISAO.raio_da_cidade(0)) == 2, "cidade no chao enxerga 2, veio %d" % int(VISAO.raio_da_cidade(0)))
	_ok(int(VISAO.raio_da_cidade(2)) == 2, "cidade no nivel 2 enxerga 2, veio %d" % int(VISAO.raio_da_cidade(2)))
	_ok(int(VISAO.raio_da_cidade(3)) == 3, "cidade na altitude enxerga 3, veio %d" % int(VISAO.raio_da_cidade(3)))
	_ok(int(VISAO.raio_da_cidade(9)) == 3, "cidade na altitude nao passa de 3, veio %d" % int(VISAO.raio_da_cidade(9)))
	_ok(int(VISAO.raio_da_cidade(3)) < int(VISAO.raio_de("batedor", 3)),
		"a cidade na altitude enxerga menos que o batedor na altitude")

	# Nenhum tipo e nenhum nível fura o teto nem desce abaixo do raio de unidade.
	var tipos := ["", "guerreiro", "batedor", "arqueiro", "Batedor", "cidade"]
	var acima_do_teto := false
	var abaixo_do_piso := false
	for tipo: String in tipos:
		for nivel: int in range(-2, 10):
			var raio := int(VISAO.raio_de(tipo, nivel))
			if raio > int(VISAO.RAIO_MAXIMO):
				acima_do_teto = true
			if raio < int(VISAO.RAIO_DA_UNIDADE):
				abaixo_do_piso = true
	_ok(not acima_do_teto, "nenhum tipo nem nivel passa de RAIO_MAXIMO")
	_ok(not abaixo_do_piso, "nenhum tipo nem nivel desce abaixo de RAIO_DA_UNIDADE")
	_ok(int(VISAO.raio_da_cidade(99)) <= int(VISAO.RAIO_MAXIMO),
		"a cidade tambem respeita o teto do raio")


# ------------------------------------------------------------------ 5: união de origens

func _conferir_visivel() -> void:
	var uma: Dictionary = VISAO.visivel([{"tile": CENTRO, "raio": 2}])
	var do_raio := _conjunto_de(VISAO.alcance(CENTRO, 2))
	_ok(uma.size() == 19, "uma origem de raio 2 enxerga 19 casas, veio %d" % uma.size())
	_ok(_mesmo_conjunto(uma, do_raio), "visivel de uma origem e o proprio alcance")
	_ok(uma.has(CENTRO), "visivel de uma origem inclui a casa da propria origem")

	var chaves_ok := true
	var valores_ok := true
	for chave in uma.keys():
		if typeof(chave) != TYPE_VECTOR2I:
			chaves_ok = false
		if uma[chave] != true:
			valores_ok = false
	_ok(chaves_ok, "as chaves de visivel sao Vector2i")
	_ok(valores_ok, "o valor de toda chave de visivel e true")

	# Duas origens encostadas: 7 + 7 casas no papel, 4 casas em comum, então 10 na união.
	var a := Vector2i(0, 0)
	var b := Vector2i(1, 0)
	var duas: Dictionary = VISAO.visivel([{"tile": a, "raio": 1}, {"tile": b, "raio": 1}])
	_ok(duas.size() == 10, "duas origens de raio 1 encostadas enxergam 10 casas, veio %d" % duas.size())
	_ok(duas.size() < 7 + 7, "a uniao de origens encostadas e menor que a soma, %d contra %d" % [duas.size(), 7 + 7])
	_ok(duas.has(a) and duas.has(b), "a uniao guarda o centro das duas origens")
	_ok(int(VISAO.distancia(a, b)) == 1, "as duas origens de fato estao a distancia 1")

	# A conta exata da união, feita aqui com a interseção dos dois alcances, para a prova
	# não depender do número 10 decorado.
	var casas_a: Array = VISAO.alcance(a, 2)
	var casas_b: Array = VISAO.alcance(b, 2)
	var conjunto_b := _conjunto_de(casas_b)
	var em_comum := 0
	for casa_bruta in casas_a:
		var casa: Vector2i = casa_bruta
		if conjunto_b.has(casa):
			em_comum += 1
	_ok(em_comum > 0, "os dois alcances se cruzam, casas em comum: %d" % em_comum)
	var duas_largas: Dictionary = VISAO.visivel([{"tile": a, "raio": 2}, {"tile": b, "raio": 2}])
	_ok(duas_largas.size() == casas_a.size() + casas_b.size() - em_comum,
		"a uniao tem 19 + 19 menos %d casas, veio %d" % [em_comum, duas_largas.size()])
	_ok(duas_largas.size() < 19 + 19, "a uniao de duas origens de raio 2 e menor que a soma")

	# Origens separadas se somam sem perder casa.
	var longe := Vector2i(20, 0)
	_ok(int(VISAO.distancia(a, longe)) > 4, "as duas origens separadas nao se tocam")
	var separadas: Dictionary = VISAO.visivel([{"tile": a, "raio": 1}, {"tile": longe, "raio": 1}])
	_ok(separadas.size() == 14, "origens separadas somam 7 + 7 casas, veio %d" % separadas.size())

	# Origem inválida é ignorada, e não zera o que as outras enxergam.
	_ok((VISAO.visivel([]) as Dictionary).is_empty(), "lista de origens vazia devolve dicionario vazio")
	_ok((VISAO.visivel([{"raio": 3}]) as Dictionary).is_empty(), "origem sem tile e ignorada")
	_ok((VISAO.visivel([{}]) as Dictionary).is_empty(), "origem vazia e ignorada")
	_ok((VISAO.visivel([{"tile": CENTRO, "raio": 0}]) as Dictionary).is_empty(), "origem com raio 0 e ignorada")
	_ok((VISAO.visivel([{"tile": CENTRO, "raio": -2}]) as Dictionary).is_empty(), "origem com raio negativo e ignorada")
	_ok((VISAO.visivel([{"tile": CENTRO}]) as Dictionary).is_empty(), "origem sem a chave raio conta como zero e e ignorada")
	var misto: Dictionary = VISAO.visivel([{"tile": a, "raio": -1}, {"sem": "tile"}, {"tile": a, "raio": 1}])
	_ok(misto.size() == 7, "a origem invalida nao contamina a valida, veio %d casas" % misto.size())

	_ok(VISAO.visivel([{"tile": a, "raio": 1}]) == VISAO.visivel([{"tile": a, "raio": 1}]),
		"visivel devolve o mesmo conjunto duas vezes seguidas")


# ------------------------------------------------------------------ 6: memória que só cresce

func _conferir_fundir() -> void:
	var explorado := _conjunto_de(VISAO.alcance(Vector2i(0, 0), 1))
	var visao_nova := _conjunto_de(VISAO.alcance(Vector2i(3, 0), 1))
	var copia_explorado := explorado.duplicate()
	var copia_visao := visao_nova.duplicate()
	var tamanho_explorado := explorado.size()
	var tamanho_visao := visao_nova.size()

	var memoria: Dictionary = VISAO.fundir(explorado, visao_nova)

	_ok(explorado.size() == tamanho_explorado,
		"o explorado fica do tamanho que estava, %d contra %d" % [explorado.size(), tamanho_explorado])
	_ok(visao_nova.size() == tamanho_visao,
		"o visivel fica do tamanho que estava, %d contra %d" % [visao_nova.size(), tamanho_visao])
	_ok(explorado == copia_explorado, "o conteudo do explorado nao muda")
	_ok(visao_nova == copia_visao, "o conteudo do visivel nao muda")
	_ok(tamanho_explorado == 7 and tamanho_visao == 7,
		"os dois argumentos entram com 7 casas e saem com 7")

	_ok(memoria.has(Vector2i(0, 0)), "a memoria guarda a casa antiga do explorado")
	_ok(memoria.has(Vector2i(3, 0)), "a memoria ganha a casa nova da visao")
	_ok(not explorado.has(Vector2i(3, 0)), "a casa nova nao estava no explorado antes")
	_ok(memoria.size() == 14, "as duas origens separadas somam 14 casas na memoria, veio %d" % memoria.size())
	_ok(memoria.size() >= explorado.size() and memoria.size() >= visao_nova.size(),
		"a memoria cobre os dois conjuntos inteiros")

	# Sobrepõe: origem nova no alcance do explorado não aumenta a memória.
	var sobreposta := _conjunto_de(VISAO.alcance(Vector2i(1, 0), 1))
	var memoria_sobreposta: Dictionary = VISAO.fundir(explorado, sobreposta)
	_ok(memoria_sobreposta.size() == 10, "fundir com visao encostada da 10 casas, veio %d" % memoria_sobreposta.size())
	_ok(memoria_sobreposta.size() <= explorado.size() + sobreposta.size(),
		"a memoria sobreposta nao empilha casa repetida")

	# A memória cresce sem perder nada: segundo turno tem de manter o primeiro.
	var terceiro := {Vector2i(10, 10): true}
	var memoria_2: Dictionary = VISAO.fundir(memoria, terceiro)
	_ok(memoria_2.has(Vector2i(0, 0)) and memoria_2.has(Vector2i(3, 0)) and memoria_2.has(Vector2i(10, 10)),
		"o segundo fundir mantem as casas antigas e ganha a nova")
	_ok(memoria_2.size() == memoria.size() + 1, "o segundo fundir soma uma casa, veio %d" % memoria_2.size())

	# Argumentos vazios, nos dois lados e nos dois juntos.
	_ok((VISAO.fundir({}, {}) as Dictionary).is_empty(), "fundir dois vazios devolve dicionario vazio")
	_ok(_mesmo_conjunto(VISAO.fundir(explorado, {}), explorado), "fundir sem visao devolve o explorado")
	_ok(_mesmo_conjunto(VISAO.fundir({}, visao_nova), visao_nova), "fundir sem explorado devolve a visao")

	# O retorno é referência nova: mexer nele não pode aparecer nos argumentos, e essa é a
	# garantia que o jogo usa para guardar o retorno direto.
	var separado: Dictionary = VISAO.fundir(explorado, visao_nova)
	separado[Vector2i(99, 99)] = true
	_ok(not explorado.has(Vector2i(99, 99)), "mexer no retorno nao contamina o explorado")
	_ok(not visao_nova.has(Vector2i(99, 99)), "mexer no retorno nao contamina o visivel")
	_ok(explorado.size() == tamanho_explorado and visao_nova.size() == tamanho_visao,
		"os dois argumentos continuam com o tamanho inicial depois de mexer no retorno")


# ------------------------------------------------------------------ 7: cobre

func _conferir_cobre() -> void:
	var conjunto := _conjunto_de(VISAO.alcance(CENTRO, 1))
	_ok(VISAO.cobre(conjunto, CENTRO), "cobre a casa do proprio centro")
	_ok(VISAO.cobre(conjunto, CENTRO + Vector2i(1, 0)), "cobre o vizinho de dentro")
	_ok(not VISAO.cobre(conjunto, CENTRO + Vector2i(2, 0)), "nao cobre a casa a distancia 2")
	_ok(int(VISAO.distancia(CENTRO, CENTRO + Vector2i(2, 0))) == 2,
		"a casa negada esta de fato a distancia 2")
	_ok(not VISAO.cobre({}, CENTRO), "conjunto vazio nao cobre nada")
	_ok(int(VISAO.distancia(CENTRO, CENTRO + Vector2i(0, 1))) == 1,
		"a casa de baixo esta a distancia 1 e deve ser coberta")
	_ok(VISAO.cobre(conjunto, CENTRO + Vector2i(0, 1)), "cobre a casa de baixo, vizinha de linha")

	var memoria: Dictionary = VISAO.fundir(conjunto, {CENTRO + Vector2i(5, 0): true})
	_ok(VISAO.cobre(memoria, CENTRO), "a memoria cobre a casa antiga")
	_ok(VISAO.cobre(memoria, CENTRO + Vector2i(5, 0)), "a memoria cobre a casa nova")
	_ok(not VISAO.cobre(memoria, CENTRO + Vector2i(5, 1)), "a memoria nao cobre o que nunca viu")


# ------------------------------------------------------------------ 8: escondidas

func _conferir_escondidas() -> void:
	var todas: Array = VISAO.alcance(CENTRO, 2)
	var conhecidas := _conjunto_de(VISAO.alcance(CENTRO, 1))
	var escondidas: Array = VISAO.escondidas(todas, conhecidas)

	_ok(escondidas.size() == 12, "escondidas esconde 12 das 19 casas do raio 2, veio %d" % escondidas.size())
	var fora_ok := true
	for casa_bruta in escondidas:
		var casa: Vector2i = casa_bruta
		if conhecidas.has(casa):
			fora_ok = false
	_ok(fora_ok, "nenhuma casa escondida esta no conjunto conhecido")

	# O complemento exato, montado aqui pela diferença das duas listas.
	var esperado := []
	for casa_bruta in todas:
		var casa: Vector2i = casa_bruta
		if not conhecidas.has(casa):
			esperado.append(casa)
	_ok(escondidas == esperado, "escondidas e o complemento exato de conhecidas dentro de todas")
	_ok(_ordem_ok(escondidas), "escondidas sai em y crescente e depois x crescente")

	# A entrada pode vir em qualquer ordem: a saída é sempre a mesma, ordenada.
	var ao_contrario := todas.duplicate()
	ao_contrario.reverse()
	_ok(VISAO.escondidas(ao_contrario, conhecidas) == escondidas,
		"entrada ao contrario devolve a mesma saida ordenada")

	# Prova nos dois sentidos: a casa a distancia 1 está conhecida e some da lista; a casa a
	# distancia 2 ainda não foi vista e aparece.
	_ok(not escondidas.has(CENTRO + Vector2i(1, 0)), "a casa a distancia 1 nao esta entre as escondidas")
	_ok(escondidas.has(CENTRO + Vector2i(2, 0)), "a casa a distancia 2 esta entre as escondidas")
	_ok(int(VISAO.distancia(CENTRO, CENTRO + Vector2i(1, 0))) == 1,
		"a casa que ficou de fora esta a distancia 1")
	_ok(int(VISAO.distancia(CENTRO, CENTRO + Vector2i(2, 0))) == 2,
		"a casa que apareceu esta a distancia 2")

	var tudo := _conjunto_de(todas)
	_ok((VISAO.escondidas(todas, tudo) as Array).is_empty(), "com tudo conhecido, escondidas devolve lista vazia")
	_ok(VISAO.escondidas(todas, {}).size() == 19, "sem conhecida, escondidas devolve as 19 casas")
	_ok(VISAO.escondidas(todas, {}) == todas, "sem conhecida, escondidas devolve a ordem do raio")
	_ok((VISAO.escondidas([], conhecidas) as Array).is_empty(), "lista vazia de casas devolve lista vazia")

	# conhecidas e escondidas juntas reconstroem todas, sem sobra e sem falta.
	var juntas := escondidas.duplicate()
	for casa_bruta in conhecidas.keys():
		juntas.append(casa_bruta)
	_ok(juntas.size() == 19, "conhecidas mais escondidas somam as 19 casas, veio %d" % juntas.size())
	_ok(_mesmo_conjunto(_conjunto_de(juntas), _conjunto_de(todas)),
		"conhecidas mais escondidas devolvem exatamente o raio 2")
