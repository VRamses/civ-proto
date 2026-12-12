extends SceneTree
# Quem ergue qual maravilha, em que turno, na configuracao travada do portao 2: semente 20261211,
# mapa 44x30, seis donos, 200 turnos. Nao e portao: e medidor de diagnostico, feito para explicar por
# que as vinte assinaturas de estado se movem depois que a maravilha entra no jogo, e para dizer em
# que turno a corrida comeca. Rodar com:
#   Godot --headless --path . --script res://tools/diagnostico_maravilhas.gd --quit-after 900
# A tabela da nota 86 saiu deste arquivo.

const JOGO := preload("res://scripts/sim/jogo.gd")
const VITORIA := preload("res://scripts/sim/vitoria.gd")
const MARAVILHAS := preload("res://scripts/sim/maravilhas.gd")

const SEMENTE := 20261211
const LARGURA := 44
const ALTURA := 30
const TURNOS := 200
const OPONENTES := ["roma", "maias", "estados_unidos", "portugal", "india"]


func _initialize() -> void:
	var jogo = JOGO.new()
	if not jogo.iniciar(SEMENTE, LARGURA, ALTURA, {"oponentes": OPONENTES}):
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
		return
	print("== diagnostico das maravilhas ==")
	print("maravilhas no catalogo: %d" % jogo.catalogo_maravilhas.size())
	var vistas := 0
	while int(jogo.turno) < TURNOS:
		jogo.avancar_turno()
		var lista: Array = jogo.maravilhas
		while vistas < lista.size():
			var entrada: Dictionary = lista[vistas]
			print("turno %d | %s erguida por %s na cidade %d | legado %d" % [
				int(jogo.turno), String(entrada.id), jogo.povo_do_dono(int(entrada.dono)),
				int(entrada.cidade),
				MARAVILHAS.pontos_de_legado(jogo.catalogo_maravilhas, String(entrada.id))])
			vistas += 1
	print("maravilhas erguidas em %d turnos: %d" % [TURNOS, jogo.maravilhas.size()])
	var estado: Dictionary = jogo.estado_para_vitoria()
	for dono in range(jogo.numero_de_donos()):
		print("dono %d (%s) | legado total %d | maravilhas %d" % [
			dono, jogo.povo_do_dono(dono), VITORIA.legado_do_dono(estado, dono),
			MARAVILHAS.do_dono(jogo.maravilhas, dono).size()])
	print("a assinatura tem linha de maravilha: %s" % str(jogo.assinatura().contains("maravilhas=")))
	quit(0)
