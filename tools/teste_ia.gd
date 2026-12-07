extends SceneTree
# Prova da IA rival contra o contrato docs/estudio/08-contrato-combate-ia.md, secao 2.
# Só preload da IA: nenhuma visão vem de jogo.gd, todas são montadas à mão aqui.
# Rodar: Godot --headless --path . --script tools/teste_ia.gd --quit

const IA := preload("res://scripts/sim/ia_rival.gd")
const CAMINHO_IA := "res://scripts/sim/ia_rival.gd"
const LARGURA := 8
const ALTURA := 8
const LONGE := 9999

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 122

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da IA rival ==")
	_conferir_pureza()
	_conferir_determinismo()
	_conferir_visao_vazia()
	_conferir_producao()
	_conferir_producao_com_ameaca()
	_conferir_producao_barata()
	_conferir_producao_com_fila()
	_conferir_producao_em_duas_cidades()
	_conferir_producao_no_teto()
	_conferir_producao_abaixo_do_teto()
	_conferir_producao_infeliz()
	_conferir_producao_da_corrida()
	_conferir_ataque()
	_conferir_ataque_ferido()
	_conferir_ataque_alvo_fraco()
	_conferir_ataque_cidade_fraca()
	_conferir_ataque_alcance()
	_conferir_ataque_sem_movimento()
	_conferir_ataque_alvo_consumido()
	_conferir_adjacencia_da_visao()
	_conferir_fundacao()
	_conferir_fundacao_com_guerra_ao_lado()
	_conferir_limite_de_cidades()
	_conferir_colono_caminha()
	_conferir_colono_respeita_espaco()
	_conferir_marcha()
	_conferir_navio_nao_marcha()
	_conferir_casa_do_inimigo()
	_conferir_trabalhador_anda()
	_conferir_guarnicao()
	_conferir_guarnicao_por_unidade()
	_conferir_pesquisa()
	_conferir_prioridade()
	_conferir_comandos_validos()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA IA RIVAL: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA IA RIVAL FALHOU")
		quit(1)
	else:
		print("TESTE DA IA RIVAL OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


# ------------------------------------------------------------------ cenários

func _grade() -> Dictionary:
	var g := {}
	for y in range(ALTURA):
		for x in range(LARGURA):
			g[Vector2i(x, y)] = {"passavel": true, "custo": 1}
	return g


func _vizinhos_de(grade: Dictionary) -> Dictionary:
	var direcoes := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var viz := {}
	for y in range(ALTURA):
		for x in range(LARGURA):
			var p := Vector2i(x, y)
			if not grade.has(p):
				continue
			var info: Dictionary = grade[p]
			if not bool(info.get("passavel", false)):
				continue
			var lista: Array = []
			for bruto in direcoes:
				var d: Vector2i = bruto
				var n: Vector2i = p + d
				if not grade.has(n):
					continue
				var ni: Dictionary = grade[n]
				if bool(ni.get("passavel", false)):
					lista.append(n)
			viz[p] = lista
	return viz


func _item(id: String, tipo: String, custo: int, classe: String = "", felicidade: int = 0, defesa: int = 0) -> Dictionary:
	return {"id": id, "tipo": tipo, "custo": custo, "classe": classe,
		"felicidade": felicidade, "defesa": defesa}


func _cidade(id: int, dono: int, tile: Vector2i, populacao: int = 1, vida: int = -1, fila: String = "", felicidade: int = 4) -> Dictionary:
	var vida_final := vida
	if vida_final < 0:
		vida_final = mini(300, 100 + 25 * populacao)
	return {
		"id": id, "dono": dono, "tile": tile, "nome": "Cidade %d" % id,
		"populacao": populacao, "vida": vida_final,
		"defesa": 6 + populacao, "fila": fila, "felicidade": felicidade,
	}


func _unidade(id: int, dono: int, tipo: String, classe: String, tile: Vector2i, movimentos: int = 2, vida: int = 100, forca: int = 8, alcance: int = 1) -> Dictionary:
	return {
		"id": id, "dono": dono, "tipo": tipo, "classe": classe, "tile": tile,
		"movimentos": movimentos, "movimentos_max": movimentos,
		"vida": vida, "forca": forca, "alcance": alcance,
	}


func _visao(grade: Dictionary, vizinhos: Dictionary, unidades: Array, cidades: Array, producao: Dictionary = {}, tecnologias: Array = [], turno: int = 1, pesquisa_atual: String = "", teto_unidades: int = 0) -> Dictionary:
	return {
		"dono": 1, "turno": turno, "largura": LARGURA, "altura": ALTURA,
		"teto_unidades": teto_unidades,
		"grade": grade, "vizinhos": vizinhos,
		"unidades": unidades, "cidades": cidades,
		"producao_disponivel": producao, "tecnologias": tecnologias,
		"pesquisa_atual": pesquisa_atual,
	}


func _comandos(lista: Array, tipo: String) -> Array:
	var saida: Array = []
	for bruto in lista:
		var cmd: Dictionary = bruto
		if String(cmd.get("tipo", "")) == tipo:
			saida.append(cmd)
	return saida


func _unidade_por_id(unidades: Array, id: int) -> Dictionary:
	for bruto in unidades:
		var u: Dictionary = bruto
		if int(u.get("id", -1)) == id:
			return u
	return {}


func _cidade_por_id(cidades: Array, id: int) -> Dictionary:
	for bruto in cidades:
		var c: Dictionary = bruto
		if int(c.get("id", -1)) == id:
			return c
	return {}


func _tile_da_unidade(unidades: Array, id: int) -> Vector2i:
	return _unidade_por_id(unidades, id).get("tile", Vector2i(-1, -1))


func _passavel(grade: Dictionary, tile: Vector2i) -> bool:
	if not grade.has(tile):
		return false
	var info: Dictionary = grade[tile]
	return bool(info.get("passavel", false))


func _passos(vizinhos: Dictionary, a: Vector2i, b: Vector2i) -> int:
	# Distância em passos de vizinhança: a única noção de distância que a visão dá.
	if a == b:
		return 0
	var dist := {a: 0}
	var fila: Array = [a]
	var i := 0
	while i < fila.size():
		var atual: Vector2i = fila[i]
		i += 1
		var lista: Array = vizinhos.get(atual, [])
		for bruto in lista:
			var n: Vector2i = bruto
			if dist.has(n):
				continue
			dist[n] = int(dist[atual]) + 1
			if n == b:
				return int(dist[n])
			fila.append(n)
	return LONGE


func _custo_min(grade: Dictionary, vizinhos: Dictionary, origem: Vector2i, destino: Vector2i) -> int:
	# Custo de entrada (igual a jogo.gd) com Dijkstra de verdade, para conferir o orçamento.
	var custos := {origem: 0}
	var abertos: Array = [origem]
	while not abertos.is_empty():
		var escolhido := 0
		for i in range(1, abertos.size()):
			var p: Vector2i = abertos[i]
			var q: Vector2i = abertos[escolhido]
			var cp: int = int(custos.get(p, LONGE))
			var cq: int = int(custos.get(q, LONGE))
			if cp < cq or (cp == cq and (p.y < q.y or (p.y == q.y and p.x < q.x))):
				escolhido = i
		var atual: Vector2i = abertos[escolhido]
		abertos.remove_at(escolhido)
		if atual == destino:
			return int(custos[atual])
		var lista: Array = vizinhos.get(atual, [])
		for bruto in lista:
			var proximo: Vector2i = bruto
			var info: Dictionary = grade.get(proximo, {})
			if info.is_empty() or not bool(info.get("passavel", false)):
				continue
			var novo: int = int(custos[atual]) + int(info.get("custo", 1))
			if custos.has(proximo) and int(custos[proximo]) <= novo:
				continue
			custos[proximo] = novo
			abertos.append(proximo)
	return LONGE


func _dist_min_cidades(vizinhos: Dictionary, tile: Vector2i, cidades: Array) -> int:
	var melhor := LONGE
	for bruto in cidades:
		var cidade: Dictionary = bruto
		var d := _passos(vizinhos, tile, cidade.get("tile", Vector2i(-1, -1)))
		if d < melhor:
			melhor = d
	return melhor


func _visao_rica() -> Dictionary:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(100, 1, Vector2i(2, 2), 3, -1, ""),
		_cidade(200, 0, Vector2i(7, 7), 2, 150, ""),
	]
	var unidades := [
		_unidade(10, 1, "colono", "civil", Vector2i(4, 4), 2, 100, 0),
		_unidade(11, 1, "guerreiro", "militar", Vector2i(6, 6), 2, 100, 8),
		_unidade(12, 1, "guerreiro", "militar", Vector2i(1, 6), 2, 100, 8),
		_unidade(20, 0, "guerreiro", "militar", Vector2i(6, 5), 2, 100, 8),
	]
	var producao := {100: [
		_item("colono", "unidade", 40, "civil"),
		_item("monumento", "edificio", 20),
		_item("guerreiro", "unidade", 15, "militar"),
	]}
	return _visao(grade, viz, unidades, cidades, producao, ["agricultura", "mineracao"], 1, "")


# ------------------------------------------------------------------ provas

func _conferir_pureza() -> void:
	var fonte: String = FileAccess.get_file_as_string(CAMINHO_IA)
	_ok(fonte != "", "a fonte da IA é legível em " + CAMINHO_IA)
	var codigo := _codigo_sem_comentario(fonte)
	_ok(codigo.find("randi(") == -1 and codigo.find("randf(") == -1 and codigo.find("randomize(") == -1, "a IA não sorteia (sem randi, randf nem randomize)")
	_ok(codigo.find("print(") == -1, "a IA não imprime (sem print)")
	_ok(codigo.find("Time.") == -1 and codigo.find("OS.") == -1, "a IA não consulta relógio")
	_ok(codigo.find("FileAccess") == -1 and codigo.find("load(") == -1 and codigo.find("preload") == -1, "a IA não lê arquivo nem carrega outro script")
	_ok(codigo.find("jogo.gd") == -1 and codigo.find("executar(") == -1 and codigo.find("get_node") == -1, "a IA não conhece a partida")
	# Sem estado entre chamadas: uma visão diferente no meio não muda a resposta da primeira.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var visao_a := _visao(grade, viz, [], [_cidade(1, 1, Vector2i(2, 2), 2, -1, "")], {1: [_item("guerreiro", "unidade", 15, "militar")]})
	var visao_b := _visao(grade, viz, [_unidade(9, 1, "colono", "civil", Vector2i(5, 5))], [])
	var primeira: Array = IA.planejar(visao_a)
	var segunda: Array = IA.planejar(visao_b)
	var terceira: Array = IA.planejar(visao_a)
	_ok(var_to_str(primeira) == var_to_str(terceira), "a IA não guarda estado entre chamadas")
	_ok(var_to_str(segunda) != var_to_str(primeira), "visões diferentes geram planos diferentes")


func _codigo_sem_comentario(fonte: String) -> String:
	var saida := ""
	for linha in fonte.split("\n"):
		var corte := String(linha)
		var cerquilha := corte.find("#")
		if cerquilha != -1:
			corte = corte.substr(0, cerquilha)
		saida += corte + "\n"
	return saida


func _conferir_determinismo() -> void:
	var visao := _visao_rica()
	var retrato := var_to_str(visao)
	var a: Array = IA.planejar(visao)
	var b: Array = IA.planejar(visao)
	_ok(var_to_str(visao) == retrato, "planejar não altera a visão recebida")
	_ok(not a.is_empty(), "a visão rica gera comandos")
	_ok(var_to_str(a) == var_to_str(b), "duas chamadas com a mesma visão devolvem a mesma lista")
	var c: Array = IA.planejar(_visao_rica())
	_ok(var_to_str(a) == var_to_str(c), "uma visão igual montada de novo devolve a mesma lista")


func _conferir_visao_vazia() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var r: Array = IA.planejar(_visao(grade, viz, [], []))
	_ok(r.is_empty(), "visão sem cidade nem unidade devolve lista vazia")


func _conferir_producao() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 2, -1, "")]
	var producao := {100: [
		_item("monumento", "edificio", 20),
		_item("colono", "unidade", 40, "civil"),
	]}
	var r: Array = IA.planejar(_visao(grade, viz, [], cidades, producao))
	var prod := _comandos(r, "produzir")
	_ok(prod.size() == 1, "cidade sem fila e sem ameaça recebe um produzir")
	if prod.size() == 1:
		var cmd: Dictionary = prod[0]
		_ok(int(cmd.get("cidade", -1)) == 100, "o produzir aponta a cidade sem fila")
		_ok(String(cmd.get("item", "")) == "colono", "sem colono vivo e podendo fundar, produz o colono")


func _conferir_producao_com_ameaca() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 2, -1, "")]
	var unidades := [_unidade(20, 0, "guerreiro", "militar", Vector2i(6, 2))]
	var producao := {100: [
		_item("colono", "unidade", 40, "civil"),
		_item("catapulta", "unidade", 90, "militar"),
		_item("guerreiro", "unidade", 15, "militar"),
	]}
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades, producao))
	var prod := _comandos(r, "produzir")
	_ok(prod.size() == 1, "cidade com inimigo a até 4 tiles produz um item")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "guerreiro", "ameaça a até 4 tiles pede o militar mais barato disponível")


func _conferir_producao_barata() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(10, 1, Vector2i(0, 0), 2, -1, ""),
		_cidade(11, 1, Vector2i(7, 0), 2, -1, ""),
		_cidade(12, 1, Vector2i(0, 7), 2, -1, ""),
		_cidade(13, 1, Vector2i(7, 7), 2, -1, ""),
	]
	var producao := {}
	for c in cidades:
		producao[int(c.id)] = [_item("monumento", "edificio", 20), _item("guerreiro", "unidade", 15, "militar")]
	var r: Array = IA.planejar(_visao(grade, viz, [], cidades, producao))
	var prod := _comandos(r, "produzir")
	_ok(prod.size() == 4, "cada cidade sem fila recebe o seu produzir")
	if prod.size() == 4:
		var barato := true
		for bruto in prod:
			var cmd: Dictionary = bruto
			if String(cmd.get("item", "")) != "guerreiro":
				barato = false
		_ok(barato, "com 4 cidades o item produzido é o mais barato disponível")


func _conferir_producao_com_fila() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(100, 1, Vector2i(2, 2), 2, -1, "guerreiro"),
		_cidade(101, 1, Vector2i(6, 6), 2, -1, ""),
	]
	var producao := {100: [_item("colono", "unidade", 40, "civil")], 101: [_item("colono", "unidade", 40, "civil")]}
	var r: Array = IA.planejar(_visao(grade, viz, [], cidades, producao))
	var prod := _comandos(r, "produzir")
	_ok(prod.size() == 1, "só a cidade com fila vazia recebe produzir")
	if prod.size() == 1:
		_ok(int(prod[0].get("cidade", -1)) == 101, "a cidade com fila preenchida nunca é reenfileirada")


func _conferir_producao_em_duas_cidades() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(100, 1, Vector2i(1, 1), 2, -1, ""),
		_cidade(101, 1, Vector2i(6, 6), 2, -1, ""),
	]
	var producao := {
		100: [_item("colono", "unidade", 40, "civil")],
		101: [_item("monumento", "edificio", 20)],
	}
	var r: Array = IA.planejar(_visao(grade, viz, [], cidades, producao))
	var prod := _comandos(r, "produzir")
	_ok(prod.size() == 2, "duas cidades sem fila recebem dois produzir")
	if prod.size() == 2:
		var ids := {}
		for bruto in prod:
			var cmd: Dictionary = bruto
			ids[int(cmd.get("cidade", -1))] = String(cmd.get("item", ""))
		_ok(ids.has(100) and ids.has(101) and String(ids[100]) != String(ids[101]), "cada cidade pede um item da própria lista")


func _conferir_ataque() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 3), 2, 100, 8),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(4, 3), 2, 100, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, []))
	var ataques := _comandos(r, "atacar")
	_ok(ataques.size() == 1, "militar com vida cheia adjacente a inimigo ataca")
	if ataques.size() == 1:
		var cmd: Dictionary = ataques[0]
		_ok(int(cmd.get("unidade", -1)) == 5, "quem ataca é a unidade do rival")
		_ok(Vector2i(cmd.get("alvo", Vector2i(-1, -1))) == Vector2i(4, 3), "o alvo é o tile do inimigo")
	_ok(_comandos(r, "mover").is_empty(), "quem atacou não anda no mesmo turno")


func _conferir_ataque_ferido() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 3), 2, 30, 8),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(4, 3), 2, 100, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, []))
	_ok(_comandos(r, "atacar").is_empty(), "militar com vida abaixo de 60 não ataca alvo com vida alta")


func _conferir_ataque_alvo_fraco() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 3), 2, 30, 8),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(4, 3), 2, 30, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, []))
	var ataques := _comandos(r, "atacar")
	_ok(ataques.size() == 1, "militar ferido ataca quando o alvo tem vida menor que 40")
	if ataques.size() == 1:
		_ok(Vector2i(ataques[0].get("alvo", Vector2i(-1, -1))) == Vector2i(4, 3), "o alvo fraco é o escolhido")


func _conferir_ataque_cidade_fraca() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(200, 0, Vector2i(4, 3), 1, 20)]
	var unidades := [_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 3), 2, 40, 8)]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	var ataques := _comandos(r, "atacar")
	_ok(ataques.size() == 1, "cidade inimiga com vida baixa é atacada mesmo com o militar ferido")
	if ataques.size() == 1:
		_ok(Vector2i(ataques[0].get("alvo", Vector2i(-1, -1))) == Vector2i(4, 3), "o alvo é o tile da cidade inimiga")


func _conferir_ataque_alcance() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var perto := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 3), 2, 100, 8, 1),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(5, 3), 2, 100, 8),
	]
	_ok(_comandos(IA.planejar(_visao(grade, viz, perto, [])), "atacar").is_empty(), "alvo a 2 tiles fica fora do alcance 1")
	var longo := [
		_unidade(5, 1, "catapulta", "militar", Vector2i(3, 3), 2, 100, 15, 2),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(5, 3), 2, 100, 8),
	]
	_ok(_comandos(IA.planejar(_visao(grade, viz, longo, [])), "atacar").size() == 1, "alvo a 2 tiles entra no alcance 2")


func _conferir_ataque_sem_movimento() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 3), 0, 100, 8),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(4, 3), 2, 100, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, []))
	_ok(_comandos(r, "atacar").is_empty(), "unidade sem movimento não ataca")
	_ok(_comandos(r, "mover").is_empty(), "unidade sem movimento também não anda")


func _conferir_ataque_alvo_consumido() -> void:
	# Dois militares do rival adjacentes ao mesmo inimigo: o jogo aplica as ordens em
	# sequência e o primeiro ataque pode matar o alvo. O segundo não pode reemitir o ataque
	# para o tile já vazio, senão a ordem é recusada e vira aviso na tela do jogador.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(4, 5), 2, 100, 8),
		_unidade(6, 1, "guerreiro", "militar", Vector2i(6, 5), 2, 100, 8),
		_unidade(7, 0, "guerreiro", "militar", Vector2i(5, 5), 2, 30, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, []))
	var ataques := _comandos(r, "atacar")
	_ok(ataques.size() == 1, "dois militares no mesmo alvo emitem um unico ataque")
	if ataques.size() == 1:
		_ok(Vector2i(ataques[0].get("alvo", Vector2i(-1, -1))) == Vector2i(5, 5), "o ataque unico aponta o alvo disputado")
		_ok(int(ataques[0].get("unidade", -1)) == 5, "quem ataca e o primeiro militar na ordem da visao")
	var outros := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(4, 4), 2, 100, 8),
		_unidade(6, 1, "guerreiro", "militar", Vector2i(4, 6), 2, 100, 8),
		_unidade(7, 0, "guerreiro", "militar", Vector2i(5, 4), 2, 30, 8),
		_unidade(8, 0, "guerreiro", "militar", Vector2i(5, 6), 2, 30, 8),
	]
	var r2: Array = IA.planejar(_visao(grade, viz, outros, []))
	var ataques2 := _comandos(r2, "atacar")
	var alvos := {}
	for bruto in ataques2:
		var cmd: Dictionary = bruto
		alvos[Vector2i(cmd.get("alvo", Vector2i(-1, -1)))] = true
	_ok(ataques2.size() == 2 and alvos.size() == 2, "alvos distintos recebem um ataque cada")


func _conferir_adjacencia_da_visao() -> void:
	# A visão é a única fonte de vizinhança: (3,1) está a 2 passos de (2,2) por vizinhos,
	# embora a fórmula do hexágono o chamasse de vizinho. A IA não pode usar a fórmula.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(2, 2), 2, 100, 8, 1),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(3, 1), 2, 100, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, []))
	_ok(_comandos(r, "atacar").is_empty(), "fora da vizinhança da visão não conta como adjacente para atacar")
	if not _comandos(r, "mover").is_empty():
		var mov: Dictionary = _comandos(r, "mover")[0]
		var destino: Vector2i = mov.get("destino", Vector2i(-1, -1))
		_ok(_passos(viz, destino, Vector2i(3, 1)) <= 1, "o movimento do militar encurta a distância em passos da visão")
	else:
		_ok(false, "o militar deveria se aproximar do inimigo usando a vizinhança da visão")


func _conferir_fundacao() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var unidades := [_unidade(7, 1, "colono", "civil", Vector2i(2, 2), 2, 100, 0)]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, []))
	var f := _comandos(r, "fundar")
	_ok(f.size() == 1, "colono em tile livre funda cidade")
	if f.size() == 1:
		_ok(int(f[0].get("unidade", -1)) == 7, "quem funda é o colono do rival")
	_ok(r.size() == 1, "fundar encerra a vez do colono, sem mover junto")


func _conferir_fundacao_com_guerra_ao_lado() -> void:
	# A guarda antiga olhava unidade dos dois lados e travava o colono para sempre quando o
	# guerreiro inicial parava na casa vizinha: nenhum dos dois saía do lugar e a partida
	# chegava ao turno 300 sem cidade. Guarnição do próprio lado não impede fundar.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var colono := _unidade(7, 1, "colono", "civil", Vector2i(2, 2), 2, 100, 0)
	var vizinho: Vector2i = _vizinhos_de(grade)[Vector2i(2, 2)][0]
	var meu_guerra := _unidade(8, 1, "guerreiro", "militar", vizinho)
	var r: Array = IA.planejar(_visao(grade, viz, [colono, meu_guerra], []))
	_ok(_comandos(r, "fundar").size() == 1, "guerreiro do mesmo lado na casa vizinha não impede fundar")

	var deles := _unidade(9, 0, "guerreiro", "militar", vizinho)
	var r2: Array = IA.planejar(_visao(grade, viz, [colono, deles], []))
	_ok(_comandos(r2, "fundar").is_empty(), "guerreiro do outro lado na casa vizinha adia a fundação")


func _conferir_limite_de_cidades() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(10, 1, Vector2i(0, 0), 2, -1, ""),
		_cidade(11, 1, Vector2i(1, 0), 2, -1, ""),
		_cidade(12, 1, Vector2i(0, 1), 2, -1, ""),
		_cidade(13, 1, Vector2i(1, 1), 2, -1, ""),
	]
	var unidades := [_unidade(7, 1, "colono", "civil", Vector2i(3, 3), 2, 100, 0)]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	_ok(_comandos(r, "fundar").is_empty(), "no limite de 4 cidades o colono não funda a quinta")
	_ok(_comandos(r, "mover").size() == 1, "colono sem alvo caminha mesmo no limite de cidades")


func _conferir_colono_caminha() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(10, 1, Vector2i(0, 0), 2, -1, ""),
		_cidade(11, 1, Vector2i(1, 0), 2, -1, ""),
		_cidade(12, 1, Vector2i(0, 1), 2, -1, ""),
		_cidade(13, 1, Vector2i(1, 1), 2, -1, ""),
	]
	var unidades := [_unidade(7, 1, "colono", "civil", Vector2i(3, 3), 2, 100, 0)]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	var mov := _comandos(r, "mover")
	if mov.size() != 1:
		_ok(false, "o colono sem alvo deveria ter um destino")
		return
	var destino: Vector2i = mov[0].get("destino", Vector2i(-1, -1))
	_ok(_passavel(grade, destino) and destino != Vector2i(3, 3), "o destino do colono é passável e diferente do tile atual")
	_ok(_custo_min(grade, viz, Vector2i(3, 3), destino) <= 2, "o destino do colono cabe nos movimentos dele")
	_ok(_dist_min_cidades(viz, destino, cidades) > _dist_min_cidades(viz, Vector2i(3, 3), cidades), "o colono caminha para longe das cidades existentes")


func _conferir_colono_respeita_espaco() -> void:
	# Colono encostado numa cidade não funda ali; o destino não pode ser tile onde fundar é recusado.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(10, 1, Vector2i(2, 2), 2, -1, "")]
	var unidades := [_unidade(7, 1, "colono", "civil", Vector2i(2, 3), 2, 100, 0)]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	_ok(_comandos(r, "fundar").is_empty(), "colono encostado na própria cidade não funda no tile atual")
	var mov := _comandos(r, "mover")
	_ok(mov.size() == 1, "colono sem espaço para fundar caminha para longe")
	if mov.size() == 1:
		var destino: Vector2i = mov[0].get("destino", Vector2i(-1, -1))
		_ok(_dist_min_cidades(viz, destino, cidades) >= 2, "o destino do colono respeita o espaço mínimo entre cidades")


func _conferir_navio_nao_marcha() -> void:
	# Navio anda na água e o plano da IA ainda é só de terra: mandar o trirreme marchar manda a peça
	# por terra, e o modelo recusa a ordem todo turno. Enquanto não existe plano naval, a peça de
	# água fica sem ordem de mover, e a peça de terra continua recebendo a dela.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(10, 1, Vector2i(1, 1), 2, -1, ""),
		_cidade(200, 0, Vector2i(6, 6), 1, 300, ""),
	]
	var unidades := [
		_unidade(5, 1, "trirreme", "naval", Vector2i(1, 6), 4, 100, 0),
		_unidade(6, 1, "guerreiro", "militar", Vector2i(1, 5), 2, 100, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	var do_navio: Array = []
	var do_soldado: Array = []
	for bruto in _comandos(r, "mover"):
		var cmd: Dictionary = bruto
		if int(cmd.get("unidade", -1)) == 5:
			do_navio.append(cmd)
		elif int(cmd.get("unidade", -1)) == 6:
			do_soldado.append(cmd)
	for bruto in _comandos(r, "atacar"):
		var cmd: Dictionary = bruto
		_ok(int(cmd.get("unidade", -1)) != 5, "navio sem força não recebe ordem de ataque")
	_ok(do_navio.is_empty(), "navio não recebe ordem de marcha por terra, veio %d" % do_navio.size())
	_ok(do_soldado.size() == 1, "a peça de terra continua recebendo ordem de marcha, veio %d" % do_soldado.size())
	if do_soldado.size() == 1:
		var destino: Vector2i = do_soldado[0].get("destino", Vector2i(-1, -1))
		_ok(_passavel(grade, destino), "o destino da peça de terra continua sendo casa de terra")


func _conferir_marcha() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(10, 1, Vector2i(1, 1), 2, -1, ""),
		_cidade(200, 0, Vector2i(7, 7), 1, 300, ""),
	]
	var unidades := [_unidade(5, 1, "guerreiro", "militar", Vector2i(1, 7), 2, 100, 8)]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	var mov := _comandos(r, "mover")
	_ok(mov.size() == 1, "militar longe do inimigo marcha para a cidade inimiga")
	if mov.size() == 1:
		var destino: Vector2i = mov[0].get("destino", Vector2i(-1, -1))
		_ok(_passavel(grade, destino), "o destino da marcha é passável")
		_ok(_custo_min(grade, viz, Vector2i(1, 7), destino) <= 2, "a marcha cabe nos movimentos da unidade")
		_ok(_passos(viz, destino, Vector2i(7, 7)) < _passos(viz, Vector2i(1, 7), Vector2i(7, 7)), "a marcha encurta a distância até a cidade inimiga")


func _conferir_casa_do_inimigo() -> void:
	# Entrar na casa do inimigo é atacar, não andar. Antes, a marcha escolhia justamente o tile
	# do alvo, o jogo recusava o movimento e a mesma unidade repetia a ordem todo turno.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 5), 2, 30, 8),
		_unidade(20, 0, "guerreiro", "militar", Vector2i(3, 3), 2, 100, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, []))
	_ok(_comandos(r, "atacar").is_empty(), "guerreiro ferido não ataca alvo inteiro")
	var mov := _comandos(r, "mover")
	_ok(mov.size() == 1, "o guerreiro ferido recebe ordem de marcha, veio %d" % mov.size())
	for bruto in mov:
		var cmd: Dictionary = bruto
		var destino: Vector2i = cmd.get("destino", Vector2i(-1, -1))
		_ok(destino != Vector2i(3, 3), "a marcha não entra na casa do inimigo")
		_ok(_passavel(grade, destino), "o destino da marcha contra inimigo é passável")
		_ok(_custo_min(grade, viz, Vector2i(3, 5), destino) <= 2, "a marcha contra inimigo cabe nos movimentos")


func _conferir_trabalhador_anda() -> void:
	# Trabalhador é civil e tem força 0: não ataca, mas não pode ficar sem ordem nenhuma.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(10, 1, Vector2i(2, 2), 2, -1, "")]
	var unidades := [_unidade(8, 1, "trabalhador", "civil", Vector2i(6, 6), 2, 100, 0)]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	var mov := _comandos(r, "mover")
	_ok(mov.size() == 1, "trabalhador civil recebe ordem de movimento mesmo com força 0")
	_ok(_comandos(r, "atacar").is_empty(), "trabalhador civil nunca recebe ordem de ataque")
	if mov.size() == 1:
		var destino: Vector2i = mov[0].get("destino", Vector2i(-1, -1))
		_ok(_passos(viz, destino, Vector2i(2, 2)) < _passos(viz, Vector2i(6, 6), Vector2i(2, 2)), "o trabalhador volta para a própria cidade mais próxima")


func _conferir_guarnicao() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(10, 1, Vector2i(2, 2), 2, -1, "")]
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(6, 6), 2, 100, 8),
		_unidade(20, 0, "guerreiro", "militar", Vector2i(2, 5), 2, 100, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	var mov := _comandos(r, "mover")
	_ok(mov.size() == 1, "militar volta para guarnecer a cidade com inimigo a até 3 tiles")
	if mov.size() == 1:
		var destino: Vector2i = mov[0].get("destino", Vector2i(-1, -1))
		_ok(_passos(viz, destino, Vector2i(2, 2)) < _passos(viz, Vector2i(6, 6), Vector2i(2, 2)), "o destino da guarnição fica mais perto da própria cidade")


func _conferir_guarnicao_por_unidade() -> void:
	# Duas cidades próprias ameaçadas e dois militares: cada um volta para a mais próxima dele.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(10, 1, Vector2i(1, 1), 2, -1, ""),
		_cidade(11, 1, Vector2i(6, 1), 2, -1, ""),
	]
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(1, 6), 2, 100, 8),
		_unidade(6, 1, "guerreiro", "militar", Vector2i(6, 6), 2, 100, 8),
		_unidade(20, 0, "guerreiro", "militar", Vector2i(1, 3), 2, 100, 8),
		_unidade(21, 0, "guerreiro", "militar", Vector2i(6, 3), 2, 100, 8),
	]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	var mov := _comandos(r, "mover")
	_ok(mov.size() == 2, "as duas unidades militares recebem destino de guarnição")
	if mov.size() != 2:
		return
	var destinos := {}
	for bruto in mov:
		var cmd: Dictionary = bruto
		destinos[int(cmd.get("unidade", -1))] = Vector2i(cmd.get("destino", Vector2i(-1, -1)))
	_ok(destinos.has(5) and destinos.has(6), "cada militar recebe o seu próprio destino")
	if not (destinos.has(5) and destinos.has(6)):
		return
	var d5: Vector2i = destinos[5]
	var d6: Vector2i = destinos[6]
	_ok(_passos(viz, d5, Vector2i(1, 1)) < _passos(viz, Vector2i(1, 6), Vector2i(1, 1)), "o militar perto da cidade 10 se aproxima da cidade 10")
	_ok(_passos(viz, d6, Vector2i(6, 1)) < _passos(viz, Vector2i(6, 6), Vector2i(6, 1)), "o militar perto da cidade 11 se aproxima da cidade 11")


func _conferir_pesquisa() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var livre := _visao(grade, viz, [], [], {}, ["agricultura", "mineracao"], 1, "")
	var pesq := _comandos(IA.planejar(livre), "pesquisar")
	_ok(pesq.size() == 1, "com tecnologia atual vazia a IA manda pesquisar")
	if pesq.size() == 1:
		var cmd: Dictionary = pesq[0]
		_ok(["agricultura", "mineracao"].has(String(cmd.get("tecnologia", ""))), "a tecnologia pedida está na lista da visão")
		_ok(int(cmd.get("jogador", -1)) == 1, "o pesquisar identifica o jogador do rival")
	_ok(_comandos(IA.planejar(_visao(grade, viz, [], [], {}, ["agricultura"], 1, "agricultura")), "pesquisar").is_empty(), "com pesquisa em andamento a IA não troca de tecnologia")
	_ok(_comandos(IA.planejar(_visao(grade, viz, [], [], {}, [], 1, "")), "pesquisar").is_empty(), "sem tecnologia disponível não manda pesquisar")


func _conferir_prioridade() -> void:
	var r: Array = IA.planejar(_visao_rica())
	var tipos: Array = []
	for bruto in r:
		var cmd: Dictionary = bruto
		tipos.append(String(cmd.get("tipo", "")))
	_ok(tipos.has("produzir") and tipos.has("atacar") and tipos.has("fundar") and tipos.has("mover") and tipos.has("pesquisar"), "o plano da visão rica cobre produzir, atacar, fundar, mover e pesquisar")
	_ok(tipos[0] == "produzir", "a produção da cidade vem antes das ordens das unidades")
	_ok(tipos[tipos.size() - 1] == "pesquisar", "a pesquisa vem por último")


func _conferir_comandos_validos() -> void:
	var visao := _visao_rica()
	var grade: Dictionary = visao["grade"]
	var vizinhos: Dictionary = visao["vizinhos"]
	var unidades: Array = visao["unidades"]
	var cidades: Array = visao["cidades"]
	var producao: Dictionary = visao["producao_disponivel"]
	var tecnologias: Array = visao["tecnologias"]
	var r: Array = IA.planejar(visao)
	_ok(not r.is_empty(), "a visão rica gera comandos para conferir")
	var permitidos := ["fundar", "mover", "atacar", "produzir", "pesquisar"]
	_ok(r.size() <= 8, "o plano não repete comandos para as mesmas unidades e cidades")
	for bruto in r:
		if typeof(bruto) != TYPE_DICTIONARY:
			_ok(false, "todo comando é um Dictionary")
			continue
		var cmd: Dictionary = bruto
		var tipo := String(cmd.get("tipo", ""))
		_ok(permitidos.has(tipo), "tipo de comando permitido: " + tipo)
		if tipo == "produzir":
			var cidade_id := int(cmd.get("cidade", -1))
			var itens: Array = producao.get(cidade_id, [])
			var ids: Array = []
			for item_bruto in itens:
				var item: Dictionary = item_bruto
				ids.append(String(item.get("id", "")))
			_ok(ids.has(String(cmd.get("item", ""))), "o item pedido está em producao_disponivel da cidade")
			var cidade: Dictionary = _cidade_por_id(cidades, cidade_id)
			_ok(not cidade.is_empty() and int(cidade.get("dono", -1)) == 1, "a cidade do produzir é do rival")
			_ok(String(cidade.get("fila", "")) == "", "a cidade do produzir estava sem fila")
		elif tipo == "pesquisar":
			_ok(tecnologias.has(String(cmd.get("tecnologia", ""))), "a tecnologia pedida está na lista da visão")
			_ok(int(cmd.get("jogador", -1)) == 1, "o pesquisar identifica o jogador do rival")
		else:
			var unidade_id := int(cmd.get("unidade", -1))
			var unidade: Dictionary = _unidade_por_id(unidades, unidade_id)
			_ok(not unidade.is_empty(), "a unidade do comando existe na visão: " + tipo)
			_ok(int(unidade.get("dono", -1)) == 1, "a unidade do comando é do rival: " + tipo)
			if tipo == "mover":
				var destino: Vector2i = cmd.get("destino", Vector2i(-1, -1))
				_ok(_passavel(grade, destino), "o destino do mover é passável")
				_ok(_custo_min(grade, vizinhos, _tile_da_unidade(unidades, unidade_id), destino) <= int(unidade.get("movimentos", 0)), "o mover cabe no orçamento de movimento")
			elif tipo == "atacar":
				var alvo: Vector2i = cmd.get("alvo", Vector2i(-1, -1))
				_ok(_passos(vizinhos, _tile_da_unidade(unidades, unidade_id), alvo) <= int(unidade.get("alcance", 1)), "o alvo do atacar está dentro do alcance em passos")
				_ok(int(unidade.get("forca", 0)) > 0, "unidade civil não recebe ordem de atacar")
			elif tipo == "fundar":
				_ok(String(unidade.get("tipo", "")) == "colono", "só colono recebe ordem de fundar")

# A fase 11 obriga a IA a olhar o teto de unidades: pedir unidade no teto é recusado e a
# produção da cidade se perde. Aqui a visão diz que o dono tem teto 2 e já tem 2 unidades.
func _conferir_producao_no_teto() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 4)]
	var unidades := [
		_unidade(20, 1, "guerreiro", "militar", Vector2i(1, 1)),
		_unidade(21, 1, "guerreiro", "militar", Vector2i(1, 2)),
	]
	var producao := {100: [
		_item("monumento", "edificio", 20),
		_item("guerreiro", "unidade", 15, "militar"),
	]}
	var v := _visao(grade, viz, unidades, cidades, producao, [], 1, "", 2)
	var prod := _comandos(IA.planejar(v), "produzir")
	_ok(prod.size() == 1, "cidade no teto de unidades ainda recebe um produzir")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "monumento",
			"no teto de unidades a cidade pede o edifício, veio %s" % String(prod[0].get("item", "")))


func _conferir_producao_abaixo_do_teto() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 4)]
	var unidades := [_unidade(20, 1, "guerreiro", "militar", Vector2i(1, 1))]
	var producao := {100: [
		_item("monumento", "edificio", 20),
		_item("guerreiro", "unidade", 15, "militar"),
	]}
	var v := _visao(grade, viz, unidades, cidades, producao, [], 1, "", 4)
	var prod := _comandos(IA.planejar(v), "produzir")
	_ok(prod.size() == 1, "cidade abaixo do teto recebe um produzir")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "guerreiro",
			"com espaço abaixo do teto a cidade continua pedindo unidade, veio %s" % String(prod[0].get("item", "")))


func _conferir_producao_infeliz() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 10, -1, "", 0)]
	var unidades := [_unidade(20, 1, "guerreiro", "militar", Vector2i(1, 1))]
	var producao := {100: [
		_item("muralha", "edificio", 60, "", 0, 3),
		_item("templo", "edificio", 120, "", 2, 0),
		_item("guerreiro", "unidade", 15, "militar"),
	]}
	var v := _visao(grade, viz, unidades, cidades, producao, [], 1, "", 8)
	var prod := _comandos(IA.planejar(v), "produzir")
	_ok(prod.size() == 1, "cidade infeliz recebe um produzir")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "templo",
			"cidade infeliz compra o edifício de felicidade antes do mais barato, veio %s" % String(prod[0].get("item", "")))


# A visão com a corrida de obras: o que o jogo manda no modo de vitória por construção e não
# manda no modo de tecnologias. A chave ausente é o modo antigo, e é isso que a suíte confere.
func _visao_com_obras(grade: Dictionary, vizinhos: Dictionary, unidades: Array, cidades: Array,
		producao: Dictionary, obras: Array, teto_unidades: int = 0) -> Dictionary:
	var v := _visao(grade, vizinhos, unidades, cidades, producao, [], 1, "", teto_unidades)
	v["vitoria_obras"] = obras
	return v


func _conferir_producao_da_corrida() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 2, -1, "")]
	var unidades := [_unidade(20, 1, "guerreiro", "militar", Vector2i(1, 1))]
	var producao := {100: [
		_item("monumento", "edificio", 20),
		_item("colono", "unidade", 40, "civil"),
		_item("universidade", "edificio", 180),
	]}

	# Obra que falta ganha do crescimento: é o que fecha a partida, e o colono continua sendo a
	# escolha quando a corrida está vazia (a prova antiga continua valendo para esse caso).
	var v := _visao_com_obras(grade, viz, unidades, cidades, producao, ["universidade"])
	var prod := _comandos(IA.planejar(v), "produzir")
	_ok(prod.size() == 1, "a visão com corrida devolve um produzir")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "universidade",
			"obra que falta é produzida antes do colono, veio %s" % String(prod[0].get("item", "")))

	var sem_corrida := _visao_com_obras(grade, viz, unidades, cidades, producao, [])
	prod = _comandos(IA.planejar(sem_corrida), "produzir")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "colono",
			"corrida vazia devolve a escolha de sempre, veio %s" % String(prod[0].get("item", "")))

	var sem_chave := _visao(grade, viz, unidades, cidades, producao)
	prod = _comandos(IA.planejar(sem_chave), "produzir")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "colono",
			"visão sem a chave da corrida continua no caminho antigo, veio %s"
			% String(prod[0].get("item", "")))

	# Obra que falta mas ainda bloqueada não está na lista de produção: a IA não pede o que o
	# motor recusaria, e a escolha segue a cadeia.
	var bloqueada := _visao_com_obras(grade, viz, unidades, cidades, producao, ["observatorio"])
	prod = _comandos(IA.planejar(bloqueada), "produzir")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "colono",
			"obra fora da lista de produção não é pedida, veio %s" % String(prod[0].get("item", "")))

	# Duas obras disponíveis: a mais barata, que é a mesma regra da cadeia de sempre.
	var duas := {100: [
		_item("universidade", "edificio", 180),
		_item("observatorio", "edificio", 240),
		_item("colono", "unidade", 40, "civil"),
	]}
	var va := _visao_com_obras(grade, viz, unidades, cidades, duas, ["universidade", "observatorio"])
	prod = _comandos(IA.planejar(va), "produzir")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "universidade",
			"entre duas obras a IA pega a mais barata, veio %s" % String(prod[0].get("item", "")))

	# Ameaça continua na frente da corrida: obra não é motivo para cidade cercada ficar sem
	# defesa.
	var perto := [_unidade(30, 0, "guerreiro", "militar", Vector2i(3, 2))]
	var com_militar := {100: [
		_item("guerreiro", "unidade", 15, "militar"),
		_item("universidade", "edificio", 180),
	]}
	var vb := _visao_com_obras(grade, viz, perto, cidades, com_militar, ["universidade"])
	prod = _comandos(IA.planejar(vb), "produzir")
	if prod.size() == 1:
		_ok(String(prod[0].get("item", "")) == "guerreiro",
			"cidade ameaçada continua pedindo o militar antes da obra, veio %s"
			% String(prod[0].get("item", "")))

	# A ordem da corrida sobrevive ao plano: o comando é o primeiro da lista, como os outros
	# produzir, e aponta a cidade sem fila.
	var vc := _visao_com_obras(grade, viz, unidades, cidades, producao, ["universidade"])
	var plano: Array = IA.planejar(vc)
	_ok(plano.size() > 0 and String((plano[0] as Dictionary).get("tipo", "")) == "produzir",
		"o plano da cidade sem fila começa pelo produzir")