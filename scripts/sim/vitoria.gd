# Condicoes de vitoria e pontuacao de Legado, em matematica pura.
#
# O modulo nao conhece a partida: recebe o retrato em Dictionary, o mesmo que
# `jogo.gd.retrato_para_arquivo()` grava, e devolve Dictionary. Sem sorteio, sem relogio e
# sem estado global, para a prova poder comparar duas chamadas iguais.
extends RefCounted
class_name Vitoria

# A arvore da fase 4 tem 30 tecnologias. Quem chega a `META_DE_CIENCIA` venceu por
# ciencia: a meta e menor que a arvore porque com a meta em 30 a vitoria nunca fechava,
# a cultura chegava primeiro e o jogador terminava entre 10 e 13 tecnologias. O 14 e o
# numero medido na fase 10: com a ciencia por turno em 1,5 vez o base, ele e o ponto em
# que a corrida de ciencia fica lado a lado com a de cultura. `JOGO.meta_de_ciencia`
# manda quando a partida informa outro valor.
const TOTAL_DE_TECNOLOGIAS := 30
const META_DE_CIENCIA := 14

# Cultura acumulada que fecha a vitoria cultural. Sai de uma conta de 6 a 8 de cultura
# por turno com duas cidades, que poe a vitoria perto do turno 140 de um limite de 300.
const CULTURA_PARA_VITORIA := 900

const PONTOS_POR_CIDADE := 100
const PONTOS_POR_TECNOLOGIA := 40
const PONTOS_POR_POPULACAO := 5
const PONTOS_POR_TILE := 2
const PONTOS_POR_CULTURA := 10
const PONTOS_POR_OURO := 5

const DOMINACAO := "dominacao"
const CIENCIA := "ciencia"
const CULTURA := "cultura"


# Ordem de prioridade quando duas condicoes fecham no mesmo turno.
static func tipos() -> Array:
	return [DOMINACAO, CIENCIA, CULTURA]


# Avalia a partida inteira. Devolve sempre o legado, mesmo sem vencedor, porque o painel
# de fim e o HUD leem dele antes de a partida acabar.
static func avaliar(estado: Dictionary) -> Dictionary:
	var pontos: Dictionary = legado(estado)
	var ids: Array = _ids_dos_jogadores(estado)
	var vazio := {"fim": false, "tipo": "", "vencedor": -1, "motivo": "", "legado": pontos}
	if ids.is_empty():
		return vazio
	for tipo_bruto in tipos():
		var tipo: String = String(tipo_bruto)
		for dono_bruto in ids:
			var dono: int = int(dono_bruto)
			if not _fecha(estado, dono, tipo):
				continue
			return {
				"fim": true,
				"tipo": tipo,
				"vencedor": dono,
				"motivo": texto_do_motivo(tipo, nome_do_dono(estado, dono), meta_de_ciencia(estado)),
				"legado": pontos,
			}
	return vazio


# A condicao do proprio dono, na ordem de prioridade, ou vazio se ele nao fechou nenhuma.
static func condicao_do_dono(estado: Dictionary, dono: int) -> String:
	for tipo_bruto in tipos():
		var tipo: String = String(tipo_bruto)
		if _fecha(estado, dono, tipo):
			return tipo
	return ""


# Quantas tecnologias fecham a vitoria cientifica. A partida pode passar a propria meta
# no retrato (a ferramenta de balance mede antes de fixar); sem isso vale a constante.
static func meta_de_ciencia(estado: Dictionary) -> int:
	var pedida := int(estado.get("meta_ciencia", 0))
	if pedida > 0:
		return pedida
	return META_DE_CIENCIA


# Quanto falta para cada condicao, para o HUD mostrar progresso em vez de numero seco.
static func progresso(estado: Dictionary, dono: int) -> Dictionary:
	var ciencia_tem: int = _tecnologias_do_dono(estado, dono).size()
	var cultura_tem: int = _cultura_do_dono(estado, dono)
	var rival_restante: int = _restante_do_rival(estado, dono)
	var meta: int = meta_de_ciencia(estado)
	return {
		CIENCIA: {"tem": ciencia_tem, "falta": maxi(0, meta - ciencia_tem)},
		CULTURA: {"tem": cultura_tem, "falta": maxi(0, CULTURA_PARA_VITORIA - cultura_tem)},
		DOMINACAO: {"tem": rival_restante, "falta": rival_restante},
	}


# Legado de todo jogador, para desempate e para o painel de fim.
static func legado(estado: Dictionary) -> Dictionary:
	var saida := {}
	for dono_bruto in _ids_dos_jogadores(estado):
		var dono: int = int(dono_bruto)
		saida[dono] = legado_do_dono(estado, dono)
	return saida


static func legado_do_dono(estado: Dictionary, dono: int) -> int:
	var pontos := 0
	pontos += PONTOS_POR_CIDADE * _cidades_do_dono(estado, dono).size()
	pontos += PONTOS_POR_TECNOLOGIA * _tecnologias_do_dono(estado, dono).size()
	pontos += PONTOS_POR_POPULACAO * _populacao_do_dono(estado, dono)
	pontos += PONTOS_POR_TILE * _tiles_do_dono(estado, dono)
	pontos += _cultura_do_dono(estado, dono) / PONTOS_POR_CULTURA
	pontos += _ouro_do_dono(estado, dono) / PONTOS_POR_OURO
	return pontos


static func texto_do_motivo(tipo: String, nome: String, meta_ciencia := 0) -> String:
	match tipo:
		DOMINACAO:
			return "%s venceu por dominação: o outro lado perdeu a última cidade e a última unidade." % nome
		CIENCIA:
			var meta: int = meta_ciencia if meta_ciencia > 0 else META_DE_CIENCIA
			if meta >= TOTAL_DE_TECNOLOGIAS:
				return "%s venceu por ciência: completou as %d tecnologias da árvore." % [nome, TOTAL_DE_TECNOLOGIAS]
			return "%s venceu por ciência: completou a meta de %d tecnologias da árvore de %d." % [nome, meta, TOTAL_DE_TECNOLOGIAS]
		CULTURA:
			return "%s venceu por cultura: chegou a %d de cultura acumulada." % [nome, CULTURA_PARA_VITORIA]
		_:
			return ""


static func nome_do_dono(estado: Dictionary, dono: int) -> String:
	for bruto in _dicionarios(estado, "jogadores"):
		var j: Dictionary = bruto
		if int(j.get("id", -1)) == dono:
			var nome := String(j.get("nome", ""))
			return nome if nome != "" else "Jogador %d" % dono
	return "Jogador %d" % dono


static func _fecha(estado: Dictionary, dono: int, tipo: String) -> bool:
	match tipo:
		DOMINACAO:
			return _restante_do_rival(estado, dono) == 0
		CIENCIA:
			return _tecnologias_do_dono(estado, dono).size() >= meta_de_ciencia(estado)
		CULTURA:
			return _cultura_do_dono(estado, dono) >= CULTURA_PARA_VITORIA
		_:
			return false


# Cidades e unidades que ainda restam a todos os outros jogadores, ou -1 quando nao ha
# adversario, para nao dar vitoria de graca a uma partida de um jogador so.
static func _restante_do_rival(estado: Dictionary, dono: int) -> int:
	var restante := 0
	var adversarios := 0
	for outro_bruto in _ids_dos_jogadores(estado):
		var outro: int = int(outro_bruto)
		if outro == dono:
			continue
		adversarios += 1
		restante += _cidades_do_dono(estado, outro).size()
		restante += _unidades_do_dono(estado, outro).size()
	return restante if adversarios > 0 else -1


static func _ids_dos_jogadores(estado: Dictionary) -> Array:
	var ids := []
	for bruto in _dicionarios(estado, "jogadores"):
		var j: Dictionary = bruto
		var dono: int = int(j.get("id", ids.size()))
		if not ids.has(dono):
			ids.append(dono)
	return ids


static func _cidades_do_dono(estado: Dictionary, dono: int) -> Array:
	var saida := []
	for bruto in _dicionarios(estado, "cidades"):
		var c: Dictionary = bruto
		if int(c.get("dono", -1)) == dono:
			saida.append(c)
	return saida


static func _unidades_do_dono(estado: Dictionary, dono: int) -> Array:
	var saida := []
	for bruto in _dicionarios(estado, "unidades"):
		var u: Dictionary = bruto
		if int(u.get("dono", -1)) == dono:
			saida.append(u)
	return saida


static func _populacao_do_dono(estado: Dictionary, dono: int) -> int:
	var total := 0
	for bruto in _cidades_do_dono(estado, dono):
		var c: Dictionary = bruto
		total += maxi(0, int(c.get("populacao", 0)))
	return total


static func _tiles_do_dono(estado: Dictionary, dono: int) -> int:
	var total := 0
	for bruto in _cidades_do_dono(estado, dono):
		var c: Dictionary = bruto
		total += _como_lista(c.get("tiles", [])).size()
	return total


# O retrato guarda o que foi pesquisado em `pesquisa[dono].concluidas`, mas o jogador do
# retrato tambem pode carregar a lista direto em `tecnologias`. As duas formas valem, e o
# id de tecnologia entra uma vez so, para id repetido nao virar vitoria.
static func _tecnologias_do_dono(estado: Dictionary, dono: int) -> Array:
	var saida := []
	var bruto: Array = []
	var pesquisa: Dictionary = estado.get("pesquisa", {}) as Dictionary
	if pesquisa.has(dono):
		var bloco = pesquisa[dono]
		if bloco is Dictionary:
			bruto = _como_lista((bloco as Dictionary).get("concluidas", []))
	elif pesquisa.has(str(dono)):
		var bloco_texto = pesquisa[str(dono)]
		if bloco_texto is Dictionary:
			bruto = _como_lista((bloco_texto as Dictionary).get("concluidas", []))
	if bruto.is_empty():
		for jogador_bruto in _dicionarios(estado, "jogadores"):
			var j: Dictionary = jogador_bruto
			if int(j.get("id", -1)) == dono:
				bruto = _como_lista(j.get("tecnologias", []))
				break
	for item in bruto:
		if not saida.has(item):
			saida.append(item)
	return saida


static func _cultura_do_dono(estado: Dictionary, dono: int) -> int:
	# O placar é a cultura acumulada, e não o saldo: o saldo cai quando o território cresce.
	# Estado antigo, sem o placar, usa o saldo para a avaliação não zerar.
	for jogador_bruto in _dicionarios(estado, "jogadores"):
		var j: Dictionary = jogador_bruto
		if int(j.get("id", -1)) != dono:
			continue
		if j.has("cultura_total"):
			return maxi(0, int(j.get("cultura_total", 0)))
		return maxi(0, int(j.get("cultura", 0)))
	return 0


static func _ouro_do_dono(estado: Dictionary, dono: int) -> int:
	return _campo_do_jogador(estado, dono, "ouro")


static func _campo_do_jogador(estado: Dictionary, dono: int, campo: String) -> int:
	for jogador_bruto in _dicionarios(estado, "jogadores"):
		var j: Dictionary = jogador_bruto
		if int(j.get("id", -1)) == dono:
			return maxi(0, int(j.get(campo, 0)))
	return 0


static func _lista(estado: Dictionary, chave: String) -> Array:
	var bruto = estado.get(chave, [])
	if bruto is Array:
		return bruto as Array
	return []


# O estado vem de arquivo, entao entrada malformada e possivel: uma lista que carrega
# texto no meio nao pode derrubar a avaliacao nem a pontuacao.
static func _dicionarios(estado: Dictionary, chave: String) -> Array:
	var saida := []
	for bruto in _lista(estado, chave):
		if bruto is Dictionary:
			saida.append(bruto)
	return saida


static func _como_lista(valor: Variant) -> Array:
	if valor is Array:
		return valor as Array
	return []
