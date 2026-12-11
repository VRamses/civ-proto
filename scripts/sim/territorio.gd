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
	# O valor de cada casa é lido uma vez só. Antes a seleção montava o dicionário de rendimento
	# de novo em toda comparação, e a mesma casa era lida uma vez por rodada; agora a lista de
	# valores anda lado a lado com a de casas e a comparação é só leitura. A ordem do raio e o
	# desempate continuam os mesmos, então o conjunto escolhido é o de sempre.
	var valores := []
	for casa_bruta in restantes:
		valores.append(_valor_da_casa(mapa, casa_bruta, extras))
	while saida.size() < quantos and not restantes.is_empty():
		var melhor_indice := 0
		var melhor_valor: Dictionary = valores[0]
		for indice: int in range(1, restantes.size()):
			var valor: Dictionary = valores[indice]
			if _melhor_que(valor, melhor_valor):
				melhor_indice = indice
				melhor_valor = valor
		saida.append(restantes[melhor_indice])
		restantes.remove_at(melhor_indice)
		valores.remove_at(melhor_indice)
	return saida


# Rendimento da cidade: soma o rendimento das casas trabalhadas. A população define as
# casas e o centro entra de graça, por isso a conta pede populacao + 1 casas.
static func rendimento_da_cidade(mapa, centro: Vector2i, raio: int, populacao: int, extras := {}) -> Dictionary:
	var total := {"comida": 0, "producao": 0, "ouro": 0, "ciencia": 0, "cultura": 0}
	for casa_bruta in melhor_conjunto(mapa, centro, raio, populacao + 1, extras):
		var casa: Vector2i = casa_bruta
		var renda: Dictionary = _valor_da_casa(mapa, casa, extras)
		for chave: String in CHAVES:
			total[chave] = int(total.get(chave, 0)) + int(renda.get(chave, 0))
	return total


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


# Rendimento da casa com o extra que veio de fora, chave por chave. Extra ausente ou de outro
# tipo é ignorado em vez de derrubar a conta: a soma é só a base do terreno.
static func _valor_da_casa(mapa, casa: Vector2i, extras) -> Dictionary:
	var renda: Dictionary = rendimento_do_tile(_tipo_da_casa(mapa, casa))
	if typeof(extras) != TYPE_DICTIONARY or not extras.has(casa):
		return renda
	var delta_variante = extras[casa]
	if typeof(delta_variante) != TYPE_DICTIONARY:
		return renda
	var delta: Dictionary = delta_variante
	for chave: String in CHAVES:
		renda[chave] = int(renda.get(chave, 0)) + int(delta.get(chave, 0))
	return renda


# Comparação do contrato: comida, produção, ouro, ciência, cultura, nesta ordem. Só
# devolve true quando a primeira casa é estritamente melhor, para o empate ficar estável.
static func _melhor_que(a: Dictionary, b: Dictionary) -> bool:
	for chave: String in CHAVES:
		var valor_a := int(a.get(chave, 0))
		var valor_b := int(b.get(chave, 0))
		if valor_a != valor_b:
			return valor_a > valor_b
	return false
