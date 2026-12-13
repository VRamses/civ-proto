extends SceneTree

# Prova da regra de bárbaros: as constantes, as 8 eras na ordem certa, a tabela inteira
# (força, movimento, alcance, papel) batendo para as 8 eras, o nome de tela não vazio,
# e que era desconhecida devolve seguro ({}, 0, ""). Números da nota 84, seção 7.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_barbaros.gd

const BARBAROS := preload("res://scripts/sim/barbaros.gd")
const TOTAL_ESPERADO := 30

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste dos barbaros ==")
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_constantes()
	_conferir_eras()
	_conferir_tabela_completa()
	_conferir_nomes_nao_vazios()
	_conferir_era_desconhecida()
	_conferir_derivados()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ constantes

func _conferir_constantes() -> void:
	_ok(BARBAROS.RECOMPENSA_ACAMPAMENTO == 25, "RECOMPENSA_ACAMPAMENTO e 25", "deu %d" % BARBAROS.RECOMPENSA_ACAMPAMENTO)
	_ok(BARBAROS.TETO_XP == 20, "TETO_XP e 20", "deu %d" % BARBAROS.TETO_XP)
	_ok(BARBAROS.TETO_ACAMPAMENTOS == 6, "TETO_ACAMPAMENTOS e 6", "deu %d" % BARBAROS.TETO_ACAMPAMENTOS)
	_ok(BARBAROS.NEVOA_POR_ACAMPAMENTO == 12, "NEVOA_POR_ACAMPAMENTO e 12", "deu %d" % BARBAROS.NEVOA_POR_ACAMPAMENTO)
	_ok(BARBAROS.CHANCE_POR_TILE == 2, "CHANCE_POR_TILE e 2", "deu %d" % BARBAROS.CHANCE_POR_TILE)
	_ok(BARBAROS.RAIO_UNIDADES == 4, "RAIO_UNIDADES e 4", "deu %d" % BARBAROS.RAIO_UNIDADES)
	_ok(BARBAROS.MAX_UNIDADES_POR_ACAMPAMENTO == 2, "MAX_UNIDADES_POR_ACAMPAMENTO e 2", "deu %d" % BARBAROS.MAX_UNIDADES_POR_ACAMPAMENTO)
	_ok(BARBAROS.RITMO_UNIDADE == 8, "RITMO_UNIDADE e 8", "deu %d" % BARBAROS.RITMO_UNIDADE)
	_ok(BARBAROS.RITMO_FURIOSO == 4, "RITMO_FURIOSO e 4", "deu %d" % BARBAROS.RITMO_FURIOSO)
	_ok(BARBAROS.CHANCE_FURIOSA == 4, "CHANCE_FURIOSA e 4", "deu %d" % BARBAROS.CHANCE_FURIOSA)
	_ok(BARBAROS.DEFASAGEM_DE_FORCA == 4, "DEFASAGEM_DE_FORCA e 4", "deu %d" % BARBAROS.DEFASAGEM_DE_FORCA)


# ------------------------------------------------------------------ eras

func _conferir_eras() -> void:
	_ok(BARBAROS.ERAS.size() == 8, "sao oito eras no array", "achei %d" % BARBAROS.ERAS.size())
	var ordem_ok := true
	var esperadas := ["antiga", "classica", "medieval", "renascentista", "industrial", "moderna", "contemporanea", "futuro"]
	for i in range(8):
		if BARBAROS.ERAS[i] != esperadas[i]:
			ordem_ok = false
	_ok(ordem_ok, "as eras estao na ordem certa", "eras=%s" % str(BARBAROS.ERAS))


# ------------------------------------------------------------------ tabela completa

func _conferir_tabela_completa() -> void:
	var tabela_ok := true
	for era in BARBAROS.ERAS:
		var f: Dictionary = BARBAROS.tipo_da_era(era)
		if f.is_empty():
			tabela_ok = false
			continue
		# Valores esperados por era
		if era == "antiga":
			if int(f.get("forca", -1)) != 6 or int(f.get("movimento", -1)) != 2 or int(f.get("alcance", -1)) != 1 or String(f.get("papel", "")) != "corpo_a_corpo":
				tabela_ok = false
		elif era == "classica":
			if int(f.get("forca", -1)) != 8 or int(f.get("movimento", -1)) != 3 or int(f.get("alcance", -1)) != 1 or String(f.get("papel", "")) != "naval":
				tabela_ok = false
		elif era == "medieval":
			if int(f.get("forca", -1)) != 13 or int(f.get("movimento", -1)) != 2 or int(f.get("alcance", -1)) != 1 or String(f.get("papel", "")) != "corpo_a_corpo":
				tabela_ok = false
		elif era == "renascentista":
			if int(f.get("forca", -1)) != 14 or int(f.get("movimento", -1)) != 3 or int(f.get("alcance", -1)) != 1 or String(f.get("papel", "")) != "naval":
				tabela_ok = false
		elif era == "industrial":
			if int(f.get("forca", -1)) != 24 or int(f.get("movimento", -1)) != 2 or int(f.get("alcance", -1)) != 1 or String(f.get("papel", "")) != "corpo_a_corpo":
				tabela_ok = false
		elif era == "moderna":
			if int(f.get("forca", -1)) != 26 or int(f.get("movimento", -1)) != 2 or int(f.get("alcance", -1)) != 1 or String(f.get("papel", "")) != "corpo_a_corpo":
				tabela_ok = false
		elif era == "contemporanea":
			if int(f.get("forca", -1)) != 30 or int(f.get("movimento", -1)) != 2 or int(f.get("alcance", -1)) != 2 or String(f.get("papel", "")) != "a_distancia":
				tabela_ok = false
		elif era == "futuro":
			if int(f.get("forca", -1)) != 34 or int(f.get("movimento", -1)) != 3 or int(f.get("alcance", -1)) != 2 or String(f.get("papel", "")) != "a_distancia":
				tabela_ok = false
	_ok(tabela_ok, "a tabela inteira bate para as 8 eras (forca, movimento, alcance, papel)", "")

	# Teste das funcs de acesso individual
	_ok(BARBAROS.forca_da_era("antiga") == 6 and BARBAROS.forca_da_era("classica") == 8 and BARBAROS.forca_da_era("medieval") == 13 and BARBAROS.forca_da_era("renascentista") == 14 and BARBAROS.forca_da_era("industrial") == 24 and BARBAROS.forca_da_era("moderna") == 26 and BARBAROS.forca_da_era("contemporanea") == 30 and BARBAROS.forca_da_era("futuro") == 34, "forca_da_era bate para todas as eras", "")
	_ok(BARBAROS.movimento_da_era("antiga") == 2 and BARBAROS.movimento_da_era("classica") == 3 and BARBAROS.movimento_da_era("medieval") == 2 and BARBAROS.movimento_da_era("renascentista") == 3 and BARBAROS.movimento_da_era("industrial") == 2 and BARBAROS.movimento_da_era("moderna") == 2 and BARBAROS.movimento_da_era("contemporanea") == 2 and BARBAROS.movimento_da_era("futuro") == 3, "movimento_da_era bate para todas as eras", "")
	_ok(BARBAROS.alcance_da_era("antiga") == 1 and BARBAROS.alcance_da_era("classica") == 1 and BARBAROS.alcance_da_era("medieval") == 1 and BARBAROS.alcance_da_era("renascentista") == 1 and BARBAROS.alcance_da_era("industrial") == 1 and BARBAROS.alcance_da_era("moderna") == 1 and BARBAROS.alcance_da_era("contemporanea") == 2 and BARBAROS.alcance_da_era("futuro") == 2, "alcance_da_era bate para todas as eras", "")
	_ok(BARBAROS.papel_da_era("antiga") == "corpo_a_corpo" and BARBAROS.papel_da_era("classica") == "naval" and BARBAROS.papel_da_era("medieval") == "corpo_a_corpo" and BARBAROS.papel_da_era("renascentista") == "naval" and BARBAROS.papel_da_era("industrial") == "corpo_a_corpo" and BARBAROS.papel_da_era("moderna") == "corpo_a_corpo" and BARBAROS.papel_da_era("contemporanea") == "a_distancia" and BARBAROS.papel_da_era("futuro") == "a_distancia", "papel_da_era bate para todas as eras", "")


# ------------------------------------------------------------------ nomes nao vazios

func _conferir_nomes_nao_vazios() -> void:
	var nomes_ok := true
	for era in BARBAROS.ERAS:
		if BARBAROS.nome_do_tipo(era).is_empty():
			nomes_ok = false
	_ok(nomes_ok, "nome_do_tipo nao e vazio para nenhuma era", "")
	_ok(BARBAROS.nome_do_tipo("antiga") == "Saqueador" and BARBAROS.nome_do_tipo("classica") == "Pirata" and BARBAROS.nome_do_tipo("medieval") == "Mercenário" and BARBAROS.nome_do_tipo("renascentista") == "Corsário" and BARBAROS.nome_do_tipo("industrial") == "Insurgente" and BARBAROS.nome_do_tipo("moderna") == "Guerrilheiro" and BARBAROS.nome_do_tipo("contemporanea") == "Miliciano" and BARBAROS.nome_do_tipo("futuro") == "Saqueador Sintético", "nomes de tela batem com a tabela (com acento onde tem)", "")


# ------------------------------------------------------------------ era desconhecida

func _conferir_era_desconhecida() -> void:
	_ok(BARBAROS.tipo_da_era("nao_existe").is_empty(), "tipo_da_era devolve {} para era desconhecida", "deu %s" % str(BARBAROS.tipo_da_era("nao_existe")))
	_ok(BARBAROS.forca_da_era("nao_existe") == 0, "forca_da_era devolve 0 para era desconhecida", "deu %d" % BARBAROS.forca_da_era("nao_existe"))
	_ok(BARBAROS.nome_do_tipo("nao_existe") == "", "nome_do_tipo devolve vazio para era desconhecida", "deu '%s'" % BARBAROS.nome_do_tipo("nao_existe"))
	_ok(BARBAROS.movimento_da_era("nao_existe") == 0, "movimento_da_era devolve 0 para era desconhecida", "deu %d" % BARBAROS.movimento_da_era("nao_existe"))
	_ok(BARBAROS.alcance_da_era("nao_existe") == 0, "alcance_da_era devolve 0 para era desconhecida", "deu %d" % BARBAROS.alcance_da_era("nao_existe"))
	_ok(BARBAROS.papel_da_era("nao_existe") == "", "papel_da_era devolve vazio para era desconhecida", "deu '%s'" % BARBAROS.papel_da_era("nao_existe"))


# ------------------------------------------------------------------ derivados

func _conferir_derivados() -> void:
	_ok(BARBAROS.teto_de_acampamentos(0) == 0 and BARBAROS.teto_de_acampamentos(11) == 0
			and BARBAROS.teto_de_acampamentos(12) == 1 and BARBAROS.teto_de_acampamentos(24) == 2
			and BARBAROS.teto_de_acampamentos(72) == 6 and BARBAROS.teto_de_acampamentos(100) == 6,
		"teto de acampamentos e 1 para cada 12 de nevoa, com teto 6", "")
	_ok(BARBAROS.chance_de_acampamento(false) == 2 and BARBAROS.chance_de_acampamento(true) == 4,
		"chance de acampamento e 2 e dobra para 4 no furioso", "")
	_ok(BARBAROS.ritmo_de_unidade(false) == 8 and BARBAROS.ritmo_de_unidade(true) == 4,
		"ritmo de unidade e 8 e cai para 4 no furioso", "")
	_ok(BARBAROS.forca_limitada("antiga", 100) == 6
			and BARBAROS.forca_limitada("industrial", 20) == 16
			and BARBAROS.forca_limitada("futuro", 14) == 10
			and BARBAROS.forca_limitada("medieval", 0) == 13,
		"forca do barbaro fica no maximo 4 abaixo da melhor unidade", "")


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
		print("BARBAROS OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false
