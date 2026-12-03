extends RefCounted
# Regra pura da visão: quanto cada origem enxerga e qual é a memória do que já foi visto.
# Funções puras: sem estado, sem arquivo, sem sorteio, sem relógio e sem nó de cena, para
# rodar no headless. O módulo não conhece a grade: recebe e devolve casas prontas, e quem
# filtra casa fora do mapa é o jogo, que é o dono do mapa.
# Carregado por preload: const VISAO := preload("res://scripts/sim/visao.gd")
#
# Contrato em docs/estudio/28-contrato-fase-15.md, seção 3: visão sai só da posição das
# unidades e das cidades, e a memória do que já foi visto é o único estado novo da fase.
# Por isso nada aqui guarda nada: o acumulado mora no jogo, que chama fundir a cada turno
# e guarda o retorno.
#
# Escolhas de leitura onde o contrato não fecha a letra, registradas aqui:
# - alcance com raio 0 devolve só o centro, porque a casa da própria origem é visão curta e
#   não ausência de visão; raio negativo devolve lista vazia, porque não existe visão de
#   raio negativo e devolver o centro ali esconderia o erro de conta de quem chamou.
# - visivel não reaplica RAIO_MAXIMO: o teto é regra de quem soma bônus (raio_de e
#   raio_da_cidade) e reaplicar aqui sumiria com o raio que o chamador pediu de propósito.
# - fundir devolve conjunto: o valor de toda chave é true, porque o que importa é a casa
#   estar no conjunto e não o que ela carrega.

const RAIO_DA_UNIDADE := 2
const RAIO_DA_CIDADE := 2
# O batedor custa o mesmo que o guerreiro e bate menos, então o raio maior é o que dá função
# a ele: andar mais longe só vira vantagem quando longe se descobre alguma coisa.
const BONUS_DO_BATEDOR := 1
# Relevo alto enxerga longe. O nível 3 é a montanha e a colina que o ruído de relevo
# empurrou para cima; abaixo disso não muda nada, senão planície e campo já ganhariam bônus
# e o mapa inteiro enxergaria o dobro.
const BONUS_DA_ALTITUDE := 1
const NIVEL_QUE_AUMENTA := 3
# Teto do raio somado: sem ele, batedor no alto passaria de 4 e a névoa deixaria de ser
# decisão, porque uma origem só revelaria meia vizinhança.
const RAIO_MAXIMO := 4


# Distância hexagonal do projeto, a mesma de jogo._distancia_hex e de territorio.gd:
# (abs(dq) + abs(dr) + abs(dq + dr)) / 2 na axial. O triplo soma cada passo de hex duas
# vezes, por isso a divisão inteira por 2: a conta fecha certa sem sort e sem laço.
static func distancia(a: Vector2i, b: Vector2i) -> int:
	var dq := b.x - a.x
	var dr := b.y - a.y
	return int((absi(dq) + absi(dr) + absi(dq + dr)) / 2)


# Todas as casas a distância hexagonal <= raio do centro, centro incluso, sem repetição e
# em ordem estável: y crescente e, dentro da linha, x crescente. A ordem sai do próprio
# laço, sem sort, para duas chamadas iguais devolverem a mesma lista e o desenho da névoa
# não piscar de posição entre um turno e outro.
# raio 0 devolve só o centro e raio negativo devolve lista vazia, escolha documentada no
# topo deste arquivo. A caixa de -raio a raio em x e y basta para conter o hexágono: casa
# com |dx| > raio já tem distância maior que raio pela desigualdade triangular.
static func alcance(centro: Vector2i, raio: int) -> Array:
	var saida := []
	if raio < 0:
		return saida
	for dy: int in range(-raio, raio + 1):
		for dx: int in range(-raio, raio + 1):
			var casa := centro + Vector2i(dx, dy)
			if distancia(centro, casa) <= raio:
				saida.append(casa)
	return saida


# Raio de uma unidade, somando o bônus do batedor e o da altitude e prendendo no teto. O
# tipo vazio é a cidade, que tem função própria logo abaixo: assim cidade não ganha bônus
# de batedor nem por chamada errada. O teto é aplicado no fim, sobre a soma, porque é a
# soma que não pode empilhar.
static func raio_de(tipo: String, nivel: int) -> int:
	var raio := RAIO_DA_UNIDADE
	if tipo == "batedor":
		raio += BONUS_DO_BATEDOR
	if nivel >= NIVEL_QUE_AUMENTA:
		raio += BONUS_DA_ALTITUDE
	return mini(raio, RAIO_MAXIMO)


# Raio da cidade, contado do centro dela. Sem bônus de batedor, porque cidade não é unidade
# de reconhecimento; com o bônus de altitude e o teto, porque a cidade também pode estar
# no alto e a regra de relevo não é privilégio de unidade.
static func raio_da_cidade(nivel: int) -> int:
	var raio := RAIO_DA_CIDADE
	if nivel >= NIVEL_QUE_AUMENTA:
		raio += BONUS_DA_ALTITUDE
	return mini(raio, RAIO_MAXIMO)


# União do alcance de todas as origens: a casa que qualquer origem enxerga está visível. O
# dicionário é o conjunto, com a casa como chave e true como valor, para consulta direta e
# para fundir sem ordenar.
# Cada origem é {"tile": Vector2i, "raio": int}. Origem sem "tile" e origem com raio <= 0
# são ignoradas, porque origem que não enxerga nada não deve nem abrir o laço. É de
# propósito diferente de alcance(tile, 0): aqui o raio já vem de raio_de, cujo mínimo é 2,
# então raio zero só aparece em origem desligada. Origem sem a chave "raio" conta como 0.
static func visivel(origens: Array) -> Dictionary:
	var saida := {}
	for origem_bruta in origens:
		var origem: Dictionary = origem_bruta
		if not origem.has("tile"):
			continue
		var raio := int(origem.get("raio", 0))
		if raio <= 0:
			continue
		var tile: Vector2i = origem["tile"]
		for casa_bruta in alcance(tile, raio):
			var casa: Vector2i = casa_bruta
			saida[casa] = true
	return saida


# A memória do mapa: dicionário novo com as chaves dos dois conjuntos, para o explorado só
# crescer e a visão de agora nunca apagar o que já foi visto. Nenhum dos argumentos é
# tocado, e o retorno é sempre referência nova: quem guarda o explorado pode fundir com a
# visão do turno sem risco de contaminar o conjunto que passou, e o jogo pode guardar o
# retorno direto sem se preocupar com aliasing.
static func fundir(explorado: Dictionary, visivel: Dictionary) -> Dictionary:
	var saida := {}
	for chave in explorado.keys():
		saida[chave] = true
	for chave in visivel.keys():
		saida[chave] = true
	return saida


# A pergunta que a vista faz casa a casa: este conjunto cobre esta casa? Existe para a
# vista e o modelo falarem a mesma língua e para a regra de "está no conjunto" não ser
# reescrita em três lugares com três detalhes diferentes.
static func cobre(conjunto: Dictionary, p: Vector2i) -> bool:
	return conjunto.has(p)


# As casas de "todas" que não estão em "conhecidas", em ordem estável por y e depois x. A
# entrada pode chegar em qualquer ordem (o jogo pode montar a lista andando pelas peças),
# por isso a saída é ordenada aqui, e não na chamada. Casa repetida na entrada mantém a
# ordem de entrada porque a ordenação é por inserção, que é estável, ao contrário de
# sort_custom, cujo empate pode trocar de lugar entre duas chamadas iguais.
static func escondidas(todas: Array, conhecidas: Dictionary) -> Array:
	var saida := []
	for casa_bruta in todas:
		var casa: Vector2i = casa_bruta
		if conhecidas.has(casa):
			continue
		_inserir_ordenada(saida, casa)
	return saida


# Inserção ordenada por y e depois x. A lista é pequena (no máximo uma passada por casa do
# mapa) e a inserção é estável sem custo de ordenar de novo o que já está no lugar.
static func _inserir_ordenada(lista: Array, casa: Vector2i) -> void:
	var indice := lista.size()
	while indice > 0:
		var anterior: Vector2i = lista[indice - 1]
		if anterior.y < casa.y or (anterior.y == casa.y and anterior.x <= casa.x):
			break
		indice -= 1
	lista.insert(indice, casa)
