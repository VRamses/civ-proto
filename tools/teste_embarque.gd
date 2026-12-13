extends SceneTree

# Prova das regras de embarque: constantes, faixas de era, movimento, oceano e os
# modificadores de combate. Numeros da nota 84, secao 8.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_embarque.gd

const EMBARQUE := preload("res://scripts/sim/embarque.gd")
const TOTAL_ESPERADO := 50

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste do embarque ==")
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_constantes()
	_conferir_faixas()
	_conferir_movimento()
	_conferir_oceano()
	_conferir_embarque()
	_conferir_combate()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ constantes

func _conferir_constantes() -> void:
	_ok(EMBARQUE.TECH == "navegacao", "a tecnologia do embarque e navegacao", "deu '%s'" % EMBARQUE.TECH)
	_ok(EMBARQUE.CUSTO_TECH == 110, "navegacao custa 110", "deu %d" % EMBARQUE.CUSTO_TECH)
	_ok(EMBARQUE.CUSTO_DA_AGUA == 1, "custo do passo na agua e 1", "deu %d" % EMBARQUE.CUSTO_DA_AGUA)
	_ok(EMBARQUE.DEFESA_EMBARCADA == 5, "defesa embarcada e 5", "deu %d" % EMBARQUE.DEFESA_EMBARCADA)
	_ok(is_equal_approx(EMBARQUE.PENALIDADE_DE_ATAQUE, 0.5), "penalidade de ataque da agua e 0.5", "deu %s" % str(EMBARQUE.PENALIDADE_DE_ATAQUE))
	_ok(is_equal_approx(EMBARQUE.BONUS_DO_NAVIO, 1.0), "bonus do navio e 1.0", "deu %s" % str(EMBARQUE.BONUS_DO_NAVIO))
	_ok(EMBARQUE.PROMOCAO_ANULA == "ampibio", "a promocao Ampibio anula a penalidade", "deu '%s'" % EMBARQUE.PROMOCAO_ANULA)
	_ok(EMBARQUE.MARAVILHA_FAROL == "farol_alexandria", "o Farol de Alexandria e a maravilha do movimento", "deu '%s'" % EMBARQUE.MARAVILHA_FAROL)
	_ok(EMBARQUE.FAIXA_CLASSICA == "classica_medieval", "faixa classica/medieval tem id certo", "deu '%s'" % EMBARQUE.FAIXA_CLASSICA)
	_ok(EMBARQUE.FAIXA_RENASCENTISTA == "renascentista_industrial", "faixa renascentista/industrial tem id certo", "deu '%s'" % EMBARQUE.FAIXA_RENASCENTISTA)
	_ok(EMBARQUE.FAIXA_MODERNA == "moderna_futuro", "faixa moderna/futuro tem id certo", "deu '%s'" % EMBARQUE.FAIXA_MODERNA)


# ------------------------------------------------------------------ faixas

func _conferir_faixas() -> void:
	var esperadas := {
		"antiga": "",
		"classica": "classica_medieval",
		"medieval": "classica_medieval",
		"renascentista": "renascentista_industrial",
		"industrial": "renascentista_industrial",
		"moderna": "moderna_futuro",
		"contemporanea": "moderna_futuro",
		"futuro": "moderna_futuro",
	}
	for era in esperadas:
		_ok(EMBARQUE.faixa_da_era(era) == esperadas[era], "faixa da era %s" % era, "deu '%s'" % EMBARQUE.faixa_da_era(era))
	_ok(EMBARQUE.faixa_da_era("desconhecida") == "", "faixa de era desconhecida e vazia")


# ------------------------------------------------------------------ movimento

func _conferir_movimento() -> void:
	var esperados := {
		"antiga": 0, "classica": 2, "medieval": 2, "renascentista": 3,
		"industrial": 3, "moderna": 4, "contemporanea": 4, "futuro": 4,
	}
	for era in esperados:
		_ok(EMBARQUE.movimento_da_era(era) == esperados[era], "movimento da era %s" % era, "deu %d" % EMBARQUE.movimento_da_era(era))


# ------------------------------------------------------------------ oceano

func _conferir_oceano() -> void:
	var esperados := {
		"antiga": false, "classica": false, "medieval": false, "renascentista": true,
		"industrial": true, "moderna": true, "contemporanea": true, "futuro": true,
	}
	for era in esperados:
		_ok(EMBARQUE.pode_oceano(era) == esperados[era], "oceano da era %s" % era, "deu %s" % str(EMBARQUE.pode_oceano(era)))


# ------------------------------------------------------------------ quem embarca

func _conferir_embarque() -> void:
	_ok(EMBARQUE.pode_embarcar("militar"), "unidade militar embarca")
	_ok(EMBARQUE.pode_embarcar("civil"), "unidade civil embarca")
	_ok(not EMBARQUE.pode_embarcar("naval"), "unidade naval nao embarca")
	_ok(not EMBARQUE.pode_embarcar(""), "classe desconhecida nao embarca")


# ------------------------------------------------------------------ combate

func _conferir_combate() -> void:
	_ok(is_equal_approx(EMBARQUE.fator_do_ataque_da_agua(false), 0.5), "ataque da agua cai pela metade sem Ampibio")
	_ok(is_equal_approx(EMBARQUE.fator_do_ataque_da_agua(true), 1.0), "Ampibio devolve a forca inteira")
	_ok(EMBARQUE.anula_penalidade(["ampibio"]), "Ampibio na lista anula a penalidade")
	_ok(not EMBARQUE.anula_penalidade(["choque"]), "lista sem Ampibio nao anula")
	_ok(EMBARQUE.navio_precisa_costa("trirreme"), "trirreme precisa de costa")
	_ok(EMBARQUE.navio_precisa_costa("galera"), "galera precisa de costa")
	_ok(EMBARQUE.navio_precisa_costa("caravela"), "caravela precisa de costa")
	_ok(not EMBARQUE.navio_precisa_costa("submarino"), "submarino nao precisa de costa")
	_ok(EMBARQUE.movimento_extra_do_farol(true) == 1, "Farol da mais 1 de movimento")
	_ok(EMBARQUE.movimento_extra_do_farol(false) == 0, "sem Farol nao ha movimento extra")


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
		print("EMBARQUE OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false
