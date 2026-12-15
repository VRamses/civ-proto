# Condicoes de vitoria e pontuacao de Legado, em matematica pura.
#
# O modulo nao conhece a partida: recebe o retrato em Dictionary, o mesmo que
# `jogo.gd.retrato_para_arquivo()` grava, e devolve Dictionary. Sem sorteio e sem relogio.
# A unica coisa que fica guardada entre duas chamadas e o JSON de data/sim/vitoria.json,
# lido uma vez, para a prova poder comparar duas chamadas iguais.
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
#   Nave        400  (industrial, matemática + as duas) nenhum rendimento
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
# O numero e o do modelo `cultura_900`, que e o modelo ligado hoje: o JSON traz o mesmo
# valor e manda quando existe, e esta constante e a reserva para o arquivo ausente.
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

# ------------------------------------------------------------------ modelos de cultura
#
# Sao dois modelos de vitoria cultural, e qual vale mora em data/sim/vitoria.json, na chave
# `modelo`. Hoje a chave diz `cultura_900`, que e o modelo de sempre: 900 de cultura
# acumulada fecha a partida. O modelo novo, `influencia_por_rival`, e o do Civ V Brave New
# World: a cultura acumulada do dono vira pressao sobre a cultura acumulada de cada rival,
# e a partida so fecha quando o dono domina N rivais e conclui a obra Utopia.
#
# Os dois modelos de cultura ficam no mesmo arquivo, e o `modelo` de cima diz qual vale. Desde
# 08/12/2026 o ligado e o de influencia por rival, com a Utopia fechando a corrida: o HUD, o
# catalogo, a producao da IA e a tela de partida nova passaram a conhecê-lo. A partida prende
# o modelo que comecou com ela, entao virar o JSON nao troca uma partida em andamento.
const ARQUIVO_DA_CONFIGURACAO := "res://data/sim/vitoria.json"

const MODELO_CULTURA_900 := "cultura_900"
const MODELO_INFLUENCIA := "influencia_por_rival"
const MODELOS_CONHECIDOS := [MODELO_CULTURA_900, MODELO_INFLUENCIA]

# Ids das quatro faixas de influencia sobre um rival, da maior para a menor. O nome de tela
# e o fator de cada uma vem do JSON; estes ids sao os que o modulo compara, e a faixa do topo
# e a que domina, seja qual for o fator dela. Sao os nomes do Civ V traduzidos, adaptados ao
# numero de faixas que a corrida daqui precisa: Dominante, Influente, Conhecido, Desconhecido.
const FAIXA_DOMINANTE := "dominante"
const FAIXA_INFLUENTE := "influente"
const FAIXA_CONHECIDO := "conhecido"
const FAIXA_DESCONHECIDO := "desconhecido"

# Quantos rivais o dono precisa dominar para fechar a cultura. O padrao e 1 porque a partida
# de hoje tem um rival so; a chave `rivais_para_dominar` do retrato manda quando a partida
# tiver mais gente, e o modulo nunca pede mais rivais do que existem.
const RIVAIS_PARA_DOMINAR := 1

# Fatores de reserva, iguais aos do JSON: 150% da cultura acumulada do rival para dominar,
# 100% para influenciar, 50% para conhecer. O porque destes tres numeros esta em
# docs/estudio/59, secao 4: nas 20 partidas medidas em docs/estudio/balance-progresso-padrao-
# 20262101.txt, todo jogo que o jogador venceu por cultura terminou com 137% ou mais da
# cultura do rival, e todo jogo em que ele perdeu por cultura terminou com 95% ou menos.
const FATOR_DOMINANTE := 1.5
const FATOR_INFLUENTE := 1.0
const FATOR_CONHECIDO := 0.5

# A obra que fecha a corrida cultural, no lugar do Projeto Utopia do Civ V. O requisito e a
# faixa minima com todos os rivais, que e o analogo das cinco arvores de politica do Civ V:
# a obra so comeca depois de o dono ser influente em todo mundo. O custo de 600 e uma vez e
# meia a nave (400), a maior obra de custo unico do jogo hoje.
const OBRA_DA_UTOPIA := "utopia"
const NOME_DA_UTOPIA := "Utopia"
const CUSTO_DA_UTOPIA := 600
const REQUISITO_DOMINANTE_EM_TODOS := "dominante_com_todos"
const REQUISITO_DA_UTOPIA := "Dominante com todos os rivais"

# O fator do JSON e uma razao; a comparacao e em pontos percentuais inteiros.
const POR_CENTO := 100

static var _configuracao: Dictionary = {}
static var _configuracao_lida := false


# A configuracao dos modelos, lida uma vez. Devolve copia para quem chama nao mexer no que
# ficou guardado; o caminho de dentro usa `_configuracao_bruta`.
static func configuracao() -> Dictionary:
	return _configuracao_bruta().duplicate(true)


static func _configuracao_bruta() -> Dictionary:
	if _configuracao_lida:
		return _configuracao
	_configuracao_lida = true
	_configuracao = carregar_de(ARQUIVO_DA_CONFIGURACAO)
	return _configuracao


# Mesmo formato de tecnologias.gd e melhorias.gd: erro em qualquer passo devolve dicionario
# vazio, e quem chama trata vazio como "vale a constante". So arquivo .json e lido: caminho
# apontado para outra coisa (cena, imagem) nao chega ao parser.
static func carregar_de(caminho: String) -> Dictionary:
	if caminho.is_empty() or not caminho.to_lower().ends_with(".json"):
		return {}
	if not FileAccess.file_exists(caminho):
		return {}
	var bruto: String = FileAccess.get_file_as_string(caminho)
	if bruto.is_empty():
		return {}
	var lido: Variant = JSON.parse_string(bruto)
	if not (lido is Dictionary):
		return {}
	return lido as Dictionary


# O modelo ligado: a chave `modelo` do retrato manda (a prova usa isso para exercitar o
# modelo novo sem ligar a partida), depois a chave do JSON, depois o modelo de hoje.
static func modelo_ativo(estado: Dictionary = {}) -> String:
	var pedido := String(estado.get("modelo", "")).strip_edges()
	if MODELOS_CONHECIDOS.has(pedido):
		return pedido
	var ligado := String(_configuracao_bruta().get("modelo", "")).strip_edges()
	if MODELOS_CONHECIDOS.has(ligado):
		return ligado
	return MODELO_CULTURA_900


static func _bloco_do_modelo(modelo: String) -> Dictionary:
	var bruto: Variant = _configuracao_bruta().get(modelo, {})
	if bruto is Dictionary:
		return bruto as Dictionary
	return {}


# O numero do modelo antigo: 900 de cultura acumulada. Vem do JSON para o arquivo ser a
# fonte do numero que a barra do HUD mostra; sem arquivo vale a constante.
static func cultura_para_vitoria() -> int:
	var pedido := int(_bloco_do_modelo(MODELO_CULTURA_900).get("cultura_para_vitoria", 0))
	if pedido > 0:
		return pedido
	return CULTURA_PARA_VITORIA


# As faixas da maior para a menor, como o modulo compara. Faixa sem id cai fora; se o JSON
# nao trouxer nenhuma valida, valem as quatro de reserva.
static func faixas_da_influencia() -> Array:
	var saida := []
	for bruto in _como_lista(_bloco_do_modelo(MODELO_INFLUENCIA).get("faixas", [])):
		if not (bruto is Dictionary):
			continue
		var faixa: Dictionary = bruto
		var id := String(faixa.get("id", "")).strip_edges()
		if id.is_empty():
			continue
		saida.append({
			"id": id,
			"nome": String(faixa.get("nome", id)),
			"fator": maxf(0.0, float(faixa.get("fator", 0.0))),
		})
	if saida.is_empty():
		saida = _faixas_de_reserva()
	saida.sort_custom(func(a, b): return float(a["fator"]) > float(b["fator"]))
	return saida


static func _faixas_de_reserva() -> Array:
	return [
		{"id": FAIXA_DOMINANTE, "nome": "Dominante", "fator": FATOR_DOMINANTE},
		{"id": FAIXA_INFLUENTE, "nome": "Influente", "fator": FATOR_INFLUENTE},
		{"id": FAIXA_CONHECIDO, "nome": "Conhecido", "fator": FATOR_CONHECIDO},
		{"id": FAIXA_DESCONHECIDO, "nome": "Desconhecido", "fator": 0.0},
	]


static func _por_cento_da_faixa(faixa: Dictionary) -> int:
	return roundi(float(faixa.get("fator", 0.0)) * POR_CENTO)


# A faixa de um ponto percentual: a primeira da lista cujo piso ele alcanca. A lista ja vem
# da maior para a menor, entao 0% cai na ultima, que e a de reserva.
static func _faixa_do_por_cento(faixas: Array, por_cento: int) -> Dictionary:
	for bruto in faixas:
		var faixa: Dictionary = bruto
		if por_cento >= _por_cento_da_faixa(faixa):
			return faixa
	return {"id": FAIXA_DESCONHECIDO, "nome": "Desconhecido", "fator": 0.0}


static func _faixa_por_id(id: String) -> Dictionary:
	for bruto in faixas_da_influencia():
		var faixa: Dictionary = bruto
		if String(faixa.get("id", "")) == id:
			return faixa
	for bruto in _faixas_de_reserva():
		var faixa: Dictionary = bruto
		if String(faixa.get("id", "")) == id:
			return faixa
	return {"id": id, "nome": id, "fator": FATOR_INFLUENTE}


static func _quantos_rivais(estado: Dictionary, dono: int) -> int:
	var total := 0
	for bruto in _ids_dos_jogadores(estado):
		if int(bruto) != dono:
			total += 1
	return total


# Quantos rivais o dono precisa dominar. O retrato manda, depois o JSON, depois a constante;
# o teto e o numero de rivais que existem, para uma partida de dois nao pedir dois rivais.
static func rivais_para_dominar(estado: Dictionary, dono: int) -> int:
	var pedido := int(estado.get("rivais_para_dominar", 0))
	if pedido <= 0:
		pedido = int(_bloco_do_modelo(MODELO_INFLUENCIA).get("rivais_para_dominar", 0))
	if pedido <= 0:
		pedido = RIVAIS_PARA_DOMINAR
	return clampi(pedido, 0, _quantos_rivais(estado, dono))


# A influencia do dono sobre um rival: a cultura acumulada do dono contra a do rival, em
# pontos percentuais, e a faixa em que isso cai. Rival sem cultura acumulada nao divide por
# zero: o piso de 1 ponto faz "1 de cultura contra 0" valer 100%, que e o mesmo que a razao
# diria se o rival tivesse 1 ponto.
static func influencia(estado: Dictionary, dono: int, rival: int) -> Dictionary:
	var cultura: int = _cultura_do_dono(estado, dono)
	var cultura_do_rival: int = _cultura_do_dono(estado, rival)
	var por_cento: int = cultura * POR_CENTO / maxi(1, cultura_do_rival)
	var faixas: Array = faixas_da_influencia()
	var faixa: Dictionary = _faixa_do_por_cento(faixas, por_cento)
	var id := String(faixa.get("id", FAIXA_DESCONHECIDO))
	var dominado := not faixas.is_empty() and id == String((faixas[0] as Dictionary).get("id", ""))
	return {
		"dono": dono,
		"rival": rival,
		"nome": nome_do_dono(estado, rival),
		"cultura": cultura,
		"cultura_do_rival": cultura_do_rival,
		"por_cento": por_cento,
		"faixa": id,
		"faixa_nome": String(faixa.get("nome", id)),
		"dominado": dominado,
	}


# A influencia sobre cada rival, um dicionario por rival, na ordem dos ids do retrato.
static func influencias(estado: Dictionary, dono: int) -> Array:
	var saida := []
	for bruto in _ids_dos_jogadores(estado):
		var rival: int = int(bruto)
		if rival == dono:
			continue
		saida.append(influencia(estado, dono, rival))
	return saida


# Quantos rivais o dono domina: a faixa do topo em cima de cada um deles.
static func rivais_dominados(estado: Dictionary, dono: int) -> int:
	var total := 0
	for bruto in influencias(estado, dono):
		if bool((bruto as Dictionary).get("dominado", false)):
			total += 1
	return total


# A obra que fecha a corrida, como dicionario: o id que a cidade precisa ter em `edificios`,
# o nome de tela, o custo de producao e o requisito de influencia. Numero que nao vier no
# JSON cai na constante, para a obra nunca existir sem custo nem sem requisito.
static func obra_da_utopia() -> Dictionary:
	var bruto: Variant = _bloco_do_modelo(MODELO_INFLUENCIA).get("obra", {})
	var obra: Dictionary = {}
	if bruto is Dictionary:
		obra = bruto as Dictionary
	var id := String(obra.get("id", "")).strip_edges()
	var custo := int(obra.get("custo", 0))
	var requisito := String(obra.get("requisito", "")).strip_edges()
	var requisito_faixa := String(obra.get("requisito_faixa", "")).strip_edges()
	return {
		"id": id if id != "" else OBRA_DA_UTOPIA,
		"nome": String(obra.get("nome", NOME_DA_UTOPIA)),
		"custo": custo if custo > 0 else CUSTO_DA_UTOPIA,
		"requisito": requisito if requisito != "" else REQUISITO_DOMINANTE_EM_TODOS,
		"requisito_texto": String(obra.get("requisito_texto", REQUISITO_DA_UTOPIA)),
		"requisito_faixa": requisito_faixa if requisito_faixa != "" else FAIXA_INFLUENTE,
	}


# O requisito da obra: a faixa minima em cima de todos os rivais, sem rival nenhum nao vale.
static func requisito_da_utopia(estado: Dictionary, dono: int) -> bool:
	var obra: Dictionary = obra_da_utopia()
	if String(obra.get("requisito", "")) != REQUISITO_DOMINANTE_EM_TODOS:
		return false
	var minimo: int = _por_cento_da_faixa(_faixa_por_id(String(obra.get("requisito_faixa", ""))))
	var rivais: Array = influencias(estado, dono)
	if rivais.is_empty():
		return false
	for bruto in rivais:
		if int((bruto as Dictionary).get("por_cento", 0)) < minimo:
			return false
	return true


# A Utopia do dono: se esta concluida, por qual das duas vias, e o requisito cumprido ou nao.
# A obra em si nao entra na condicao de vitoria pelo requisito: quem constroi e que respeita
# o requisito, e a partida de hoje ainda nao tem quem construa.
static func utopia_do_dono(estado: Dictionary, dono: int) -> Dictionary:
	var obra: Dictionary = obra_da_utopia()
	var id := String(obra.get("id", OBRA_DA_UTOPIA))
	var na_cidade: bool = _tem_obra_na_cidade(estado, dono, id)
	var listada: bool = _utopia_listada(estado, dono)
	# A fila vai no retrato como `produzindo` e e o que separa "domina todos e ainda nao
	# comecou a obra" de "domina todos e ja esta erguendo a Utopia".
	var em_producao := false
	for bruto in _cidades_do_dono(estado, dono):
		if String((bruto as Dictionary).get("produzindo", "")) == id:
			em_producao = true
			break
	return {
		"id": id,
		"nome": String(obra.get("nome", NOME_DA_UTOPIA)),
		"custo": int(obra.get("custo", CUSTO_DA_UTOPIA)),
		"concluida": na_cidade or listada,
		"na_cidade": na_cidade,
		"listada": listada,
		"em_producao": em_producao,
		"requisito": String(obra.get("requisito", REQUISITO_DOMINANTE_EM_TODOS)),
		"requisito_texto": String(obra.get("requisito_texto", REQUISITO_DA_UTOPIA)),
		"requisito_cumprido": requisito_da_utopia(estado, dono),
	}


static func _tem_obra_na_cidade(estado: Dictionary, dono: int, id_obra: String) -> bool:
	for bruto in _cidades_do_dono(estado, dono):
		var c: Dictionary = bruto
		for ed_bruto in _como_lista(c.get("edificios", [])):
			if String(ed_bruto) == id_obra:
				return true
	return false


# A segunda via da Utopia: o id do dono na lista `utopia_concluida` do retrato. Existe para o
# instrumento e a prova poderem medir o modelo novo antes de a obra entrar no catalogo.
static func _utopia_listada(estado: Dictionary, dono: int) -> bool:
	for bruto in _como_lista(estado.get("utopia_concluida", [])):
		if bruto is bool or bruto is Dictionary or bruto is Array:
			continue
		if int(bruto) == dono:
			return true
	return false


static func _dono_pelo_nome(estado: Dictionary, nome: String) -> int:
	for bruto in _dicionarios(estado, "jogadores"):
		var j: Dictionary = bruto
		var dono: int = int(j.get("id", -1))
		if dono >= 0 and nome_do_dono(estado, dono) == nome:
			return dono
	return -1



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


# Quanto falta para cada condicao, para o HUD mostrar progresso em vez de numero seco. No
# modelo de influencia a cultura conta rivais dominados, e nao pontos: a barra do HUD de hoje,
# que mostra cultura sobre 900, le o modelo de 900 enquanto ele for o ligado.
static func progresso(estado: Dictionary, dono: int) -> Dictionary:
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
	var cultura: Dictionary
	if modelo_ativo(estado) == MODELO_INFLUENCIA:
		var dominados: int = rivais_dominados(estado, dono)
		var pedidos: int = rivais_para_dominar(estado, dono)
		cultura = {
			"tem": dominados,
			"falta": maxi(0, pedidos - dominados),
			"rivais": influencias(estado, dono),
			"utopia": utopia_do_dono(estado, dono),
			"modelo": MODELO_INFLUENCIA,
		}
	else:
		var cultura_tem: int = _cultura_do_dono(estado, dono)
		cultura = {"tem": cultura_tem, "falta": maxi(0, cultura_para_vitoria() - cultura_tem)}
	return {
		CIENCIA: ciencia,
		CULTURA: cultura,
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
	# Maravilha vale o que a tabela dela já decidiu: o retrato traz os pontos prontos, porque o
	# módulo de vitória não conhece data/sim/maravilhas.json. Arquivo ou partida anterior à fatia
	# A2 não tem a chave, e a ausência é zero ponto, que é o que aquela partida tinha.
	pontos += _pontos_das_maravilhas(estado, dono)
	return pontos


# Pontos de Legado das maravilhas erguidas pelo dono, já somados por quem montou o retrato.
static func _pontos_das_maravilhas(estado: Dictionary, dono: int) -> int:
	var total := 0
	for bruto_obra in estado.get("maravilhas", []):
		if typeof(bruto_obra) != TYPE_DICTIONARY:
			continue
		var obra: Dictionary = bruto_obra
		if int(obra.get("dono", -1)) != dono:
			continue
		total += int(obra.get("pontos", 0))
	return total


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
			var cultura_estado: Dictionary = estado if estado is Dictionary else {}
			if modelo_ativo(cultura_estado) == MODELO_INFLUENCIA:
				var dono: int = _dono_pelo_nome(cultura_estado, nome)
				var dominados: int = rivais_dominados(cultura_estado, dono)
				var pedidos: int = rivais_para_dominar(cultura_estado, dono)
				var alvo: String = "rival" if pedidos == 1 else "rivais"
				var utopia: Dictionary = obra_da_utopia()
				return "%s venceu por cultura: dominou %d de %d %s e concluiu a %s." % [
					nome, dominados, pedidos, alvo, String(utopia.get("nome", NOME_DA_UTOPIA))]
			return "%s venceu por cultura: chegou a %d de cultura acumulada." % [nome, cultura_para_vitoria()]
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
			return _fecha_cultura(estado, dono)
		_:
			return false


# A cultura fecha de um jeito em cada modelo. No de 900 e a conta de sempre; no de influencia
# sao tres condicoes juntas: a partida tem rival, o dono domina os rivais que precisa e a
# Utopia esta concluida. Sem rival nao fecha: uma partida de um jogador so nao da vitoria de
# graca, e sem a Utopia a corrida nao terminou.
static func _fecha_cultura(estado: Dictionary, dono: int) -> bool:
	if modelo_ativo(estado) != MODELO_INFLUENCIA:
		return _cultura_do_dono(estado, dono) >= cultura_para_vitoria()
	if _quantos_rivais(estado, dono) <= 0:
		return false
	if rivais_dominados(estado, dono) < rivais_para_dominar(estado, dono):
		return false
	return bool(utopia_do_dono(estado, dono).get("concluida", false))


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
