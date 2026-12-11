extends SceneTree
# Mede o custo de uma gravação: retrato do estado, envelope do Salvar e escrita atômica no disco.
# Serve para a prova de orçamento do autosave (p95 tem de caber em 30 ms num mapa de 44x30 com seis
# povos no meio da partida, que é o pior caso de retrato).
#
# Rodar: godot --headless --path . --script res://tools/medir_salvar.gd --quit-after 900
# Argumentos opcionais, depois de `--`: --turnos N (turnos jogados antes de medir),
# --amostras N e --tamanho LxA.

const JOGO := preload("res://scripts/sim/jogo.gd")
const SALVAR := preload("res://scripts/sim/salvar.gd")
const OPONENTES := ["roma", "maias", "estados_unidos", "portugal", "india"]
const SEMENTE := 20261211
const LARGURA := 44
const ALTURA := 30
const TURNOS_ATE_MEDIR := 20
const AMOSTRAS := 40
const ORCAMENTO_P95 := 30.0
const CAMINHO := "user://medir_salvar.json"


func _initialize() -> void:
	var turnos := _inteiro("--turnos", TURNOS_ATE_MEDIR)
	var amostras := _inteiro("--amostras", AMOSTRAS)
	var largura := LARGURA
	var altura := ALTURA
	var tamanho := _texto("--tamanho", "")
	if tamanho.contains("x"):
		var partes := tamanho.split("x")
		if partes.size() == 2:
			largura = int(partes[0])
			altura = int(partes[1])

	var jogo = JOGO.new()
	if not jogo.iniciar(SEMENTE, largura, altura, {"oponentes": OPONENTES}):
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
		return
	print("== medir salvar ==")
	print("semente %d | mapa %dx%d | donos %d | turnos jogados %d | amostras %d" % [
		SEMENTE, largura, altura, jogo.numero_de_donos(), turnos, amostras])
	for i in range(turnos):
		jogo.avancar_turno()

	var tempos: Array = []
	var bytes := 0
	var falhas := 0
	for i in range(amostras):
		var inicio := Time.get_ticks_usec()
		var envelope: Dictionary = SALVAR.montar(jogo.retrato_para_arquivo())
		var gasto := float(Time.get_ticks_usec() - inicio) / 1000.0
		var escrita := SALVAR.gravar(CAMINHO, envelope)
		gasto = float(Time.get_ticks_usec() - inicio) / 1000.0
		if not bool(escrita.get("ok", false)):
			falhas += 1
		if i == 0 and FileAccess.file_exists(CAMINHO):
			var disco := FileAccess.open(CAMINHO, FileAccess.READ)
			if disco != null:
				bytes = int(disco.get_length())
				disco.close()
		tempos.append(gasto)

	var ordenados: Array = tempos.duplicate()
	ordenados.sort()
	var total := 0.0
	for bruto in tempos:
		total += float(bruto)
	var p50 := _percentil(ordenados, 50.0)
	var p95 := _percentil(ordenados, 95.0)
	var maximo := float(ordenados[ordenados.size() - 1])
	print("")
	print("gravacoes medidas %d | p50 %.2f ms | p95 %.2f ms | max %.2f ms | media %.2f ms | arquivo %d bytes | falhas %d" % [
		tempos.size(), p50, p95, maximo, total / float(tempos.size()), bytes, falhas])
	var cabe := p95 <= ORCAMENTO_P95
	print("orcamento do autosave: p95 <= %.0f ms | medido %.2f ms | %s" % [
		ORCAMENTO_P95, p95, "PASSOU" if cabe else "FALHOU"])
	if FileAccess.file_exists(CAMINHO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	quit(0 if cabe and falhas == 0 else 1)


func _percentil(ordenados: Array, percentil: float) -> float:
	var indice := int(ceil(percentil / 100.0 * float(ordenados.size()))) - 1
	return float(ordenados[clampi(indice, 0, ordenados.size() - 1)])


func _argumentos() -> PackedStringArray:
	var todos := PackedStringArray()
	todos.append_array(OS.get_cmdline_user_args())
	todos.append_array(OS.get_cmdline_args())
	return todos


func _texto(nome: String, padrao: String) -> String:
	var args := _argumentos()
	for i in range(args.size() - 1):
		if String(args[i]) == nome:
			return String(args[i + 1])
	return padrao


func _inteiro(nome: String, padrao: int) -> int:
	var bruto := _texto(nome, "")
	if bruto.is_empty():
		return padrao
	return int(bruto)
