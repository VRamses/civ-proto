extends SceneTree
# Prova da IA rival contra o contrato docs/estudio/08-contrato-combate-ia.md, secao 2.
# Preload da IA e da tabela de melhorias: as visões dos cenários são montadas à mão aqui, e a prova
# de obra confere a decisão contra a mesma regra que a simulação consulta. A prova de equivalência
# é a exceção: ela abre partidas de verdade com jogo.gd para conferir, turno a turno, que o retrato
# e as primitivas da IA continuam os mesmos depois da fila por baldes e da memória de passos.
# Rodar: Godot --headless --path . --script tools/teste_ia.gd --quit

const IA := preload("res://scripts/sim/ia_rival.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const MELHORIAS := preload("res://scripts/sim/melhorias.gd")
const CAMINHO_IA := "res://scripts/sim/ia_rival.gd"
const CAMINHO_DA_BASE := "res://build/assinaturas_base.txt"
const LARGURA := 8
const ALTURA := 8
const LONGE := 9999

# Equivalência da partida inteira: três sementes, os três tamanhos de mapa e uma linha por turno.
# A tabela base sai de `tools/medir_turno.gd --golden` rodado na árvore antiga, com esta mesma
# configuração; sem ela a prova avisa que não conferiu assinatura.
const SEMENTES_DA_EQUIVALENCIA := [20261211, 771, 424242]
const TAMANHOS_DA_EQUIVALENCIA := ["pequeno", "normal", "grande"]
const OPONENTES_DA_EQUIVALENCIA := ["roma"]
const TURNOS_DA_EQUIVALENCIA := 60
const CADA_DAS_PRIMITIVAS := 5

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 289

var falhas := 0
var provas := 0
# Tabela real de melhorias: a prova de obra não escreve a tabela de novo, ela lê a do jogo.
var catalogo: Dictionary = {}


func _initialize() -> void:
	print("== teste da IA rival ==")
	catalogo = MELHORIAS.carregar()
	_ok(not catalogo.is_empty(), "a tabela de melhorias carrega para as provas de obra")
	_conferir_pureza()
	_conferir_determinismo()
	_conferir_distancias_por_balde()
	_conferir_passos_guardados()
	_conferir_espaco_por_mapa()
	_conferir_escolhas_do_plano()
	_conferir_partida_equivalente()
	_conferir_visao_vazia()
	_conferir_producao()
	_conferir_producao_com_ameaca()
	_conferir_producao_barata()
	_conferir_producao_com_fila()
	_conferir_producao_em_duas_cidades()
	_conferir_producao_de_batedor()
	_conferir_producao_de_batedor_com_batedor_vivo()
	_conferir_producao_de_batedor_na_fila()
	_conferir_producao_de_batedor_um_por_plano()
	_conferir_producao_de_batedor_com_ameaca()
	_conferir_producao_de_carro_de_guerra()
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
	_conferir_batedor_nao_ataca()
	_conferir_batedor_nao_ataca_cidade()
	_conferir_batedor_nao_ataca_por_dificuldade()
	_conferir_adjacencia_da_visao()
	_conferir_fundacao()
	_conferir_fundacao_com_guerra_ao_lado()
	_conferir_limite_de_cidades()
	_conferir_colono_caminha()
	_conferir_colono_respeita_espaco()
	_conferir_marcha()
	_conferir_batedor_reconhece()
	_conferir_batedor_reconhece_no_limite()
	_conferir_batedor_nao_entra_no_raio()
	_conferir_batedor_nao_encosta_em_cidade_inimiga()
	_conferir_navio_nao_marcha()
	_conferir_casa_do_inimigo()
	_conferir_trabalhador_anda()
	_conferir_trabalhador_caminha_para_obra()
	_conferir_trabalhador_divide_casas()
	_conferir_producao_de_trabalhador()
	_conferir_producao_sem_obra_para_trabalhador()
	_conferir_producao_de_trabalhador_no_teto()
	_conferir_producao_de_trabalhador_um_por_turno()
	_conferir_producao_de_trabalhador_na_fila()
	_conferir_producao_de_trabalhador_com_ameaca()
	_conferir_obra_com_tecnologia()
	_conferir_obra_sem_tecnologia()
	_conferir_obra_na_agua()
	_conferir_obra_na_montanha()
	_conferir_obra_na_casa_com_melhoria()
	_conferir_obra_em_curso()
	_conferir_obra_no_centro()
	_conferir_obra_fora_do_territorio()
	_conferir_obra_escolhida()
	_conferir_obra_do_colono()
	_conferir_obra_regra_unica()
	_conferir_guarnicao()
	_conferir_guarnicao_por_unidade()
	_conferir_pesquisa()
	_conferir_prioridade()
	_conferir_dificuldade_da_configuracao()
	_conferir_dificuldade_em_numeros()
	_conferir_janela_de_tranquilidade()
	_conferir_ataque_por_dificuldade()
	_conferir_producao_por_dificuldade()
	_conferir_paz_por_dificuldade()
	_conferir_dificuldade_padrao()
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


# Grade de um só terreno: toda casa do mapa é do mesmo tipo e do mesmo dono. É o cenário da
# prova de obra, que precisa da casa onde o trabalhador está e não do resto do mapa.
func _grade_do_tipo(tipo: String, dono: int = 1) -> Dictionary:
	var g := {}
	var passavel := tipo != "água" and tipo != "montanha"
	for y in range(ALTURA):
		for x in range(LARGURA):
			g[Vector2i(x, y)] = {
				"passavel": passavel, "custo": 1, "agua": tipo == "água",
				"custo_navio": 1, "dono": dono, "tipo": tipo, "melhoria": "",
				"centro": false,
			}
	return g


# Visão do trabalhador parado na casa da obra: um dono, uma cidade longe e o catálogo real de
# melhorias, no mesmo formato que jogo.gd entrega. O que a prova varia é o terreno, a tecnologia
# concluída, o dono da casa, a melhoria que a casa já tem, o centro e a obra em curso.
func _visao_de_obra(tipo: String, concluidas: Array = [], dono_da_casa: int = 1, melhoria_da_casa: String = "", centro: bool = false, obra_id: String = "") -> Dictionary:
	var casa := Vector2i(6, 6)
	var grade := _grade_do_tipo(tipo, dono_da_casa)
	var info: Dictionary = grade[casa]
	info["melhoria"] = melhoria_da_casa
	info["centro"] = centro
	var trabalhador := _unidade(8, 1, "trabalhador", "civil", casa, 2, 100, 0)
	if not obra_id.is_empty():
		trabalhador["obra_id"] = obra_id
		trabalhador["obra_casa"] = casa
	var visao := _visao(grade, _vizinhos_de(grade), [trabalhador],
		[_cidade(10, 1, Vector2i(2, 2), 2, -1, "")])
	visao["tecnologias_concluidas"] = concluidas
	visao["melhorias"] = catalogo
	return visao


# Mapa de um terreno só, menos nas casas "boas", que viram planície: é o cenário de "existe uma casa
# que aceita obra no meio do mapa", que a produção do trabalhador e a marcha dele precisam. Colina
# fica de fora da agricultura, então ela é o terreno de quem não aceita obra neste cenário.
func _grade_mista(boas: Array, tipo_do_resto: String = "colina", dono: int = 1) -> Dictionary:
	var g := {}
	for y in range(ALTURA):
		for x in range(LARGURA):
			var p := Vector2i(x, y)
			var tipo := "planície" if boas.has(p) else tipo_do_resto
			g[p] = {
				"passavel": true, "custo": 1, "agua": false, "custo_navio": 1,
				"dono": dono, "tipo": tipo, "melhoria": "", "centro": false,
			}
	return g


# Visão de campo com o catálogo real e as casas da cidade marcadas como centro, que é como o jogo
# entrega: a IA não pode erguer obra no centro nem usar o centro como casa boa.
func _visao_de_campo(boas: Array, concluidas: Array, unidades: Array, cidades: Array, producao: Dictionary = {}) -> Dictionary:
	var grade := _grade_mista(boas)
	for bruto in cidades:
		var cidade: Dictionary = bruto
		var tile: Vector2i = cidade.get("tile", Vector2i(-1, -1))
		if grade.has(tile):
			grade[tile]["centro"] = true
	var visao := _visao(grade, _vizinhos_de(grade), unidades, cidades, producao)
	visao["tecnologias_concluidas"] = concluidas
	visao["melhorias"] = catalogo
	return visao


func _comandos(lista: Array, tipo: String) -> Array:
	var saida: Array = []
	for bruto in lista:
		var cmd: Dictionary = bruto
		if String(cmd.get("tipo", "")) == tipo:
			saida.append(cmd)
	return saida


func _item_da_cidade_produzida(lista: Array, cidade_id: int) -> String:
	for bruto in lista:
		var cmd: Dictionary = bruto
		if String(cmd.get("tipo", "")) == "produzir" and int(cmd.get("cidade", -1)) == cidade_id:
			return String(cmd.get("item", ""))
	return ""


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
	# Trabalhador é civil e tem força 0: não ataca, mas não pode ficar sem ordem nenhuma. Esta visão
	# não traz a tabela de melhorias, então não existe casa boa: a peça recolhe para a cidade, que é
	# o caminho que a decisão do dono preservou para o trabalhador sem casa para trabalhar.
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


# ------------------------------------------------------------------- obra de terreno


func _conferir_obra_com_tecnologia() -> void:
	# Planície com agricultura concluída: o trabalhador parado na casa ergue a fazenda, e não
	# anda no mesmo turno, senão a obra morreria na virada seguinte.
	var r: Array = IA.planejar(_visao_de_obra("planície", ["agricultura"]))
	var mel := _comandos(r, "melhorar")
	_ok(mel.size() == 1, "trabalhador em planície com a tecnologia recebe ordem de obra")
	if mel.size() == 1:
		_ok(int(mel[0].get("unidade", -1)) == 8, "a ordem de obra é da unidade que está na casa")
		_ok(String(mel[0].get("melhoria", "")) == "fazenda",
			"em planície a obra pedida é a fazenda, veio %s" % str(mel[0].get("melhoria", "")))
	_ok(_comandos(r, "mover").is_empty(), "quem recebe obra não anda no mesmo turno")


func _conferir_obra_sem_tecnologia() -> void:
	# Sem agricultura o motor recusa a fazenda: a IA não pode pedir. O trabalhador continua no
	# caminho de antes, que é voltar para a cidade, para a mudança não mexer no resto do plano.
	var r: Array = IA.planejar(_visao_de_obra("planície", []))
	_ok(_comandos(r, "melhorar").is_empty(), "sem a tecnologia concluída a IA não pede obra")
	_ok(_comandos(r, "mover").size() == 1, "sem obra o trabalhador segue o caminho de antes")


func _conferir_obra_na_agua() -> void:
	_ok(_comandos(IA.planejar(_visao_de_obra("água", ["agricultura"])), "melhorar").is_empty(),
		"a IA não pede obra na água")


func _conferir_obra_na_montanha() -> void:
	_ok(_comandos(IA.planejar(_visao_de_obra("montanha", ["mineracao"])), "melhorar").is_empty(),
		"a IA não pede obra na montanha")


func _conferir_obra_na_casa_com_melhoria() -> void:
	_ok(_comandos(IA.planejar(_visao_de_obra("planície", ["agricultura"], 1, "fazenda")), "melhorar").is_empty(),
		"a IA não pede obra em casa que já tem melhoria")


func _conferir_obra_em_curso() -> void:
	# Obra em curso ocupa a peça: pedir outra é recusa, e andar cancela a obra, então o turno do
	# trabalhador é não pedir nada. Sem isso a marcha levava a peça embora e a obra morria.
	var r: Array = IA.planejar(_visao_de_obra("planície", ["agricultura"], 1, "", false, "fazenda"))
	_ok(_comandos(r, "melhorar").is_empty(), "trabalhador em obra não recebe outra obra")
	_ok(_comandos(r, "mover").is_empty(), "trabalhador em obra fica parado na casa")


func _conferir_obra_no_centro() -> void:
	# Centro de cidade não recebe obra: essa regra é do motor, e não da tabela de melhorias, então
	# a IA só acerta porque a grade diz que a casa é centro.
	_ok(_comandos(IA.planejar(_visao_de_obra("planície", ["agricultura"], 1, "", true)), "melhorar").is_empty(),
		"a IA não pede obra no centro da cidade")


func _conferir_obra_fora_do_territorio() -> void:
	_ok(_comandos(IA.planejar(_visao_de_obra("planície", ["agricultura"], 2)), "melhorar").is_empty(),
		"a IA não pede obra em casa de outro dono")
	_ok(_comandos(IA.planejar(_visao_de_obra("planície", ["agricultura"], -1)), "melhorar").is_empty(),
		"a IA não pede obra em casa sem dono")


func _conferir_obra_escolhida() -> void:
	# Seis melhorias na tabela (as três da fase 17 e as três da fatia 11) e a escolha sai da
	# tabela que a visão carrega, e não de uma lista escrita dentro da IA. Na colina com as três
	# tecnologias cabem mina, estrada e porto: a mina rende e as outras duas não rendem, e obra
	# que rende vem primeiro, senão o rival asfaltaria a casa em vez de produzir.
	var mel := _comandos(IA.planejar(_visao_de_obra("colina",
		["agricultura", "mineracao", "alvenaria"])), "melhorar")
	_ok(mel.size() == 1 and String(mel[0].get("melhoria", "")) == "mina",
		"em colina a obra pedida é a mina, veio %s" % str(mel))
	# A estrada é a escolha quando é a única que cabe: alvenaria sozinha abre estrada e não abre
	# rendimento, então a casa da colina fica com a estrada em vez de ficar sem ordem nenhuma.
	var so_estrada := _comandos(IA.planejar(_visao_de_obra("colina", ["alvenaria"])), "melhorar")
	_ok(so_estrada.size() == 1 and String(so_estrada[0].get("melhoria", "")) == "estrada",
		"na colina sem mineração a obra é a estrada, a única que cabe, veio %s" % str(so_estrada))
	# E entre duas obras que rendem, quem decide é o turno: o pasto leva 3 turnos e a fazenda 4,
	# e as duas rendem, então na planície com as duas tecnologias a obra pedida é o pasto.
	var na_planicie := _comandos(IA.planejar(_visao_de_obra("planície",
		["agricultura", "pastoreio", "alvenaria"])), "melhorar")
	_ok(na_planicie.size() == 1 and String(na_planicie[0].get("melhoria", "")) == "pasto",
		"na planície com pastoreio a obra é a mais curta que rende, veio %s" % str(na_planicie))


func _conferir_obra_do_colono() -> void:
	# Colono não ergue melhoria: o motor recusa. A ordem de obra é só do trabalhador.
	var grade := _grade_do_tipo("planície")
	var visao := _visao(grade, _vizinhos_de(grade),
		[_unidade(8, 1, "colono", "civil", Vector2i(6, 6), 2)],
		[_cidade(10, 1, Vector2i(2, 2), 2, -1, "")])
	visao["tecnologias_concluidas"] = ["agricultura"]
	visao["melhorias"] = catalogo
	_ok(_comandos(IA.planejar(visao), "melhorar").is_empty(), "colono não recebe ordem de obra")


func _conferir_producao_de_trabalhador() -> void:
	# Decisão do dono: o rival constrói melhoria como o jogador. Para isso a cidade precisa pedir
	# trabalhador, e pede mesmo custando mais caro que o guerreiro, desde que exista casa própria
	# limpa que aceite obra. Sem essa peça a obra planejada nunca teria quem erguesse.
	var visao := _visao_de_campo([Vector2i(4, 4)], ["agricultura"], [],
		[_cidade(100, 1, Vector2i(2, 2), 2, -1, "")],
		{100: [_item("guerreiro", "unidade", 15, "militar"),
			_item("monumento", "edificio", 20),
			_item("trabalhador", "unidade", 25, "civil")]})
	var prod := _comandos(IA.planejar(visao), "produzir")
	_ok(prod.size() == 1 and String(prod[0].get("item", "")) == "trabalhador",
		"cidade com casa que aceita obra pede trabalhador, veio %s" % str(prod))


func _conferir_producao_sem_obra_para_trabalhador() -> void:
	# Sem casa limpa que aceite obra (o mapa é todo colina e só há agricultura), a cidade não gasta
	# produção num civil parado: volta a escolher o item mais barato, que é o caminho de antes.
	var visao := _visao_de_campo([], ["agricultura"], [],
		[_cidade(100, 1, Vector2i(2, 2), 2, -1, "")],
		{100: [_item("guerreiro", "unidade", 15, "militar"),
			_item("trabalhador", "unidade", 25, "civil")]})
	var prod := _comandos(IA.planejar(visao), "produzir")
	_ok(prod.size() == 1 and String(prod[0].get("item", "")) == "guerreiro",
		"sem casa que aceite obra a cidade continua pedindo o item mais barato, veio %s" % str(prod))


func _conferir_producao_de_trabalhador_no_teto() -> void:
	# Teto do dono: um trabalhador por cidade, no máximo dois vivos. Duas cidades com dois
	# trabalhadores na estrada não pedem o terceiro, e uma cidade com um trabalhador vivo não pede
	# o segundo.
	var cidades := [
		_cidade(100, 1, Vector2i(2, 2), 2, -1, ""),
		_cidade(101, 1, Vector2i(1, 5), 2, -1, ""),
	]
	var producao := {
		100: [_item("guerreiro", "unidade", 15, "militar"), _item("trabalhador", "unidade", 25, "civil")],
		101: [_item("guerreiro", "unidade", 15, "militar"), _item("trabalhador", "unidade", 25, "civil")],
	}
	var dois := [
		_unidade(8, 1, "trabalhador", "civil", Vector2i(6, 6), 3, 100, 0),
		_unidade(9, 1, "trabalhador", "civil", Vector2i(6, 7), 3, 100, 0),
	]
	var prod_dois := _comandos(IA.planejar(_visao_de_campo([Vector2i(4, 4)], ["agricultura"],
		dois, cidades, producao)), "produzir")
	var pediu := false
	for bruto in prod_dois:
		var cmd: Dictionary = bruto
		if String(cmd.get("item", "")) == "trabalhador":
			pediu = true
	_ok(not pediu, "com dois trabalhadores vivos a cidade não pede o terceiro")
	var prod_um := _comandos(IA.planejar(_visao_de_campo([Vector2i(4, 4)], ["agricultura"],
		[_unidade(8, 1, "trabalhador", "civil", Vector2i(6, 6), 3, 100, 0)],
		[_cidade(100, 1, Vector2i(2, 2), 2, -1, "")], producao)), "produzir")
	var pediu_um := false
	for bruto in prod_um:
		var cmd: Dictionary = bruto
		if String(cmd.get("item", "")) == "trabalhador":
			pediu_um = true
	_ok(not pediu_um, "uma cidade com um trabalhador vivo já está no teto de um por cidade")


func _conferir_producao_de_trabalhador_um_por_turno() -> void:
	# O teto vale também para o que o próprio plano pediu: duas cidades de fila vazia com um
	# trabalhador vivo pedem um trabalhador, não dois. Sem essa conta a sonda de 60 turnos mediu
	# 5 trabalhadores vivos com teto de 2, porque cada cidade contava o zero da visão.
	var cidades := [
		_cidade(100, 1, Vector2i(2, 2), 2, -1, ""),
		_cidade(101, 1, Vector2i(1, 5), 2, -1, ""),
	]
	var producao := {
		100: [_item("guerreiro", "unidade", 15, "militar"), _item("trabalhador", "unidade", 25, "civil")],
		101: [_item("guerreiro", "unidade", 15, "militar"), _item("trabalhador", "unidade", 25, "civil")],
	}
	var visao := _visao_de_campo([Vector2i(4, 4)], ["agricultura"],
		[_unidade(8, 1, "trabalhador", "civil", Vector2i(6, 6), 3, 100, 0)], cidades, producao)
	var prod := _comandos(IA.planejar(visao), "produzir")
	var pedidos := 0
	for bruto in prod:
		var cmd: Dictionary = bruto
		if String(cmd.get("item", "")) == "trabalhador":
			pedidos += 1
	_ok(pedidos == 1, "duas cidades com um trabalhador vivo pedem só um trabalhador, pediram %d" % pedidos)
	_ok(prod.size() == 2, "as duas cidades continuam produzindo alguma coisa, veio %s" % str(prod))


func _conferir_producao_de_trabalhador_na_fila() -> void:
	# Cidade que já está pagando um trabalhador ocupa vaga no teto: com um vivo e um na fila, a
	# outra cidade de fila vazia não pede o terceiro. Sem essa conta o teto de dois virava cinco
	# vivos na sonda de 60 turnos, porque a fila leva vários turnos para pagar os 25 de custo.
	var cidades := [
		_cidade(100, 1, Vector2i(2, 2), 2, -1, "trabalhador"),
		_cidade(101, 1, Vector2i(1, 5), 2, -1, ""),
	]
	var producao := {
		100: [_item("guerreiro", "unidade", 15, "militar"), _item("trabalhador", "unidade", 25, "civil")],
		101: [_item("guerreiro", "unidade", 15, "militar"), _item("trabalhador", "unidade", 25, "civil")],
	}
	var visao := _visao_de_campo([Vector2i(4, 4)], ["agricultura"],
		[_unidade(8, 1, "trabalhador", "civil", Vector2i(6, 6), 3, 100, 0)], cidades, producao)
	var prod := _comandos(IA.planejar(visao), "produzir")
	_ok(prod.size() == 1 and String(prod[0].get("item", "")) == "guerreiro",
		"trabalhador na fila ocupa vaga no teto e a outra cidade pede o mais barato, veio %s" % str(prod))


func _conferir_producao_de_trabalhador_com_ameaca() -> void:
	# Cidade sob ameaça compra militar antes de qualquer outra coisa: a obra espera o inimigo sair.
	var visao := _visao_de_campo([Vector2i(4, 4)], ["agricultura"],
		[_unidade(20, 0, "guerreiro", "militar", Vector2i(3, 2), 2, 100, 8)],
		[_cidade(100, 1, Vector2i(2, 2), 2, -1, "")],
		{100: [_item("guerreiro", "unidade", 15, "militar"),
			_item("trabalhador", "unidade", 25, "civil")]})
	var prod := _comandos(IA.planejar(visao), "produzir")
	_ok(prod.size() == 1 and String(prod[0].get("item", "")) == "guerreiro",
		"cidade ameaçada continua comprando militar, veio %s" % str(prod))


func _conferir_trabalhador_caminha_para_obra() -> void:
	# Decisão do dono: trabalhador sem obra e sem casa boa debaixo dele anda até a casa própria que
	# aceita obra, em vez de recolher para a cidade. Sem isso ele nunca chegava na casa e a obra
	# planejada não saía do papel.
	var casa_boa := Vector2i(0, 0)
	var visao := _visao_de_campo([casa_boa], ["agricultura"],
		[_unidade(8, 1, "trabalhador", "civil", Vector2i(3, 3), 2, 100, 0)],
		[_cidade(10, 1, Vector2i(7, 7), 2, -1, "")])
	var r: Array = IA.planejar(visao)
	_ok(_comandos(r, "melhorar").is_empty(), "trabalhador longe da casa boa não ergue nada neste turno")
	var mov := _comandos(r, "mover")
	_ok(mov.size() == 1, "trabalhador com casa boa recebe ordem de marcha, veio %d" % mov.size())
	if mov.size() == 1:
		var vizinhos: Dictionary = visao["vizinhos"]
		var destino: Vector2i = mov[0].get("destino", Vector2i(-1, -1))
		_ok(_passos(vizinhos, destino, casa_boa) < _passos(vizinhos, Vector2i(3, 3), casa_boa),
			"o destino do trabalhador encurta a distância até a casa da obra")


func _conferir_trabalhador_divide_casas() -> void:
	# Uma casa boa e duas peças: só a primeira reserva a obra, porque duas ordens para o mesmo tile
	# fazem o jogo recusar a segunda. A peça que sobra sem casa recolhe para a cidade, como antes.
	# A casa fica num canto e a cidade no outro, senão andar para a cidade também encurtava a
	# distância até a casa e a prova não distinguia os dois destinos.
	var casa_boa := Vector2i(0, 0)
	var visao := _visao_de_campo([casa_boa], ["agricultura"],
		[_unidade(8, 1, "trabalhador", "civil", Vector2i(3, 3), 2, 100, 0),
			_unidade(9, 1, "trabalhador", "civil", Vector2i(3, 4), 2, 100, 0)],
		[_cidade(10, 1, Vector2i(7, 7), 2, -1, "")])
	var mov := _comandos(IA.planejar(visao), "mover")
	_ok(mov.size() == 2, "as duas peças recebem ordem de marcha, veio %d" % mov.size())
	var vizinhos: Dictionary = visao["vizinhos"]
	var para_obra := 0
	var para_cidade := 0
	for bruto in mov:
		var cmd: Dictionary = bruto
		var origem := _tile_da_unidade(visao["unidades"], int(cmd.get("unidade", -1)))
		var destino: Vector2i = cmd.get("destino", Vector2i(-1, -1))
		if _passos(vizinhos, destino, casa_boa) < _passos(vizinhos, origem, casa_boa):
			para_obra += 1
		elif _passos(vizinhos, destino, Vector2i(7, 7)) < _passos(vizinhos, origem, Vector2i(7, 7)):
			para_cidade += 1
	_ok(para_obra == 1, "só uma peça vai para a casa da obra, foram %d" % para_obra)
	_ok(para_cidade == 1, "a outra peça recolhe para a cidade, foram %d" % para_cidade)


func _conferir_obra_regra_unica() -> void:
	# A IA não pode pedir obra que a regra recusa, nem deixar de pedir a que a regra aceita. A
	# conferência é contra MELHORIAS.pode_construir, a mesma função que a simulação consulta: se
	# esta prova passar, ordem de obra recusada no jogo é impossível.
	var terrenos := ["água", "planície", "campo", "floresta", "colina", "montanha"]
	var tecnologias := [[], ["agricultura"], ["mineracao"], ["alvenaria"],
		["agricultura", "mineracao", "alvenaria"]]
	var ids: Array = MELHORIAS.ids(catalogo)
	var ocupadas := [""]
	ocupadas.append_array(ids)
	var divergencias: Array = []
	var conferidos := 0
	for tipo in terrenos:
		for concluidas in tecnologias:
			for ja_tem in ocupadas:
				# A pergunta é da casa, não da melhoria: alguma da tabela cabe aqui?
				var cabe := ""
				for melhoria_id in ids:
					if bool(MELHORIAS.pode_construir(catalogo, melhoria_id, tipo, concluidas,
							ja_tem).get("pode", false)):
						cabe = String(melhoria_id)
				var mel := _comandos(IA.planejar(_visao_de_obra(tipo, concluidas, 1, ja_tem)),
					"melhorar")
				conferidos += 1
				if cabe.is_empty():
					if not mel.is_empty():
						divergencias.append("%s com %s e casa '%s': a regra recusa toda melhoria e a IA pediu %s" % [
							tipo, str(concluidas), ja_tem, str(mel)])
					continue
				if mel.size() != 1:
					divergencias.append("%s com %s e casa '%s': a regra aceita %s e a IA pediu %s" % [
						tipo, str(concluidas), ja_tem, cabe, str(mel)])
					continue
				var escolhida := String(mel[0].get("melhoria", ""))
				if not bool(MELHORIAS.pode_construir(catalogo, escolhida, tipo, concluidas,
						ja_tem).get("pode", false)):
					divergencias.append("%s: a IA pediu %s, que a regra recusa" % [tipo, escolhida])
	_ok(conferidos == terrenos.size() * tecnologias.size() * ocupadas.size(),
		"a matriz da obra cobre todo terreno, tecnologia e casa ocupada, cobriu %d" % conferidos)
	_ok(divergencias.is_empty(),
		"a IA pede obra exatamente quando a regra aceita, divergiu em %d: %s" % [
			divergencias.size(), str(divergencias.slice(0, 4))])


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


func _conferir_dificuldade_da_configuracao() -> void:
	# A dificuldade chega como string da tela, do save ou de uma ferramenta, então o tradutor tem
	# de aguentar valor vazio, valor nulo e valor inventado sem trocar o comportamento da partida.
	_ok(IA.dificuldade_de_configuracao("") == IA.DIFICULDADE_NORMAL, "configuração vazia cai no normal")
	_ok(IA.dificuldade_de_configuracao(null) == IA.DIFICULDADE_NORMAL, "configuração nula cai no normal")
	_ok(IA.dificuldade_de_configuracao("nivel_inventado") == IA.DIFICULDADE_NORMAL, "valor desconhecido cai no normal")
	_ok(IA.dificuldade_de_configuracao("  DURA  ") == IA.DIFICULDADE_DURA, "espaço nas pontas e caixa alta não trocam o nível pedido")
	_ok(String(IA.ajustes("").get("dificuldade", "")) == IA.DIFICULDADE_NORMAL, "o retrato do nível já vem com o id normalizado")
	for nivel in IA.DIFICULDADES:
		_ok(IA.dificuldade_de_configuracao(nivel) == nivel, "o nível %s volta como está" % nivel)


func _conferir_dificuldade_em_numeros() -> void:
	# Os quatro números de cada nível, ditos aqui e não lidos das tabelas: a prova vale como
	# contrato do seletor. Ordem provada abaixo: raio branda < normal < dura, vida para atacar
	# branda > normal > dura, janela só na branda, paz branda < normal < dura, piso só na dura.
	var esperado := {
		IA.DIFICULDADE_BRANDA: {
			"janela_de_tranquilidade": 40, "limiar_de_ataque": 100,
			"raio_de_ameaca": 2, "piso_de_tropas": 0, "limiar_de_paz": 40,
		},
		IA.DIFICULDADE_NORMAL: {
			"janela_de_tranquilidade": 0, "limiar_de_ataque": 60,
			"raio_de_ameaca": 4, "piso_de_tropas": 0, "limiar_de_paz": 55,
		},
		IA.DIFICULDADE_DURA: {
			"janela_de_tranquilidade": 0, "limiar_de_ataque": 40,
			"raio_de_ameaca": 6, "piso_de_tropas": 2, "limiar_de_paz": 70,
		},
	}
	for nivel in IA.DIFICULDADES:
		var real: Dictionary = IA.ajustes(nivel)
		var quero: Dictionary = esperado.get(nivel, {})
		for chave in quero.keys():
			_ok(int(real.get(chave, -1)) == int(quero[chave]),
				"o nível %s tem %s = %d" % [nivel, chave, int(quero[chave])])
	_ok(IA.raio_de_ameaca(IA.DIFICULDADE_BRANDA) < IA.raio_de_ameaca(IA.DIFICULDADE_NORMAL), "a branda enxerga a ameaça mais perto que o normal")
	_ok(IA.raio_de_ameaca(IA.DIFICULDADE_NORMAL) < IA.raio_de_ameaca(IA.DIFICULDADE_DURA), "a dura enxerga a ameaça mais longe que o normal")
	_ok(IA.limiar_de_ataque(IA.DIFICULDADE_BRANDA) > IA.limiar_de_ataque(IA.DIFICULDADE_NORMAL), "a branda exige mais vida para atacar que o normal")
	_ok(IA.limiar_de_ataque(IA.DIFICULDADE_NORMAL) > IA.limiar_de_ataque(IA.DIFICULDADE_DURA), "a dura ataca com menos vida que o normal")
	_ok(IA.janela_de_tranquilidade(IA.DIFICULDADE_BRANDA) > 0, "a branda tem janela de tranquilidade")
	_ok(IA.janela_de_tranquilidade(IA.DIFICULDADE_NORMAL) == 0 and IA.janela_de_tranquilidade(IA.DIFICULDADE_DURA) == 0, "o normal e a dura não têm janela")
	_ok(IA.limiar_de_paz(IA.DIFICULDADE_BRANDA) < IA.limiar_de_paz(IA.DIFICULDADE_NORMAL) and IA.limiar_de_paz(IA.DIFICULDADE_NORMAL) < IA.limiar_de_paz(IA.DIFICULDADE_DURA), "a paz fica mais cara do nível brando para o duro")
	_ok(IA.piso_de_tropas(IA.DIFICULDADE_DURA) > IA.piso_de_tropas(IA.DIFICULDADE_NORMAL), "a dura forma tropa antes de entregar a produção à corrida")


func _conferir_janela_de_tranquilidade() -> void:
	_ok(not IA.pode_declarar_guerra(39, IA.DIFICULDADE_BRANDA), "a branda não declara guerra no turno 39")
	_ok(IA.pode_declarar_guerra(40, IA.DIFICULDADE_BRANDA), "a branda declara guerra a partir do turno 40")
	_ok(IA.pode_declarar_guerra(1, IA.DIFICULDADE_NORMAL), "o normal declara guerra no turno 1")
	_ok(IA.pode_declarar_guerra(1, IA.DIFICULDADE_DURA), "a dura declara guerra no turno 1")
	_ok(IA.pode_declarar_guerra(1, IA.DIFICULDADE_BRANDA, true), "a branda já em guerra responde no turno 1")
	# Ataque é a declaração no motor (jogo.gd liga a guerra no primeiro golpe), então o plano é
	# onde a janela vale de verdade: a mesma visão muda de plano com o nível, sem campo novo.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var unidades := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 3), 2, 100, 8),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(4, 3), 2, 100, 8),
	]
	var cedo := _visao(grade, viz, unidades, [], {}, [], 5)
	_ok(_comandos(IA.planejar(cedo, IA.DIFICULDADE_BRANDA), "atacar").is_empty(), "no turno 5 a branda não emite ataque")
	_ok(_comandos(IA.planejar(cedo, IA.DIFICULDADE_NORMAL), "atacar").size() == 1, "no turno 5 o normal ataca")
	_ok(_comandos(IA.planejar(cedo, IA.DIFICULDADE_DURA), "atacar").size() == 1, "no turno 5 a dura ataca")
	var tarde := _visao(grade, viz, unidades, [], {}, [], 40)
	_ok(_comandos(IA.planejar(tarde, IA.DIFICULDADE_BRANDA), "atacar").size() == 1, "no turno 40 a branda ataca")
	var em_guerra := _visao(grade, viz, unidades, [], {}, [], 5)
	em_guerra["guerra"] = true
	_ok(_comandos(IA.planejar(em_guerra, IA.DIFICULDADE_BRANDA), "atacar").size() == 1, "com a guerra já ligada a branda responde no turno 5")


func _conferir_ataque_por_dificuldade() -> void:
	# Turno 40 em todos: a janela da branda já passou e o que decide é só a vida mínima para
	# atacar. Vida 70 contra alvo de vida 90 separa o normal (60) da branda (100); vida 50
	# separa a dura (40) do normal. Alvo com vida 90 não entra na cláusula do alvo fraco.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var setenta := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 3), 2, 70, 8),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(4, 3), 2, 90, 8),
	]
	var visao_setenta := _visao(grade, viz, setenta, [], {}, [], 40)
	_ok(_comandos(IA.planejar(visao_setenta, IA.DIFICULDADE_BRANDA), "atacar").is_empty(), "a branda poupa o militar de vida 70")
	_ok(_comandos(IA.planejar(visao_setenta, IA.DIFICULDADE_NORMAL), "atacar").size() == 1, "o normal manda atacar com vida 70")
	_ok(_comandos(IA.planejar(visao_setenta, IA.DIFICULDADE_DURA), "atacar").size() == 1, "a dura manda atacar com vida 70")
	var cinquenta := [
		_unidade(5, 1, "guerreiro", "militar", Vector2i(3, 3), 2, 50, 8),
		_unidade(6, 0, "guerreiro", "militar", Vector2i(4, 3), 2, 90, 8),
	]
	var visao_cinquenta := _visao(grade, viz, cinquenta, [], {}, [], 40)
	_ok(_comandos(IA.planejar(visao_cinquenta, IA.DIFICULDADE_BRANDA), "atacar").is_empty(), "a branda poupa o militar de vida 50")
	_ok(_comandos(IA.planejar(visao_cinquenta, IA.DIFICULDADE_NORMAL), "atacar").is_empty(), "o normal poupa o militar de vida 50")
	_ok(_comandos(IA.planejar(visao_cinquenta, IA.DIFICULDADE_DURA), "atacar").size() == 1, "a dura manda atacar com vida 50")


func _conferir_producao_por_dificuldade() -> void:
	# Duas tropas já vivas deixam o piso da dura satisfeito (2 por cidade), e aí o que decide a
	# produção é só o raio de ameaça. Inimigo a 3 passos da cidade: a branda (raio 2) não vê e
	# pede colono, o normal (raio 4) e a dura (raio 6) pedem o militar mais barato. Inimigo a 5
	# passos: branda e normal pedem colono, a dura ainda vê e pede tropa.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 2, -1, "")]
	var meus := [
		_unidade(11, 1, "guerreiro", "militar", Vector2i(0, 0)),
		_unidade(12, 1, "guerreiro", "militar", Vector2i(1, 0)),
	]
	var producao := {100: [
		_item("colono", "unidade", 40, "civil"),
		_item("guerreiro", "unidade", 15, "militar"),
	]}
	var perto := meus.duplicate()
	perto.append(_unidade(20, 0, "guerreiro", "militar", Vector2i(5, 2)))
	var visao_perto := _visao(grade, viz, perto, cidades, producao)
	var prod_branda := _comandos(IA.planejar(visao_perto, IA.DIFICULDADE_BRANDA), "produzir")
	_ok(prod_branda.size() == 1 and String(prod_branda[0].get("item", "")) == "colono", "com inimigo a 3 passos a branda não troca a produção por tropa")
	var prod_normal := _comandos(IA.planejar(visao_perto, IA.DIFICULDADE_NORMAL), "produzir")
	_ok(prod_normal.size() == 1 and String(prod_normal[0].get("item", "")) == "guerreiro", "com inimigo a 3 passos o normal já produz tropa")
	var prod_dura := _comandos(IA.planejar(visao_perto, IA.DIFICULDADE_DURA), "produzir")
	_ok(prod_dura.size() == 1 and String(prod_dura[0].get("item", "")) == "guerreiro", "com inimigo a 3 passos a dura produz tropa")
	var longe := meus.duplicate()
	longe.append(_unidade(20, 0, "guerreiro", "militar", Vector2i(7, 2)))
	var visao_longe := _visao(grade, viz, longe, cidades, producao)
	var prod_longe_branda := _comandos(IA.planejar(visao_longe, IA.DIFICULDADE_BRANDA), "produzir")
	_ok(prod_longe_branda.size() == 1 and String(prod_longe_branda[0].get("item", "")) == "colono", "com inimigo a 5 passos a branda pede colono")
	var prod_longe_normal := _comandos(IA.planejar(visao_longe, IA.DIFICULDADE_NORMAL), "produzir")
	_ok(prod_longe_normal.size() == 1 and String(prod_longe_normal[0].get("item", "")) == "colono", "com inimigo a 5 passos o normal pede colono")
	var prod_longe_dura := _comandos(IA.planejar(visao_longe, IA.DIFICULDADE_DURA), "produzir")
	_ok(prod_longe_dura.size() == 1 and String(prod_longe_dura[0].get("item", "")) == "guerreiro", "com inimigo a 5 passos a dura já produz tropa")


func _conferir_paz_por_dificuldade() -> void:
	# A opinião nasce em 50 (OPINIAO_INICIAL de diplomacia.gd). Com 40 a branda larga a guerra e
	# o normal e a dura não; com 60 a branda e o normal largam e a dura continua.
	_ok(IA.aceita_paz(40, IA.DIFICULDADE_BRANDA), "com opinião 40 a branda aceita a paz")
	_ok(not IA.aceita_paz(40, IA.DIFICULDADE_NORMAL), "com opinião 40 o normal recusa a paz")
	_ok(not IA.aceita_paz(40, IA.DIFICULDADE_DURA), "com opinião 40 a dura recusa a paz")
	_ok(IA.aceita_paz(60, IA.DIFICULDADE_NORMAL), "com opinião 60 o normal aceita a paz")
	_ok(not IA.aceita_paz(60, IA.DIFICULDADE_DURA), "com opinião 60 a dura recusa a paz")


func _conferir_dificuldade_padrao() -> void:
	# O contrato do seletor: sem segundo argumento, e com qualquer valor que não seja nível, o
	# plano é o de antes. A prova de equivalência confere o mesmo turno a turno contra a tabela.
	var visao := _visao_rica()
	var padrao := var_to_str(IA.planejar(visao))
	_ok(var_to_str(IA.planejar(visao, IA.DIFICULDADE_NORMAL)) == padrao, "o normal explícito repete o plano sem dificuldade")
	_ok(var_to_str(IA.planejar(visao, "normal")) == padrao, "a string normal repete o plano sem dificuldade")
	_ok(var_to_str(IA.planejar(visao, "")) == padrao, "configuração vazia repete o plano sem dificuldade")
	_ok(var_to_str(IA.planejar(visao, "nivel_inventado")) == padrao, "nível desconhecido repete o plano sem dificuldade")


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
	var permitidos := ["fundar", "mover", "atacar", "produzir", "pesquisar", "melhorar"]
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
			elif tipo == "melhorar":
				# A regra de onde cabe é conferida na prova da matriz da obra; aqui basta o
				# comando ser de quem ergue melhoria no motor.
				_ok(String(unidade.get("tipo", "")) == "trabalhador", "só trabalhador recebe ordem de obra")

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
	# A guarnição: a corrida só abre depois que o dono tem tropa no piso, senão o rival troca o
	# exército pela obra e passa a partida inteira parado. Três militares para uma cidade é o piso.
	var guarnicao := [
		_unidade(20, 1, "guerreiro", "militar", Vector2i(1, 1)),
		_unidade(21, 1, "guerreiro", "militar", Vector2i(1, 2)),
		_unidade(22, 1, "guerreiro", "militar", Vector2i(2, 1)),
	]
	var producao := {100: [
		_item("monumento", "edificio", 20),
		_item("colono", "unidade", 40, "civil"),
		_item("universidade", "edificio", 180),
	]}

	# Tropa abaixo do piso: a obra que falta espera e a cidade faz o crescimento de sempre.
	var sem_tropa := _visao_com_obras(grade, viz, unidades, cidades, producao, ["universidade"])
	var prod_sem_tropa := _comandos(IA.planejar(sem_tropa), "produzir")
	_ok(prod_sem_tropa.size() == 1
		and String(prod_sem_tropa[0].get("item", "")) == "colono",
		"com a tropa abaixo do piso a obra espera e a cidade cresce, veio %s"
		% String(prod_sem_tropa[0].get("item", "")))

	# Obra que falta ganha do crescimento: é o que fecha a partida, e o colono continua sendo a
	# escolha quando a corrida está vazia (a prova antiga continua valendo para esse caso).
	var v := _visao_com_obras(grade, viz, guarnicao, cidades, producao, ["universidade"])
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
	var va := _visao_com_obras(grade, viz, guarnicao, cidades, duas, ["universidade", "observatorio"])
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
	var vb := _visao_com_obras(grade, viz, perto + guarnicao, cidades, com_militar, ["universidade"])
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


# --------------------------------------------------- equivalência das primitivas

# Estas provas entram pela primitiva, e não pelo `planejar`: o que mudou foi a fila de custo e a
# memória de passos, e o plano inteiro não isola uma da outra. O algoritmo de antes fica copiado
# aqui como referência, e a prova é que a versão nova devolve o mesmo dicionário, na mesma ordem de
# inserção, porque é a ordem de descoberta que decide os empates das fases seguintes.
func _conferir_distancias_por_balde() -> void:
	var origens := [Vector2i(0, 0), Vector2i(4, 3), Vector2i(7, 7)]
	for bruto in _terrenos_de_prova():
		var cenario: Dictionary = bruto
		var visao: Dictionary = cenario.visao
		var rotulo := String(cenario.rotulo)
		for origem in origens:
			var o: Vector2i = origem
			var novo: Dictionary = IA._distancias(visao, o)
			var velho := _distancias_do_jeito_velho(visao, o)
			_ok(var_to_str(novo.keys()) == var_to_str(velho.keys()),
				"a fila por baldes descobre as casas na mesma ordem que a varredura do conjunto aberto em %s, saindo de %s" % [rotulo, str(o)])
			_ok(var_to_str(novo) == var_to_str(velho),
				"a fila por baldes dá os mesmos custos que a varredura do conjunto aberto em %s, saindo de %s" % [rotulo, str(o)])


func _conferir_passos_guardados() -> void:
	var grade := _grade()
	var visao := _visao(grade, _vizinhos_de(grade), [], [])
	var memoria := {}
	var solto: Dictionary = IA._passos(visao, Vector2i(2, 2), {})
	var guardado: Dictionary = IA._passos(visao, Vector2i(2, 2), memoria)
	_ok(var_to_str(guardado) == var_to_str(solto), "a memória de passos devolve a mesma distância da busca solta")
	_ok(memoria.size() == 1, "a memória guarda uma entrada por origem consultada")
	var outra: Dictionary = IA._passos(visao, Vector2i(5, 1), memoria)
	_ok(var_to_str(outra) == var_to_str(IA._passos(visao, Vector2i(5, 1), {})), "a memória não mistura origens")
	var denovo: Dictionary = IA._passos(visao, Vector2i(2, 2), memoria)
	_ok(var_to_str(denovo) == var_to_str(solto) and memoria.size() == 2,
		"a segunda consulta da mesma origem sai da memória, sem busca nova")


func _conferir_espaco_por_mapa() -> void:
	# A regra de duas casas de distância passou a sair do mapa de cidades que o colono já calculava,
	# em vez de uma busca inteira por casa candidata. A pergunta de ameaça e guarnição é o mesmo
	# mapa cortado num raio, então a prova cobre os dois usos: a casa a casa, a nota decide o
	# espaço como a busca por casa candidata, e a nota contra o raio decide como a busca por cidade.
	var grade := _grade()
	var cidades := [_cidade(1, 1, Vector2i(1, 1), 2, -1, ""), _cidade(2, 1, Vector2i(6, 5), 2, -1, "")]
	var visao := _visao(grade, _vizinhos_de(grade), [], cidades)
	var tiles: Array = []
	var campos_do_jeito_velho: Array = []
	for bruto in cidades:
		var cidade: Dictionary = bruto
		tiles.append(cidade.tile)
		campos_do_jeito_velho.append(_passos_do_jeito_velho(visao, cidade.tile))
	var mapa: Dictionary = IA._mapa_multi(visao, tiles)
	var iguais := 0
	var raios := 0
	for chave in mapa.keys():
		var p: Vector2i = chave
		var nota := int(mapa.get(p, LONGE))
		# `_espaco_para_cidade` devolve true quando NENHUMA cidade está a menos de duas casas, que é
		# o mesmo que a nota do mapa ser dois ou mais. Fora do mapa alcançável a nota é LONGE e a
		# busca também não acha cidade perto: o vazio é "tem espaço" dos dois lados.
		if bool(IA._espaco_para_cidade(mapa, p)) == (nota >= int(IA.DISTANCIA_ENTRE_CIDADES)):
			iguais += 1
		for raio in [IA.RAIO_GUARNICAO, IA.RAIO_AMEACA]:
			var perto_do_jeito_velho := false
			for campo in campos_do_jeito_velho:
				var da_cidade: Dictionary = campo
				if int(da_cidade.get(p, LONGE)) <= int(raio):
					perto_do_jeito_velho = true
					break
			if (nota <= int(raio)) == perto_do_jeito_velho:
				raios += 1
	_ok(mapa.size() > 0 and iguais == mapa.size() and raios == mapa.size() * 2,
		"o mapa de cidades decide espaço e raio como a busca por cidade (%d de %d casas, %d de %d raios)"
		% [iguais, mapa.size(), raios, mapa.size() * 2])


# ------------------------------------------------- escolha de casa, casa a casa

# As duas escolhas em que o empate decide para onde a peça vai: o colono sem alvo e a peça que
# encurta caminho até um alvo. A varredura é exaustiva de propósito: toda casa passável como
# partida, dois raios de movimento, dois desenhos de cidade e os três terrenos. Provar uma casa só
# não pega empate; esta compara a casa escolhida em cada partida com o algoritmo antigo, que é
# exatamente a diferença que passou batida na primeira rodada de equivalência.
func _conferir_escolhas_do_plano() -> void:
	for bruto in _terrenos_de_prova():
		var cenario: Dictionary = bruto
		var visao: Dictionary = cenario.visao
		var rotulo := String(cenario.rotulo)
		var erros_do_colono := 0
		var colonos := 0
		var erros_da_peca := 0
		var pecas := 0
		for bruto_layout in _layouts_de_cidade():
			var cidades: Array = bruto_layout
			var primeira: Dictionary = cidades[0]
			var alvo: Vector2i = primeira.tile
			# O campo de cidades é do plano, não da chamada: aqui ele é montado uma vez por
			# desenho de cidade e entregue pronto, como o plano faz.
			var mapa_cidades := IA._mapa_multi(visao, IA._tiles_de(cidades))
			for y in range(ALTURA):
				for x in range(LARGURA):
					var casa := Vector2i(x, y)
					if not _passavel(visao.grade, casa):
						continue
					for movimentos in [1, 2]:
						var colono := _unidade(1, 1, "colono", "civil", casa, movimentos)
						var minhas: Array = [colono]
						var novo_colono := IA._caminhadas(visao, minhas, cidades, [], {}, mapa_cidades)
						var velho_colono := _caminhadas_do_jeito_velho(visao, minhas, cidades, [], {})
						colonos += 1
						if var_to_str(novo_colono) != var_to_str(velho_colono):
							erros_do_colono += 1
						var nova_casa := IA._aproximar(visao, casa, alvo, movimentos, {}, {})
						var velha_casa := _aproximar_do_jeito_velho(visao, casa, alvo, movimentos, {})
						pecas += 1
						if nova_casa != velha_casa:
							erros_da_peca += 1
		_ok(erros_do_colono == 0,
			"o colono para na mesma casa do algoritmo antigo em %d partidas do %s (%d diferentes)"
			% [colonos, rotulo, erros_do_colono])
		_ok(erros_da_peca == 0,
			"a peça para na mesma casa do algoritmo antigo em %d caminhos do %s (%d diferentes)"
			% [pecas, rotulo, erros_da_peca])
		# Primitivas com todas as casas como origem, e não três: ordem de descoberta e custo.
		var erros_dos_custos := 0
		var erros_dos_passos := 0
		var origens := 0
		for bruto_origem in visao.grade.keys():
			var origem: Vector2i = bruto_origem
			if not _passavel(visao.grade, origem):
				continue
			origens += 1
			if var_to_str(IA._distancias(visao, origem)) != var_to_str(_distancias_do_jeito_velho(visao, origem)):
				erros_dos_custos += 1
			if var_to_str(IA._passos(visao, origem, {})) != var_to_str(_passos_do_jeito_velho(visao, origem)):
				erros_dos_passos += 1
		_ok(erros_dos_custos == 0,
			"o custo por baldes é o do conjunto aberto nas %d origens do %s" % [origens, rotulo])
		_ok(erros_dos_passos == 0,
			"a busca de passos sem memória é a mesma nas %d origens do %s" % [origens, rotulo])


# Duas cidades: uma no canto e duas no meio do mapa. O segundo desenho é o que dá empate de nota
# para lados diferentes, que é o caso em que a ordem de descoberta decide sozinha.
func _layouts_de_cidade() -> Array:
	return [
		[_cidade(1, 1, Vector2i(0, 0), 2, -1, "")],
		[_cidade(1, 1, Vector2i(1, 1), 2, -1, ""), _cidade(2, 1, Vector2i(6, 5), 2, -1, "")],
	]


# ---------------------------------------------- equivalência da partida inteira

# O retrato que a IA recebe e as primitivas, turno a turno, em partidas de verdade: três sementes e
# os três tamanhos de mapa. A assinatura de cada turno é comparada com a tabela da árvore antiga
# (build/assinaturas_base.txt, que sai de `tools/medir_turno.gd --golden` com esta configuração);
# sem a tabela a prova avisa que não conferiu assinatura e o resto da prova continua valendo.
func _conferir_partida_equivalente() -> void:
	var base := _assinaturas_da_base()
	var retratos := 0
	var retratos_errados := 0
	var primitivas := 0
	var primitivas_erradas := 0
	var turnos_comparados := 0
	var divergencias := 0
	var producoes := 0
	var producoes_erradas := 0
	var primeiro_erro := ""
	var base_descrita := "ausente"
	if not base.is_empty():
		base_descrita = "%d turnos" % base.size()
	print("equivalencia: %d turnos por partida, %d sementes, %s | base de assinaturas %s" % [
		TURNOS_DA_EQUIVALENCIA, SEMENTES_DA_EQUIVALENCIA.size(),
		", ".join(PackedStringArray(TAMANHOS_DA_EQUIVALENCIA)), base_descrita])
	for bruto_semente in SEMENTES_DA_EQUIVALENCIA:
		var semente := int(bruto_semente)
		for bruto_tamanho in TAMANHOS_DA_EQUIVALENCIA:
			var nome := String(bruto_tamanho)
			var tamanho: Vector2i = JOGO.TAMANHOS_DE_MAPA[nome]
			var jogo = JOGO.new()
			if not bool(jogo.iniciar(semente, tamanho.x, tamanho.y, {"oponentes": OPONENTES_DA_EQUIVALENCIA})):
				continue
			var turnos := 0
			while turnos < TURNOS_DA_EQUIVALENCIA:
				var antes := int(jogo.turno)
				jogo.avancar_turno()
				var agora := int(jogo.turno)
				if agora == antes:
					break
				turnos += 1
				var donos := int(jogo.numero_de_donos())
				# Um dono por turno leva a conferência cara: o retrato é de todos, a primitiva é
				# de um, e o rodízio passa por todos os donos ao longo da partida.
				var conferido := 1 + (turnos % maxi(1, donos - 1))
				for dono in range(1, donos):
					var visao: Dictionary = jogo.visao_rival(dono)
					var erros := _conferir_retrato(jogo, visao, dono == conferido)
					retratos += 1
					if erros > 0:
						retratos_errados += 1
						if primeiro_erro.is_empty():
							primeiro_erro = "retrato do dono %d no turno %d da semente %d, mapa %s" % [
								dono, agora, semente, nome]
						continue
					if dono != conferido:
						continue
					# A lista de produção que a IA recebe é montada uma vez por dono e a da tela
					# uma vez por cidade. As duas precisam dizer a mesma coisa, na mesma ordem:
					# esta conferência compara linha por linha todo turno do dono do rodízio.
					producoes += 1
					var erro_da_producao := _primeira_divergencia_da_producao(jogo, dono)
					if erro_da_producao != "":
						producoes_erradas += 1
						if primeiro_erro.is_empty():
							primeiro_erro = erro_da_producao
					if turnos % CADA_DAS_PRIMITIVAS != 0:
						continue
					var origens := _origens_do_dono(visao, dono)
					if origens.is_empty():
						continue
					var origem: Vector2i = origens[turnos % origens.size()]
					primitivas += 1
					if var_to_str(IA._distancias(visao, origem)) != var_to_str(_distancias_do_jeito_velho(visao, origem)):
						primitivas_erradas += 1
						if primeiro_erro.is_empty():
							primeiro_erro = "custo por baldes saindo de %s no turno %d da semente %d" % [
								str(origem), agora, semente]
					primitivas += 1
					if var_to_str(IA._passos(visao, origem, {})) != var_to_str(_passos_do_jeito_velho(visao, origem)):
						primitivas_erradas += 1
						if primeiro_erro.is_empty():
							primeiro_erro = "busca de passos saindo de %s no turno %d da semente %d" % [
								str(origem), agora, semente]
				if base.is_empty():
					continue
				var chave := "%d;%d;%d;%d" % [semente, tamanho.x, tamanho.y, agora]
				if not base.has(chave):
					continue
				turnos_comparados += 1
				if jogo.assinatura().sha256_text() != String(base[chave]):
					divergencias += 1
					if primeiro_erro.is_empty():
						primeiro_erro = "assinatura do turno %d da semente %d, mapa %s, diverge da base" % [
							agora, semente, nome]
	_ok(retratos_errados == 0 and retratos > 0,
		"o retrato da IA continua o do mapa em %d visões de partida (%d erradas)" % [retratos, retratos_errados])
	_ok(primitivas_erradas == 0 and primitivas > 0,
		"custo por baldes e busca de passos iguais aos do algoritmo antigo em %d consultas de partida (%d erradas)"
		% [primitivas, primitivas_erradas])
	_ok(divergencias == 0 and (base.is_empty() or turnos_comparados > 0),
		"assinatura da partida igual à da tabela antiga em %d turnos (%d divergentes)" % [turnos_comparados, divergencias])
	_ok(producoes_erradas == 0 and producoes > 0,
		"lista de produção da IA igual à da tela em %d conferências de partida (%d erradas)" % [producoes, producoes_erradas])
	if not base.is_empty():
		# O contador de turnos conferidos precisa aparecer mesmo quando dá certo: uma tabela com
		# chave diferente da que a prova monta deixaria zero turnos comparados e zero divergências,
		# que é o mesmo veredito de uma comparação perfeita. A prova acima exige comparação maior
		# que zero quando a tabela existe, e esta linha mostra o número no log.
		print("equivalencia: assinatura conferida em %d turnos de %d da tabela, %d divergentes" % [
			turnos_comparados, base.size(), divergencias])
	if not producoes_erradas:
		# O número das conferências da lista de produção aparece no log: sem ele, zero erros de
		# uma prova que não rodou seria o mesmo veredito de zero erros de uma prova que rodou.
		print("equivalencia: lista de producao da IA igual a da tela em %d conferencias" % producoes)
	if not primeiro_erro.is_empty():
		print("equivalencia: primeiro erro em " + primeiro_erro)
	if base.is_empty():
		print("equivalencia: assinatura por turno NAO conferida, falta %s" % CAMINHO_DA_BASE)


# A lista de produção que a IA recebe passou a ser montada uma vez por dono, em vez de uma vez por
# cidade (ver `_producao_para_ia` no motor). Esta prova compara a lista nova com `opcoes_da_cidade`,
# que é a regra contada do começo e a que a tela mostra: mesma quantidade de linhas, mesma ordem, e
# os mesmos sete campos em cada linha. Divergir aqui é a IA enxergar uma opção que a tela não mostra,
# ou o contrário, e nenhuma assinatura de turno pegaria isso enquanto a escolha coincidisse.
func _primeira_divergencia_da_producao(jogo, dono: int) -> String:
	var rapida: Dictionary = jogo._producao_para_ia(dono)
	var cidades_do_dono := 0
	for c in jogo.cidades:
		if int(c.dono) != dono:
			continue
		cidades_do_dono += 1
		var id := int(c.id)
		if not rapida.has(id):
			return "a lista da IA nao tem a cidade %d do dono %d" % [id, dono]
		var da_ia: Array = rapida[id]
		var da_tela: Array = jogo.opcoes_da_cidade(id)
		if da_ia.size() != da_tela.size():
			return "cidade %d do dono %d: %d linhas na IA contra %d na tela" % [
				id, dono, da_ia.size(), da_tela.size()]
		for i in range(da_ia.size()):
			var linha_ia: Dictionary = da_ia[i]
			var linha_tela: Dictionary = da_tela[i]
			for campo in ["id", "nome", "tipo", "bloqueio"]:
				if String(linha_ia.get(campo, "")) != String(linha_tela.get(campo, "")):
					return "cidade %d do dono %d, linha %d: %s '%s' na IA contra '%s' na tela" % [
						id, dono, i, String(campo), String(linha_ia.get(campo, "")),
						String(linha_tela.get(campo, ""))]
			for campo in ["custo", "felicidade", "defesa"]:
				if int(linha_ia.get(campo, 0)) != int(linha_tela.get(campo, 0)):
					return "cidade %d do dono %d, linha %d: %s %d na IA contra %d na tela" % [
						id, dono, i, String(campo), int(linha_ia.get(campo, 0)),
						int(linha_tela.get(campo, 0))]
	if rapida.size() != cidades_do_dono:
		return "dono %d: %d cidades na lista da IA contra %d no mapa" % [
			dono, rapida.size(), cidades_do_dono]
	return ""


# Confere o retrato de um dono: a ordem das casas e da vizinhança, e, para o dono do rodízio, o
# valor de cada campo contra a leitura do mapa. Nada aqui escreve na visão: ela é somente leitura.
func _conferir_retrato(jogo, visao: Dictionary, conferir_valores: bool) -> int:
	var erros := 0
	var mapa = jogo.mapa
	var grade: Dictionary = visao.get("grade", {})
	var vizinhos: Dictionary = visao.get("vizinhos", {})
	var esperado: Array = []
	var esperado_vizinhos: Array = []
	for linha in range(mapa.altura):
		for coluna in range(mapa.largura):
			var p := Vector2i(coluna, linha)
			esperado.append(p)
			if mapa.passavel(p):
				esperado_vizinhos.append(p)
	if not _mesma_ordem(grade.keys(), esperado):
		erros += 1
	if not _mesma_ordem(vizinhos.keys(), esperado_vizinhos):
		erros += 1
	if not conferir_valores:
		return erros
	var dono_da_casa := {}
	var centros := {}
	for bruto in jogo.cidades:
		var cidade = bruto
		centros[cidade.tile] = true
		for casa in cidade.get("tiles", []):
			if not dono_da_casa.has(casa):
				dono_da_casa[casa] = int(cidade.dono)
	for bruto_casa in esperado:
		var p: Vector2i = bruto_casa
		var info: Dictionary = grade.get(p, {})
		var tipo := String(mapa.tipo(p))
		if (bool(info.get("passavel", false)) != bool(mapa.passavel(p))
				or int(info.get("custo", 0)) != int(mapa.custo_movimento(p))
				or String(info.get("tipo", "")) != tipo
				or bool(info.get("agua", false)) != (tipo == "água")
				or int(info.get("custo_navio", 0)) != JOGO.CUSTO_NAVIO
				or int(info.get("dono", -1)) != int(dono_da_casa.get(p, -1))
				or String(info.get("melhoria", "")) != String(jogo.melhorias_das_casas.get(p, ""))
				or bool(info.get("centro", false)) != centros.has(p)):
			erros += 1
			break
	var erros_da_vizinhanca := 0
	for bruto_casa in esperado_vizinhos:
		var p: Vector2i = bruto_casa
		var lista: Array = []
		for n in mapa.vizinhos(p):
			if mapa.passavel(n):
				lista.append(n)
		if not _mesma_ordem(vizinhos.get(p, []), lista):
			erros_da_vizinhanca += 1
	erros += erros_da_vizinhanca
	return erros


func _mesma_ordem(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if a[i] != b[i]:
			return false
	return true


# Origens que o plano consulta de verdade: as peças e as cidades do dono.
func _origens_do_dono(visao: Dictionary, dono: int) -> Array:
	var origens: Array = []
	for bruto in visao.get("unidades", []):
		var u: Dictionary = bruto
		if int(u.get("dono", -1)) == dono:
			origens.append(Vector2i(u.get("tile", Vector2i(-1, -1))))
	for bruto in visao.get("cidades", []):
		var c: Dictionary = bruto
		if int(c.get("dono", -1)) == dono:
			origens.append(Vector2i(c.get("tile", Vector2i(-1, -1))))
	return origens


# Tabela da árvore antiga: uma linha por turno, `semente;largura;altura;turno;sha256`.
func _assinaturas_da_base() -> Dictionary:
	var tabela := {}
	if not FileAccess.file_exists(CAMINHO_DA_BASE):
		return tabela
	var arquivo := FileAccess.open(CAMINHO_DA_BASE, FileAccess.READ)
	if arquivo == null:
		return tabela
	while not arquivo.eof_reached():
		var linha := arquivo.get_line().strip_edges()
		if linha.is_empty() or linha.begins_with("#"):
			continue
		var partes := linha.split(";")
		if partes.size() != 5:
			continue
		tabela["%s;%s;%s;%s" % [partes[0], partes[1], partes[2], partes[3]]] = String(partes[4])
	arquivo.close()
	return tabela


# Terrenos das provas de equivalência: custo uniforme, custo misto com água bloqueada e vizinhança
# de hexágono, que é a do mapa de verdade e não a de quatro lados dos outros cenários.
func _terrenos_de_prova() -> Array:
	var plana := _grade()
	var mista := {}
	for y in range(ALTURA):
		for x in range(LARGURA):
			var p := Vector2i(x, y)
			var agua := (x + y) % 7 == 3
			mista[p] = {
				"passavel": not agua, "custo": 1 + (x * 3 + y) % 3, "agua": agua,
				"custo_navio": 1, "dono": 1, "tipo": "água" if agua else "planície",
				"melhoria": "", "centro": false,
			}
	var direcoes := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]
	var hex := {}
	var hex_viz := {}
	for y in range(ALTURA):
		for x in range(LARGURA):
			var p := Vector2i(x, y)
			var lista: Array = []
			for bruto in direcoes:
				var d: Vector2i = bruto
				var n: Vector2i = p + d
				if n.x >= 0 and n.y >= 0 and n.x < LARGURA and n.y < ALTURA:
					lista.append(n)
			hex[p] = {
				"passavel": true, "custo": 1, "agua": false, "custo_navio": 1,
				"dono": 1, "tipo": "planície", "melhoria": "", "centro": false,
			}
			hex_viz[p] = lista
	return [
		{"rotulo": "terreno plano", "visao": _visao(plana, _vizinhos_de(plana), [], [])},
		{"rotulo": "terreno misto", "visao": _visao(mista, _vizinhos_de(mista), [], [])},
		{"rotulo": "vizinhança de hexágono", "visao": _visao(hex, hex_viz, [], [])},
	]


# Algoritmo de antes, copiado para servir de referência: escolhe a casa de menor custo varrendo o
# conjunto aberto, com desempate por y e depois x, e tira a escolhida com `remove_at`. Usa os mesmos
# leitores de visão da versão nova, então a única diferença que sobra é a ordem de retirada da fila,
# que é exatamente o que a prova quer medir.
func _distancias_do_jeito_velho(visao: Dictionary, origem: Vector2i) -> Dictionary:
	var custos := {}
	custos[origem] = 0
	var abertos: Array = [origem]
	while not abertos.is_empty():
		var escolhido := 0
		for i in range(1, abertos.size()):
			var p: Vector2i = abertos[i]
			var q: Vector2i = abertos[escolhido]
			var custo_p := int(custos.get(p, LONGE))
			var custo_q := int(custos.get(q, LONGE))
			if custo_p < custo_q or (custo_p == custo_q and _antes_de(p, q)):
				escolhido = i
		var atual: Vector2i = abertos[escolhido]
		abertos.remove_at(escolhido)
		for bruto in IA._vizinhos(visao, atual):
			var proximo: Vector2i = bruto
			var custo: int = IA._custo(visao, proximo)
			if custo <= 0:
				continue
			var novo: int = int(custos[atual]) + custo
			if custos.has(proximo) and int(custos[proximo]) <= novo:
				continue
			custos[proximo] = novo
			abertos.append(proximo)
	return custos


func _antes_de(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x


# Busca em largura de antes, sem memória: a mesma fila de vizinhança, com `dist` na ordem de
# descoberta. É a referência de valor e de ordem para a busca que agora guarda resultado por origem.
func _passos_do_jeito_velho(visao: Dictionary, origem: Vector2i) -> Dictionary:
	var dist := {origem: 0}
	var fila: Array = [origem]
	var i := 0
	while i < fila.size():
		var atual: Vector2i = fila[i]
		i += 1
		for bruto in IA._vizinhos(visao, atual):
			var proximo: Vector2i = bruto
			if dist.has(proximo):
				continue
			dist[proximo] = int(dist[atual]) + 1
			fila.append(proximo)
	return dist


# Regra de duas casas de distância de antes, por casa candidata: uma busca em largura por candidata.
func _espaco_do_jeito_velho(visao: Dictionary, tile: Vector2i, cidades: Array) -> bool:
	var da_casa := _passos_do_jeito_velho(visao, tile)
	for bruto in cidades:
		var cidade: Dictionary = bruto
		var outro: Vector2i = cidade.get("tile", Vector2i(-1, -1))
		if int(da_casa.get(outro, LONGE)) < int(IA.DISTANCIA_ENTRE_CIDADES):
			return false
	return true


# Colono sem alvo de antes, copiado inteiro: varre as casas na ordem em que `_distancias` as
# descobriu e fica com a primeira de nota máxima, com comparação estrita. A decisão é o que se
# compara com a versão nova, casa a casa, e não só o custo.
func _caminhadas_do_jeito_velho(visao: Dictionary, unidades: Array, cidades: Array, cidades_inimigas: Array, usados: Dictionary) -> Array:
	var saida: Array = []
	var todas: Array = []
	todas.append_array(cidades)
	todas.append_array(cidades_inimigas)
	var ocupados := IA._tiles_ocupados(cidades, cidades_inimigas, unidades)
	var mapa_cidades := IA._mapa_multi(visao, IA._tiles_de(todas))
	for bruto in unidades:
		var u: Dictionary = bruto
		var id := int(u.get("id", -1))
		if usados.has(id):
			continue
		if String(u.get("tipo", "")) != "colono":
			continue
		var movimentos := int(u.get("movimentos", 0))
		if movimentos <= 0:
			continue
		var pos: Vector2i = u.get("tile", Vector2i(-1, -1))
		var alcancaveis := _distancias_do_jeito_velho(visao, pos)
		var melhor := pos
		var melhor_nota := int(mapa_cidades.get(pos, LONGE))
		for chave in alcancaveis.keys():
			var p: Vector2i = chave
			if p == pos:
				continue
			if int(alcancaveis[p]) > movimentos:
				continue
			if ocupados.has(p):
				continue
			if not _espaco_do_jeito_velho(visao, p, todas):
				continue
			var nota := int(mapa_cidades.get(p, LONGE))
			if nota > melhor_nota:
				melhor_nota = nota
				melhor = p
		if melhor != pos:
			saida.append({"tipo": "mover", "unidade": id, "destino": melhor})
			usados[id] = true
	return saida


# Peça que encurta caminho de antes, copiada inteira: mesma varredura, mesma comparação estrita.
func _aproximar_do_jeito_velho(visao: Dictionary, pos: Vector2i, alvo: Vector2i, movimentos: int, ocupados: Dictionary) -> Vector2i:
	var passos_do_alvo := _passos_do_jeito_velho(visao, alvo)
	var atual := int(passos_do_alvo.get(pos, LONGE))
	if atual <= 1:
		return pos
	var alcancaveis := _distancias_do_jeito_velho(visao, pos)
	var melhor := pos
	var melhor_dist := atual
	for chave in alcancaveis.keys():
		var p: Vector2i = chave
		if p == pos:
			continue
		if int(alcancaveis[p]) > movimentos:
			continue
		if ocupados.has(p):
			continue
		var d := int(passos_do_alvo.get(p, LONGE))
		if d < melhor_dist:
			melhor_dist = d
			melhor = p
	return melhor


# --------------------------------------------------- batedor: reconhecimento, não tropa

# O batedor deixou de ser tropa por causa do item 9 do doc 100: no normal ele era o militar mais
# barato e, no empate de custo com o guerreiro, o desempate por nome o escolhia sempre, então a
# cidade de fronteira despejava batedor atrás de batedor e cada um deles virava ordem de atacar no
# primeiro contato, que é o scout rush que o dono reclamou. As provas abaixo fixam a regra nova em
# três frentes: a produção não repete o batedor, ele não recebe atacar em nenhum nível, e ele
# continua saindo da cidade para reconhecer. O carro de guerra, que substitui o batedor no Egito e
# luta como tropa, aparece como controle em cada frente.
func _conferir_producao_de_batedor() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 2, -1, "")]
	var producao := {100: [
		_item("batedor", "unidade", 15, "militar"),
		_item("guerreiro", "unidade", 15, "militar"),
		_item("monumento", "edificio", 20),
	]}
	var r: Array = IA.planejar(_visao(grade, viz, [], cidades, producao))
	var prod := _comandos(r, "produzir")
	_ok(prod.size() == 1, "a cidade sem fila e sem ameaça produz um item, o batedor de reconhecimento")
	_ok(_item_da_cidade_produzida(r, 100) == "batedor", "o batedor sai pelo passo do reconhecimento, e não pelo mais barato com desempate por nome")


func _conferir_producao_de_batedor_com_batedor_vivo() -> void:
	# O teto de um vale para o batedor vivo, e não só para o que a cidade pediu: sem isso a cidade
	# reporia o reconhecimento todo turno e voltaria a encher a fila.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 2, -1, "")]
	var unidades := [_unidade(8, 1, "batedor", "militar", Vector2i(5, 5), 2, 100, 5)]
	var producao := {100: [
		_item("batedor", "unidade", 15, "militar"),
		_item("guerreiro", "unidade", 15, "militar"),
	]}
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades, producao))
	_ok(_comandos(r, "produzir").size() == 1, "a cidade com batedor vivo continua produzindo um item")
	_ok(_item_da_cidade_produzida(r, 100) == "guerreiro", "com o batedor vivo a cidade pede tropa, e não um segundo batedor")


func _conferir_producao_de_batedor_na_fila() -> void:
	# O batedor na fila de outra cidade já ocupa o teto: duas cidades com fila vazia não podem
	# pedir um cada uma no mesmo turno, que era a versão de produção em massa do scout rush.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(100, 1, Vector2i(2, 2), 2, -1, "batedor"),
		_cidade(101, 1, Vector2i(6, 6), 2, -1, ""),
	]
	var producao := {
		100: [_item("batedor", "unidade", 15, "militar"), _item("guerreiro", "unidade", 15, "militar")],
		101: [_item("batedor", "unidade", 15, "militar"), _item("guerreiro", "unidade", 15, "militar")],
	}
	var r: Array = IA.planejar(_visao(grade, viz, [], cidades, producao))
	_ok(_comandos(r, "produzir").size() == 1, "só a cidade sem fila recebe produzir quando a outra já pede batedor")
	_ok(_item_da_cidade_produzida(r, 101) == "guerreiro", "o batedor na fila da vizinha já conta no teto e a cidade livre pede tropa")


func _conferir_producao_de_batedor_um_por_plano() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [
		_cidade(100, 1, Vector2i(1, 1), 2, -1, ""),
		_cidade(101, 1, Vector2i(6, 6), 2, -1, ""),
	]
	var producao := {
		100: [_item("batedor", "unidade", 15, "militar"), _item("guerreiro", "unidade", 15, "militar")],
		101: [_item("batedor", "unidade", 15, "militar"), _item("guerreiro", "unidade", 15, "militar")],
	}
	var r: Array = IA.planejar(_visao(grade, viz, [], cidades, producao))
	var prod := _comandos(r, "produzir")
	var batedores := 0
	for bruto in prod:
		var cmd: Dictionary = bruto
		if String(cmd.get("item", "")) == "batedor":
			batedores += 1
	_ok(prod.size() == 2, "as duas cidades sem fila recebem ordem de produzir")
	_ok(batedores == 1, "o plano pede um batedor só, mesmo com duas cidades livres")
	_ok(_item_da_cidade_produzida(r, 101) == "guerreiro", "a segunda cidade pede tropa no lugar do segundo batedor")


func _conferir_producao_de_batedor_com_ameaca() -> void:
	# Na cidade com inimigo ao lado a lista de ameaça é a militar de verdade. Antes desta regra o
	# batedor era o militar mais barato e vencia o empate com o guerreiro pelo nome, então a
	# própria defesa da cidade virava reconhecimento.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 2, -1, "")]
	var unidades := [_unidade(20, 0, "guerreiro", "militar", Vector2i(3, 2), 2, 100, 8)]
	var producao := {100: [
		_item("batedor", "unidade", 15, "militar"),
		_item("guerreiro", "unidade", 15, "militar"),
		_item("monumento", "edificio", 20),
	]}
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades, producao))
	_ok(_comandos(r, "produzir").size() == 1, "a cidade com ameaça ao lado produz um item")
	_ok(_item_da_cidade_produzida(r, 100) == "guerreiro", "ameaça ao lado pede tropa de verdade, nunca o batedor")


func _conferir_producao_de_carro_de_guerra() -> void:
	# A exclusiva egípcia substitui o batedor e luta como tropa: a regra nova filtra pelo tipo
	# batedor, então o carro de guerra tem de continuar na conta dos militares e na defesa.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var cidades := [_cidade(100, 1, Vector2i(2, 2), 2, -1, "")]
	var producao := {100: [
		_item("batedor", "unidade", 15, "militar"),
		_item("carro_de_guerra", "unidade", 22, "militar"),
	]}
	var paz: Array = IA.planejar(_visao(grade, viz, [], cidades, producao))
	_ok(_item_da_cidade_produzida(paz, 100) == "batedor", "em paz a cidade que só tem batedor e carro de guerra pede o reconhecimento")
	var ameaca: Array = IA.planejar(_visao(grade, viz, [_unidade(20, 0, "guerreiro", "militar", Vector2i(3, 2), 2, 100, 8)], cidades, producao))
	_ok(_item_da_cidade_produzida(ameaca, 100) == "carro_de_guerra", "sob ameaça o carro de guerra é escolhido, então a regra filtra o batedor e não a exclusiva")
	var com_carro := [_unidade(9, 1, "carro_de_guerra", "militar", Vector2i(5, 5), 2, 100, 9)]
	var vivo: Array = IA.planejar(_visao(grade, viz, com_carro, cidades, producao))
	_ok(_item_da_cidade_produzida(vivo, 100) == "batedor", "o carro de guerra vivo não ocupa o teto do batedor")


func _conferir_batedor_nao_ataca() -> void:
	# O batedor tem força 5 e alcance 1, então o motor e a fase de ataque o aceitavam como
	# qualquer militar. O guerreiro e o carro de guerra no mesmo lugar provam que a prova não é
	# vazia: o que some é a ordem do batedor, não a ordem de atacar.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var inimigo := _unidade(20, 0, "guerreiro", "militar", Vector2i(4, 3), 2, 100, 8)
	var batedor := [_unidade(10, 1, "batedor", "militar", Vector2i(3, 3), 2, 100, 5), inimigo]
	var guerra: Array = IA.planejar(_visao(grade, viz, batedor, [], {}, [], 1, ""))
	_ok(_comandos(guerra, "atacar").is_empty(), "batedor vizinho de inimigo não recebe ordem de atacar")
	var guerreiro := [_unidade(10, 1, "guerreiro", "militar", Vector2i(3, 3), 2, 100, 8), inimigo]
	var controle: Array = IA.planejar(_visao(grade, viz, guerreiro, [], {}, [], 1, ""))
	_ok(_comandos(controle, "atacar").size() == 1, "o guerreiro no mesmo lugar recebe atacar, então a prova do batedor não é vazia")
	var carro := [_unidade(10, 1, "carro_de_guerra", "militar", Vector2i(3, 3), 2, 100, 9), inimigo]
	var egipcio: Array = IA.planejar(_visao(grade, viz, carro, [], {}, [], 1, ""))
	_ok(_comandos(egipcio, "atacar").size() == 1, "o carro de guerra, que substitui o batedor no Egito, continua atacando")


func _conferir_batedor_nao_ataca_cidade() -> void:
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var batedor := [_unidade(10, 1, "batedor", "militar", Vector2i(3, 3), 2, 100, 5)]
	var cidades := [_cidade(200, 0, Vector2i(4, 3), 1, 20)]
	var r: Array = IA.planejar(_visao(grade, viz, batedor, cidades))
	_ok(_comandos(r, "atacar").is_empty(), "batedor vizinho de cidade inimiga enfraquecida não ataca")


func _conferir_batedor_nao_ataca_por_dificuldade() -> void:
	# A regra vale nos três níveis, e não só no normal: o seletor não devolve o scout rush para
	# quem escolhe dura, e a branda não usa o batedor como tropa depois que a janela abre.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var batedor := [_unidade(10, 1, "batedor", "militar", Vector2i(3, 3), 2, 100, 5)]
	var inimigo := [_unidade(20, 0, "guerreiro", "militar", Vector2i(4, 3), 2, 100, 8)]
	var unidades: Array = []
	unidades.append_array(batedor)
	unidades.append_array(inimigo)
	var dura: Array = IA.planejar(_visao(grade, viz, unidades, [], {}, [], 1, ""), IA.DIFICULDADE_DURA)
	_ok(_comandos(dura, "atacar").is_empty(), "na dura o batedor também não recebe ordem de atacar")
	var branda: Array = IA.planejar(_visao(grade, viz, unidades, [], {}, [], 40, ""), IA.DIFICULDADE_BRANDA)
	_ok(_comandos(branda, "atacar").is_empty(), "na branda, com a janela aberta, o batedor também não ataca")


func _conferir_batedor_reconhece() -> void:
	# Tirar o ataque do batedor não pode deixá-lo parado: o reconhecimento é o único olho do rival
	# e o único trabalho que sobra para ele. O destino é a casa mais longe da cidade própria que
	# cabe nos movimentos, longe da cidade inimiga, e não um alvo de ataque.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var casa := _cidade(100, 1, Vector2i(1, 1), 2, -1, "")
	var cidades := [casa, _cidade(200, 0, Vector2i(7, 7), 1, 300, "")]
	var unidades := [_unidade(10, 1, "batedor", "militar", Vector2i(2, 2), 2, 100, 5)]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, cidades))
	var mov := _comandos(r, "mover")
	var destino := Vector2i(-1, -1)
	if mov.size() == 1:
		var cmd: Dictionary = mov[0]
		destino = cmd.get("destino", Vector2i(-1, -1))
	_ok(mov.size() == 1, "o batedor sem alvo de ataque recebe ordem de reconhecer")
	_ok(_passavel(grade, destino), "o destino do reconhecimento é passável")
	_ok(_custo_min(grade, viz, Vector2i(2, 2), destino) <= 2, "o reconhecimento cabe nos movimentos do batedor")
	_ok(_dist_min_cidades(viz, destino, [casa]) > _dist_min_cidades(viz, Vector2i(2, 2), [casa]), "o reconhecimento afasta o batedor da cidade própria")
	_ok(_passos(viz, destino, Vector2i(7, 7)) > 3, "o reconhecimento não encosta na cidade inimiga")


func _conferir_batedor_reconhece_no_limite() -> void:
	# No canto do mapa não existe casa mais longe da cidade: o batedor fica parado em vez de
	# passear. Sem isso o plano gastaria ordem de mover todo turno para voltar ao mesmo lugar.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var casa := _cidade(100, 1, Vector2i(1, 1), 2, -1, "")
	var unidades := [_unidade(10, 1, "batedor", "militar", Vector2i(7, 7), 2, 100, 5)]
	var r: Array = IA.planejar(_visao(grade, viz, unidades, [casa]))
	_ok(_comandos(r, "mover").is_empty(), "no canto do mapa, sem casa mais longe, o batedor não recebe ordem de mover")


func _conferir_batedor_nao_entra_no_raio() -> void:
	# O reconhecimento serve para ver o inimigo, não para morrer na guarnição dele: a casa de
	# destino respeita o mesmo raio em que a cidade já se arma.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var casa := _cidade(100, 1, Vector2i(1, 1), 2, -1, "")
	var batedor := [_unidade(10, 1, "batedor", "militar", Vector2i(5, 5), 2, 100, 5)]
	var com_inimigo: Array = []
	com_inimigo.append_array(batedor)
	com_inimigo.append(_unidade(20, 0, "guerreiro", "militar", Vector2i(7, 7), 2, 100, 8))
	var r: Array = IA.planejar(_visao(grade, viz, com_inimigo, [casa]))
	_ok(_comandos(r, "mover").is_empty(), "o reconhecimento não entra no raio de guarnição do inimigo")
	var livre: Array = IA.planejar(_visao(grade, viz, batedor, [casa]))
	_ok(_comandos(livre, "mover").size() == 1, "sem inimigo por perto o mesmo batedor reconhece")


func _conferir_batedor_nao_encosta_em_cidade_inimiga() -> void:
	# O batedor em (7,5) só tem uma casa que o afasta da cidade própria, (7,6), e ela é vizinha da
	# cidade inimiga em (7,7). Com a cidade no mapa ele fica parado; sem ela anda para (7,6), então
	# o que segura o batedor é a vizinhança da cidade inimiga, e não a falta de destino.
	var grade := _grade()
	var viz := _vizinhos_de(grade)
	var casa := _cidade(100, 1, Vector2i(1, 1), 2, -1, "")
	var batedor := [_unidade(10, 1, "batedor", "militar", Vector2i(7, 5), 2, 100, 5)]
	var com_cidade := [casa, _cidade(200, 0, Vector2i(7, 7), 1, 300, "")]
	var r: Array = IA.planejar(_visao(grade, viz, batedor, com_cidade))
	_ok(_comandos(r, "mover").is_empty(), "o reconhecimento não encosta na vizinhança de cidade inimiga")
	var livre: Array = IA.planejar(_visao(grade, viz, batedor, [casa]))
	_ok(_comandos(livre, "mover").size() == 1, "sem a cidade inimiga o mesmo batedor anda para a casa mais longe")