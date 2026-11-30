extends RefCounted
# Estado do jogo, sem nó, sem malha e sem interface.
# Tudo entra por comando e sai por estado: mesma semente e mesmos comandos produzem a mesma assinatura.
# A view (main.gd) lê este objeto e desenha; ela não guarda verdade nenhuma.

const MAPA := preload("res://scripts/sim/mapa.gd")
const ARQUIVO_TECNOLOGIAS := "res://data/sim/tecnologias.json"

const OURO_BASE := 2
const CIENCIA_BASE := 2
const CULTURA_BASE := 1
const MOVIMENTOS_PADRAO := 2
const CUSTO_CRESCIMENTO_BASE := 10
const CUSTO_CRESCIMENTO_PASSO := 6

const NOMES := [
	"Roma", "Ur", "Atenas", "Tebas", "Cartago", "Mênfis",
	"Babilônia", "Nínive", "Esparta", "Corinto", "Tiro", "Susa",
]

var mapa
var semente := 0
var turno := 1
var jogadores := []
var unidades := []
var cidades := []
var pesquisa := {}
var tecnologias := {}
var eventos := []
var _proximo_id := 1


# ------------------------------------------------------------------ ciclo de vida

func iniciar(semente_nova: int, largura := 34, altura := 24) -> bool:
	if not _carregar_tecnologias():
		return false
	semente = semente_nova
	turno = 1
	jogadores.clear()
	unidades.clear()
	cidades.clear()
	pesquisa.clear()
	eventos.clear()
	_proximo_id = 1

	mapa = MAPA.new()
	mapa.gerar(semente, largura, altura)

	jogadores = [
		{"id": 0, "nome": "Jogador", "cor": "verde", "ouro": 20, "ciencia": CIENCIA_BASE, "cultura": CULTURA_BASE},
		{"id": 1, "nome": "Rival", "cor": "vermelho", "ouro": 20, "ciencia": CIENCIA_BASE, "cultura": CULTURA_BASE},
	]
	for j in jogadores:
		pesquisa[j.id] = {"atual": "", "acumulado": 0, "concluidas": []}

	var inicios := _inicios()
	for i in range(inicios.size()):
		var p: Vector2i = inicios[i]
		_criar_unidade(i, "colono", p, 2)
		_criar_unidade(i, "guerreiro", p, 2)
		_escolher_pesquisa(i, _melhor_pesquisa(i))
	_avisar("inicio", "Você começa com um colono e um guerreiro.")
	return true


func _inicios() -> Array:
	var livres: Array = mapa.terrenos_passaveis()
	if livres.size() < 2:
		return []
	var c := Vector2(0.5, 0.5)
	var alvos := [c, Vector2(0.88, 0.72)]
	var saida := []
	for alvo: Vector2 in alvos:
		var melhor: Vector2i = livres[0]
		var melhor_dist := 99999.0
		for p in livres:
			var d := (Vector2(float(p.x) / float(mapa.largura), float(p.y) / float(mapa.altura)) - alvo).length()
			if d < melhor_dist - 0.0001:
				melhor_dist = d
				melhor = p
		if saida.has(melhor):
			melhor = livres[livres.size() - 1]
		saida.append(melhor)
	return saida


func _criar_unidade(dono: int, tipo: String, p: Vector2i, movimentos: int) -> int:
	var id := _proximo_id
	_proximo_id += 1
	unidades.append({
		"id": id, "dono": dono, "tipo": tipo, "tile": p,
		"movimentos": movimentos, "movimentos_max": movimentos,
	})
	return id


# ------------------------------------------------------------------ consultas

func jogador(id: int) -> Dictionary:
	for j in jogadores:
		if int(j.id) == id:
			return j
	return {}


func unidade_por_id(id: int) -> Dictionary:
	for u in unidades:
		if int(u.id) == id:
			return u
	return {}


func cidade_por_id(id: int) -> Dictionary:
	for c in cidades:
		if int(c.id) == id:
			return c
	return {}


func unidade_no_tile(p: Vector2i) -> Dictionary:
	for u in unidades:
		if u.tile == p:
			return u
	return {}


func cidade_no_tile(p: Vector2i) -> Dictionary:
	for c in cidades:
		if c.tile == p:
			return c
	return {}


func rendimento(dono: int) -> Dictionary:
	var r := {"ouro": OURO_BASE, "ciencia": CIENCIA_BASE, "cultura": CULTURA_BASE, "producao": 0}
	for c in cidades:
		if int(c.dono) != dono:
			continue
		var pop := int(c.populacao)
		r.ouro += 1 + int(pop / 2.0)
		r.ciencia += 1 + int(pop / 3.0)
		r.cultura += 1
		r.producao += 2 + int(pop / 2.0)
	return r


func custo_pesquisa(tec_id: String) -> int:
	var t: Dictionary = tecnologias.get(tec_id, {})
	return int(t.get("custo", 0))


func tecnologias_concluidas(dono: int) -> Array:
	return pesquisa.get(dono, {}).get("concluidas", [])


func disponiveis(dono: int) -> Array:
	var prontas: Array = tecnologias_concluidas(dono)
	var saida := []
	for tec_id in tecnologias.keys():
		if prontas.has(tec_id):
			continue
		var ok := true
		for req in tecnologias[tec_id].get("requer", []):
			if not prontas.has(req):
				ok = false
				break
		if ok:
			saida.append(tec_id)
	saida.sort()
	return saida


func estado_pesquisa(dono: int) -> Dictionary:
	return pesquisa.get(dono, {})


# ------------------------------------------------------------------ comandos

func executar(comando: Dictionary) -> Dictionary:
	var tipo := String(comando.get("tipo", ""))
	match tipo:
		"mover":
			return _comando_mover(comando)
		"fundar":
			return _comando_fundar(comando)
		"pesquisar":
			return _comando_pesquisar(comando)
		"turno":
			return avancar_turno()
		_:
			return {"ok": false, "motivo": "comando desconhecido: " + tipo, "eventos": []}


func _ponto(v) -> Vector2i:
	if v is Vector2i:
		return v
	if v is Array and v.size() == 2:
		return Vector2i(int(v[0]), int(v[1]))
	if v is Vector2:
		return Vector2i(int(v.x), int(v.y))
	return Vector2i(-9999, -9999)


func caminho(origem: Vector2i, destino: Vector2i, alcance: int) -> Array:
	return _caminho(origem, destino, alcance)


func _comando_mover(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	var destino := _ponto(comando.get("destino", null))
	if not mapa.existe(destino) or not mapa.passavel(destino):
		return _falha("destino inválido")
	if destino == u.tile:
		return _falha("destino igual à origem")
	if int(u.movimentos) <= 0:
		return _falha("unidade sem movimentos")
	var caminho := _caminho(u.tile, destino, int(u.movimentos))
	if caminho.is_empty():
		return _falha("sem caminho no alcance")
	var gasto := 0
	for passo in caminho:
		gasto += mapa.custo_movimento(passo)
	u.tile = caminho[caminho.size() - 1]
	u.movimentos = int(u.movimentos) - gasto
	return {"ok": true, "motivo": "", "eventos": [], "gasto": gasto}


func _caminho(origem: Vector2i, destino: Vector2i, alcance: int) -> Array:
	var fila := [origem]
	var veio := {origem: origem}
	var custo := {origem: 0}
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		if atual == destino:
			break
		for n in mapa.vizinhos(atual):
			if not mapa.passavel(n) or veio.has(n):
				continue
			var novo: int = int(custo[atual]) + mapa.custo_movimento(n)
			if novo > alcance:
				continue
			veio[n] = atual
			custo[n] = novo
			fila.append(n)
	if not veio.has(destino):
		return []
	var caminho := []
	var passo: Vector2i = destino
	while passo != origem:
		caminho.push_front(passo)
		passo = veio[passo]
	return caminho


func _comando_fundar(comando: Dictionary) -> Dictionary:
	var u := unidade_por_id(int(comando.get("unidade", -1)))
	if u.is_empty():
		return _falha("unidade inexistente")
	if u.tipo != "colono":
		return _falha("só o colono funda cidade")
	var p: Vector2i = u.tile
	if not mapa.passavel(p):
		return _falha("terreno não permite cidade")
	if not cidade_no_tile(p).is_empty():
		return _falha("já existe cidade aqui")
	var dono := int(u.dono)
	var nome := _proximo_nome(dono)
	var id := _proximo_id
	_proximo_id += 1
	cidades.append({
		"id": id, "dono": dono, "nome": nome, "tile": p,
		"populacao": 1, "comida": 0,
	})
	unidades.erase(u)
	_avisar("cidade", "A cidade de %s foi fundada." % nome)
	return {"ok": true, "motivo": "", "eventos": ["cidade"]}


func _proximo_nome(dono: int) -> String:
	var usados := {}
	for c in cidades:
		usados[c.nome] = true
	for i in range(NOMES.size()):
		if not usados.has(NOMES[i]):
			return NOMES[i]
	return "Cidade %d" % (_proximo_id)


func _comando_pesquisar(comando: Dictionary) -> Dictionary:
	var dono := int(comando.get("jogador", 0))
	var tec_id := String(comando.get("tecnologia", ""))
	if not tecnologias.has(tec_id):
		return _falha("tecnologia inexistente")
	if not disponiveis(dono).has(tec_id):
		return _falha("pré-requisito não cumprido")
	_escolher_pesquisa(dono, tec_id)
	return {"ok": true, "motivo": "", "eventos": []}


func _escolher_pesquisa(dono: int, tec_id: String) -> void:
	if not pesquisa.has(dono) or tec_id == "":
		return
	pesquisa[dono].atual = tec_id
	pesquisa[dono].acumulado = 0


func _melhor_pesquisa(dono: int) -> String:
	var lista := disponiveis(dono)
	if lista.is_empty():
		return ""
	var melhor := String(lista[0])
	for tec_id in lista:
		if custo_pesquisa(tec_id) < custo_pesquisa(melhor):
			melhor = tec_id
	return melhor


# ------------------------------------------------------------------ turno

func avancar_turno() -> Dictionary:
	var avisos := []
	for j in jogadores:
		var dono := int(j.id)
		var r := rendimento(dono)
		j.ouro = int(j.ouro) + int(r.ouro)
		j.ciencia = int(r.ciencia)
		j.cultura = int(j.cultura) + int(r.cultura)

		for c in cidades:
			if int(c.dono) != dono:
				continue
			var pop := int(c.populacao)
			c.comida = int(c.comida) + 2 + int(pop / 2.0)
			var alvo := CUSTO_CRESCIMENTO_BASE + CUSTO_CRESCIMENTO_PASSO * (pop - 1)
			if int(c.comida) >= alvo:
				c.comida = int(c.comida) - alvo
				c.populacao = pop + 1
				_avisar("crescimento", "%s cresceu para %d." % [c.nome, pop + 1])
				avisos.append("crescimento")

		var p: Dictionary = pesquisa[dono]
		if String(p.atual) == "":
			var escolha := _melhor_pesquisa(dono)
			if escolha != "":
				_escolher_pesquisa(dono, escolha)
				p = pesquisa[dono]
		if String(p.atual) != "":
			p.acumulado = int(p.acumulado) + int(r.ciencia)
			var guarda := 0
			while guarda < 32:
				guarda += 1
				var atual := String(p.atual)
				if atual == "" or not tecnologias.has(atual):
					break
				var custo := custo_pesquisa(atual)
				if int(p.acumulado) < custo:
					break
				p.acumulado = int(p.acumulado) - custo
				p.concluidas.append(atual)
				_avisar("tecnologia", "%s concluiu a pesquisa de %s." % [j.nome, tecnologias[atual].nome])
				avisos.append("tecnologia")
				var proxima := _melhor_pesquisa(dono)
				p.atual = proxima
				if proxima == "":
					break

	for u in unidades:
		u.movimentos = int(u.movimentos_max)

	turno += 1
	return {"ok": true, "motivo": "", "eventos": avisos}


func _avisar(tipo: String, texto: String) -> void:
	eventos.append({"turno": turno, "tipo": tipo, "texto": texto})


func _falha(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo, "eventos": []}


# ------------------------------------------------------------------ dados

func _carregar_tecnologias() -> bool:
	if not tecnologias.is_empty():
		return true
	var bruto := FileAccess.get_file_as_string(ARQUIVO_TECNOLOGIAS)
	if bruto == "":
		push_error("não consegui ler " + ARQUIVO_TECNOLOGIAS)
		return false
	var lista = JSON.parse_string(bruto)
	if lista == null or not (lista is Array):
		push_error("json inválido em " + ARQUIVO_TECNOLOGIAS)
		return false
	for item in lista:
		var t := {
			"id": String(item.id),
			"nome": String(item.nome),
			"era": String(item.era),
			"custo": int(item.custo),
			"requer": item.get("requer", []),
			"desbloqueia": item.get("desbloqueia", []),
		}
		tecnologias[t.id] = t
	return not tecnologias.is_empty()


# ------------------------------------------------------------------ assinatura e retrato

func assinatura() -> String:
	var partes := PackedStringArray()
	partes.append("semente=%d turno=%d" % [semente, turno])
	partes.append(mapa.assinatura())
	for j in jogadores:
		partes.append("j%d:%d:%d:%d" % [int(j.id), int(j.ouro), int(j.ciencia), int(j.cultura)])
	var us := unidades.duplicate()
	us.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for u in us:
		partes.append("u%d:%d:%s:%d,%d:%d" % [int(u.id), int(u.dono), u.tipo, u.tile.x, u.tile.y, int(u.movimentos)])
	var cs := cidades.duplicate()
	cs.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for c in cs:
		partes.append("c%d:%d:%s:%d,%d:%d:%d" % [int(c.id), int(c.dono), c.nome, c.tile.x, c.tile.y, int(c.populacao), int(c.comida)])
	for dono in pesquisa.keys():
		var p: Dictionary = pesquisa[dono]
		var concluidas: Array = p.concluidas.duplicate()
		concluidas.sort()
		partes.append("p%d:%s:%d:%s" % [int(dono), String(p.atual), int(p.acumulado), ",".join(concluidas)])
	partes.append("eventos=%d" % eventos.size())
	return "\n".join(partes)


func retrato() -> Dictionary:
	return {
		"semente": semente,
		"turno": turno,
		"jogadores": jogadores.duplicate(true),
		"unidades": unidades.duplicate(true),
		"cidades": cidades.duplicate(true),
		"pesquisa": pesquisa.duplicate(true),
		"eventos": eventos.duplicate(true),
	}
