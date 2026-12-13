extends SceneTree

# Prova das melhorias de terreno (fatia 11 da nota 83): o pasto, a estrada e o porto.
# A estrada é a única que muda o turno, porque corta o custo de movimento da casa, então a prova
# mede o custo antes e depois na partida de verdade, além da regra pura do catálogo.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_melhorias.gd

const JOGO := preload("res://scripts/sim/jogo.gd")
const MELHORIAS := preload("res://scripts/sim/melhorias.gd")
const IA := preload("res://scripts/sim/ia_rival.gd")
const SEMENTE := 20261214
const TOTAL_ESPERADO := 71

const TERRENOS := ["planície", "campo", "colina", "floresta", "água", "montanha"]
const CONJUNTOS := [[], ["agricultura"], ["pastoreio"], ["alvenaria"], ["navegacao"],
	["agricultura", "pastoreio", "alvenaria", "navegacao"]]

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste das melhorias de terreno ==")
	_conferir_catalogo()
	_conferir_regras()
	_conferir_rendimento()
	_conferir_jogo()
	_conferir_espelho_da_ia()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ catálogo

func _conferir_catalogo() -> void:
	var catalogo: Dictionary = MELHORIAS.carregar()
	_ok(catalogo.size() == 6, "o catalogo tem seis melhorias")
	for melhoria_id in ["fazenda", "mina", "serraria", "pasto", "estrada", "porto"]:
		_ok(MELHORIAS.tem(catalogo, melhoria_id), "o catalogo tem %s" % melhoria_id)
	var pasto: Dictionary = MELHORIAS.rendimento(catalogo, "pasto")
	_ok(int(pasto["producao"]) == 1, "o pasto da 1 de producao")
	_ok(int(pasto["comida"]) == 0, "o pasto nao mexe na comida")
	_ok(MELHORIAS.onde(catalogo, "pasto") == ["planície", "campo"], "o pasto cabe em planicie e campo")
	_ok(MELHORIAS.requer(catalogo, "pasto") == "pastoreio", "o pasto exige pastoreio")
	_ok(MELHORIAS.turnos(catalogo, "pasto") == 3, "o pasto leva 3 turnos")
	_ok(MELHORIAS.custo_de_movimento(catalogo, "estrada") == 1, "a estrada custa 1 de movimento")
	var estrada: Dictionary = MELHORIAS.rendimento(catalogo, "estrada")
	var soma_da_estrada := 0
	for chave: String in MELHORIAS.CHAVES:
		soma_da_estrada += int(estrada[chave])
	_ok(soma_da_estrada == 0, "a estrada nao rende nada, so corta caminho")
	_ok(MELHORIAS.onde(catalogo, "estrada").size() == 4, "a estrada cabe em quatro terrenos")
	_ok(MELHORIAS.exige_costa(catalogo, "porto"), "o porto exige costa")
	_ok(int(MELHORIAS.rendimento(catalogo, "porto")["ouro"]) == 1, "o porto da 1 de ouro")
	_ok(int(MELHORIAS.rendimento(catalogo, "porto")["comida"]) == 1, "o porto da 1 de comida")
	_ok(MELHORIAS.requer(catalogo, "porto") == "navegacao", "o porto exige navegacao")
	_ok(MELHORIAS.custo_de_movimento(catalogo, "fazenda") == 0, "a fazenda nao mexe no movimento")
	_ok(not MELHORIAS.exige_costa(catalogo, "fazenda"), "a fazenda nao exige costa")
	_ok(MELHORIAS.custo_de_movimento(catalogo, "inexistente") == 0, "melhoria desconhecida nao muda o movimento")
	_ok(not MELHORIAS.exige_costa(catalogo, "inexistente"), "melhoria desconhecida nao exige costa")
	var zero: Dictionary = MELHORIAS.rendimento(catalogo, "inexistente")
	var soma_zero := 0
	for chave: String in MELHORIAS.CHAVES:
		soma_zero += int(zero[chave])
	_ok(soma_zero == 0, "melhoria desconhecida rende zero")
	_ok(MELHORIAS.turnos(catalogo, "inexistente") == 0, "melhoria desconhecida leva zero turnos")
	_ok(MELHORIAS.onde(catalogo, "inexistente").is_empty(), "melhoria desconhecida nao cabe em lugar nenhum")
	var ordem: Array = MELHORIAS.ids(catalogo)
	_ok(String(ordem[3]) == "pasto", "o pasto e a quarta melhoria da tabela")
	_ok(String(ordem[4]) == "estrada", "a estrada e a quinta melhoria da tabela")
	_ok(String(ordem[5]) == "porto", "o porto e a sexta melhoria da tabela")


# ------------------------------------------------------------------ regras

func _conferir_regras() -> void:
	var catalogo: Dictionary = MELHORIAS.carregar()
	var com_navegacao := ["navegacao"]
	_ok(bool(MELHORIAS.pode_construir(catalogo, "porto", "planície", com_navegacao, "", true)["pode"]),
		"o porto cabe em planicie de costa com navegacao")
	var sem_costa: Dictionary = MELHORIAS.pode_construir(catalogo, "porto", "planície", com_navegacao, "", false)
	_ok(not bool(sem_costa["pode"]), "o porto nao cabe em planicie sem agua vizinha")
	_ok(String(sem_costa["motivo"]).contains("encostada na água"), "o motivo do porto fala da costa")
	var sem_tecnologia: Dictionary = MELHORIAS.pode_construir(catalogo, "porto", "planície", [], "", true)
	_ok(not bool(sem_tecnologia["pode"]), "o porto sem navegacao e recusado")
	_ok(String(sem_tecnologia["motivo"]).contains("navegacao"), "o motivo do porto fala da tecnologia")
	_ok(bool(MELHORIAS.pode_construir(catalogo, "estrada", "floresta", ["alvenaria"])["pode"]),
		"a estrada cabe na floresta com alvenaria")
	var na_agua: Dictionary = MELHORIAS.pode_construir(catalogo, "estrada", "água", ["alvenaria"])
	_ok(not bool(na_agua["pode"]), "a estrada nao cabe na agua")
	_ok(String(na_agua["motivo"]) == "não se constrói na água", "o motivo da agua e o da regra")
	_ok(not bool(MELHORIAS.pode_construir(catalogo, "estrada", "montanha", ["alvenaria"])["pode"]),
		"a estrada nao cabe na montanha")
	_ok(not bool(MELHORIAS.pode_construir(catalogo, "pasto", "floresta", ["pastoreio"])["pode"]),
		"o pasto nao cabe na floresta")
	_ok(not bool(MELHORIAS.pode_construir(catalogo, "pasto", "planície", [])["pode"]),
		"o pasto sem pastoreio e recusado")
	_ok(bool(MELHORIAS.pode_construir(catalogo, "pasto", "planície", ["pastoreio"])["pode"]),
		"o pasto cabe na planicie com pastoreio")
	var casa_com_fazenda: Dictionary = MELHORIAS.pode_construir(catalogo, "pasto", "planície",
		["pastoreio"], "fazenda")
	_ok(not bool(casa_com_fazenda["pode"]), "casa com fazenda nao aceita pasto")
	_ok(String(casa_com_fazenda["motivo"]) == "a casa já tem Fazenda", "o motivo diz qual obra ja esta la")
	_ok(not bool(MELHORIAS.pode_construir(catalogo, "inexistente", "planície", [])["pode"]),
		"melhoria desconhecida e recusada")


# ------------------------------------------------------------------ rendimento

func _conferir_rendimento() -> void:
	var catalogo: Dictionary = MELHORIAS.carregar()
	var base_planicie: Dictionary = MELHORIAS.rendimento_do_tile(catalogo, "planície", "")
	_ok(base_planicie == MELHORIAS.rendimento_do_tile(catalogo, "planície", "inexistente"),
		"id desconhecido devolve o rendimento do terreno puro")
	var com_pasto: Dictionary = MELHORIAS.rendimento_do_tile(catalogo, "planície", "pasto")
	_ok(int(com_pasto["producao"]) == int(base_planicie["producao"]) + 1, "o pasto soma 1 de producao")
	_ok(int(com_pasto["comida"]) == int(base_planicie["comida"]), "o pasto nao muda a comida da casa")
	var com_estrada: Dictionary = MELHORIAS.rendimento_do_tile(catalogo, "floresta", "estrada")
	var base_floresta: Dictionary = MELHORIAS.rendimento_do_tile(catalogo, "floresta", "")
	_ok(com_estrada == base_floresta, "a estrada nao muda o rendimento da floresta")
	var com_porto: Dictionary = MELHORIAS.rendimento_do_tile(catalogo, "campo", "porto")
	_ok(int(com_porto["ouro"]) == int(MELHORIAS.rendimento_do_tile(catalogo, "campo", "")["ouro"]) + 1,
		"o porto soma 1 de ouro")


# ------------------------------------------------------------------ jogo

func _conferir_jogo() -> void:
	var j = JOGO.new()
	_ok(j.iniciar(SEMENTE, 34, 24), "iniciar a partida da prova")
	var floresta := _casa_de_terra(j, "floresta", 2)
	_ok(floresta != Vector2i(-999, -999), "ha floresta de custo 2 no mapa da prova")
	var unidade := {"tipo": "guerreiro", "dono": 0}
	_ok(j.custo_do_passo(unidade, floresta) == 2, "a floresta sem estrada custa 2")
	j.melhorias_das_casas[floresta] = "estrada"
	_ok(j.custo_do_passo(unidade, floresta) == 1, "a estrada corta a floresta para 1")
	var planicie := _casa_de_terra(j, "planície", 1)
	_ok(planicie != Vector2i(-999, -999), "ha planicie de custo 1 no mapa da prova")
	var antes_da_planicie := j.custo_do_passo(unidade, planicie)
	j.melhorias_das_casas[planicie] = "estrada"
	_ok(j.custo_do_passo(unidade, planicie) == antes_da_planicie, "a estrada nao encarece casa de custo 1")
	_ok(j.encosta_na_agua(floresta) == _tem_agua_vizinha(j, floresta),
		"a resposta da costa bate com a vizinhanca do mapa")
	var encosta := _casa_de_terra(j, "", 1, true)
	_ok(encosta != Vector2i(-999, -999), "ha casa de terra encostada na agua")
	_ok(j.encosta_na_agua(encosta), "a casa da beira e reconhecida como costa")
	var longe := _casa_de_terra(j, "", 1, false)
	_ok(longe != Vector2i(-999, -999), "ha casa de terra longe da agua")
	_ok(not j.encosta_na_agua(longe), "a casa do interior nao e costa")
	var outro = JOGO.new()
	_ok(outro.carregar_retrato(j.retrato()), "carregar o retrato da partida com estrada")
	_ok(outro.custo_do_passo(unidade, floresta) == 1, "a estrada sobrevive ao save")
	_ok(outro.custo_do_passo(unidade, planicie) == antes_da_planicie, "a planicie com estrada sobrevive igual")


# Casa de terra com o terreno pedido (vazio aceita qualquer terra) e custo pedido, opcionalmente
# encostada na agua. A varredura e fixa: a prova nao depende de sorte de mapa.
func _casa_de_terra(j, terreno: String, custo: int, encosta := false) -> Vector2i:
	for y in range(1, int(j.mapa.altura) - 1):
		for x in range(1, int(j.mapa.largura) - 1):
			var casa := Vector2i(x, y)
			var tipo := String(j.mapa.tipo(casa))
			if tipo == "água" or tipo == "montanha":
				continue
			if not terreno.is_empty() and tipo != terreno:
				continue
			if int(j.mapa.custo_movimento(casa)) != custo:
				continue
			if j.encosta_na_agua(casa) != encosta:
				continue
			if not j.cidade_no_tile(casa).is_empty():
				continue
			return casa
	return Vector2i(-999, -999)


func _tem_agua_vizinha(j, casa: Vector2i) -> bool:
	for vizinha in j.mapa.vizinhos(casa):
		if String(j.mapa.tipo(vizinha)) == "água":
			return true
	return false


# ------------------------------------------------------------------ espelho da IA

func _conferir_espelho_da_ia() -> void:
	var catalogo: Dictionary = MELHORIAS.carregar()
	_ok(IA._obra_que_cabe(catalogo, "floresta", ["alvenaria"], "", false) == "serraria",
		"na floresta a IA escolhe a serraria, que rende, e nao a estrada, que so encurta caminho")
	_ok(IA._obra_que_cabe(catalogo, "planície", ["alvenaria"], "", false) == "estrada",
		"sem obra que renda, a IA escolhe a estrada")
	_ok(IA._obra_que_cabe(catalogo, "colina", ["navegacao"], "", false) == "",
		"a IA nao poe porto em colina do interior")
	_ok(IA._obra_que_cabe(catalogo, "colina", ["navegacao"], "", true) == "porto",
		"a IA poe porto em colina de costa")
	_ok(IA._obra_que_cabe(catalogo, "planície", [], "", false) == "",
		"sem tecnologia a IA nao escolhe obra")
	_ok(IA._obra_que_cabe(catalogo, "planície", ["agricultura", "pastoreio"], "", false) == "pasto",
		"a IA escolhe o pasto antes da fazenda, por ser obra mais curta")
	var escolheu_bem := true
	var deixou_passar := true
	for terreno: String in TERRENOS:
		for encosta in [false, true]:
			for conjunto in CONJUNTOS:
				var escolha := IA._obra_que_cabe(catalogo, terreno, conjunto, "", encosta)
				if escolha.is_empty():
					for melhoria_id_variante in MELHORIAS.da_casa(catalogo, terreno):
						var melhoria_id := String(melhoria_id_variante)
						if bool(MELHORIAS.pode_construir(catalogo, melhoria_id, terreno,
								conjunto, "", encosta)["pode"]):
							deixou_passar = false
				elif not bool(MELHORIAS.pode_construir(catalogo, escolha, terreno, conjunto,
						"", encosta)["pode"]):
					escolheu_bem = false
	_ok(escolheu_bem, "toda escolha da IA passa na regra do modulo de melhorias")
	_ok(deixou_passar, "a IA nunca deixa passar obra que a regra aceita")


# ------------------------------------------------------------------ saida

func _ok(condicao: bool, frase: String, motivo: String = "") -> void:
	provas += 1
	if condicao:
		print("ok    %s" % frase)
	else:
		falhas += 1
		print("FALHOU %s%s" % [frase, (" (" + motivo + ")") if not motivo.is_empty() else ""])


func _relatorio() -> bool:
	print("provas: %d | falhas: %d" % [provas, falhas])
	if provas != TOTAL_ESPERADO:
		print("FALHOU: a suite rodou %d provas, esperava %d; alguma prova saiu do fluxo" % [provas, TOTAL_ESPERADO])
		return false
	if falhas == 0:
		print("MELHORIAS OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false
