# Condicoes de vitoria e pontuacao de Legado, em matematica pura.
#
# O modulo nao conhece a partida: recebe o retrato em Dictionary, o mesmo que
# `jogo.gd.retrato_para_arquivo()` grava, e devolve Dictionary. Sem sorteio, sem relogio e
# sem estado global, para a prova poder comparar duas chamadas iguais.
extends RefCounted
class_name Vitoria

# A arvore tem 48 tecnologias depois das eras moderna, contemporanea e futuro. Quem chega a
# `META_DE_CIENCIA` venceu por
# ciencia: a meta e menor que a arvore porque com a meta em 30 a vitoria nunca fechava,
# a cultura chegava primeiro e o jogador terminava entre 10 e 13 tecnologias. O 14 e o
# numero medido na fase 10: com a ciencia por turno em 1,5 vez o base, ele e o ponto em
# que a corrida de ciencia fica lado a lado com a de cultura. `JOGO.meta_de_ciencia`
# manda quando a partida informa outro valor.
const TOTAL_DE_TECNOLOGIAS := 48
const META_DE_CIENCIA := 14

# Modo construção: a vitória por ciência deixa de contar tecnologias e passa a exigir as
# obras da corrida erguidas nas cidades. E o modelo do Civ V, onde a corrida espacial se ganha
# construindo as peças e não pesquisando a árvore inteira: a pesquisa vira meio, e a
# produção vira o custo real, o que faz a corrida competir com a tropa.
# A lista mora no retrato, na chave `obras_da_corrida`, então a partida e o instrumento
# podem trocar quais obras valem sem mexer neste módulo; sem lista no retrato vale a
# constante. A chave `vitoria_construcao` ausente no retrato mantém o modo antigo, para o
# save anterior e a prova antiga continuarem valendo sem conversão.
#
# Quais obras: o conjunto padrão é a escada de viés científico do dono, pedida na rodada 46.
# Cada degrau é de uma era, custa mais que o anterior e rende mais ciência por turno, e a nave
# fecha a escada: peça única, de alto custo produtivo, que não rende nada e existe para ganhar
# a partida. Ela não pede tecnologia própria, pede as duas obras anteriores erguidas na
# partida, que é a mesma forma da peça espacial do Civ V: o último degrau depende dos outros.
#
#   Biblioteca   45  (antiga, sem tecnologia)          ciência 2
#   Academia    140  (medieval, filosofia)             ciência 3
#   Nave Espacial 400  (industrial, matemática + as duas) nenhum rendimento
#
# São 585 de produção no total, e a nave sozinha é 400, ou 68% disso. O custo da nave é a
# alavanca de balance da corrida e foi medido: 320 fechava por ciência em 27 de 40 partidas,
# e 400 fechou em 19 de 40 contra 19 por cultura, em docs/estudio/52, seção 6. Com a árvore
# de 48 tecnologias, 400 fechou em 8 de 20 contra 12 por cultura, em docs/estudio/53.
# 400 passa do teto da era industrial (320) porque a nave é `peca_unica` e o contrato de
# dados dá a ela o teto próprio de 480; as outras 33 edificações seguem presas à faixa da era,
# que hoje vai até 470 na era do futuro (docs/estudio/53).
#
# A escada não usa os prédios científicos fundos (Universidade, Observatório) porque o
# instrumento mediu que eles chegam depois de a cultura fechar a partida: o conjunto
# temático inteiro mediu 0 de 20 duas vezes, em docs/estudio/52. Sem lista no retrato vale
# esta constante; `--obras=` e a chave `obras_da_corrida` trocam sem mexer no módulo.
const OBRAS_DA_CORRIDA := ["biblioteca", "academia", "nave"]

# Nome de tela das obras, para o motivo e o painel de fim citarem o que foi erguido. Fica
# aqui também o nome do conjunto antigo, que continua valendo por `--obras=` ou pela chave
# `obras_da_corrida` do retrato. Obra que não está aqui é citada pelo próprio id, que é o
# que sobra sem catálogo à mão.
const NOMES_DAS_OBRAS := {
	"biblioteca": "Biblioteca",
	"escola_escribas": "Escola de Escribas",
	"forja": "Forja",
	"mercado": "Mercado",
	"academia": "Academia",
	"aqueduto": "Aqueduto",
	"universidade": "Universidade",
	"observatorio": "Observatório",
	"fabrica": "Fábrica",
	"estacao_ferroviaria": "Estação Ferroviária",
	"nave": "Nave Espacial",
}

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
				"motivo": texto_do_motivo(tipo, nome_do_dono(estado, dono), meta_de_ciencia(estado), estado),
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


# A partida está no modo construção? Sem a chave no retrato o modo é o antigo, de contagem
# de tecnologias: é o que deixa save gravado antes do modo existir abrir com o mesmo fim.
static func usa_construcao(estado: Dictionary) -> bool:
	return bool(estado.get("vitoria_construcao", false))


# Quais obras fecham a vitória nesta partida, como lista de ids. Aceita id solto, que é o
# que vem do arquivo salvo, e dicionário com id e nome, que é o que a partida manda para o
# motivo poder citar o nome de tela em vez do id.
static func obras_da_corrida(estado: Dictionary) -> Array:
	var saida := []
	for bruto in _como_lista(estado.get("obras_da_corrida", [])):
		var id := _id_da_obra(bruto)
		if id != "" and not saida.has(id):
			saida.append(id)
	if saida.is_empty():
		return OBRAS_DA_CORRIDA.duplicate()
	return saida


# As obras da lista que o dono já ergueu, sem repetir: duas universidades, em duas cidades,
# contam uma obra só, que é o que a corrida do Civ V faz com as peças repetidas da nave.
static func obras_do_dono(estado: Dictionary, dono: int) -> Array:
	var pedidas: Array = obras_da_corrida(estado)
	var feitas := []
	for cidade_bruta in _cidades_do_dono(estado, dono):
		var c: Dictionary = cidade_bruta
		for ed_bruto in _como_lista(c.get("edificios", [])):
			var ed := String(ed_bruto)
			if pedidas.has(ed) and not feitas.has(ed):
				feitas.append(ed)
	feitas.sort()
	return feitas


static func _id_da_obra(bruto: Variant) -> String:
	if bruto is Dictionary:
		return String((bruto as Dictionary).get("id", ""))
	if bruto is String or bruto is StringName:
		return String(bruto)
	return ""


static func _nome_da_obra(estado: Dictionary, id: String) -> String:
	for bruto in _como_lista(estado.get("obras_da_corrida", [])):
		if bruto is Dictionary and String((bruto as Dictionary).get("id", "")) == id:
			var nome := String((bruto as Dictionary).get("nome", ""))
			if nome != "":
				return nome
	return String(NOMES_DAS_OBRAS.get(id, id))


# Quanto falta para cada condicao, para o HUD mostrar progresso em vez de numero seco.
static func progresso(estado: Dictionary, dono: int) -> Dictionary:
	var cultura_tem: int = _cultura_do_dono(estado, dono)
	var rival_restante: int = _restante_do_rival(estado, dono)
	var ciencia: Dictionary
	if usa_construcao(estado):
		var obras: Array = obras_da_corrida(estado)
		var feitas: Array = obras_do_dono(estado, dono)
		ciencia = {
			"tem": feitas.size(), "falta": maxi(0, obras.size() - feitas.size()),
			"obras": obras.size(), "feitas": feitas, "construcao": true,
		}
	else:
		var ciencia_tem: int = _tecnologias_do_dono(estado, dono).size()
		var meta: int = meta_de_ciencia(estado)
		ciencia = {"tem": ciencia_tem, "falta": maxi(0, meta - ciencia_tem), "construcao": false}
	return {
		CIENCIA: ciencia,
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


static func texto_do_motivo(tipo: String, nome: String, meta_ciencia := 0, estado := {}) -> String:
	match tipo:
		DOMINACAO:
			return "%s venceu por dominação: o outro lado perdeu a última cidade e a última unidade." % nome
		CIENCIA:
			var retrato: Dictionary = estado if estado is Dictionary else {}
			if usa_construcao(retrato):
				var obras: Array = obras_da_corrida(retrato)
				var nomes := []
				for id_bruto in obras:
					nomes.append(_nome_da_obra(retrato, String(id_bruto)))
				return "%s venceu por ciência: ergueu as %d obras da corrida (%s)." % [
					nome, obras.size(), ", ".join(nomes)]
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
			if usa_construcao(estado):
				return obras_do_dono(estado, dono).size() >= obras_da_corrida(estado).size()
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
