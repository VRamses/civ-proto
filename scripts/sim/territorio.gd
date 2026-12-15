extends RefCounted
# Camada 1 da economia: quanto cada casa rende, quais casas a cidade alcança e quanto
# custa comprar ou expandir território. Funções puras: sem estado, sem arquivo, sem
# sorteio, sem relógio e sem nó de cena. O mapa entra como Variant de propósito, então
# este módulo não faz preload de mapa.gd e não depende dele.
# Carregado por preload: const TERRITORIO := preload("res://scripts/sim/territorio.gd")
#
# Tabela de rendimento por tipo, na ordem comida/producao/ouro/ciencia/cultura:
# água      1/0/1/0/0  peixe sustenta a casa e o porto rende ouro, mas água não vira oficina
# planície  2/1/0/0/0  terra de cereal: a melhor comida do mapa e produção baixa
# campo     1/2/0/0/0  terra aberta vira oficina: perde comida e dobra a produção da planície
# floresta  0/2/0/0/1  madeira dá produção e não alimenta, então a casa ainda guarda 1 de cultura
# colina    0/3/0/0/0  pedra e metal: a maior produção do mapa e nenhuma comida
# montanha  0/0/0/0/0  barreira intransponível: a casa não se trabalha e não rende nada

const RAIO_INICIAL := 1
const RAIO_MAXIMO := 3
# Ordem das cinco chaves em todo dicionário que este módulo devolve.
const CHAVES := ["comida", "producao", "ouro", "ciencia", "cultura"]

# A seleção das casas trabalhadas compara comida, produção, ouro, ciência e cultura nesta
# ordem, e a comparação tem de ser exata. Para ela custar uma comparação de inteiro só, cada
# casa viaja como um pacote de 12 bits por chave, com a comida no campo mais alto: assim
# `a > b` em inteiro responde o mesmo que a comparação chave por chave. Doze bits dão 0 a
# 4095 por chave, e o maior valor do jogo hoje é 3 de colina mais o extra da melhoria.
const BITS_POR_CHAVE := 12
const MASCARA_DA_CHAVE := (1 << BITS_POR_CHAVE) - 1

const RENDIMENTO_POR_TIPO := {
	"água": {"comida": 1, "producao": 0, "ouro": 1, "ciencia": 0, "cultura": 0},
	"planície": {"comida": 2, "producao": 1, "ouro": 0, "ciencia": 0, "cultura": 0},
	"campo": {"comida": 1, "producao": 2, "ouro": 0, "ciencia": 0, "cultura": 0},
	"floresta": {"comida": 0, "producao": 2, "ouro": 0, "ciencia": 0, "cultura": 1},
	"colina": {"comida": 0, "producao": 3, "ouro": 0, "ciencia": 0, "cultura": 0},
	"montanha": {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0},
}

# Compra de tile: 8 + 3n + n*n, com n = casas já possuídas. Sempre inteira (8, 12, 18,
# 26, 36, 50...), nunca zero e estritamente crescente, porque ouro compra pressa.
const CUSTO_COMPRA_BASE := 8
const CUSTO_COMPRA_LINEAR := 3

# Expansão por cultura: 4 + 2n + 2n*n, com n = casas já possuídas. Curva quadrática mais
# inclinada: começa em 4, abaixo da compra (8), e termina acima dela (4, 8, 16, 28, 44, 64
# contra 8, 12, 18, 26, 36, 50), porque cultura é o caminho lento e não tem preço em ouro.
const CUSTO_CULTURA_BASE := 4
const CUSTO_CULTURA_LINEAR := 2
const CUSTO_CULTURA_QUADRATICO := 2


# O que a casa rende por turno. Tipo vazio ou desconhecido devolve as cinco chaves zeradas.
static func rendimento_do_tile(tipo: String) -> Dictionary:
	var base: Dictionary = RENDIMENTO_POR_TIPO.get(tipo, {})
	return {
		"comida": int(base.get("comida", 0)),
		"producao": int(base.get("producao", 0)),
		"ouro": int(base.get("ouro", 0)),
		"ciencia": int(base.get("ciencia", 0)),
		"cultura": int(base.get("cultura", 0)),
	}


# Casas dentro do raio hexagonal do centro, centro incluso. A ordem sai pronta do laço:
# y crescente e, dentro da linha, x crescente. Não consulta mapa e não usa sort.
static func tiles_do_raio(centro: Vector2i, raio: int) -> Array:
	var saida := []
	if raio < 0:
		return saida
	for dy: int in range(-raio, raio + 1):
		for dx: int in range(-raio, raio + 1):
			# Distância hexagonal na axial: max(|dx|, |dy|, |dx + dy|).
			if maxi(absi(dx), maxi(absi(dy), absi(dx + dy))) <= raio:
				saida.append(centro + Vector2i(dx, dy))
	return saida


# As casas do raio que existem no mapa, na mesma ordem de tiles_do_raio.
static func tiles_validos(mapa, centro: Vector2i, raio: int) -> Array:
	var saida := []
	if mapa == null:
		return saida
	for casa_bruta in tiles_do_raio(centro, raio):
		var casa: Vector2i = casa_bruta
		var existe: bool = bool(mapa.existe(casa))
		if existe:
			saida.append(casa)
	return saida


# As quantos casas de maior valor entre as válidas, sem repetir, da melhor para a pior.
# Desempate: comida, produção, ouro, ciência, cultura e, no fim, a ordem de tiles_do_raio.
# A seleção é feita casa a casa em vez de sort para o empate cair sempre na ordem do raio.
# `extras` soma rendimento por casa, com chave Vector2i: é por onde a melhoria de terreno entra
# sem este módulo conhecer melhorias. Casa fora do dicionário rende só a base do terreno.
static func melhor_conjunto(mapa, centro: Vector2i, raio: int, quantos: int, extras := {}) -> Array:
	var saida := []
	if quantos <= 0:
		return saida
	var restantes := tiles_validos(mapa, centro, raio)
	# O valor de cada casa virou um inteiro só, o pacote de _pacote_da_casa. Antes cada casa
	# carregava um dicionário de cinco chaves e a comparação era chave por chave; agora a lista
	# de pacotes anda lado a lado com a de casas e a escolha é uma comparação de inteiro. A
	# ordem do raio e o desempate continuam os mesmos, então o conjunto escolhido é o de sempre.
	var pacotes := []
	for casa_bruta in restantes:
		var casa: Vector2i = casa_bruta
		pacotes.append(_pacote_da_casa(mapa, casa, extras))
	for indice in _melhores_indices(pacotes, quantos):
		saida.append(restantes[int(indice)])
	return saida


# Casas escolhidas e o pacote de cada uma, na ordem da seleção. É a conta que
# rendimento_da_cidade soma e que o painel da cidade precisa abrir casa a casa sem
# reimplementar a escolha. Casa a mais que o raio tem não entra: a população manda.
static func _casas_e_pacotes(mapa, centro: Vector2i, raio: int, populacao: int, extras := {}) -> Dictionary:
	var casas := tiles_validos(mapa, centro, raio)
	var pacotes := []
	for casa_bruta in casas:
		var casa: Vector2i = casa_bruta
		pacotes.append(_pacote_da_casa(mapa, casa, extras))
	var escolhidas := []
	var escolhidos := []
	for indice in _melhores_indices(pacotes, populacao + 1):
		var posicao := int(indice)
		escolhidas.append(casas[posicao])
		escolhidos.append(int(pacotes[posicao]))
	return {"casas": escolhidas, "pacotes": escolhidos}


# Rendimento da cidade: soma o rendimento das casas trabalhadas. A população define o
# número de casas, populacao + 1, e a escolha fica com as de maior rendimento do raio.
static func rendimento_da_cidade(mapa, centro: Vector2i, raio: int, populacao: int, extras := {}) -> Dictionary:
	var escolha := _casas_e_pacotes(mapa, centro, raio, populacao, extras)
	var pacotes: Array = escolha["pacotes"]
	var total := {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0}
	for pacote_bruto in pacotes:
		var pacote := int(pacote_bruto)
		for posicao in range(CHAVES.size()):
			var chave: String = CHAVES[posicao]
			var deslocamento := (CHAVES.size() - 1 - posicao) * BITS_POR_CHAVE
			total[chave] = int(total[chave]) + ((pacote >> deslocamento) & MASCARA_DA_CHAVE)
	return total


# O que rendimento_da_cidade soma, aberto casa a casa para o painel da cidade. A lista
# respeita a ordem da seleção e cada rendimento já leva o extra da melhoria; o total da
# cidade continua vindo de rendimento_da_cidade, para o painel não refazer a conta.
static func casas_trabalhadas(mapa, centro: Vector2i, raio: int, populacao: int, extras := {}) -> Array:
	var escolha := _casas_e_pacotes(mapa, centro, raio, populacao, extras)
	var casas: Array = escolha["casas"]
	var pacotes: Array = escolha["pacotes"]
	var saida := []
	for posicao in range(casas.size()):
		var valores := _desembalar(int(pacotes[posicao]))
		var renda := {}
		for indice in range(CHAVES.size()):
			renda[CHAVES[indice]] = int(valores[indice])
		saida.append({"casa": casas[posicao], "rendimento": renda})
	return saida


# Preço em ouro para anexar a próxima casa. Entrada negativa conta como zero.
static func custo_de_compra_de_tile(tiles_ja_possuidos: int) -> int:
	var possuidos := maxi(tiles_ja_possuidos, 0)
	return CUSTO_COMPRA_BASE + CUSTO_COMPRA_LINEAR * possuidos + possuidos * possuidos


# Quanto de cultura a próxima expansão consome. Entrada negativa conta como zero.
static func custo_de_expansao_de_cultura(tiles_ja_possuidos: int) -> int:
	var possuidos := maxi(tiles_ja_possuidos, 0)
	return CUSTO_CULTURA_BASE + CUSTO_CULTURA_LINEAR * possuidos + CUSTO_CULTURA_QUADRATICO * possuidos * possuidos


# Tipo da casa pelo mapa real. É a única porta por onde o mapa entra: tudo aqui é leitura.
static func _tipo_da_casa(mapa, casa: Vector2i) -> String:
	var tipo: String = String(mapa.tipo(casa))
	return tipo


# Pacote de cada tipo de terreno, montado uma vez a partir da tabela. Tipo desconhecido vira
# zero, do mesmo jeito que rendimento_do_tile devolve as cinco chaves zeradas.
static var _pacotes_por_tipo := {}


static func _pacote_do_tipo(tipo: String) -> int:
	if _pacotes_por_tipo.is_empty():
		for nome in RENDIMENTO_POR_TIPO:
			var base: Dictionary = RENDIMENTO_POR_TIPO[nome]
			var valores := []
			for chave: String in CHAVES:
				valores.append(int(base.get(chave, 0)))
			_pacotes_por_tipo[nome] = _embalar(valores)
	if not _pacotes_por_tipo.has(tipo):
		return 0
	return int(_pacotes_por_tipo[tipo])


# Pacote da casa com o extra que veio de fora somado chave a chave. Extra ausente ou de outro
# tipo é ignorado: vale só a base do terreno, como na conta antiga.
static func _pacote_da_casa(mapa, casa: Vector2i, extras) -> int:
	var pacote := _pacote_do_tipo(_tipo_da_casa(mapa, casa))
	if typeof(extras) != TYPE_DICTIONARY or not extras.has(casa):
		return pacote
	var delta_variante = extras[casa]
	if typeof(delta_variante) != TYPE_DICTIONARY:
		return pacote
	var delta: Dictionary = delta_variante
	var valores := _desembalar(pacote)
	for posicao in range(CHAVES.size()):
		var chave: String = CHAVES[posicao]
		valores[posicao] = clampi(int(valores[posicao]) + int(delta.get(chave, 0)), 0, MASCARA_DA_CHAVE)
	return _embalar(valores)


static func _embalar(valores: Array) -> int:
	var pacote := 0
	for posicao in range(CHAVES.size()):
		pacote = (pacote << BITS_POR_CHAVE) | clampi(int(valores[posicao]), 0, MASCARA_DA_CHAVE)
	return pacote


static func _desembalar(pacote: int) -> Array:
	var valores := []
	valores.resize(CHAVES.size())
	var resto := pacote
	for posicao in range(CHAVES.size() - 1, -1, -1):
		valores[posicao] = resto & MASCARA_DA_CHAVE
		resto = resto >> BITS_POR_CHAVE
	return valores


# Índices das `quantos` casas de maior pacote, na ordem em que foram escolhidas. A varredura
# pega sempre a primeira ocorrência do maior valor, então o empate cai na ordem do raio, que
# é a regra de desempate documentada em melhor_conjunto.
static func _melhores_indices(pacotes: Array, quantos: int) -> Array:
	var saida := []
	if quantos <= 0 or pacotes.is_empty():
		return saida
	var livres := []
	for indice in range(pacotes.size()):
		livres.append(indice)
	while saida.size() < quantos and not livres.is_empty():
		var posicao_do_melhor := 0
		var melhor := int(pacotes[int(livres[0])])
		for posicao in range(1, livres.size()):
			var valor := int(pacotes[int(livres[posicao])])
			if valor > melhor:
				posicao_do_melhor = posicao
				melhor = valor
		saida.append(int(livres[posicao_do_melhor]))
		livres.remove_at(posicao_do_melhor)
	return saida
