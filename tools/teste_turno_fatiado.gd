extends SceneTree
# Prova do turno fatiado: a porta do jogador abre o turno, cede o quadro uma vez por dono da IA e
# fecha no fim, e o estado que sai disso é idêntico ao do turno de um passo só. A referência é uma
# segunda simulação, criada aqui do zero com a mesma semente, mesmo mapa e mesmos oponentes, e
# virada pelo `avancar_turno`, que é exatamente a função que o turno de um passo só chama. É a
# prova de que fatiar mudou onde o quadro termina, não o que a regra decide.
# Roda sem tela: Godot --headless --path . --script tools/teste_turno_fatiado.gd --quit-after 900

const JogoScript := preload("res://scripts/sim/jogo.gd")

const SEMENTE := 20261212
const LARGURA := 34
const ALTURA := 24
const QUADROS_DE_ESPERA := 300
# Os cinco rivais que a tela de partida nova oferece: com eles a partida tem seis donos, que é o
# caso em que o turno fatiado importa (o mapa grande do dono).
const OPONENTES := ["roma", "maias", "estados_unidos", "portugal", "india"]

# Total esperado de provas, contrato e não acidente da máquina: prova que aborta antes de contar
# não soma em provas nem em falhas, então só o total entrega o aborto.
const TOTAL_ESPERADO := 13

var cena: Node
var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste do turno fatiado ==")
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	var packed: PackedScene = load("res://main.tscn")
	cena = packed.instantiate()
	get_root().add_child(cena)
	await process_frame
	# O jogo normal abre na tela de título, sem partida montada: aqui a partida entra pelo mesmo
	# caminho da transição do título, e depois é trocada pela tela de partida nova.
	if cena.get("jogo") == null:
		cena.call("_montar_partida", false)
		await process_frame
	_ok(cena.get("jogo") != null, "a cena monta a partida pelo caminho do título")
	if cena.get("jogo") == null:
		_fechar()
		return

	cena.set("fatiar_turno", true)
	await cena.call("_comecar_partida_nova", SEMENTE, LARGURA, ALTURA, "", "", OPONENTES)
	var guarda := 0
	while bool(cena.get("busy")) and guarda < QUADROS_DE_ESPERA:
		guarda += 1
		await process_frame
	var jogo: Object = cena.get("jogo")
	_ok(not bool(cena.get("busy")), "a partida nova abre com a cena parada")
	_ok(int(jogo.call("numero_de_donos")) == 6, "a partida da prova tem os seis donos")
	var turno_antes := int(jogo.get("turno"))
	_ok(turno_antes == 1, "a prova começa no turno 1")

	# A referência: outra simulação, do zero, com a mesma configuração da partida nova. Se a
	# assinatura dela no turno 1 não bater com a da cena, a comparação do fim não valeria nada, e é
	# isso que a prova seguinte mede antes de qualquer turno.
	var config := {"povo_jogador": "", "lider": "", "oponentes": OPONENTES}
	var referencia = JogoScript.new()
	var abriu: bool = referencia.iniciar(SEMENTE, LARGURA, ALTURA, config)
	_ok(abriu and String(referencia.assinatura()) == String(jogo.call("assinatura")),
		"a simulação de referência nasce igual à da cena, no mesmo turno 1")

	var sig_antes := String(jogo.call("assinatura"))
	var pausas := await _virar_o_turno()
	_ok(pausas >= 5, "a porta do jogador cede o quadro uma vez por rival (%d quadros)" % pausas)
	_ok(int(jogo.get("turno")) == turno_antes + 1, "a porta do jogador fecha o turno")
	_ok(not bool(cena.get("busy")), "a cena volta a ficar parada quando o turno termina")
	var passos: Array = jogo.get("passos_do_turno")
	_ok(passos.size() >= 6, "o turno fatiado passa por todos os donos (%d passos)" % passos.size())
	var sig_fatiada := String(jogo.call("assinatura"))

	# O turno de um passo só, na simulação de referência: é a mesma chamada que o `_next_turn` faz.
	referencia.avancar_turno()
	var sig_sincrona := String(referencia.assinatura())
	_ok(int(referencia.turno) == turno_antes + 1, "o turno de um passo só avança a referência um turno")
	_ok(sig_sincrona == sig_fatiada, "o estado depois do turno fatiado é igual ao do turno de um passo só")
	_ok(sig_fatiada != sig_antes, "o turno fatiado muda o estado, e não passa em branco")
	_ok(int(jogo.get("turno")) == int(referencia.turno), "as duas partidas seguem no mesmo turno")
	_fechar()


# Chama a porta do jogador e conta quantos quadros o turno levou até fechar.
func _virar_o_turno() -> int:
	var jogo: Object = cena.get("jogo")
	var turno := int(jogo.get("turno"))
	cena.call("_virar_turno_do_jogador")
	var quadros := 0
	while int(jogo.get("turno")) == turno and quadros < QUADROS_DE_ESPERA:
		quadros += 1
		await process_frame
	return quadros


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHOU: ", texto)


func _fechar() -> void:
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DO TURNO FATIADO: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DO TURNO FATIADO FALHOU")
		quit(1)
	else:
		print("TESTE DO TURNO FATIADO OK")
		quit(0)
