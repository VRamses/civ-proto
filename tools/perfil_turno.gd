extends SceneTree

# Diagnostico temporario de tempo de turno: separa as tres partes do turno e as funcoes novas da
# fatia B, para achar o que dobrou o p50 medido em build/estado_b.txt. Nao e portao: nao entra no
# rodar_testes.cmd e nao prova comportamento nenhum, so mede.
# Uso: godot --headless --path . --script res://tools/perfil_turno.gd --quit-after 900

const JOGO := preload("res://scripts/sim/jogo.gd")
const SEMENTE := 20261211
const LARGURA := 44
const ALTURA := 30
const TURNOS := 200
const OPONENTES := ["roma", "maias", "egito", "grecia", "persia"]


func _initialize() -> void:
	var j = JOGO.new()
	if not j.iniciar(SEMENTE, LARGURA, ALTURA, {"oponentes": OPONENTES}):
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
		return
	print("== perfil do turno ==")
	print("mapa %dx%d | donos %d | turnos %d" % [LARGURA, ALTURA, j.numero_de_donos(), TURNOS])
	var soma := {"abertura": 0, "rival": 0, "fechamento": 0, "dourada": 0, "pessoas": 0,
		"rendimento": 0, "defesa": 0, "crescimento": 0, "producao": 0, "pesquisa": 0}
	var tempos: Array = []
	var turnos_medidos := 0
	while turnos_medidos < TURNOS:
		var inicio := Time.get_ticks_usec()
		var abertura: Dictionary = j.abrir_turno()
		var marca := Time.get_ticks_usec()
		j.jogar_rival()
		var marca_rival := Time.get_ticks_usec()
		j.fechar_turno(abertura["avisos"], abertura["ataques"])
		var fim := Time.get_ticks_usec()
		soma["abertura"] = int(soma["abertura"]) + (marca - inicio)
		soma["rival"] = int(soma["rival"]) + (marca_rival - marca)
		soma["fechamento"] = int(soma["fechamento"]) + (fim - marca_rival)
		tempos.append(float(fim - inicio) / 1000.0)
		turnos_medidos += 1
		if turnos_medidos % 50 == 0:
			print("turno %d | %6.1f ms | cidades %d | unidades %d" % [
				turnos_medidos, tempos[turnos_medidos - 1], j.cidades.size(), j.unidades.size()])
	tempos.sort()
	var p50: float = float(tempos[int(tempos.size() / 2)])
	var p95: float = float(tempos[mini(tempos.size() - 1, int(float(tempos.size()) * 0.95))])
	var total := float(soma["abertura"] + soma["rival"] + soma["fechamento"]) / 1000.0
	print("turnos %d | p50 %.2f ms | p95 %.2f ms | total %.0f ms" % [
		tempos.size(), p50, p95, total])
	for nome in ["abertura", "rival", "fechamento"]:
		var gasto := float(soma[nome]) / 1000.0
		print("%-12s %8.0f ms | %5.1f%% | %6.2f ms por turno" % [
			nome, gasto, 100.0 * gasto / maxf(1.0, total), gasto / float(tempos.size())])
	print("donos vivos %d | cidades %d | unidades no mapa %d" % [
		j.numero_de_donos(), j.cidades.size(), j.unidades.size()])
	quit(0)
