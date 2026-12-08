class_name Tecnologias
extends RefCounted
## Funções puras sobre a árvore de tecnologia.
## Não conhece dono, não conhece nó de cena, não guarda estado: recebe o
## dicionário devolvido por carregar() e responde. Quem pesquisa é o jogo.
##
## O desconto por pré-requisito é derivado, não é estado: custo_com_desconto()
## recebe a lista de tecnologias conhecidas e devolve o preço do turno. Sem o
## campo no JSON, ou sem pré-requisito conhecido, o preço é o do catálogo, que
## é o comportamento de antes do campo existir. Desde 08/12/2026 todo nó com
## pré-requisito declara 10, então cada tecnologia com pré-requisito custa dez
## por cento menos a partir do momento em que o primeiro pré-requisito fecha.

const TECNOLOGIAS := "res://data/sim/tecnologias.json"

## Nome de tela de cada era. O dado guarda o id sem acento, que e o que o contrato enumera; a
## tela escreve o nome em portugues com acento. Era que nao esta aqui cai no id capitalizado,
## para uma era nova no arquivo nao virar coluna sem titulo.
const NOMES_DAS_ERAS := {
	"antiga": "Antiga",
	"classica": "Clássica",
	"medieval": "Medieval",
	"renascentista": "Renascentista",
	"industrial": "Industrial",
	"moderna": "Moderna",
	"contemporanea": "Contemporânea",
	"futuro": "Futuro",
}


static func nome_da_era(era: String) -> String:
	var chave: String = era.strip_edges()
	if chave.is_empty():
		return ""
	if NOMES_DAS_ERAS.has(chave):
		return String(NOMES_DAS_ERAS[chave])
	return chave.capitalize()


## Lê o JSON da árvore e devolve id -> nó. Qualquer erro devolve dicionário vazio.
static func carregar(caminho: String) -> Dictionary:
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
		var tec_id: String = String(item.get("id", "")).strip_edges()
		if tec_id.is_empty():
			continue
		var requer: Array = []
		for req_variante in item.get("requer", []):
			var req: String = String(req_variante).strip_edges()
			if not req.is_empty() and not requer.has(req):
				requer.append(req)
		var desbloqueia: Array = []
		for des_variante in item.get("desbloqueia", []):
			var des: String = String(des_variante).strip_edges()
			if not des.is_empty() and not desbloqueia.has(des):
				desbloqueia.append(des)
		saida[tec_id] = {
			"id": tec_id,
			"nome": String(item.get("nome", tec_id)),
			"era": String(item.get("era", "")).strip_edges(),
			"custo": int(item.get("custo", 0)),
			# Civ V: a tecnologia que exige pré-requisito fica mais barata quando o
			# pré-requisito já foi pesquisado. Todo nó com requer declara 10 desde
			# 08/12/2026; ausente ou fora da faixa vale zero, e zero é o custo do
			# catálogo, sem desconto nenhum.
			"desconto_por_requisito": clampi(int(item.get("desconto_por_requisito", 0)), 0, 100),
			"requer": requer,
			"desbloqueia": desbloqueia,
		}
	return saida


## Eras na ordem cronológica: a ordem em que cada era aparece no arquivo.
static func eras(tecno: Dictionary) -> Array:
	var saida: Array = []
	for chave_variante in tecno.keys():
		var no: Dictionary = tecno[chave_variante]
		var era: String = String(no.get("era", "")).strip_edges()
		if era.is_empty() or saida.has(era):
			continue
		saida.append(era)
	return saida


## Era -> ids daquela era, do mais barato para o mais caro.
static func arvore(tecno: Dictionary) -> Dictionary:
	var saida: Dictionary = {}
	for era_variante in eras(tecno):
		var era: String = String(era_variante)
		var ids: Array = []
		var custos: Array = []
		for chave_variante in tecno.keys():
			var no: Dictionary = tecno[chave_variante]
			if String(no.get("era", "")).strip_edges() != era:
				continue
			var tec_id: String = String(no.get("id", chave_variante))
			var custo: int = int(no.get("custo", 0))
			# Inserção ordenada por custo, desempate pelo id, sem depender de Callable.
			var posicao: int = ids.size()
			ids.append(tec_id)
			custos.append(custo)
			while posicao > 0:
				var custo_anterior: int = int(custos[posicao - 1])
				var id_anterior: String = String(ids[posicao - 1])
				var anterior_primeiro: bool = custo_anterior < custo
				if custo_anterior == custo:
					anterior_primeiro = id_anterior <= tec_id
				if anterior_primeiro:
					break
				custos[posicao] = custo_anterior
				ids[posicao] = id_anterior
				custos[posicao - 1] = custo
				ids[posicao - 1] = tec_id
				posicao -= 1
		saida[era] = ids
	return saida


## Pré-requisitos diretos ainda não concluídos, na ordem do arquivo.
static func requisitos_faltando(tecno: Dictionary, tec_id: String, concluidas: Array) -> Array:
	var saida: Array = []
	if not tecno.has(tec_id):
		return saida
	var no: Dictionary = tecno[tec_id]
	for req_variante in no.get("requer", []):
		var req: String = String(req_variante)
		if req.is_empty() or concluidas.has(req) or saida.has(req):
			continue
		saida.append(req)
	return saida


## Verdadeiro só quando a tecnologia existe, não foi concluída e todos os
## pré-requisitos diretos já estão concluídos.
static func disponivel(tecno: Dictionary, tec_id: String, concluidas: Array) -> bool:
	if not tecno.has(tec_id) or concluidas.has(tec_id):
		return false
	return requisitos_faltando(tecno, tec_id, concluidas).is_empty()


## Desconto declarado no nó, preso entre 0 e 100. Campo ausente, texto ou número
## fora da faixa vale zero, que é o mesmo que dizer "esta tecnologia não desconta".
static func desconto_de(no: Dictionary) -> int:
	return clampi(int(no.get("desconto_por_requisito", 0)), 0, 100)


## Preço que o jogador paga agora pela tecnologia, derivado das conhecidas.
## Sem desconto declarado, ou sem nenhum pré-requisito conhecido, devolve o custo
## do catálogo, exatamente como antes do campo existir. Com desconto, é
## custo * (100 - desconto) / 100, arredondado para baixo pela divisão inteira e
## nunca abaixo de 1. A conta é pura: o mesmo par (catálogo, conhecidas) devolve
## sempre o mesmo número, e repetir o pré-requisito na lista não desconta de novo.
static func custo_com_desconto(tecno: Dictionary, tec_id: String, conhecidas: Array) -> int:
	if not tecno.has(tec_id):
		return 0
	var no: Dictionary = tecno[tec_id]
	var custo: int = int(no.get("custo", 0))
	var desconto: int = desconto_de(no)
	if custo <= 0 or desconto <= 0:
		return custo
	var tem_requisito_conhecido: bool = false
	for req_variante in no.get("requer", []):
		var req: String = String(req_variante)
		if not req.is_empty() and conhecidas.has(req):
			tem_requisito_conhecido = true
			break
	if not tem_requisito_conhecido:
		return custo
	return maxi(1, (custo * (100 - desconto)) / 100)


## Pré-requisitos transitivos em ordem de pesquisa, terminando no próprio id.
## Devolve vazio se o id não existe ou se houver ciclo na cadeia.
static func caminho_ate(tecno: Dictionary, tec_id: String) -> Array:
	var saida: Array = []
	if not tecno.has(tec_id):
		return saida
	var vistos: Dictionary = {}
	var pilha: Dictionary = {}
	var concluido: bool = _coletar(tecno, tec_id, vistos, pilha, saida)
	if not concluido:
		return []
	return saida


## Ids de edifício ou unidade liberados por uma tecnologia.
static func destrava(tecno: Dictionary, tec_id: String) -> Array:
	var saida: Array = []
	if not tecno.has(tec_id):
		return saida
	var no: Dictionary = tecno[tec_id]
	for des_variante in no.get("desbloqueia", []):
		var des: String = String(des_variante)
		if des.is_empty() or saida.has(des):
			continue
		saida.append(des)
	return saida


## Custo de pesquisa da tecnologia somado ao de toda a cadeia, sem repetir
## pré-requisito compartilhado. Id inexistente custa 0.
static func custo_total_ate(tecno: Dictionary, tec_id: String) -> int:
	var total: int = 0
	for id_variante in caminho_ate(tecno, tec_id):
		total += _custo(tecno, String(id_variante))
	return total


static func _coletar(tecno: Dictionary, tec_id: String, vistos: Dictionary, pilha: Dictionary, saida: Array) -> bool:
	if vistos.has(tec_id):
		return true
	if not tecno.has(tec_id):
		return true
	# A pilha guarda a cadeia em aberto; o mesmo id nela significa ciclo.
	if pilha.has(tec_id):
		return false
	pilha[tec_id] = true
	var no: Dictionary = tecno[tec_id]
	var requer: Array = no.get("requer", [])
	for req_variante in requer:
		var req: String = String(req_variante)
		if req.is_empty() or not tecno.has(req):
			continue
		if not _coletar(tecno, req, vistos, pilha, saida):
			return false
	pilha.erase(tec_id)
	vistos[tec_id] = true
	saida.append(tec_id)
	return true


static func _custo(tecno: Dictionary, tec_id: String) -> int:
	if not tecno.has(tec_id):
		return 0
	var no: Dictionary = tecno[tec_id]
	return int(no.get("custo", 0))
