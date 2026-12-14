extends SceneTree
# Perfil do turno por fase: mede separadamente a abertura, o turno dos cinco rivais e o fechamento,
# porque `jogo.avancar_turno()` é a soma exata das três. Serve para achar o pedaço que dói antes de
# otimizar qualquer coisa: a conta é a mesma do medidor, só que partida em três.
#
# Rodar: godot --headless --path . --script res://tools/perfil_turno.gd --quit-after 900
# Argumentos opcionais, depois de `--`: --semente N, --tamanho LxA, --turnos N.
#
# As linhas "visao" e "plano" são PEDAÇOS da linha "rival", e não fases ao lado dela: o plano do
# turno roda uma vez a visão e o plano de cada dono para medir os dois, e a linha "rival" é o
# intervalo inteiro, aquecimento incluído. Somar visao + plano + rival conta duas vezes e não fecha
# com o total; a medição do turno que vale para meta é a de `tools/medir_turno.gd`, que não
# duplica trabalho nenhum.

const JOGO := preload("res://scripts/sim/jogo.gd")
const IA_RIVAL := preload("res://scripts/sim/ia_rival.gd")
const OPONENTES := ["roma", "maias", "estados_unidos", "portugal", "india"]
const SEMENTE_PADRAO := 20261211
const LARGURA_PADRAO := 44
const ALTURA_PADRAO := 30
const TURNOS_PADRAO := 60


func _initialize() -> void:
	var semente := _inteiro("--semente", SEMENTE_PADRAO)
	var largura := LARGURA_PADRAO
	var altura := ALTURA_PADRAO
	var tamanho := _texto("--tamanho", "")
	if tamanho.contains("x"):
		var partes := tamanho.split("x")
		if partes.size() == 2:
			largura = int(partes[0])
			altura = int(partes[1])
	var turnos := _inteiro("--turnos", TURNOS_PADRAO)
	var oponentes := OPONENTES

	var jogo = JOGO.new()
	if not jogo.iniciar(semente, largura, altura, {"oponentes": oponentes}):
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
		return
	print("== perfil do turno ==")
	print("semente %d | mapa %dx%d | donos %d | turnos %d" % [
		semente, largura, altura, jogo.numero_de_donos(), turnos])

	var t_abre: Array = []
	var t_rival: Array = []
	var t_fecha: Array = []
	var t_total: Array = []
	var t_visao: Array = []
	var t_plano: Array = []
	var turno_anterior := int(jogo.turno)
	while t_total.size() < turnos:
		var inicio := Time.get_ticks_usec()
		var abertura: Dictionary = jogo.abrir_turno()
		var meio := Time.get_ticks_usec()
		# A visão e o plano são leitura pura: medir os dois à parte não muda o estado e diz se o
		# custo do rival está em enxergar o mapa ou em decidir o que fazer com ele.
		for dono in range(1, jogo.numero_de_donos()):
			var marca_visao := Time.get_ticks_usec()
			var visao: Dictionary = jogo.visao_rival(int(dono))
			var marca_plano := Time.get_ticks_usec()
			IA_RIVAL.planejar(visao)
			var marca_fim := Time.get_ticks_usec()
			t_visao.append(float(marca_plano - marca_visao) / 1000.0)
			t_plano.append(float(marca_fim - marca_plano) / 1000.0)
		jogo.jogar_rival()
		var antes_do_fim := Time.get_ticks_usec()
		var fechamento: Dictionary = jogo.fechar_turno(abertura["avisos"], abertura["ataques"])
		var fim := Time.get_ticks_usec()
		if fechamento.is_empty():
			print("FALHA: o fechamento do turno voltou vazio")
			quit(1)
			return
		t_abre.append(float(meio - inicio) / 1000.0)
		t_rival.append(float(antes_do_fim - meio) / 1000.0)
		t_fecha.append(float(fim - antes_do_fim) / 1000.0)
		t_total.append(float(fim - inicio) / 1000.0)
		var agora := int(jogo.turno)
		if agora == turno_anterior:
			print("a partida parou no turno %d" % agora)
			break
		turno_anterior = agora
	print("")
	_linha("abertura", t_abre)
	_linha("  visao ", t_visao)
	_linha("  plano ", t_plano)
	_linha("rival(visao+plano dentro)", t_rival)
	_linha("fecham. ", t_fecha)
	_linha("total   ", t_total)
	quit(0)


func _linha(rotulo: String, tempos: Array) -> void:
	if tempos.is_empty():
		return
	var ordenados: Array = tempos.duplicate()
	ordenados.sort()
	var total := 0.0
	for bruto in tempos:
		total += float(bruto)
	print("%s | p50 %7.2f ms | p95 %7.2f ms | max %7.2f ms | media %7.2f ms | total %8.0f ms" % [
		rotulo, _percentil(ordenados, 50.0), _percentil(ordenados, 95.0),
		float(ordenados[ordenados.size() - 1]), total / float(tempos.size()), total])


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
