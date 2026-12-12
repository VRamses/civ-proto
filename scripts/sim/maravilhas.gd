extends RefCounted
# Camada da maravilha: a obra única do mundo, o que ela exige, o que rende e quanto vale no Legado.
#
# Vive separado de jogo.gd pelo mesmo motivo de recursos.gd e melhorias.gd: aqui é leitura pura da
# tabela e das listas que o estado do mundo já tem. O arquivo entra como dicionário já carregado,
# então painel, prova e simulação leem a mesma tabela, sem uma versão do texto e outra do clique.
# Carregado por preload: const MARAVILHAS := preload("res://scripts/sim/maravilhas.gd")
#
# Tabela (data/sim/maravilhas.json), na ordem do arquivo:
# grandes_piramides     200  alvenaria     sem rendimento
# farol_alexandria      220  navegacao     sem rendimento
# jardins_suspensos     250  matematica    +2 felicidade
# maquina_antikythera   350  astronomia    +2 ciência
# universidade_oxford   400  filosofia     +2 ciência
# catedral_notre_dame   450  teologia      +2 cultura, +2 felicidade
#
# Três decisões que valem escrita:
#
# 1. Maravilha é única no mundo, não por dono. A lista `maravilhas` do mundo guarda a entrada
#    {"id", "dono", "cidade", "turno"} de cada uma erguida, e a consulta `erguida()` é a regra de
#    "já construída" para todo mundo: quem chega depois perde o item da fila e recebe o aviso.
#    Edifício com `peca_unica` é único por dono; maravilha é uma só no mapa, que é a diferença do
#    Civ V e a razão de o rival correr com o jogador.
# 2. O Legado da maravilha sai do custo, sem campo novo. `custo / 20` com piso de 5 dá 10 para as
#    Pirâmides, 12 para o Farol, 17 para Oxford e 22 para Notre Dame: obra cara vale mais, e o
#    valor é derivado da tabela em vez de virar um segundo número para manter em dia. O contrato
#    de `data/schema/v2.json` já fecha as cinco chaves da maravilha justamente para não inventar
#    campo de efeito em prosa.
# 3. O rendimento usa as cinco chaves da obra (ouro, ciência, cultura, produção, felicidade), e
#    não as cinco da casa: maravilha é obra, é medida na moeda do edifício. Ela soma no rendimento
#    do império (ouro, ciência, cultura), na produção da cidade que a ergueu e na felicidade dela.

const CAMINHO := "res://data/sim/maravilhas.json"

# Ordem das cinco chaves em todo dicionário que este módulo devolve, igual à de edificios.json.
const CHAVES := ["ouro", "ciencia", "cultura", "producao", "felicidade"]

# Nome de cada chave na tela. O painel e o aviso escrevem por aqui, para não existirem duas
# grafias do mesmo rendimento.
const NOMES_DAS_CHAVES := {
	"ouro": "Ouro", "ciencia": "Ciência", "cultura": "Cultura",
	"producao": "Produção", "felicidade": "Felicidade",
}

# Um ponto de Legado a cada 20 de custo, com piso de 5: a maravilha mais barata da tabela ainda
# vale alguma coisa no placar.
const CUSTO_POR_PONTO_DE_LEGADO := 20
const LEGADO_MINIMO := 5

# Cache da tabela carregada do disco: o estado do mundo e a prova pedem a tabela muitas vezes na
# mesma execução.
static var _cache: Dictionary = {}
static var _cache_do_caminho := ""


# Lê o JSON do jogo e devolve id -> maravilha, na ordem do arquivo.
static func carregar() -> Dictionary:
	if not _cache.is_empty() and _cache_do_caminho == CAMINHO:
		return _cache
	var lido := carregar_de(CAMINHO)
	if not lido.is_empty():
		_cache = lido
		_cache_do_caminho = CAMINHO
	return lido


# Lê um arquivo qualquer do mesmo formato. Existe separado porque argumento padrão com constante
# não compila neste GDScript, e a prova precisa apontar para caminho inexistente sem duplicar a
# leitura. Qualquer erro devolve dicionário vazio, e quem chama trata vazio como mundo sem
# maravilha em vez de derrubar a partida.
static func carregar_de(caminho: String) -> Dictionary:
	var saida := {}
	if not FileAccess.file_exists(caminho):
		push_error("não achei " + caminho)
		return saida
	var bruto := FileAccess.get_file_as_string(caminho)
	var dados = JSON.parse_string(bruto)
	if typeof(dados) != TYPE_ARRAY:
		push_error("json inválido em " + caminho)
		return saida
	for item in dados:
		if typeof(item) != TYPE_DICTIONARY:
			push_error("maravilha que não é dicionário em " + caminho)
			continue
		var ficha: Dictionary = item
		var id := String(ficha.get("id", "")).strip_edges()
		if id.is_empty() or saida.has(id):
			push_error("maravilha sem id ou repetida em " + caminho)
			continue
		saida[id] = ficha
	return saida


# A ficha da maravilha, ou dicionário vazio quando o id não existe na tabela.
static func ficha(catalogo: Dictionary, id: String) -> Dictionary:
	if not catalogo.has(id):
		return {}
	var d: Dictionary = catalogo[id]
	return d


static func existe(catalogo: Dictionary, id: String) -> bool:
	return catalogo.has(id)


static func nome(catalogo: Dictionary, id: String) -> String:
	return String(ficha(catalogo, id).get("nome", id))


static func custo(catalogo: Dictionary, id: String) -> int:
	return int(ficha(catalogo, id).get("custo", 0))


# A tecnologia que libera a maravilha. Vazio quer dizer maravilha disponível desde o turno 1, e o
# contrato não permite: toda ficha do arquivo declara a sua.
static func tecnologia(catalogo: Dictionary, id: String) -> String:
	return String(ficha(catalogo, id).get("requer_tecnologia", ""))


# Um item do rendimento da maravilha, zero quando o id não existe.
static func rendimento(catalogo: Dictionary, id: String, chave: String) -> int:
	var rend: Dictionary = ficha(catalogo, id).get("rendimento", {})
	return int(rend.get(chave, 0))


# As cinco chaves sempre presentes, na ordem de CHAVES: é o que o painel e o aviso leem.
static func rendimento_do_item(catalogo: Dictionary, id: String) -> Dictionary:
	var saida := {}
	for chave in CHAVES:
		saida[chave] = rendimento(catalogo, id, String(chave))
	return saida


# Quantos pontos de Legado a maravilha vale depois de erguida.
static func pontos_de_legado(catalogo: Dictionary, id: String) -> int:
	var c := custo(catalogo, id)
	if c <= 0:
		return 0
	return maxi(LEGADO_MINIMO, c / CUSTO_POR_PONTO_DE_LEGADO)


# O rendimento da maravilha em texto curto, para o aviso e para a dica do painel. Sem rendimento
# devolve "sem rendimento", que é a verdade das Pirâmides e do Farol nesta tabela.
static func texto_da_renda(catalogo: Dictionary, id: String) -> String:
	var partes := []
	for chave in CHAVES:
		var valor := rendimento(catalogo, id, String(chave))
		if valor <= 0:
			continue
		partes.append("%s +%d" % [String(NOMES_DAS_CHAVES.get(String(chave), String(chave))), valor])
	if partes.is_empty():
		return "sem rendimento"
	return ", ".join(partes)


# A entrada da maravilha na lista do mundo, ou dicionário vazio quando ela ainda não existe. A
# lista é a fonte única de "já construída": não existe marca na cidade nem no dono.
static func erguida(lista: Array, id: String) -> Dictionary:
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var entrada: Dictionary = bruto
		if String(entrada.get("id", "")) == id:
			return entrada
	return {}


static func construida(lista: Array, id: String) -> bool:
	return not erguida(lista, id).is_empty()


# Quem ergueu a maravilha, ou -1 quando ninguém ergueu. É o número que o motivo do bloqueio usa.
static func dono_da_maravilha(lista: Array, id: String) -> int:
	var entrada := erguida(lista, id)
	if entrada.is_empty():
		return -1
	return int(entrada.get("dono", -1))


# As entradas do dono, na ordem em que a lista do mundo as guarda.
static func do_dono(lista: Array, dono: int) -> Array:
	var saida := []
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var entrada: Dictionary = bruto
		if int(entrada.get("dono", -1)) == dono:
			saida.append(entrada)
	return saida


# As entradas erguidas por esta cidade, na ordem da lista do mundo. É o que soma produção e
# felicidade na cidade que pagou a obra.
static func da_cidade(lista: Array, cidade_id: int) -> Array:
	var saida := []
	for bruto in lista:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var entrada: Dictionary = bruto
		if int(entrada.get("cidade", -1)) == cidade_id:
			saida.append(entrada)
	return saida


# Quanto o conjunto de entradas rende numa chave. A soma é a mesma para o império e para a
# cidade: quem separa por dono ou por cidade é quem chama.
static func soma(entradas: Array, catalogo: Dictionary, chave: String) -> int:
	var total := 0
	for bruto in entradas:
		var entrada: Dictionary = bruto
		total += rendimento(catalogo, String(entrada.get("id", "")), chave)
	return total


# O total de pontos de Legado das maravilhas do dono.
static func legado_do_dono(lista: Array, catalogo: Dictionary, dono: int) -> int:
	var total := 0
	for bruto in do_dono(lista, dono):
		var entrada: Dictionary = bruto
		total += pontos_de_legado(catalogo, String(entrada.get("id", "")))
	return total


# A entrada nova que o mundo guarda quando a obra fica de pé.
static func entrada_nova(id: String, dono: int, cidade_id: int, turno: int) -> Dictionary:
	return {"id": id, "dono": int(dono), "cidade": int(cidade_id), "turno": int(turno)}
