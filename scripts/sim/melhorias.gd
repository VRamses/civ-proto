extends RefCounted
# Camada de dado das melhorias de terreno: o que o trabalhador ergue na casa, em que
# terreno cabe, qual tecnologia abre e quanto a casa passa a render.
#
# Vive separado de jogo.gd pelo mesmo motivo de territorio.gd e tecnologias.gd: aqui é
# leitura pura. O arquivo entra como dicionário já carregado, então o painel, a prova e a
# simulação leem a mesma tabela, sem uma versão do texto e outra do clique.
# Carregado por preload: const MELHORIAS := preload("res://scripts/sim/melhorias.gd")
#
# Tabela (data/sim/melhorias.json):
# fazenda   +1 comida    planície, campo   agricultura  4 turnos
# mina      +1 produção  colina            mineracao    5 turnos
# serraria  +1 produção  floresta          alvenaria    6 turnos
# pasto     +1 produção  planície, campo   pastoreio    3 turnos
# estrada   movimento 1  planície, campo, colina, floresta  alvenaria  3 turnos
# porto     +1 comida +1 ouro, só na costa  navegacao   5 turnos
# O delta é sempre positivo: melhoria que não muda a conta da casa não é melhoria, é enfeite.
#
# Duas melhorias não são só rendimento:
# - `movimento` é o custo que a casa passa a ter quando a melhoria está nela. A estrada vale 1, e
#   quem lê é jogo.custo_do_passo, que fica com o menor entre o terreno e a estrada. Sem o campo,
#   custo_de_movimento devolve 0 e a casa segue o terreno.
# - `costa` diz que a melhoria só cabe em casa encostada na água. O porto nasce na costa porque o
#   trabalhador é peça de terra: obra em casa de água não teria quem a erguesse.

const CAMINHO := "res://data/sim/melhorias.json"
const TERRITORIO := preload("res://scripts/sim/territorio.gd")

# Ordem das cinco chaves em todo dicionário que este módulo devolve, igual à de territorio.gd.
const CHAVES := ["comida", "producao", "ouro", "ciencia", "cultura"]

# Turnos de obra: o piso impede obra instantânea e o teto impede obra que nunca termina.
const TURNOS_MINIMO := 1
const TURNOS_MAXIMO := 12


# Lê o JSON do jogo e devolve id -> melhoria.
static func carregar() -> Dictionary:
	return carregar_de(CAMINHO)


# Lê um arquivo qualquer do mesmo formato. Existe separado porque argumento padrão com
# constante não compila neste GDScript (a chamada sem argumento vira erro de parse), e a prova
# precisa apontar para caminho inexistente sem duplicar a leitura.
# Qualquer erro devolve dicionário vazio, e quem chama trata vazio como "não há melhoria".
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
		var melhoria_id: String = String(item.get("id", "")).strip_edges()
		if melhoria_id.is_empty() or saida.has(melhoria_id):
			continue
		var onde: Array = []
		for onde_variante in item.get("onde", []):
			var tipo: String = String(onde_variante).strip_edges()
			if not tipo.is_empty() and not onde.has(tipo):
				onde.append(tipo)
		var delta := {}
		for chave: String in CHAVES:
			delta[chave] = int(item.get(chave, 0))
		saida[melhoria_id] = {
			"id": melhoria_id,
			"nome": String(item.get("nome", melhoria_id)),
			"requer": String(item.get("requer", "")).strip_edges(),
			"turnos": int(item.get("turnos", 0)),
			"onde": onde,
			"rendimento": delta,
			"movimento": maxi(0, int(item.get("movimento", 0))),
			"costa": bool(item.get("costa", false)),
		}
	return saida


# Ids na ordem do arquivo. É a ordem da lista no painel e a que a prova compara.
static func ids(melhorias: Dictionary) -> Array:
	var saida: Array = []
	for chave_variante in melhorias.keys():
		saida.append(String(chave_variante))
	return saida


# A melhoria existe na tabela?
static func tem(melhorias: Dictionary, melhoria_id: String) -> bool:
	return melhorias.has(melhoria_id)


static func nome(melhorias: Dictionary, melhoria_id: String) -> String:
	return String(_da(melhorias, melhoria_id).get("nome", ""))


# Tecnologia que abre a melhoria. Vazio é melhoria sem exigência, e a prova cobra que não haja.
static func requer(melhorias: Dictionary, melhoria_id: String) -> String:
	return String(_da(melhorias, melhoria_id).get("requer", ""))


static func turnos(melhorias: Dictionary, melhoria_id: String) -> int:
	return int(_da(melhorias, melhoria_id).get("turnos", 0))


# Terrenos onde a melhoria cabe, na ordem do arquivo.
static func onde(melhorias: Dictionary, melhoria_id: String) -> Array:
	return (Array(_da(melhorias, melhoria_id).get("onde", [])) as Array).duplicate()


# Quanto a melhoria soma à casa, nas cinco chaves. Id desconhecido devolve tudo zerado.
static func rendimento(melhorias: Dictionary, melhoria_id: String) -> Dictionary:
	var delta: Dictionary = _da(melhorias, melhoria_id).get("rendimento", {})
	var saida := {}
	for chave: String in CHAVES:
		saida[chave] = int(delta.get(chave, 0))
	return saida


# Custo de movimento que a casa passa a ter com a melhoria em cima. Zero quer dizer que a
# melhoria não mexe no movimento e a casa segue o terreno; é o caso de todas menos a estrada.
static func custo_de_movimento(melhorias: Dictionary, melhoria_id: String) -> int:
	return maxi(0, int(_da(melhorias, melhoria_id).get("movimento", 0)))


# A melhoria só cabe em casa encostada na água? O porto é a única de hoje.
static func exige_costa(melhorias: Dictionary, melhoria_id: String) -> bool:
	return bool(_da(melhorias, melhoria_id).get("costa", false))


# O que as melhorias que cabem nesse terreno são, na ordem do arquivo. É o que o painel
# oferece quando o trabalhador está em cima da casa.
static func da_casa(melhorias: Dictionary, tipo: String) -> Array:
	var saida: Array = []
	for melhoria_id_variante in ids(melhorias):
		var melhoria_id := String(melhoria_id_variante)
		if onde(melhorias, melhoria_id).has(tipo):
			saida.append(melhoria_id)
	return saida


# Rendimento da casa com a melhoria em cima: base do terreno mais o delta. Casa sem melhoria
# (id vazio) devolve exatamente a base, então jogo.gd pode chamar sempre esta função em vez de
# perguntar antes se há melhoria.
static func rendimento_do_tile(melhorias: Dictionary, tipo: String, melhoria_id: String) -> Dictionary:
	var base: Dictionary = TERRITORIO.rendimento_do_tile(tipo)
	if melhoria_id.is_empty() or not melhorias.has(melhoria_id):
		return base
	var delta: Dictionary = rendimento(melhorias, melhoria_id)
	for chave: String in CHAVES:
		base[chave] = int(base.get(chave, 0)) + int(delta.get(chave, 0))
	return base


# A regra inteira em uma resposta só, no formato que o painel já sabe ler (pode + motivo).
# Quem decide é esta função: a simulação recusa com o motivo dela e o painel escreve o mesmo
# motivo na ajuda, então não existem duas versões da regra.
# melhoria_da_casa é o id que já está na casa, ou "" quando a casa está limpa.
# encosta_na_agua diz se a casa tem água vizinha: é o que o porto exige, e quem sabe a resposta é
# o mapa, nunca este módulo. Casa encostada é casa com pelo menos uma vizinha de água.
static func pode_construir(melhorias: Dictionary, melhoria_id: String, tipo: String,
		concluidas: Array, melhoria_da_casa: String = "",
		encosta_na_agua: bool = false) -> Dictionary:
	if not melhorias.has(melhoria_id):
		return {"pode": false, "motivo": "melhoria inexistente"}
	if tipo.is_empty() or tipo == "montanha":
		return {"pode": false, "motivo": "não se constrói aqui"}
	if tipo == "água":
		return {"pode": false, "motivo": "não se constrói na água"}
	if not onde(melhorias, melhoria_id).has(tipo):
		return {"pode": false, "motivo": "%s não cabe em %s" % [nome(melhorias, melhoria_id), tipo]}
	if exige_costa(melhorias, melhoria_id) and not encosta_na_agua:
		return {"pode": false, "motivo": "%s precisa de casa encostada na água"
			% nome(melhorias, melhoria_id)}
	if not melhoria_da_casa.is_empty():
		if melhoria_da_casa == melhoria_id:
			return {"pode": false, "motivo": "a casa já tem %s" % nome(melhorias, melhoria_id)}
		return {"pode": false, "motivo": "a casa já tem %s" % nome(melhorias, melhoria_da_casa)}
	var tecnologia := requer(melhorias, melhoria_id)
	if not tecnologia.is_empty() and not concluidas.has(tecnologia):
		return {"pode": false, "motivo": "exige a tecnologia %s" % tecnologia}
	return {"pode": true, "motivo": ""}


# O nó da melhoria, ou dicionário vazio. Porta única de leitura da tabela.
static func _da(melhorias: Dictionary, melhoria_id: String) -> Dictionary:
	if not melhorias.has(melhoria_id):
		return {}
	var no: Dictionary = melhorias[melhoria_id]
	return no
