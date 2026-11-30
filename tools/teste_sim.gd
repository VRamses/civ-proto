extends SceneTree
# Prova automatizada da camada de simulação: determinismo, regras e recusas.
# Roda sem tela: Godot --headless --path . --script tools/teste_sim.gd

const JOGO := preload("res://scripts/sim/jogo.gd")
const MAPA := preload("res://scripts/sim/mapa.gd")
const GRADE := preload("res://scripts/hex_grid.gd")
const SEMENTE := 20261129
const ROTEIRO := [
	{"tipo": "turno"}, {"tipo": "turno"}, {"tipo": "turno"},
	{"tipo": "turno"}, {"tipo": "turno"}, {"tipo": "turno"},
]

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da simulação ==")
	_conferir_determinismo()
	_conferir_sementes_diferentes()
	_conferir_turnos()
	_conferir_movimento()
	_conferir_fundacao()
	_conferir_pesquisa()
	_conferir_texto()
	_conferir_view_igual()
	print("")
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA SIMULAÇÃO FALHOU")
		quit(1)
	else:
		print("TESTE DA SIMULAÇÃO OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _novo(semente := SEMENTE):
	var j = JOGO.new()
	var ok: bool = j.iniciar(semente, 34, 24)
	if not ok:
		print("FALHA: não consegui iniciar a simulação")
		quit(1)
	_ok(ok, "iniciar com a semente %d" % semente)
	return j


func _conferir_texto() -> void:
	# Regra de tom de voz: evento no passado, com número, sem exclamação e sem travessão.
	var j = _novo(20261201)
	var colono := -1
	for u in j.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == 0:
			colono = int(u.id)
	_ok(colono >= 0, "o jogador começa com colono para o teste de texto")
	var fundou: Dictionary = j.executar({"tipo": "fundar", "unidade": colono})
	_ok(bool(fundou.ok), "o colono funda cidade antes do teste de texto")
	for i in range(24):
		j.executar({"tipo": "turno"})
	_ok(j.eventos.size() > 6, "24 turnos com cidade geram eventos de sobra, vieram %d" % j.eventos.size())
	var sem_exclamacao := true
	var sem_travessao := true
	var com_ponto := true
	var com_tipo := true
	var curto := true
	for e in j.eventos:
		var t := String(e.texto)
		if t.contains("!"):
			sem_exclamacao = false
		if t.contains("—"):
			sem_travessao = false
		if not t.ends_with("."):
			com_ponto = false
		if String(e.tipo).is_empty() or int(e.turno) <= 0:
			com_tipo = false
		if t.length() > 90:
			curto = false
	_ok(sem_exclamacao, "nenhum evento usa exclamação")
	_ok(sem_travessao, "nenhum evento usa travessão")
	_ok(com_ponto, "todo evento termina em ponto")
	_ok(com_tipo, "todo evento traz turno e tipo preenchidos")
	_ok(curto, "nenhum evento passa de 90 caracteres")


func _conferir_determinismo() -> void:
	var a = _novo()
	var b = _novo()
	_ok(a.assinatura() == b.assinatura(), "dois jogos com a mesma semente começam iguais")
	for cmd in ROTEIRO:
		a.executar(cmd)
		b.executar(cmd)
	_ok(a.assinatura() == b.assinatura(), "mesma semente e mesmos comandos dão a mesma assinatura")
	_ok(a.turno == 7, "seis comandos de turno levam do turno 1 ao 7, veio %d" % a.turno)

	# Replay: um terceiro jogo que repete o roteiro do zero tem que chegar no mesmo ponto.
	var c = _novo()
	for cmd in ROTEIRO:
		c.executar(cmd)
	_ok(c.assinatura() == a.assinatura(), "replay do roteiro no zero reproduz a assinatura")


func _conferir_sementes_diferentes() -> void:
	var a = _novo(SEMENTE)
	var b = _novo(SEMENTE + 1)
	_ok(a.mapa.assinatura() != b.mapa.assinatura(), "sementes diferentes geram terrenos diferentes")
	_ok(a.unidades[0].tile != b.unidades[0].tile or a.unidades[1].tile != b.unidades[1].tile,
		"sementes diferentes mudam pelo menos uma posição inicial")


func _conferir_turnos() -> void:
	var j = _novo()
	var ouro_antes: int = int(j.jogadores[0].ouro)
	var ciencia_antes: int = int(j.jogadores[0].ciencia)
	var r: Dictionary = j.rendimento(0)
	_ok(int(r.ouro) == 2 + 0 and int(r.ciencia) == 2,
		"sem cidade o rendimento é o base, veio ouro=%d ciência=%d" % [int(r.ouro), int(r.ciencia)])
	j.executar({"tipo": "turno"})
	_ok(int(j.jogadores[0].ouro) == ouro_antes + int(r.ouro), "o ouro soma o rendimento do turno")
	_ok(int(j.jogadores[0].ciencia) == ciencia_antes, "a ciência por turno é taxa, não estoque")
	_ok(int(j.pesquisa[0].acumulado) > 0, "a pesquisa acumula ciência no fim do turno")
	_ok(String(j.pesquisa[0].atual) != "", "há uma tecnologia em pesquisa sem escolha manual")

	# 60 turnos de pesquisa precisam produzir tecnologias concluídas.
	var k = _novo()
	for i in range(60):
		k.executar({"tipo": "turno"})
	var concluidas: Array = k.pesquisa[0].concluidas
	_ok(concluidas.size() >= 3, "60 turnos concluem ao menos 3 tecnologias, veio %d" % concluidas.size())
	var fechado := true
	for tec_id in concluidas:
		for req in k.tecnologias[tec_id].requer:
			if not concluidas.has(req):
				fechado = false
	_ok(fechado, "toda tecnologia concluída tinha os pré-requisitos concluídos")
	_ok(k.turno == 61, "60 turnos terminam no turno 61, veio %d" % k.turno)


func _conferir_movimento() -> void:
	var j = _novo()
	var u: Dictionary = j.unidades[0]
	var origem: Vector2i = u.tile
	var mov_antes: int = int(u.movimentos)
	var destino := Vector2i(-9999, -9999)
	for n in j.mapa.vizinhos(origem):
		if j.mapa.passavel(n) and j.unidade_no_tile(n).is_empty():
			destino = n
			break
	_ok(destino != Vector2i(-9999, -9999), "existe vizinho livre para testar o movimento")
	if destino == Vector2i(-9999, -9999):
		return

	var antes := j.assinatura()
	var res: Dictionary = j.executar({"tipo": "mover", "unidade": int(u.id), "destino": destino})
	_ok(bool(res.ok), "mover para vizinho passável é aceito: " + String(res.motivo))
	_ok(j.unidade_por_id(int(u.id)).tile == destino, "a unidade chega no destino")
	_ok(int(j.unidade_por_id(int(u.id)).movimentos) < mov_antes, "o movimento gasta movimento")

	# Recusas: cada uma tem que deixar a assinatura idêntica.
	var agua := _achar(j, "água")
	var montanha := _achar(j, "montanha")
	var vizinhos_destino: Array = j.mapa.vizinhos(destino)
	var depois := j.assinatura()
	var recusas := [
		{"tipo": "mover", "unidade": 9999, "destino": vizinhos_destino[0]},
		{"tipo": "mover", "unidade": int(u.id), "destino": destino},
		{"tipo": "mover", "unidade": int(u.id), "destino": agua},
		{"tipo": "mover", "unidade": int(u.id), "destino": montanha},
		{"tipo": "mover", "unidade": int(u.id), "destino": Vector2i(5000, 5000)},
		{"tipo": "voar", "unidade": int(u.id)},
	]
	for cmd in recusas:
		var r: Dictionary = j.executar(cmd)
		_ok(not bool(r.ok), "comando recusado: %s" % String(cmd.get("tipo", "")))
		_ok(j.assinatura() == depois, "estado intacto depois de recusa de %s" % String(cmd.get("tipo", "")))


func _conferir_view_igual() -> void:
	# A view ainda tem a própria cópia da fórmula do terreno; este teste garante que as duas concordam.
	var m = MAPA.new()
	m.gerar(SEMENTE, 34, 24)
	var g = GRADE.new()
	g.generate(SEMENTE, 34, 24)
	var tipos_diferentes := 0
	var alturas_diferentes := 0
	for linha in range(m.altura):
		for coluna in range(m.largura):
			var p := Vector2i(coluna, linha)
			var t: Dictionary = g.tile_at(p)
			if String(t.get("type", "")) != m.tipo(p):
				tipos_diferentes += 1
			if absf(float(t.get("height", 0.0)) - m.altura_relativa(p)) > 0.0001:
				alturas_diferentes += 1
	_ok(tipos_diferentes == 0, "mapa e view concordam no tipo em todos os tiles, diferenças: %d" % tipos_diferentes)
	_ok(alturas_diferentes == 0, "mapa e view concordam na altura em todos os tiles, diferenças: %d" % alturas_diferentes)
	g.free()


func _achar(j, tipo: String) -> Vector2i:
	for linha in range(j.mapa.altura):
		for coluna in range(j.mapa.largura):
			var p := Vector2i(coluna, linha)
			if j.mapa.tipo(p) == tipo:
				return p
	return Vector2i(-9999, -9999)


func _conferir_fundacao() -> void:
	var j = _novo()
	var colono: Dictionary = {}
	for u in j.unidades:
		if u.tipo == "colono" and int(u.dono) == 0:
			colono = u
			break
	_ok(not colono.is_empty(), "o jogador começa com um colono")
	if colono.is_empty():
		return

	var guerra := {}
	for u in j.unidades:
		if u.tipo == "guerreiro" and int(u.dono) == 0:
			guerra = u
	_ok(not guerra.is_empty(), "o jogador começa com um guerreiro")
	if not guerra.is_empty():
		var r_guerra: Dictionary = j.executar({"tipo": "fundar", "unidade": int(guerra.id)})
		_ok(not bool(r_guerra.ok), "guerreiro não funda cidade")

	var antes_unidades: int = j.unidades.size()
	var r: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id)})
	_ok(bool(r.ok), "o colono funda cidade: " + String(r.motivo))
	_ok(j.cidades.size() == 1, "existe uma cidade")
	_ok(j.unidades.size() == antes_unidades - 1, "o colono sai do mapa ao fundar")
	_ok(j.cidade_no_tile(colono.tile).size() > 0, "a cidade fica no tile do colono")

	var r2: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id)})
	_ok(not bool(r2.ok), "fundar de novo com a mesma unidade é recusado")

	var rend: Dictionary = j.rendimento(0)
	_ok(int(rend.ouro) > 2, "a cidade aumenta o ouro por turno, veio %d" % int(rend.ouro))
	_ok(int(rend.cultura) == 2, "a cidade soma cultura, veio %d" % int(rend.cultura))

	# Crescimento: 12 turnos com população 1 precisam subir a população.
	for i in range(12):
		j.executar({"tipo": "turno"})
	_ok(int(j.cidades[0].populacao) >= 2, "a cidade cresce em 12 turnos, população %d" % int(j.cidades[0].populacao))


func _conferir_pesquisa() -> void:
	var j = _novo()
	var disp: Array = j.disponiveis(0)
	_ok(disp.has("agricultura"), "agricultura começa disponível")
	_ok(not disp.has("escrita"), "escrita começa bloqueada")

	var r: Dictionary = j.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": "escrita"})
	_ok(not bool(r.ok), "pesquisar tecnologia bloqueada é recusado")

	var r2: Dictionary = j.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": "mineracao"})
	_ok(bool(r2.ok), "pesquisar tecnologia disponível é aceito: " + String(r2.motivo))
	_ok(String(j.pesquisa[0].atual) == "mineracao", "a pesquisa atual muda para mineração")
	_ok(int(j.pesquisa[0].acumulado) == 0, "trocar de pesquisa zera o acumulado")

	var r3: Dictionary = j.executar({"tipo": "pesquisar", "jogador": 0, "tecnologia": "inexistente"})
	_ok(not bool(r3.ok), "tecnologia inexistente é recusada")
