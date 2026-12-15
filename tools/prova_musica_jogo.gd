extends SceneTree

# Prova que a trilha toca dentro do jogo de verdade, e nao so na suite: monta a cena principal na
# janela e caminha pelo mesmo trajeto do jogador, do titulo ao mapa. Confere, nesta ordem: no titulo
# a trilha existe, esta ligada e na cena de menu; o Comecar passa pela cena de carregamento com a
# cortina na tela; no mapa a trilha volta para a partida, usa o povo do jogador e o tocador continua
# tocando; o contador de compasso sobe; e o degrau de tensao responde a cidade ferida, a inimigo na
# porta e a guerra declarada, com a passagem misturada aberta na troca de clima.
#
# Roda com janela, porque o driver de audio do --headless e o de mentira:
#   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --titulo --script res://tools/prova_musica_jogo.gd
#
# Sai com codigo 1 quando alguma prova falha.

const QUADROS_ESPERA := 45
const QUADROS_DO_CARREGAMENTO := 400
const COMBATE := preload("res://scripts/sim/combate.gd")

var provas := 0
var falhas := 0


func _initialize() -> void:
	# A cena precisa de um quadro antes de existir viewport de verdade.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	var packed: PackedScene = load("res://main.tscn")
	if packed == null:
		print("musica no jogo: nao carreguei a cena principal")
		quit(1)
		return
	cena_principal = packed.instantiate()
	if cena_principal == null:
		print("musica no jogo: a cena principal nao instanciou")
		quit(1)
		return
	get_root().add_child(cena_principal)
	await process_frame
	await process_frame

	# A cena abre no titulo, sem jogo nenhum montado: e o primeiro lugar onde a trilha existe.
	var musica_titulo: Node = cena_principal.get("_musica")
	_ok(bool(cena_principal.get("_no_titulo")), "a cena abriu na tela de titulo")
	_ok(musica_titulo != null, "o titulo montou o no da musica, sem partida")
	if musica_titulo == null:
		_fechar()
		return
	_ok(String(musica_titulo.name) == "Musica", "o no se chama Musica")
	_ok(String(musica_titulo.get("cena")) == "menu", "no titulo a trilha esta na cena de menu")
	_ok(bool(musica_titulo.call("esta_ligada")), "a trilha esta ligada no titulo")
	var tocador_do_titulo: AudioStreamPlayer = musica_titulo.get("_player")
	_ok(tocador_do_titulo != null and tocador_do_titulo.playing,
		"o tocador toca no titulo, antes de existir partida")
	_ok(AudioServer.get_bus_index("musica") >= 0, "o barramento musica existe no AudioServer")

	# O Começar de verdade, na ordem do jogo: fecha o titulo, monta a partida e entra no mundo pela
	# cortina de carregamento.
	cena_principal.call("_fechar_tela_de_titulo")
	await process_frame
	cena_principal.call("_montar_partida", false)
	await process_frame
	await process_frame
	cena_principal.call("_carregar_o_mundo")
	# A cortina entra opaca no mesmo quadro da chamada: se voltar a ter fade de entrada, o mapa
	# antigo aparece atras do trabalho pesado, que e a queixa de 15/12/2026.
	var cortina: Node = cena_principal.get("carregamento")
	_ok(cortina != null and bool(cortina.call("esta_visivel"))
		and is_equal_approx(float(cortina.call("alfa_atual")), 1.0),
		"a cortina ja nasce opaca no quadro em que o carregamento comeca")
	var viu_carregamento := false
	var quadros := 0
	while quadros < QUADROS_DO_CARREGAMENTO:
		await process_frame
		quadros += 1
		if String(musica_titulo.get("cena")) == "carregamento":
			viu_carregamento = true
		if cena_principal.get("jogo") != null and String(musica_titulo.get("cena")) == "partida" and viu_carregamento:
			break
	_ok(viu_carregamento, "a trilha passou pela cena de carregamento enquanto a cortina cobria a tela")
	_ok(String(musica_titulo.get("cena")) == "partida", "com o mapa de pe a trilha voltou para a partida")
	_ok(quadros < QUADROS_DO_CARREGAMENTO, "o carregamento terminou em %d quadros" % quadros)

	# Mesmo no da musica do titulo ao mapa: trocar de cena nao recria o tocador, entao nao ha corte.
	var musica: Node = cena_principal.get("_musica")
	_ok(musica != null and musica.get_instance_id() == musica_titulo.get_instance_id(),
		"o no da musica e o mesmo do titulo ao mapa, o tocador nao foi recriado")
	if musica == null:
		_fechar()
		return
	_ok(bool(musica.call("esta_ligada")), "a trilha esta ligada com a partida montada")

	var player: AudioStreamPlayer = musica.get("_player")
	_ok(player != null, "o tocador existe")
	if player != null:
		_ok(player.playing, "o tocador esta tocando")
		_ok(player.bus == "musica", "o tocador esta no barramento musica")

	var indice := AudioServer.get_bus_index("musica")
	if indice >= 0:
		var volume := AudioServer.get_bus_volume_db(indice)
		_ok(absf(volume - (-12.0)) < 0.01, "o barramento musica esta em -12 dB")

	var jogo = cena_principal.get("jogo")
	_ok(jogo != null, "a partida existe depois do carregamento")
	if jogo == null:
		_fechar()
		return
	# O tema e o do povo que o jogador tirou: a trilha le o povo do dono 0, nao um fixo.
	_ok(String(musica.get("povo")) == String(jogo.povo_do_dono(0)),
		"a trilha usa o povo do jogador (%s)" % String(jogo.povo_do_dono(0)))

	# Deixa o gerador rodar: ele so entrega compasso quando o tocador pede quadro.
	var antes := int(musica.get("compasso_atual"))
	for _i in range(QUADROS_ESPERA):
		await process_frame
	var depois := int(musica.get("compasso_atual"))
	_ok(depois > antes, "o gerador entregou compasso durante a espera (%d -> %d)" % [antes, depois])
	_ok(player != null and player.playing, "o tocador continua tocando depois da espera")
	if player != null:
		_ok(player.get_stream_playback() != null, "o tocador tem playback de gerador")

	_conferir_clima(jogo, musica)
	_fechar()


func _conferir_clima(jogo, musica: Node) -> void:
	# O degrau de tensao: calma em paz e sem perigo, atento com perigo, guerra com a guerra
	# declarada e cerco quando a guerra chega na cidade. O estado do jogo e arranjado a mao e
	# devolvido ao fim, porque esta prova mede a trilha e nao o combate.
	var cidade: Dictionary = {}
	for bruto in jogo.cidades:
		if bruto is Dictionary and int(bruto.get("dono", -1)) == 0:
			cidade = bruto
			break
	# O jogador comeca com colono, nao com cidade: a cidade da prova nasce pelo mesmo comando que o
	# B do jogo executa, e nao por um dicionario escrito a mao.
	if cidade.is_empty():
		for unidade in jogo.unidades:
			if not (unidade is Dictionary):
				continue
			if int(unidade.get("dono", 0)) != 0 or String(unidade.get("tipo", "")) != "colono":
				continue
			var fundou: Dictionary = jogo.executar({"tipo": "fundar", "unidade": int(unidade["id"])})
			_ok(bool(fundou.get("ok", false)), "a prova fundou a cidade do jogador pelo comando do jogo")
			break
		for bruto in jogo.cidades:
			if bruto is Dictionary and int(bruto.get("dono", -1)) == 0:
				cidade = bruto
				break
	_ok(not cidade.is_empty(), "a partida do jogador tem cidade para a prova do clima")
	if cidade.is_empty():
		return
	var vida_original := int(cidade.get("vida", 0))
	var populacao := int(cidade.get("populacao", 1))
	cidade["vida"] = COMBATE.vida_de_cidade(populacao)
	# Nenhum inimigo na porta: toda unidade de outro dono vai para longe do mapa.
	var posicoes := []
	for unidade in jogo.unidades:
		if not (unidade is Dictionary):
			continue
		if int(unidade.get("dono", 0)) == 0:
			continue
		posicoes.append([unidade, unidade.get("tile", Vector2i.ZERO)])
		unidade["tile"] = Vector2i(-40, -40)
	var relacao: Dictionary = jogo.relacao
	var guerra_original := bool(relacao.get("guerra", false))
	relacao["guerra"] = false

	_ok(not bool(cena_principal.call("_cidade_ferida")), "cidade inteira nao acende o perigo")
	_ok(not bool(cena_principal.call("_inimigo_perto")), "inimigo longe nao conta como perto")
	_ok(int(cena_principal.call("_clima_da_trilha")) == 0, "paz e sem perigo e o clima de calma")

	cidade["vida"] = 10
	_ok(bool(cena_principal.call("_cidade_ferida")), "cidade ferida acende o perigo")
	_ok(int(cena_principal.call("_clima_da_trilha")) == 1, "paz com cidade ferida e o clima atento")

	relacao["guerra"] = true
	_ok(int(cena_principal.call("_clima_da_trilha")) == 3, "guerra com cidade ferida e o clima de cerco")
	cena_principal.call("_atualizar_musica")
	_ok(int(musica.get("clima")) == 3, "a trilha recebeu o clima de cerco")
	_ok(bool(musica.call("em_transicao")), "a troca de clima abriu a passagem misturada")

	cidade["vida"] = COMBATE.vida_de_cidade(populacao)
	_ok(int(cena_principal.call("_clima_da_trilha")) == 2, "guerra sem cidade ferida e o clima de guerra")
	cena_principal.call("_atualizar_musica")
	_ok(int(musica.get("clima")) == 2, "a trilha recebeu o clima de guerra")

	relacao["guerra"] = guerra_original
	if not posicoes.is_empty():
		var primeiro: Array = posicoes[0]
		primeiro[0]["tile"] = cidade.get("tile", Vector2i.ZERO)
		_ok(bool(cena_principal.call("_inimigo_perto")), "inimigo na porta conta como perto")
		_ok(int(cena_principal.call("_clima_da_trilha")) == 1, "inimigo na porta em paz e o clima atento")
	for par in posicoes:
		par[0]["tile"] = par[1]
	cidade["vida"] = vida_original
	_ok(not bool(cena_principal.call("_inimigo_perto")), "inimigo devolvido para longe nao conta mais")


func _ok(condicao: bool, frase: String) -> void:
	provas += 1
	if condicao:
		print("ok    %s" % frase)
	else:
		falhas += 1
		print("FALHOU %s" % frase)


func _fechar() -> void:
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas == 0:
		print("MUSICA NO JOGO OK")
	else:
		print("MUSICA NO JOGO FALHOU")
	quit(0 if falhas == 0 else 1)


var cena_principal: Node
