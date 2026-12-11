extends SceneTree
# Mede o custo de um turno da simulação com seis povos e imprime a assinatura do estado a cada dez
# turnos. Serve para comparar duas versões do motor no mesmo comando: a raiz roda antes e depois da
# mudança e confere tempo e assinatura.
#
# Rodar: godot --headless --path . --script res://tools/medir_turno.gd --quit-after 900
# Argumentos opcionais, depois de `--`: --semente N, --tamanho LxA, --turnos N,
# --oponentes roma,maias e --golden.
# Exemplo: ... -- --semente 7 --tamanho 34x24 --turnos 200
#
# `--golden` grava a assinatura de TODO turno em build/assinaturas_base.txt, uma linha por turno no
# formato `semente;largura;altura;turno;sha256`. Rodado na árvore antiga com a configuração da prova
# de equivalência, é a tabela contra a qual `tools/teste_ia.gd` confere a partida turno a turno.

const JOGO := preload("res://scripts/sim/jogo.gd")
const OPONENTES := ["roma", "maias", "estados_unidos", "portugal", "india"]
const CAMINHO_DA_BASE := "res://build/assinaturas_base.txt"
const SEMENTE_PADRAO := 20261211
const LARGURA_PADRAO := 44
const ALTURA_PADRAO := 30
const TURNOS_PADRAO := 200
const PASSO_DA_ASSINATURA := 10
const DIGITOS_DA_ASSINATURA := 16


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
	largura = _inteiro("--largura", largura)
	altura = _inteiro("--altura", altura)
	var turnos := _inteiro("--turnos", TURNOS_PADRAO)
	var oponentes := _lista("--oponentes", OPONENTES)
	var gravar_base := _tem_flag("--golden")

	var jogo = JOGO.new()
	if not jogo.iniciar(semente, largura, altura, {"oponentes": oponentes}):
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
		return
	print("== medir turno ==")
	print("semente %d | mapa %dx%d | donos %d | turnos pedidos %d" % [
		semente, largura, altura, jogo.numero_de_donos(), turnos])

	var tempos: Array = []
	var resumo := PackedStringArray()
	var linhas_da_base := PackedStringArray()
	var turno_anterior := int(jogo.turno)
	while tempos.size() < turnos:
		var inicio := Time.get_ticks_usec()
		jogo.avancar_turno()
		var gasto := float(Time.get_ticks_usec() - inicio) / 1000.0
		tempos.append(gasto)
		var agora := int(jogo.turno)
		if agora == turno_anterior:
			print("a partida parou no turno %d" % agora)
			break
		turno_anterior = agora
		if gravar_base:
			linhas_da_base.append("%d;%d;%d;%d;%s" % [
				semente, largura, altura, agora, jogo.assinatura().sha256_text()])
		if agora % PASSO_DA_ASSINATURA == 0:
			var marca := jogo.assinatura().sha256_text().substr(0, DIGITOS_DA_ASSINATURA)
			resumo.append("%d=%s" % [agora, marca])
			print("turno %d | %8.2f ms | assinatura %s" % [agora, gasto, marca])
	_imprimir_estatistica(tempos)
	# Linha única no fim: é ela que a raiz compara entre as duas versões do motor.
	print("resumo " + " ".join(resumo))
	if gravar_base:
		_gravar_base(linhas_da_base)
	quit(0)


func _gravar_base(linhas: PackedStringArray) -> void:
	# Acrescenta ao que já existe: rodar a mesma configuração duas vezes não duplica a tabela porque
	# a leitura da prova guarda a última linha de cada chave.
	var anterior := ""
	if FileAccess.file_exists(CAMINHO_DA_BASE):
		var leitura := FileAccess.open(CAMINHO_DA_BASE, FileAccess.READ)
		if leitura != null:
			anterior = leitura.get_as_text()
			leitura.close()
	var arquivo := FileAccess.open(CAMINHO_DA_BASE, FileAccess.WRITE)
	if arquivo == null:
		print("FALHA: nao consegui gravar %s" % CAMINHO_DA_BASE)
		return
	arquivo.store_string(anterior)
	for linha in linhas:
		arquivo.store_line(linha)
	arquivo.close()
	print("base de assinaturas: %d turnos gravados em %s" % [linhas.size(), CAMINHO_DA_BASE])


func _imprimir_estatistica(tempos: Array) -> void:
	if tempos.is_empty():
		print("nenhum turno medido")
		return
	var ordenados: Array = tempos.duplicate()
	ordenados.sort()
	var total := 0.0
	for bruto in tempos:
		total += float(bruto)
	print("")
	print("turnos medidos %d | p50 %.2f ms | p95 %.2f ms | max %.2f ms | media %.2f ms | total %.0f ms" % [
		tempos.size(), _percentil(ordenados, 50.0), _percentil(ordenados, 95.0),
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


func _lista(nome: String, padrao: Array) -> Array:
	var bruto := _texto(nome, "")
	if bruto.is_empty():
		return padrao
	var saida: Array = []
	for parte in bruto.split(","):
		var limpo := String(parte).strip_edges()
		if not limpo.is_empty():
			saida.append(limpo)
	if saida.is_empty():
		return padrao
	return saida


func _tem_flag(nome: String) -> bool:
	return _argumentos().has(nome)
