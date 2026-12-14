extends SceneTree
# Prova automatizada da matemática do combate: contrato, fórmulas, limites, revide da cidade e pureza.
# Roda sem tela: Godot --headless --path . --script tools/teste_combate.gd --quit
# Contrato: docs/estudio/08-contrato-combate-ia.md, seção 1.

const COMBATE := preload("res://scripts/sim/combate.gd")

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 104

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste do combate ==")
	_conferir_contrato()
	_conferir_dano_base()
	_conferir_degrau_de_forca()
	_conferir_vida_do_atacante()
	_conferir_limites()
	_conferir_retaliacao()
	_conferir_cidade()
	_conferir_revide_da_cidade()
	_conferir_resolver()
	_conferir_pureza()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DO COMBATE: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DO COMBATE FALHOU")
		quit(1)
	else:
		print("TESTE DO COMBATE OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _conferir_contrato() -> void:
	# Nome de função é lei: as seis da seção 1 e as duas do revide da cidade têm de existir.
	var script: GDScript = COMBATE
	var nomes: Array = []
	for metodo: Dictionary in script.get_script_method_list():
		nomes.append(String(metodo["name"]))
	for esperado: String in ["dano_de_ataque", "dano_de_retaliacao", "defesa_de_cidade", "vida_de_cidade", "dano_de_cidade", "resolver", "dano_de_revide", "revide_da_cidade"]:
		_ok(nomes.has(esperado), "o módulo expõe a função %s" % esperado)

	# Constantes com o valor do contrato.
	_ok(COMBATE.VIDA_MAX == 100, "VIDA_MAX vale 100, veio %d" % COMBATE.VIDA_MAX)
	_ok(COMBATE.DANO_BASE == 50.0, "DANO_BASE vale 50.0, veio %f" % COMBATE.DANO_BASE)
	_ok(COMBATE.DANO_MIN == 5, "DANO_MIN vale 5, veio %d" % COMBATE.DANO_MIN)
	_ok(COMBATE.DANO_MAX == 100, "DANO_MAX vale 100, veio %d" % COMBATE.DANO_MAX)
	_ok(COMBATE.CUSTO_POR_NIVEL == 20.0, "CUSTO_POR_NIVEL vale 20.0, veio %f" % COMBATE.CUSTO_POR_NIVEL)
	_ok(COMBATE.ALCANCE_DO_REVIDE == 2, "ALCANCE_DO_REVIDE vale 2, veio %d" % COMBATE.ALCANCE_DO_REVIDE)
	_ok(COMBATE.CAMPO_DO_TURNO_DO_REVIDE == "turno_do_revide", "CAMPO_DO_TURNO_DO_REVIDE vale turno_do_revide")

	# Sem class_name, como manda o contrato.
	_ok(String(script.get_global_name()).is_empty(), "o módulo não registra class_name")


func _conferir_dano_base() -> void:
	_ok(COMBATE.dano_de_ataque(10, 100, 10) == 50, "força igual e vida cheia dá 50")
	_ok(typeof(COMBATE.dano_de_ataque(10, 100, 10)) == TYPE_INT, "o dano volta como int")


func _conferir_degrau_de_forca() -> void:
	# Um degrau de 20 de força dobra o dano: 50 vira 100 (teto atingido no exato dobro).
	_ok(COMBATE.dano_de_ataque(20, 100, 0) == 100, "20 de força acima dobra o dano, veio %d" % COMBATE.dano_de_ataque(20, 100, 0))
	_ok(COMBATE.dano_de_ataque(0, 100, 20) == 25, "20 de força abaixo corta o dano pela metade, veio %d" % COMBATE.dano_de_ataque(0, 100, 20))
	_ok(COMBATE.dano_de_ataque(0, 100, 10) == 35, "10 de força abaixo dá 2^(-0,5) do dano, veio %d" % COMBATE.dano_de_ataque(0, 100, 10))

	# Monotonia: mais força atacante nunca reduz o dano, enquanto não bate no teto.
	var anterior: int = 0
	var sobe := true
	for forca: int in range(0, 21, 5):
		var dano: int = COMBATE.dano_de_ataque(forca, 100, 0)
		if dano <= anterior:
			sobe = false
		anterior = dano
	_ok(sobe, "o dano cresce a cada degrau de força enquanto está abaixo do teto")


func _conferir_vida_do_atacante() -> void:
	# Metade da vida bate com 75% do dano: 37,5 arredondado para 38.
	var metade: int = COMBATE.dano_de_ataque(10, 50, 10)
	_ok(abs(float(metade) - 37.5) <= 0.5, "meia vida bate com 75%% do dano, veio %d" % metade)
	_ok(COMBATE.dano_de_ataque(10, 0, 10) == 25, "vida zerada bate com metade do dano, veio %d" % COMBATE.dano_de_ataque(10, 0, 10))
	_ok(COMBATE.dano_de_ataque(10, 60, 10) == 40, "60 de vida dão 80%% do dano, veio %d" % COMBATE.dano_de_ataque(10, 60, 10))


func _conferir_limites() -> void:
	_ok(COMBATE.dano_de_ataque(0, 100, 100) == 5, "dano nunca sai abaixo de 5")
	_ok(COMBATE.dano_de_ataque(0, 0, 100) == 5, "dano mínimo vale mesmo com vida zerada")
	_ok(COMBATE.dano_de_ataque(100, 100, 0) == 100, "dano nunca sai acima de 100")
	_ok(COMBATE.dano_de_ataque(1000, 100, 0) == 100, "força absurda continua limitada a 100")

	# Varredura: qualquer combinação razoável fica dentro da faixa.
	var dentro := true
	for forca_atacante: int in [-100, 0, 10, 20, 50, 200]:
		for forca_defensor: int in [-100, 0, 10, 20, 50, 200]:
			for vida: int in [0, 50, 100]:
				var dano: int = COMBATE.dano_de_ataque(forca_atacante, vida, forca_defensor)
				if dano < COMBATE.DANO_MIN or dano > COMBATE.DANO_MAX:
					dentro = false
	_ok(dentro, "toda combinação de força e vida fica entre DANO_MIN e DANO_MAX")


func _conferir_retaliacao() -> void:
	_ok(COMBATE.dano_de_retaliacao(10, 100, 10) == 50, "retaliação com força igual também dá 50")
	# Papéis trocados: a retaliação é o dano de ataque do defensor contra o atacante.
	var trocado := true
	for caso: Array in [[0, 100, 40], [10, 50, 10], [40, 100, 0], [20, 30, 0]]:
		var a: int = COMBATE.dano_de_retaliacao(int(caso[0]), int(caso[1]), int(caso[2]))
		var b: int = COMBATE.dano_de_ataque(int(caso[0]), int(caso[1]), int(caso[2]))
		if a != b:
			trocado = false
	_ok(trocado, "retaliação usa a mesma fórmula com os papéis trocados")
	_ok(COMBATE.dano_de_retaliacao(0, 100, 40) == 13, "retaliação de quem tem 40 de força a menos vale 13, veio %d" % COMBATE.dano_de_retaliacao(0, 100, 40))


func _conferir_cidade() -> void:
	_ok(COMBATE.defesa_de_cidade(0) == 6, "cidade de população 0 tem defesa 6")
	_ok(COMBATE.defesa_de_cidade(1) == 7, "cidade de população 1 tem defesa 7")
	_ok(COMBATE.defesa_de_cidade(10) == 16, "cidade de população 10 tem defesa 16")

	_ok(COMBATE.vida_de_cidade(0) == 200, "cidade de população 0 tem 200 de vida")
	_ok(COMBATE.vida_de_cidade(1) == 250, "cidade de população 1 tem 250 de vida")
	_ok(COMBATE.vida_de_cidade(4) == 400, "cidade de população 4 chega exatamente ao teto de 400")
	_ok(COMBATE.vida_de_cidade(20) == 400, "vida de cidade nunca passa de 400")

	_ok(COMBATE.dano_de_cidade(0) == 10, "cidade de população 0 faz 10 de dano")
	_ok(COMBATE.dano_de_cidade(1) == 12, "cidade de população 1 faz 12 de dano")
	_ok(COMBATE.dano_de_cidade(15) == 40, "cidade de população 15 chega exatamente ao teto de 40")
	_ok(COMBATE.dano_de_cidade(30) == 40, "dano de cidade nunca passa de 40")


# Pedido de revide para as provas: cidade de população e defesa dadas, atacante de vida dada a
# uma distância dada, no turno dado, com a marca de revide dada.
func _pedido_de_revide(populacao: int, defesa: int, distancia: int, turno: int, marca: int, vida_do_atacante: int) -> Dictionary:
	var pedido := {
		"populacao": populacao, "defesa": defesa,
		"vida_da_cidade": COMBATE.vida_de_cidade(populacao),
		"turno": turno, "distancia": distancia,
		"atacante": {"id": 42, "vida": vida_do_atacante},
	}
	pedido[COMBATE.CAMPO_DO_TURNO_DO_REVIDE] = marca
	return COMBATE.revide_da_cidade(pedido)


func _conferir_revide_da_cidade() -> void:
	# Caso comum: o atacante encostado bate na cidade e leva o revide na hora. População 1 tem
	# defesa 7, então quem tinha 100 de vida volta com 93.
	var comum: Dictionary = _pedido_de_revide(1, 7, 1, 5, 0, 100)
	_ok(bool(comum["revida"]), "cidade atacada revida")
	_ok(String(comum["motivo"]).is_empty(), "quem revida nao devolve motivo")
	_ok(int(comum["dano"]) == 7, "revide de populacao 1 com defesa 7 faz 7, veio %d" % int(comum["dano"]))
	_ok(int(comum["alvo"]) == 42, "o alvo do revide e o atacante, veio %d" % int(comum["alvo"]))
	_ok(int(comum["vida_do_alvo"]) == 93, "o atacante de 100 de vida volta com 93, veio %d" % int(comum["vida_do_alvo"]))
	_ok(not bool(comum["matou"]), "revide de 7 nao mata quem tem 100 de vida")
	_ok(int(comum[COMBATE.CAMPO_DO_TURNO_DO_REVIDE]) == 5, "a marca do revide passa a ser o turno 5")

	# Dano: população e edifício defensivo entram os dois. Muralha (3) mais quartel (2) levam a
	# defesa de 7 para 12, e o revide acompanha.
	_ok(COMBATE.dano_de_revide(1, 7) == 7, "dano de revide de populacao 1 com defesa 7 e 7")
	_ok(COMBATE.dano_de_revide(1, 12) == 12, "muralha e quartel levam o revide de 7 para 12, veio %d" % COMBATE.dano_de_revide(1, 12))
	_ok(COMBATE.dano_de_revide(10, 16) == 16, "populacao 10 com defesa 16 revida com 16, veio %d" % COMBATE.dano_de_revide(10, 16))
	_ok(COMBATE.dano_de_revide(10, 0) == 16, "defesa zerada nao derruba o piso da populacao, veio %d" % COMBATE.dano_de_revide(10, 0))
	_ok(COMBATE.dano_de_revide(1, 12) > COMBATE.dano_de_revide(1, 7), "edificio defensivo aumenta o revide")
	_ok(COMBATE.dano_de_revide(10, 0) > COMBATE.dano_de_revide(1, 0), "populacao maior aumenta o revide")

	# Alcance: a cidade acerta a duas casas, como arqueiro e catapulta, e não acerta a três, de
	# onde a artilharia atira.
	_ok(COMBATE.ALCANCE_DO_REVIDE == 2, "o alcance do revide e 2, veio %d" % COMBATE.ALCANCE_DO_REVIDE)
	var dois: Dictionary = _pedido_de_revide(1, 7, 2, 5, 0, 100)
	_ok(bool(dois["revida"]) and int(dois["dano"]) == 7, "atacante a 2 casas leva o revide de 7")
	var tres: Dictionary = _pedido_de_revide(1, 7, 3, 5, 0, 100)
	_ok(not bool(tres["revida"]), "atacante a 3 casas nao leva revide")
	_ok(int(tres["dano"]) == 0 and int(tres["alvo"]) == -1, "fora de alcance nao tem dano nem alvo")
	_ok(String(tres["motivo"]) == "atacante fora de alcance", "fora de alcance devolve o motivo")
	var tres_com_alcance_maior: Dictionary = COMBATE.revide_da_cidade({
		"populacao": 1, "defesa": 7, "vida_da_cidade": 250, "turno": 5,
		"distancia": 3, "alcance": 3, "atacante": {"id": 42, "vida": 100},
	})
	_ok(bool(tres_com_alcance_maior["revida"]), "alcance maior que o padrao e respeitado")

	# Um revide por turno: a marca do turno já preenchida bloqueia o segundo ataque da mesma
	# unidade no mesmo turno, e o turno seguinte libera de novo.
	var ja: Dictionary = _pedido_de_revide(1, 7, 1, 5, 5, 100)
	_ok(not bool(ja["revida"]), "cidade que ja revidou neste turno nao revida de novo")
	_ok(int(ja["dano"]) == 0 and int(ja["vida_do_alvo"]) == -1, "o segundo revide nao tira vida")
	_ok(int(ja[COMBATE.CAMPO_DO_TURNO_DO_REVIDE]) == 5, "a marca bloqueada continua no turno 5")
	_ok(String(ja["motivo"]) == "ja revidou neste turno", "o motivo do bloqueio diz que ja revidou")
	_ok(bool(_pedido_de_revide(1, 7, 1, 6, 5, 100)["revida"]), "no turno 6 a mesma cidade revida de novo")
	_ok(not bool(_pedido_de_revide(1, 7, 1, 4, 5, 100)["revida"]), "marca a frente do relogio tambem bloqueia")

	# Cidade destruída: vida zero ou negativa não revida, mesmo com atacante encostado.
	var destruida: Dictionary = COMBATE.revide_da_cidade({
		"populacao": 1, "defesa": 7, "vida_da_cidade": 0, "turno": 5,
		"distancia": 1, "atacante": {"id": 42, "vida": 100},
	})
	_ok(not bool(destruida["revida"]), "cidade destruida nao revida")
	_ok(String(destruida["motivo"]) == "cidade destruida", "o motivo da cidade destruida e explicito")
	var negativa: Dictionary = COMBATE.revide_da_cidade({
		"populacao": 1, "defesa": 7, "vida_da_cidade": -5, "turno": 5,
		"distancia": 1, "atacante": {"id": 42, "vida": 100},
	})
	_ok(not bool(negativa["revida"]), "vida negativa tambem conta como cidade destruida")

	# Sem matar duas vezes: atacante já derrubado no mesmo turno não leva outro golpe, e o
	# revide que zera a vida devolve matou verdadeiro.
	var morto: Dictionary = _pedido_de_revide(1, 7, 1, 5, 0, 0)
	_ok(not bool(morto["revida"]) and not bool(morto["matou"]), "atacante ja morto nao leva segundo revide")
	_ok(String(morto["motivo"]) == "atacante ja esta morto", "o motivo do atacante morto e explicito")
	var mata: Dictionary = _pedido_de_revide(1, 7, 1, 5, 0, 7)
	_ok(bool(mata["matou"]) and int(mata["vida_do_alvo"]) == 0, "revide que zera a vida do atacante marca matou")
	var sobrevive: Dictionary = _pedido_de_revide(1, 7, 1, 5, 0, 8)
	_ok(not bool(sobrevive["matou"]) and int(sobrevive["vida_do_alvo"]) == 1, "atacante com 8 de vida sobrevive com 1")
	var sem_atacante: Dictionary = COMBATE.revide_da_cidade({
		"populacao": 1, "defesa": 7, "vida_da_cidade": 250, "turno": 5, "distancia": 1,
	})
	_ok(not bool(sem_atacante["revida"]) and String(sem_atacante["motivo"]) == "sem atacante", "pedido sem atacante nao revida")

	# Pureza: o mesmo pedido devolve o mesmo resultado, o dicionário recebido não muda e o
	# retorno tem as seis chaves do resultado mais a marca do turno.
	var pedido := {
		"populacao": 3, "defesa": 9, "vida_da_cidade": 350, "turno": 9,
		"distancia": 2, "atacante": {"id": 7, "vida": 40},
	}
	var antes: Dictionary = pedido.duplicate(true)
	var primeira: Dictionary = COMBATE.revide_da_cidade(pedido)
	var segunda: Dictionary = COMBATE.revide_da_cidade(pedido)
	_ok(primeira == segunda, "o revide e puro: o mesmo pedido da o mesmo resultado")
	_ok(pedido == antes, "o revide nao escreve a marca no dicionario recebido")
	var chaves_ok := true
	for chave: String in ["revida", "motivo", "dano", "alvo", "vida_do_alvo", "matou"]:
		if not primeira.has(chave):
			chaves_ok = false
	_ok(chaves_ok and primeira.size() == 7, "o resultado tem as seis chaves mais a marca, veio %d" % primeira.size())
	_ok(typeof(primeira["dano"]) == TYPE_INT and typeof(primeira["alvo"]) == TYPE_INT and typeof(primeira["revida"]) == TYPE_BOOL, "o resultado volta com os tipos do contrato")


func _conferir_resolver() -> void:
	# Caso comum: ninguém morre e os dois lados trocam golpe.
	var comum: Dictionary = COMBATE.resolver({
		"forca_atacante": 10, "vida_atacante": 100,
		"forca_defensor": 10, "vida_defensor": 100,
		"alcance": 1, "alvo_e_cidade": false,
	})
	_ok(int(comum["dano_no_defensor"]) == 50, "resolver desconta 50 do defensor, veio %d" % int(comum["dano_no_defensor"]))
	_ok(int(comum["dano_no_atacante"]) == 50, "resolver devolve 50 de retaliação, veio %d" % int(comum["dano_no_atacante"]))
	_ok(not bool(comum["defensor_morreu"]) and not bool(comum["atacante_morreu"]), "com vida cheia ninguém morre")

	# O dano no defensor sai sempre, mesmo quando ele morre.
	var mata: Dictionary = COMBATE.resolver({
		"forca_atacante": 10, "vida_atacante": 100,
		"forca_defensor": 10, "vida_defensor": 40,
		"alcance": 1, "alvo_e_cidade": false,
	})
	_ok(int(mata["dano_no_defensor"]) == 50, "o dano no defensor sai mesmo quando o golpe mata")
	_ok(bool(mata["defensor_morreu"]), "defensor com 40 de vida morre com 50 de dano")
	_ok(int(mata["dano_no_atacante"]) == 0, "defensor morto não retalia")
	_ok(not bool(mata["atacante_morreu"]), "atacante não morre sem retaliação")

	# Alcance 2 não gera retaliação.
	var distante: Dictionary = COMBATE.resolver({
		"forca_atacante": 10, "vida_atacante": 100,
		"forca_defensor": 10, "vida_defensor": 100,
		"alcance": 2, "alvo_e_cidade": false,
	})
	_ok(int(distante["dano_no_atacante"]) == 0, "alcance 2 não sofre retaliação")
	_ok(int(distante["dano_no_defensor"]) == 50, "alcance 2 continua causando dano")

	# Cidade não troca golpe corpo a corpo.
	var contra_cidade: Dictionary = COMBATE.resolver({
		"forca_atacante": 10, "vida_atacante": 100,
		"forca_defensor": COMBATE.defesa_de_cidade(3), "vida_defensor": COMBATE.vida_de_cidade(3),
		"alcance": 1, "alvo_e_cidade": true,
	})
	var esperado_cidade: int = COMBATE.dano_de_ataque(10, 100, COMBATE.defesa_de_cidade(3))
	_ok(int(contra_cidade["dano_no_defensor"]) == esperado_cidade, "ataque a cidade usa a defesa dela como força, veio %d" % int(contra_cidade["dano_no_defensor"]))
	_ok(int(contra_cidade["dano_no_atacante"]) == 0, "cidade não retalia no turno do ataque")
	_ok(not bool(contra_cidade["defensor_morreu"]), "cidade de população 3 aguenta o golpe")

	# O atacante pode morrer na retaliação.
	var morre: Dictionary = COMBATE.resolver({
		"forca_atacante": 0, "vida_atacante": 10,
		"forca_defensor": 40, "vida_defensor": 100,
		"alcance": 1, "alvo_e_cidade": false,
	})
	_ok(int(morre["dano_no_atacante"]) == 100, "defensor forte devolve 100 de retaliação, veio %d" % int(morre["dano_no_atacante"]))
	_ok(bool(morre["atacante_morreu"]), "atacante com 10 de vida morre na retaliação")

	# Formato do retorno: as quatro chaves, com os tipos declarados.
	_ok(comum.size() == 4, "resolver devolve exatamente quatro chaves, veio %d" % comum.size())
	var chaves_ok := true
	for chave: String in ["dano_no_defensor", "dano_no_atacante", "defensor_morreu", "atacante_morreu"]:
		if not comum.has(chave):
			chaves_ok = false
	_ok(chaves_ok, "as quatro chaves do contrato estão presentes")
	_ok(typeof(comum["dano_no_defensor"]) == TYPE_INT and typeof(comum["dano_no_atacante"]) == TYPE_INT, "os danos voltam como int")
	_ok(typeof(comum["defensor_morreu"]) == TYPE_BOOL and typeof(comum["atacante_morreu"]) == TYPE_BOOL, "as mortes voltam como bool")


func _conferir_pureza() -> void:
	# Sem estado: chamar duas vezes com a mesma entrada dá o mesmo resultado.
	var ataque: Dictionary = {
		"forca_atacante": 25, "vida_atacante": 70,
		"forca_defensor": 10, "vida_defensor": 90,
		"alcance": 1, "alvo_e_cidade": false,
	}
	var a: Dictionary = COMBATE.resolver(ataque)
	var b: Dictionary = COMBATE.resolver(ataque)
	_ok(a == b, "resolver é puro: a mesma entrada devolve o mesmo resultado")
	_ok(int(a["dano_no_defensor"]) == COMBATE.dano_de_ataque(25, 70, 10), "resolver usa a fórmula de dano_de_ataque")
	_ok(int(a["dano_no_atacante"]) == COMBATE.dano_de_retaliacao(10, 90, 25), "resolver usa a fórmula de dano_de_retaliacao")

	# O módulo não guarda estado: as funções são estáticas e as constantes são só as sete do contrato.
	var script: GDScript = COMBATE
	var todas_estaticas := true
	for metodo: Dictionary in script.get_script_method_list():
		if (int(metodo["flags"]) & METHOD_FLAG_STATIC) == 0:
			todas_estaticas = false
	_ok(todas_estaticas, "todas as funções do módulo são estáticas")

	var constantes: Dictionary = script.get_script_constant_map()
	var sete := true
	for nome: String in ["VIDA_MAX", "DANO_BASE", "DANO_MIN", "DANO_MAX", "CUSTO_POR_NIVEL", "ALCANCE_DO_REVIDE", "CAMPO_DO_TURNO_DO_REVIDE"]:
		if not constantes.has(nome):
			sete = false
	_ok(sete and constantes.size() == 7, "o módulo tem exatamente as sete constantes do contrato, veio %d" % constantes.size())
