extends SceneTree
# Prova da economia da fase 11: manutenção de ouro com isenção por cidade, dívida, felicidade
# local como multiplicador de produção e defesa vinda do dado.
# Roda sem tela: Godot --headless --path . --script tools/teste_economia.gd --quit

const JOGO := preload("res://scripts/sim/jogo.gd")
const COMBATE := preload("res://scripts/sim/combate.gd")
const SEMENTE := 20261201

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 82

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste da economia ==")
	_conferir_catalogo()
	_conferir_isencao()
	_conferir_manutencao_de_edificios()
	_conferir_manutencao_do_dono()
	_conferir_saldo_e_divida()
	_conferir_ouro_para_em_zero()
	_conferir_producao_pela_metade()
	_conferir_cura_na_divida()
	_conferir_felicidade()
	_conferir_multiplicador()
	_conferir_detalhe_da_cidade()
	_conferir_defesa_do_dado()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA ECONOMIA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA ECONOMIA FALHOU")
		quit(1)
	else:
		print("TESTE DA ECONOMIA OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _partida():
	var j = JOGO.new()
	var ok: bool = j.iniciar(SEMENTE, 34, 24)
	if not ok:
		print("FALHA: nao consegui iniciar a simulacao")
		quit(1)
	return j


func _fundar(j, dono: int) -> int:
	# Funda a cidade do dono no tile do colono dele e devolve o id, ou -1.
	var colono := {}
	for u in j.unidades:
		if String(u.tipo) == "colono" and int(u.dono) == dono:
			colono = u
			break
	if colono.is_empty():
		return -1
	var p: Vector2i = colono.tile
	var r: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": dono})
	if not bool(r.ok):
		return -1
	var c: Dictionary = j.cidade_no_tile(p)
	if c.is_empty():
		return -1
	return int(c.id)


func _erguer(cidade: Dictionary, ed_id: String) -> void:
	# Soma o edifício direto na lista, sem passar pela fila: a prova isola a conta do turno.
	var lista: Array = cidade.get("edificios", [])
	lista.append(ed_id)
	cidade["edificios"] = lista


func _soldados(j, dono: int, quantos: int) -> void:
	var cidade: Dictionary = j.cidades[0]
	var p: Vector2i = cidade.tile
	for i in quantos:
		j._criar_unidade(dono, "guerreiro", p, 2)


func _catalogo_ok(j) -> void:
	# Os dois catálogos são carregados pelo iniciar(); sem eles a conta não teria de onde vir.
	_ok(not j.catalogo_edificios.is_empty(), "o catálogo de edifícios carregou")
	_ok(not j.catalogo_unidades.is_empty(), "o catálogo de unidades carregou")


func _conferir_catalogo() -> void:
	var j = _partida()
	_catalogo_ok(j)
	var muralha: Dictionary = j.catalogo_edificios.get("muralha", {})
	var quartel: Dictionary = j.catalogo_edificios.get("quartel", {})
	var banco: Dictionary = j.catalogo_edificios.get("banco", {})
	var monumento: Dictionary = j.catalogo_edificios.get("monumento", {})
	_ok(int(muralha.get("defesa", 0)) == 3, "a muralha defende 3, veio %d" % int(muralha.get("defesa", 0)))
	_ok(int(quartel.get("defesa", 0)) == 2, "o quartel defende 2, veio %d" % int(quartel.get("defesa", 0)))
	_ok(int(monumento.get("defesa", -1)) == 0, "o monumento não defende, veio %d" % int(monumento.get("defesa", -1)))
	_ok(int(monumento.get("manutencao", -1)) == 0, "edifício de custo 20 não tem manutenção")
	_ok(int(banco.get("manutencao", 0)) == 1, "o banco de custo 240 custa 1 de manutenção")
	var guerreiro: Dictionary = j.catalogo_unidades.get("guerreiro", {})
	var colono: Dictionary = j.catalogo_unidades.get("colono", {})
	_ok(int(guerreiro.get("manutencao", -1)) == 1, "unidade militar custa 1 de manutenção")
	_ok(int(colono.get("manutencao", -1)) == 0, "unidade civil não custa manutenção")


func _conferir_isencao() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	_ok(cid > 0, "existe cidade do jogador para a prova da isenção")
	if cid <= 0:
		return
	# A partida já começa com um guerreiro do jogador: com uma cidade a isenção é de duas.
	_ok(int(j.manutencao_de_unidades(0)) == 0,
		"com uma unidade e uma cidade a manutenção é zero, veio %d" % int(j.manutencao_de_unidades(0)))
	_soldados(j, 0, 1)
	_ok(int(j.unidades_do_dono(0)) == 2, "o jogador ficou com duas unidades")
	_ok(int(j.manutencao_de_unidades(0)) == 0,
		"duas unidades por cidade não custam nada, veio %d" % int(j.manutencao_de_unidades(0)))
	_soldados(j, 0, 1)
	_ok(int(j.manutencao_de_unidades(0)) == 1,
		"a terceira unidade custa 1, veio %d" % int(j.manutencao_de_unidades(0)))
	_soldados(j, 0, 2)
	_ok(int(j.manutencao_de_unidades(0)) == 3,
		"cinco unidades custam 3, veio %d" % int(j.manutencao_de_unidades(0)))
	# Unidade civil não paga: dois guerreiros e dois colonos continuam custando zero.
	var j2 = _partida()
	var cid2: int = _fundar(j2, 0)
	if cid2 > 0:
		var p: Vector2i = j2.cidades[0].tile
		j2._criar_unidade(0, "colono", p, 2)
		j2._criar_unidade(0, "colono", p, 2)
		_ok(int(j2.manutencao_de_unidades(0)) == 0,
			"colono não conta como unidade paga, veio %d" % int(j2.manutencao_de_unidades(0)))


func _conferir_manutencao_de_edificios() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova da manutenção de edifício")
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	_ok(int(j.manutencao_de_edificios(0)) == 0, "cidade sem edifício não paga manutenção")
	_erguer(cidade, "muralha")
	_erguer(cidade, "mercado")
	_ok(int(j.manutencao_de_edificios(0)) == 0,
		"muralha e mercado, de custo até 100, não pagam, veio %d" % int(j.manutencao_de_edificios(0)))
	_erguer(cidade, "banco")
	_ok(int(j.manutencao_de_edificios(0)) == 1,
		"o banco soma 1 de manutenção, veio %d" % int(j.manutencao_de_edificios(0)))
	_erguer(cidade, "quartel")
	_ok(int(j.manutencao_de_edificios(0)) == 2,
		"banco e quartel somam 2, veio %d" % int(j.manutencao_de_edificios(0)))


func _conferir_manutencao_do_dono() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova da manutenção do dono")
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	_erguer(cidade, "banco")
	_soldados(j, 0, 3)
	var esperado: int = int(j.manutencao_de_unidades(0)) + int(j.manutencao_de_edificios(0))
	_ok(int(j.manutencao_do_dono(0)) == esperado,
		"a manutenção do dono é a soma de unidade e edifício, veio %d e esperava %d" % [int(j.manutencao_do_dono(0)), esperado])
	_ok(esperado == 3, "três soldados acima da isenção mais o banco dão 3 de manutenção, veio %d" % esperado)


func _conferir_saldo_e_divida() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova do saldo")
		return
	var bruto: int = int(j.rendimento(0).ouro)
	_ok(int(j.saldo_de_ouro(0)) == bruto - int(j.manutencao_do_dono(0)),
		"o saldo é o ouro bruto menos a manutenção")
	_ok(int(j.divida_do_dono(0)) == 0, "com manutenção zero não há dívida")
	_soldados(j, 0, 30)
	var manutencao: int = int(j.manutencao_do_dono(0))
	_ok(manutencao > bruto, "com trinta soldados a manutenção passa do ouro bruto, %d contra %d" % [manutencao, bruto])
	_ok(int(j.saldo_de_ouro(0)) < 0, "com manutenção acima do ouro o saldo fica negativo")
	_ok(int(j.divida_do_dono(0)) == manutencao - bruto,
		"a dívida é a manutenção que não coube no ouro bruto, veio %d e esperava %d" % [int(j.divida_do_dono(0)), manutencao - bruto])


func _conferir_ouro_para_em_zero() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova do ouro em dívida")
		return
	_soldados(j, 0, 30)
	j.jogador(0).ouro = 0
	j.avancar_turno()
	_ok(int(j.jogador(0).ouro) >= 0,
		"com dívida o ouro do dono nunca fica negativo, ficou %d" % int(j.jogador(0).ouro))
	_ok(int(j.divida_do_dono(0)) > 0, "a dívida continua depois do turno")


func _conferir_producao_pela_metade() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova da produção em dívida")
		return
	var base: int = int(j.producao_turno(cid))
	var multiplicador: float = j.multiplicador_da_felicidade(cid)
	var com_felicidade: int = roundi(float(base) * multiplicador)
	_ok(int(j.divida_do_dono(0)) == 0, "sem dívida a cidade não tem penalidade")
	_ok(int(j.producao_efetiva(cid)) == com_felicidade,
		"sem dívida a produção efetiva é a base pela felicidade, veio %d e esperava %d" % [int(j.producao_efetiva(cid)), com_felicidade])
	_soldados(j, 0, 30)
	_ok(int(j.producao_efetiva(cid)) == maxi(1, roundi(float(com_felicidade) / 2.0)),
		"com dívida a produção cai pela metade, veio %d e esperava %d" % [int(j.producao_efetiva(cid)), maxi(1, roundi(float(com_felicidade) / 2.0))])
	_ok(int(j.producao_efetiva(cid)) < int(j.producao_turno(cid)),
		"em dívida a produção efetiva é menor que a base")


func _conferir_cura_na_divida() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova da cura")
		return
	# Sem dívida a unidade ferida cura o valor do turno.
	var ferido := {}
	for u in j.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "guerreiro":
			ferido = u
			break
	_ok(not ferido.is_empty(), "a partida começa com um guerreiro do jogador")
	if ferido.is_empty():
		return
	ferido.vida = 50
	j.avancar_turno()
	_ok(int(ferido.vida) == 50 + int(JOGO.CURA_POR_TURNO),
		"sem dívida a unidade cura %d no turno, ficou em %d" % [int(JOGO.CURA_POR_TURNO), int(ferido.vida)])

	# Com dívida a mesma unidade não cura, mas o movimento volta.
	var j2 = _partida()
	var cid2: int = _fundar(j2, 0)
	if cid2 <= 0:
		_ok(false, "existe cidade do jogador na segunda partida da cura")
		return
	var ferido2 := {}
	for u in j2.unidades:
		if int(u.dono) == 0 and String(u.tipo) == "guerreiro":
			ferido2 = u
			break
	_soldados(j2, 0, 30)
	ferido2.vida = 50
	ferido2.movimentos = 0
	j2.avancar_turno()
	_ok(int(j2.divida_do_dono(0)) > 0, "a segunda partida está em dívida")
	_ok(int(ferido2.vida) == 50, "em dívida a unidade não cura, ficou em %d" % int(ferido2.vida))
	_ok(int(ferido2.movimentos) == int(ferido2.movimentos_max), "em dívida o movimento volta igual")


func _conferir_felicidade() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova da felicidade")
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	cidade.populacao = 1
	_ok(int(j.felicidade_da_cidade(cid)) == 2, "população 1 sem edifício dá felicidade 2")
	cidade.populacao = 3
	_ok(int(j.felicidade_da_cidade(cid)) == 1,
		"população 3 tira um e sobra 1, veio %d" % int(j.felicidade_da_cidade(cid)))
	_ok(String(j.faixa_da_felicidade(cid)) == "neutra", "felicidade 1 é a faixa neutra")
	cidade.populacao = 15
	_ok(int(j.felicidade_da_cidade(cid)) == -3,
		"população 15 sem edifício dá -3, veio %d" % int(j.felicidade_da_cidade(cid)))
	_ok(String(j.faixa_da_felicidade(cid)) == "infeliz", "felicidade negativa é a faixa infeliz")
	_erguer(cidade, "templo")
	_erguer(cidade, "teatro")
	_ok(int(j.felicidade_da_cidade(cid)) == 0,
		"templo e teatro levam população 15 a 0, veio %d" % int(j.felicidade_da_cidade(cid)))
	cidade.populacao = 3
	_ok(int(j.felicidade_da_cidade(cid)) == 4,
		"população 3 com templo e teatro dá 4, veio %d" % int(j.felicidade_da_cidade(cid)))
	_ok(String(j.faixa_da_felicidade(cid)) == "contente", "felicidade 4 é a faixa contente")
	var partes: Dictionary = j._partes_da_felicidade(cid)
	_ok(int(partes.get("base", 0)) == 2, "a felicidade base é 2")
	_ok(int(partes.get("edificios", 0)) == 3, "templo e teatro somam 3 de felicidade")
	_ok(int(partes.get("populacao", 0)) == -1, "população 3 tira 1 de felicidade")


func _conferir_multiplicador() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova do multiplicador")
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	cidade.populacao = 3
	_ok(is_equal_approx(j.multiplicador_da_felicidade(cid), 1.0), "a faixa neutra não muda a produção")
	var base_neutra: int = int(j.producao_turno(cid))
	var ouro_neutra: int = int(j.rendimento(0).ouro)
	_ok(int(j.divida_do_dono(0)) == 0, "a cidade da prova do multiplicador não está em dívida")
	_ok(int(j.producao_efetiva(cid)) == base_neutra,
		"na faixa neutra a produção efetiva é a base, veio %d e base %d" % [int(j.producao_efetiva(cid)), base_neutra])

	# Templo e teatro dão 3 de felicidade e não rendem ouro nem produção, então só a faixa
	# muda entre as duas medições e a conta fica comparável.
	_erguer(cidade, "templo")
	_erguer(cidade, "teatro")
	_ok(is_equal_approx(j.multiplicador_da_felicidade(cid), 1.25), "a faixa contente multiplica por 1,25")
	_ok(int(j.producao_turno(cid)) == base_neutra, "templo e teatro não somam produção, então a base não muda")
	_ok(int(j.producao_efetiva(cid)) == roundi(float(base_neutra) * 1.25),
		"a produção contente é a base vezes 1,25 arredondada, veio %d e esperava %d" % [int(j.producao_efetiva(cid)), roundi(float(base_neutra) * 1.25)])
	_ok(int(j.producao_efetiva(cid)) > base_neutra, "na faixa contente a produção efetiva passa da base")
	_ok(int(j.rendimento(0).ouro) == ouro_neutra, "a felicidade não mexe no ouro do rendimento")

	cidade.populacao = 15
	_ok(is_equal_approx(j.multiplicador_da_felicidade(cid), 0.75), "a faixa infeliz multiplica por 0,75")
	var base_infeliz: int = int(j.producao_turno(cid))
	_ok(int(j.producao_efetiva(cid)) == roundi(float(base_infeliz) * 0.75),
		"a produção infeliz é a base vezes 0,75 arredondada, veio %d e esperava %d" % [int(j.producao_efetiva(cid)), roundi(float(base_infeliz) * 0.75)])
	_ok(int(j.producao_efetiva(cid)) < base_infeliz, "na faixa infeliz a produção efetiva fica abaixo da base")

func _conferir_detalhe_da_cidade() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova do painel")
		return
	var d: Dictionary = j.cidade_detalhe(cid)
	var chaves := [
		"producao_base", "producao", "felicidade", "faixa_felicidade", "multiplicador_producao",
		"felicidade_base", "felicidade_edificios", "felicidade_populacao", "felicidade_luxos",
		"manutencao", "divida",
	]
	for chave in chaves:
		_ok(d.has(chave), "o painel da cidade traz a chave %s" % chave)
	# Quatro parcelas desde a fatia A1: a felicidade do painel é a soma de base, edifícios,
	# população e luxos, e a prova confere a soma inteira, não três quartos dela.
	_ok(int(d.get("felicidade", 0)) == int(d.get("felicidade_base", 0)) + int(d.get("felicidade_edificios", 0))
			+ int(d.get("felicidade_populacao", 0)) + int(d.get("felicidade_luxos", 0)),
		"a felicidade do painel é a soma das quatro parcelas")
	_ok(int(d.get("producao", 0)) == int(j.producao_efetiva(cid)), "a produção do painel é a produção efetiva")
	_ok(int(d.get("producao_base", 0)) == int(j.producao_turno(cid)), "a produção base do painel é a do turno")
	_ok(int(d.get("divida", -1)) == int(j.divida_do_dono(0)), "a dívida do painel é a do dono da cidade")


func _conferir_defesa_do_dado() -> void:
	var j = _partida()
	var cid: int = _fundar(j, 0)
	if cid <= 0:
		_ok(false, "existe cidade do jogador para a prova da defesa")
		return
	var cidade: Dictionary = j.cidade_por_id(cid)
	var pop: int = int(cidade.populacao)
	var base: int = int(j.defesa_da_cidade(cid))
	_ok(base == int(COMBATE.defesa_de_cidade(pop)),
		"sem edifício a defesa é a do contrato de combate, veio %d e esperava %d" % [base, int(COMBATE.defesa_de_cidade(pop))])
	_erguer(cidade, "muralha")
	_ok(int(j.defesa_da_cidade(cid)) == base + 3, "a muralha soma 3 de defesa, veio %d" % int(j.defesa_da_cidade(cid)))
	_erguer(cidade, "quartel")
	_ok(int(j.defesa_da_cidade(cid)) == base + 5, "quartel sobre muralha soma 5, veio %d" % int(j.defesa_da_cidade(cid)))
	# Regra de 10/12/2026: sem muralha e sem tropa na casa a cidade nao se defende, entao o
	# Quartel sozinho nao soma nada. Quem devolve o bonus e a guarnicao militar.
	var j2 = _partida()
	var cid2: int = _fundar(j2, 0)
	if cid2 <= 0:
		_ok(false, "existe cidade para a prova do quartel sem muralha")
		return
	var cidade2: Dictionary = j2.cidade_por_id(cid2)
	var base2: int = int(j2.defesa_da_cidade(cid2))
	_erguer(cidade2, "quartel")
	_ok(int(j2.defesa_da_cidade(cid2)) == base2,
		"o quartel sozinho nao soma defesa, veio %d e esperava %d" % [int(j2.defesa_da_cidade(cid2)), base2])
	_ok(not bool(j2.cidade_se_defende(cid2)), "cidade sem muralha e sem guarnicao nao se defende")
	j2._criar_unidade(0, "guerreiro", Vector2i(cidade2.tile), 2)
	_ok(int(j2.defesa_da_cidade(cid2)) == base2 + 2,
		"com guarnicao militar o quartel soma 2, veio %d" % int(j2.defesa_da_cidade(cid2)))
	_ok(bool(j2.cidade_se_defende(cid2)), "cidade com guarnicao militar se defende")
