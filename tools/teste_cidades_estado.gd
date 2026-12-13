extends SceneTree

# Prova das regras de cidade-estado: constantes, tipos, distribuicao, faixas de era e os
# bonus por tipo. Numeros da nota 84, secao 6.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_cidades_estado.gd

const CIDADES := preload("res://scripts/sim/cidades_estado.gd")
const TOTAL_ESPERADO := 52

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste das cidades-estado ==")
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_constantes()
	_conferir_tipos()
	_conferir_faixas()
	_conferir_bonus_cultural()
	_conferir_mercantil_militarista()
	_conferir_influencia_decaimento()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ constantes

func _conferir_constantes() -> void:
	_ok(CIDADES.QUANTIDADE == 8, "sao 8 cidades-estado")
	_ok(CIDADES.AMIZADE == 10, "amizade e 10 de influencia")
	_ok(CIDADES.ALIANCA == 25, "alianca e 25 de influencia")
	_ok(CIDADES.DECAIMENTO == 1, "decaimento e 1 por turno")
	_ok(is_equal_approx(CIDADES.REDUCAO_POR_POLITICA, 0.25), "politica reduz o decaimento em 25%")
	_ok(CIDADES.PRESENTE_OURO_CUSTO == 15, "presente de ouro e 1 influencia por 15 de ouro")
	_ok(CIDADES.PRESENTE_OURO_TETO == 20, "presente de ouro tem teto de 20 de influencia")
	_ok(CIDADES.PRESENTE_UNIDADE == 2, "presente de unidade vale 2 de influencia")
	_ok(CIDADES.PRIMEIRO_CONTATO_OURO == 15, "primeiro contato vale 15 de ouro")
	_ok(CIDADES.MISSAO == 8, "missao vale 8 de influencia")
	_ok(CIDADES.INFLUENCIA_MINIMA == 0, "influencia minima e 0")
	_ok(CIDADES.TERRITORIO == 7, "territorio tem 7 tiles")
	_ok(CIDADES.DISTANCIA_DA_CAPITAL == 6, "distancia minima da capital e 6")
	_ok(CIDADES.DISTANCIA_ENTRE == 4, "distancia entre cidades-estado e 4")
	_ok(CIDADES.COSTEIRAS == 3 and CIDADES.INTERIORES == 5, "sao 3 costeiras e 5 interiores")
	_ok(CIDADES.FAIXA_ANTIGA == "antiga_classica", "faixa antiga/classica tem id certo")
	_ok(CIDADES.FAIXA_MEDIEVAL == "medieval_renascentista", "faixa medieval/renascentista tem id certo")
	_ok(CIDADES.FAIXA_INDUSTRIAL == "industrial_futuro", "faixa industrial/futuro tem id certo")


# ------------------------------------------------------------------ tipos

func _conferir_tipos() -> void:
	_ok(CIDADES.TIPOS.size() == 3 and CIDADES.TIPOS[0] == "cultural"
			and CIDADES.TIPOS[1] == "mercantil" and CIDADES.TIPOS[2] == "militarista",
		"sao tres tipos, na ordem cultural, mercantil e militarista")
	_ok(CIDADES.quantidade_do_tipo("cultural") == 3
			and CIDADES.quantidade_do_tipo("mercantil") == 3
			and CIDADES.quantidade_do_tipo("militarista") == 2,
		"distribuicao e 3 culturais, 3 mercantis e 2 militaristas")
	_ok(CIDADES.existe_tipo("cultural") and CIDADES.existe_tipo("mercantil") and CIDADES.existe_tipo("militarista"),
		"os tres tipos existem")
	_ok(not CIDADES.existe_tipo("religiosa"), "tipo religiosa nao existe")
	_ok(CIDADES.nome_do_tipo("cultural") == "Cultural", "nome de tela do cultural")
	_ok(CIDADES.nome_do_tipo("mercantil") == "Mercantil", "nome de tela do mercantil")
	_ok(CIDADES.nome_do_tipo("militarista") == "Militarista", "nome de tela do militarista")
	_ok(CIDADES.nome_do_tipo("religiosa") == "", "tipo desconhecido tem nome vazio")


# ------------------------------------------------------------------ faixas

func _conferir_faixas() -> void:
	var esperadas := {
		"antiga": "antiga_classica",
		"classica": "antiga_classica",
		"medieval": "medieval_renascentista",
		"renascentista": "medieval_renascentista",
		"industrial": "industrial_futuro",
		"moderna": "industrial_futuro",
		"contemporanea": "industrial_futuro",
		"futuro": "industrial_futuro",
	}
	for era in esperadas:
		_ok(CIDADES.faixa_da_era(era) == esperadas[era], "faixa da era %s" % era, "deu '%s'" % CIDADES.faixa_da_era(era))
	_ok(CIDADES.faixa_da_era("desconhecida") == "", "faixa desconhecida e vazia")


# ------------------------------------------------------------------ bonus cultural

func _conferir_bonus_cultural() -> void:
	_ok(CIDADES.bonus_cultural("antiga", false) == 2 and CIDADES.bonus_cultural("classica", false) == 2,
		"cultural amigo na antiga e classica vale 2")
	_ok(CIDADES.bonus_cultural("antiga", true) == 4 and CIDADES.bonus_cultural("classica", true) == 4,
		"cultural aliado na antiga e classica vale 4")
	_ok(CIDADES.bonus_cultural("medieval", false) == 3 and CIDADES.bonus_cultural("renascentista", false) == 3,
		"cultural amigo na medieval e renascentista vale 3")
	_ok(CIDADES.bonus_cultural("medieval", true) == 6 and CIDADES.bonus_cultural("renascentista", true) == 6,
		"cultural aliado na medieval e renascentista vale 6")
	_ok(CIDADES.bonus_cultural("industrial", false) == 4 and CIDADES.bonus_cultural("futuro", false) == 4,
		"cultural amigo da industrial em diante vale 4")
	_ok(CIDADES.bonus_cultural("industrial", true) == 8 and CIDADES.bonus_cultural("futuro", true) == 8,
		"cultural aliado da industrial em diante vale 8")
	_ok(CIDADES.bonus_cultural("desconhecida", false) == 0, "era desconhecida nao da bonus cultural")


# ------------------------------------------------------------------ mercantil e militarista

func _conferir_mercantil_militarista() -> void:
	var amigo: Dictionary = CIDADES.bonus_mercantil(false)
	var aliado: Dictionary = CIDADES.bonus_mercantil(true)
	_ok(int(amigo.get("felicidade", 0)) == 1 and not amigo.has("luxo"), "mercantil amigo da 1 de felicidade sem luxo")
	_ok(int(aliado.get("felicidade", 0)) == 2 and int(aliado.get("luxo", 0)) == 1, "mercantil aliado da 2 de felicidade e 1 luxo")
	_ok(CIDADES.ritmo_militarista(false) == 20, "militarista amigo da unidade a cada 20 turnos")
	_ok(CIDADES.ritmo_militarista(true) == 15, "militarista aliado da unidade a cada 15 turnos")


# ------------------------------------------------------------------ influencia e decaimento

func _conferir_influencia_decaimento() -> void:
	_ok(CIDADES.influencia_por_presente_de_ouro(14) == 0, "14 de ouro nao compra influencia")
	_ok(CIDADES.influencia_por_presente_de_ouro(15) == 1, "15 de ouro compra 1 de influencia")
	_ok(CIDADES.influencia_por_presente_de_ouro(45) == 3, "45 de ouro compra 3 de influencia")
	_ok(CIDADES.influencia_por_presente_de_ouro(300) == 20, "presente de ouro respeita o teto de 20")
	_ok(is_equal_approx(CIDADES.decaimento_por_turno(false), 1.0), "decaimento sem politica e 1")
	_ok(is_equal_approx(CIDADES.decaimento_por_turno(true), 0.75), "decaimento com politica cai para 0.75")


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
		print("CIDADES-ESTADO OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false
