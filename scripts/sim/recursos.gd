extends RefCounted
# Camada de recurso do mapa: o que nasce na casa, onde nasce e o que a casa passa a render.
#
# Vive separado de jogo.gd pelo mesmo motivo de territorio.gd e melhorias.gd: aqui é leitura
# pura e uma regra de sorteio determinística. O arquivo entra como dicionário já carregado,
# então o painel, a prova e a simulação leem a mesma tabela, sem uma versão do texto e outra
# do clique.
# Carregado por preload: const RECURSOS := preload("res://scripts/sim/recursos.gd")
#
# Tabela (data/sim/recursos.json), na ordem do arquivo:
# trigo        bônus        planície   comum    +1 comida
# pedra        bônus        colina     comum    +1 produção
# peixe        bônus        água       comum    +1 comida, +1 ouro
# veio_de_ouro luxo         colina     incomum  +1 ouro, +1 felicidade
# prata        luxo         colina     incomum  +2 ouro, +1 felicidade
# gemas        luxo         floresta   incomum  +1 ouro, +1 cultura, +1 felicidade
# ferro        estratégico  colina     raro     +1 produção
# cavalos      estratégico  campo      raro     +1 produção
# carvão       estratégico  colina     raro     +2 produção
# especiarias  luxo         floresta   incomum  +1 comida, +1 ouro, +1 felicidade
# marfim       luxo         campo      incomum  +1 ouro, +1 felicidade
# petróleo     estratégico  planície   raro     +1 ouro, +1 produção
#
# Nenhum recurso nasce em montanha: a casa é intransponível e não se trabalha, então o recurso
# nasceria morto e ainda mentiria no mapa. Por isso prata e gemas mudaram de terreno nesta
# revisão: as duas nasciam em montanha na proposta de conteúdo.
#
# O rendimento do recurso usa as cinco chaves da casa, na ordem de territorio.gd, e mais a
# comida: recurso de alimento é comida na casa, não felicidade. A felicidade do luxo não entra
# na casa, ela é contada por cidade em jogo.gd.

const CAMINHO := "res://data/sim/recursos.json"

# Ordem das cinco chaves em todo dicionário que este módulo devolve, igual à de territorio.gd.
const CHAVES := ["comida", "producao", "ouro", "ciencia", "cultura"]

# Vocabulário fechado do contrato, na ordem do arquivo de esquema.
const TIPOS := ["bonus", "luxo", "estrategico"]
const RARIDADES := ["comum", "incomum", "raro"]
const TERRENOS := ["água", "planície", "campo", "floresta", "colina", "montanha"]

# A casa onde nada nasce. Se um dia houver mina de montanha, é esta linha que muda.
const TERRENO_SEM_RECURSO := "montanha"

# Fração das casas do mapa que cada recurso ocupa, por raridade. Com 34x24 são 816 casas, então
# um recurso comum nasce em 10 casas, um incomum em 7 e um raro em 4: os doze somam 81 casas,
# perto de 10% do mapa. A conta é por recurso, não por raridade: é o que garante que todo
# recurso da tabela apareça em partida comum, e não que um tipo coma a cota do outro.
const FRACAO_POR_RARIDADE := {"comum": 0.012, "incomum": 0.0085, "raro": 0.005}

# Cache da tabela carregada do disco: o mapa pede a tabela a cada geração e a suíte gera
# dezenas de mapas na mesma execução.
static var _cache: Dictionary = {}
static var _cache_do_caminho := ""


# Lê o JSON do jogo e devolve id -> recurso, na ordem do arquivo.
static func carregar() -> Dictionary:
	if not _cache.is_empty() and _cache_do_caminho == CAMINHO:
		return _cache
	var lido := carregar_de(CAMINHO)
	if not lido.is_empty():
		_cache = lido
		_cache_do_caminho = CAMINHO
	return lido


# Lê um arquivo qualquer do mesmo formato. Existe separado porque argumento padrão com
# constante não compila neste GDScript, e a prova precisa apontar para caminho inexistente
# sem duplicar a leitura. Qualquer erro devolve dicionário vazio, e quem chama trata vazio
# como "não há recurso".
static func carregar_de(caminho: String) -> Dictionary:
	var saida: Dictionary = {}
	if caminho.is_empty() or not FileAccess.file_exists(caminho):
		return saida
	var bruto: String = FileAccess.get_file_as_string(caminho)
	if bruto.is_empty():
		return saida
	var lista: Variant = JSON.parse_string(bruto)
	if not (lista is Array):
		return saida
	for item_variante in lista:
		if not (item_variante is Dictionary):
			continue
		var item: Dictionary = item_variante
		var recurso_id: String = String(item.get("id", "")).strip_edges()
		if recurso_id.is_empty() or saida.has(recurso_id):
			continue
		var delta := {}
		var bruto_delta: Variant = item.get("rendimento", {})
		var mapa_do_delta: Dictionary = bruto_delta if bruto_delta is Dictionary else {}
		for chave: String in CHAVES:
			delta[chave] = int(mapa_do_delta.get(chave, 0))
		saida[recurso_id] = {
			"id": recurso_id,
			"nome": String(item.get("nome", recurso_id)),
			"tipo": String(item.get("tipo", "")).strip_edges(),
			"terreno": String(item.get("terreno", "")).strip_edges(),
			"raridade": String(item.get("raridade", "")).strip_edges(),
			"rendimento": delta,
			"felicidade": int(mapa_do_delta.get("felicidade", 0)),
		}
	return saida


# Ids na ordem do arquivo. É a ordem do sorteio e a que a prova compara.
static func ids(catalogo: Dictionary) -> Array:
	var saida: Array = []
	for chave_variante in catalogo.keys():
		saida.append(String(chave_variante))
	return saida


static func tem(catalogo: Dictionary, recurso_id: String) -> bool:
	return catalogo.has(recurso_id)


static func nome(catalogo: Dictionary, recurso_id: String) -> String:
	return String(_da(catalogo, recurso_id).get("nome", ""))


static func tipo(catalogo: Dictionary, recurso_id: String) -> String:
	return String(_da(catalogo, recurso_id).get("tipo", ""))


static func terreno(catalogo: Dictionary, recurso_id: String) -> String:
	return String(_da(catalogo, recurso_id).get("terreno", ""))


static func raridade(catalogo: Dictionary, recurso_id: String) -> String:
	return String(_da(catalogo, recurso_id).get("raridade", ""))


static func eh_luxo(catalogo: Dictionary, recurso_id: String) -> bool:
	return tipo(catalogo, recurso_id) == "luxo"


# Quanto o recurso soma à casa, nas cinco chaves de territorio.gd. Id desconhecido devolve
# tudo zerado, e a felicidade do luxo não entra aqui de propósito.
static func rendimento(catalogo: Dictionary, recurso_id: String) -> Dictionary:
	var delta: Dictionary = _da(catalogo, recurso_id).get("rendimento", {})
	var saida := {}
	for chave: String in CHAVES:
		saida[chave] = int(delta.get(chave, 0))
	return saida


# Felicidade que o luxo dá à cidade que alcança a casa. Recurso que não é luxo dá zero.
static func felicidade(catalogo: Dictionary, recurso_id: String) -> int:
	if not eh_luxo(catalogo, recurso_id):
		return 0
	return int(_da(catalogo, recurso_id).get("felicidade", 0))


# Os recursos que cabem nesse terreno, na ordem do arquivo. É o que a colocação consulta.
static func da_casa(catalogo: Dictionary, tipo_da_casa: String) -> Array:
	var saida: Array = []
	for recurso_id: String in ids(catalogo):
		if terreno(catalogo, recurso_id) == tipo_da_casa:
			saida.append(recurso_id)
	return saida


# Quanta casa cada recurso deve ocupar nesse mapa. Público porque a prova confere a conta.
static func quantos(catalogo: Dictionary, recurso_id: String, total_de_casas: int) -> int:
	var raridade_txt := raridade(catalogo, recurso_id)
	if not FRACAO_POR_RARIDADE.has(raridade_txt):
		return 0
	var fracao := float(FRACAO_POR_RARIDADE[raridade_txt])
	return maxi(1, int(round(float(total_de_casas) * fracao)))


# Sorteia onde cada recurso nasce e devolve casa -> id. Determinístico: a mesma semente, o
# mesmo mapa e a mesma tabela dão exatamente o mesmo resultado, em qualquer máquina, porque a
# ordenação usa uma chave inteira própria e o desempate é o índice da casa na varredura.
#
# Regras do sorteio: só nasce no terreno da ficha, nunca em montanha, nunca em casa ocupada, e
# nunca em casa vizinha de outra cópia do mesmo recurso. Casa vizinha de recurso diferente é
# permitida de propósito: encosta de colina com pedra e ferro é o mapa que o jogador quer ver.
static func colocar(catalogo: Dictionary, mapa) -> Dictionary:
	var saida: Dictionary = {}
	if catalogo.is_empty() or mapa == null:
		return saida
	var largura := int(mapa.largura)
	var altura := int(mapa.altura)
	if largura <= 0 or altura <= 0:
		return saida
	var total := largura * altura
	var semente := int(mapa.semente)

	# Casa por terreno, uma varredura só: o mapa é procedural e cada consulta de tipo custa
	# ruído, então perguntar doze vezes por casa seria caro e bobo.
	var casas_por_terreno := {}
	for linha in range(altura):
		for coluna in range(largura):
			var casa := Vector2i(coluna, linha)
			var tipo_da_casa := String(mapa.tipo(casa))
			if tipo_da_casa == TERRENO_SEM_RECURSO:
				continue
			if not casas_por_terreno.has(tipo_da_casa):
				casas_por_terreno[tipo_da_casa] = []
			(casas_por_terreno[tipo_da_casa] as Array).append(casa)

	# Sorteio recurso por recurso, na ordem do arquivo: assim o resultado não depende da ordem
	# em que o dicionário do catálogo devolve as chaves.
	var lista_de_ids := ids(catalogo)
	for indice in range(lista_de_ids.size()):
		var recurso_id: String = lista_de_ids[indice]
		var tipo_do_recurso := terreno(catalogo, recurso_id)
		var casas: Array = casas_por_terreno.get(tipo_do_recurso, [])
		if casas.is_empty():
			continue
		var alvo := mini(quantos(catalogo, recurso_id, total), casas.size())
		var pretendentes: Array = []
		for ordem in range(casas.size()):
			var casa: Vector2i = casas[ordem]
			if saida.has(casa):
				continue
			if _tem_vizinho(saida, mapa, casa, recurso_id):
				continue
			pretendentes.append({
				"chave": _chave(semente, indice, casa, largura),
				"ordem": ordem,
				"casa": casa,
			})
		if pretendentes.is_empty():
			continue
		pretendentes.sort_custom(_comparar)
		# A escolha e feita uma casa por vez, contra o mapa ja com as casas desta rodada: a lista
		# de pretendentes foi montada antes, entao duas casas vizinhas entre si passariam juntas
		# se o espacamento so olhasse para o que veio dos recursos anteriores.
		var postas := 0
		for posicao in range(pretendentes.size()):
			if postas >= alvo:
				break
			var escolhida: Vector2i = (pretendentes[posicao] as Dictionary).casa
			if saida.has(escolhida):
				continue
			if _tem_vizinho(saida, mapa, escolhida, recurso_id):
				continue
			saida[escolhida] = recurso_id
			postas += 1
	return saida


# A casa vizinha já tem esta mesma cópia? Recurso diferente no vizinho pode.
static func _tem_vizinho(saida: Dictionary, mapa, casa: Vector2i, recurso_id: String) -> bool:
	if not mapa.has_method("vizinhos"):
		return false
	for vizinho_variante in mapa.vizinhos(casa):
		var vizinho: Vector2i = vizinho_variante
		if String(saida.get(vizinho, "")) == recurso_id:
			return true
	return false


# Chave inteira do sorteio: mistura semente, índice do recurso e posição da casa. Não usa
# randf nem hash de objeto, então o resultado é o mesmo entre execuções e entre máquinas.
static func _chave(semente: int, indice: int, casa: Vector2i, largura: int) -> int:
	var linear := casa.y * largura + casa.x
	return _misturar(_misturar(semente, indice), linear)


static func _misturar(a: int, b: int) -> int:
	var h := (a * 374761393 + b * 668265263) & 0x7FFFFFFF
	h = (h ^ (h >> 13)) & 0x7FFFFFFF
	h = (h * 1274126177) & 0x7FFFFFFF
	h = (h ^ (h >> 16)) & 0x7FFFFFFF
	return h


# Desempate explícito: chave menor primeiro e, no empate, a casa que veio antes na varredura.
# sem o segundo critério a ordenação não seria determinística.
static func _comparar(a: Dictionary, b: Dictionary) -> bool:
	var chave_a := int(a.chave)
	var chave_b := int(b.chave)
	if chave_a != chave_b:
		return chave_a < chave_b
	return int(a.ordem) < int(b.ordem)


static func _da(catalogo: Dictionary, recurso_id: String) -> Dictionary:
	var achado: Variant = catalogo.get(recurso_id, {})
	return achado if achado is Dictionary else {}
