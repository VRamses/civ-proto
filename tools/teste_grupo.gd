extends SceneTree

# Prova da ordem em grupo (fatia 10 da nota 83): o plano do grupo e a ordem de verdade.
# A simulação escolhe a vaga de cada peça, então a prova é de simulação pura, sem cena.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_grupo.gd

const JOGO := preload("res://scripts/sim/jogo.gd")
const SEMENTE := 20261213
const TOTAL_ESPERADO := 63

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste da ordem em grupo ==")
	_conferir_constantes()
	_conferir_plano_vazio()
	_conferir_recusas()
	_conferir_deduplicacao_e_ordem()
	_conferir_determinismo()
	_conferir_ja_no_destino()
	_conferir_vagas()
	_conferir_ordem_de_verdade()
	_conferir_nao_empilha()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ constantes

func _conferir_constantes() -> void:
	_ok(JOGO.RAIO_DO_GRUPO == 2, "o raio da vaga do grupo e 2")
	_ok(JOGO.VAGA_NENHUMA == Vector2i(-999, -999), "a vaga nenhuma e (-999, -999)")


# ------------------------------------------------------------------ cenario

# Uma partida nova por bloco de prova: barato e sem estado de um bloco vazando no outro.
func _partida():
	var j = JOGO.new()
	var ok: bool = j.iniciar(SEMENTE, 34, 24)
	_ok(ok, "iniciar a partida da prova")
	_revelar_mapa(j)
	return j


# Abre a memória do mapa inteiro para o dono da vez. A fatia 12 fez a rota do jogador só pisar em
# casa explorada, e esta suíte mede vaga e ordem de grupo, não névoa: sem a revelação ela mediria a
# fronteira do que o jogador conhece. A visão do turno fica como está, e é a memória que a busca de
# caminho consulta.
func _revelar_mapa(j) -> void:
	var todas := {}
	for linha in range(j.mapa.altura):
		for coluna in range(j.mapa.largura):
			todas[Vector2i(coluna, linha)] = true
	j.explorado_do_jogador = todas


func _minhas(j) -> Array:
	var saida := []
	for bruta in j.unidades:
		if int(bruta.dono) == int(JOGO.DONO_DA_VEZ):
			saida.append(bruta)
	return saida


func _rival(j) -> Array:
	var saida := []
	for bruta in j.unidades:
		if int(bruta.dono) == int(JOGO.DONO_RIVAL):
			saida.append(bruta)
	return saida


# Casa de terra limpa com o anel inteiro limpo até o raio pedido: é o campo onde as peças da prova
# são colocadas, e ele é achado em varredura fixa para a prova não depender de sorte de mapa.
func _campo(j, raio: int) -> Vector2i:
	for r in range(raio, 0, -1):
		for y in range(1, int(j.mapa.altura) - 1):
			for x in range(1, int(j.mapa.largura) - 1):
				var centro := Vector2i(x, y)
				if _anel_limpo(j, centro, r):
					return centro
	return Vector2i(-999, -999)


func _anel_limpo(j, centro: Vector2i, raio: int) -> bool:
	for y in range(centro.y - raio, centro.y + raio + 1):
		for x in range(centro.x - raio, centro.x + raio + 1):
			var casa := Vector2i(x, y)
			if not j.mapa.existe(casa):
				return false
			if j._distancia_hex(centro, casa) > raio:
				continue
			if String(j.mapa.tipo(casa)) == "água" or not j.mapa.passavel(casa):
				return false
			if not j.unidade_no_tile(casa).is_empty():
				return false
			if not j.cidade_no_tile(casa).is_empty():
				return false
	return true


# Põe a peça numa casa, sem rota e com movimento cheio: é o mesmo estado que a peça teria no começo
# do turno, e é o que deixa o plano do grupo ser lido sem depender de onde a partida sorteou.
func _plantar(j, u: Dictionary, casa: Vector2i) -> void:
	u.tile = casa
	u.rota = []
	u.movimentos = int(u.get("movimentos_max", 2))
	u.motivo_parada = ""


# ------------------------------------------------------------------ plano

func _conferir_plano_vazio() -> void:
	var j = _partida()
	var conta: Dictionary = j.plano_do_grupo([], Vector2i(5, 5))
	_ok(conta.plano.is_empty(), "selecao vazia nao tem plano")
	_ok(conta.recusados.is_empty(), "selecao vazia nao tem recusa")
	var ordem: Dictionary = j.mover_em_grupo([], Vector2i(5, 5))
	_ok(not bool(ordem.ok), "ordem de grupo vazio nao vale")
	_ok(ordem.feitos.is_empty(), "ordem de grupo vazio nao move ninguem")


func _conferir_recusas() -> void:
	var j = _partida()
	var minhas := _minhas(j)
	_ok(minhas.size() >= 2, "a partida comeca com pelo menos duas pecas do jogador")
	var rivais := _rival(j)
	_ok(not rivais.is_empty(), "a partida comeca com peca do rival")
	var conta: Dictionary = j.plano_do_grupo([9999], Vector2i(5, 5))
	_ok(conta.plano.is_empty(), "id inexistente nao entra no plano")
	_ok(conta.recusados.size() == 1, "id inexistente vira uma recusa")
	_ok(String(conta.recusados[0]["motivo"]) == "unidade inexistente", "a recusa do id inexistente explica")
	var do_rival := int(rivais[0].id)
	var conta_rival: Dictionary = j.plano_do_grupo([do_rival], Vector2i(5, 5))
	_ok(conta_rival.plano.is_empty(), "peca do rival nao entra no plano do jogador")
	_ok(String(conta_rival.recusados[0]["motivo"]) == "unidade de outro jogador",
		"a recusa da peca do rival explica")


func _conferir_deduplicacao_e_ordem() -> void:
	var j = _partida()
	var campo := _campo(j, 3)
	_ok(campo != Vector2i(-999, -999), "achou campo limpo para o plano")
	var minhas := _minhas(j)
	var a: Dictionary = minhas[0]
	var b: Dictionary = minhas[1]
	_plantar(j, a, campo + Vector2i(-1, 0))
	_plantar(j, b, campo + Vector2i(1, 0))
	var destino := campo + Vector2i(0, 1)
	var conta: Dictionary = j.plano_do_grupo([int(b.id), int(a.id), int(b.id)], destino)
	_ok(conta.plano.size() == 2, "id repetido nao vira duas ordens")
	_ok(int(conta.plano[0]["unidade"]) == mini(int(a.id), int(b.id)),
		"o plano anda na ordem do id, do menor para o maior")
	var casas_do_plano: Array = []
	for item in conta.plano:
		casas_do_plano.append(item["destino"])
	_ok(casas_do_plano.size() == 2, "o plano repetido devolve duas casas")


func _conferir_determinismo() -> void:
	var j = _partida()
	var campo := _campo(j, 3)
	var minhas := _minhas(j)
	var a: Dictionary = minhas[0]
	var b: Dictionary = minhas[1]
	_plantar(j, a, campo + Vector2i(-1, 0))
	_plantar(j, b, campo + Vector2i(1, 0))
	var destino := campo + Vector2i(0, 1)
	var um: Dictionary = j.plano_do_grupo([int(a.id), int(b.id)], destino)
	var dois: Dictionary = j.plano_do_grupo([int(b.id), int(a.id)], destino)
	_ok(str(um.plano) == str(dois.plano), "a mesma selecao da o mesmo plano duas vezes")
	_ok(str(um.plano) == str(j.plano_do_grupo([int(a.id), int(b.id)], destino).plano),
		"o plano nao muda entre chamadas")
	_ok(um.plano.size() == 2, "as duas pecas entraram no plano")


func _conferir_ja_no_destino() -> void:
	var j = _partida()
	var campo := _campo(j, 3)
	var minhas := _minhas(j)
	var a: Dictionary = minhas[0]
	var b: Dictionary = minhas[1]
	_plantar(j, a, campo)
	_plantar(j, b, campo + Vector2i(1, 0))
	var conta: Dictionary = j.plano_do_grupo([int(a.id), int(b.id)], campo)
	_ok(conta.parados.size() == 1, "a peca que ja esta no destino fica parada")
	_ok(int(conta.parados[0]["unidade"]) == int(a.id), "a parada e a peca que ja estava la")
	_ok(conta.plano.size() == 1, "a peca parada nao entra no plano")
	_ok(int(conta.plano[0]["unidade"]) == int(b.id), "a outra peca herda o destino")
	_ok(conta.plano[0]["destino"] == campo, "a vaga livre do destino fica com a segunda peca")


# ------------------------------------------------------------------ vagas

func _conferir_vagas() -> void:
	var j = _partida()
	var campo := _campo(j, 3)
	var minhas := _minhas(j)
	var a: Dictionary = minhas[0]
	var b: Dictionary = minhas[1]
	var destino := campo
	_plantar(j, a, campo + Vector2i(-2, 0))
	_plantar(j, b, campo + Vector2i(2, 0))
	# Destino livre: a primeira peca do plano fica com a casa clicada e a segunda recebe vaga
	# vizinha. As duas vagas tem de ser diferentes, porque o jogo nao empilha.
	var ocupante := j.unidade_no_tile(destino)
	_ok(ocupante.is_empty(), "a casa do destino comeca livre")
	var conta: Dictionary = j.plano_do_grupo([int(a.id), int(b.id)], destino)
	_ok(conta.plano.size() == 2, "as duas pecas recebem vaga")
	var d1: Vector2i = conta.plano[0]["destino"]
	var d2: Vector2i = conta.plano[1]["destino"]
	_ok(d1 == destino, "a primeira peca fica com a casa clicada")
	_ok(d2 != destino, "a segunda peca nao repete a casa clicada")
	_ok(d1 != d2, "duas pecas do grupo nao recebem a mesma casa")
	_ok(j._distancia_hex(destino, d2) <= JOGO.RAIO_DO_GRUPO, "a segunda vaga fica dentro do raio do grupo")
	_ok(bool(conta.recusados.is_empty()), "com campo limpo nao ha recusa")
	_ok(j.passavel_pela_unidade(b, d2), "a vaga da segunda peca e casa que ela atravessa")
	_ok(j.unidade_no_tile(d2).is_empty(), "a vaga da segunda peca estava livre")
	# A vaga respeita a familia da peca: uma civil e uma de combate dividem casa, duas da mesma
	# familia nao, e quem escolhe isso e o mesmo cabe_na_casa que a ordem usa.
	var civil := {}
	var combate := {}
	for bruta in minhas:
		if j.unidade_e_de_combate(String(bruta.tipo)):
			if combate.is_empty():
				combate = bruta
		elif civil.is_empty():
			civil = bruta
	_ok(not civil.is_empty(), "a partida comeca com peca civil")
	_ok(not combate.is_empty(), "a partida comeca com peca de combate")
	if not civil.is_empty() and not combate.is_empty():
		_plantar(j, civil, campo + Vector2i(-1, 0))
		_plantar(j, combate, campo + Vector2i(1, 0))
		var par := j.plano_do_grupo([int(civil.id), int(combate.id)], destino)
		_ok(par.plano.size() == 2, "civil e combate entram no mesmo plano")
		var vagas: Array = [par.plano[0]["destino"], par.plano[1]["destino"]]
		_ok(vagas[0] != vagas[1], "mesmo civil com combate, as vagas sao distintas")
	# Destino na agua para peca de terra: o plano tem de achar terra perto, nunca a agua.
	var agua := Vector2i(-999, -999)
	for y in range(1, int(j.mapa.altura) - 1):
		for x in range(1, int(j.mapa.largura) - 1):
			if String(j.mapa.tipo(Vector2i(x, y))) == "água":
				agua = Vector2i(x, y)
				break
		if agua != Vector2i(-999, -999):
			break
	_ok(agua != Vector2i(-999, -999), "o mapa tem agua para a prova da vaga")
	var conta_agua: Dictionary = j.plano_do_grupo([int(a.id)], agua)
	var sem_agua := true
	for item in conta_agua.plano:
		if String(j.mapa.tipo(item["destino"])) == "água":
			sem_agua = false
	_ok(sem_agua, "peca de terra nao recebe vaga na agua")


# ------------------------------------------------------------------ ordem de verdade

func _conferir_ordem_de_verdade() -> void:
	var j = _partida()
	var campo := _campo(j, 3)
	var minhas := _minhas(j)
	var a: Dictionary = minhas[0]
	var b: Dictionary = minhas[1]
	_plantar(j, a, campo + Vector2i(-2, 0))
	_plantar(j, b, campo + Vector2i(2, 0))
	var destino := campo
	var ordem: Dictionary = j.mover_em_grupo([int(a.id), int(b.id)], destino)
	_ok(bool(ordem.ok), "a ordem de grupo vale")
	_ok(ordem.feitos.size() == 2, "as duas pecas receberam a ordem")
	_ok(int(ordem.feitos[0]) == mini(int(a.id), int(b.id)), "a ordem sai na ordem do plano")
	_ok(ordem.recusados.is_empty(), "ordem em campo limpo nao tem recusa")
	var casa_a: Vector2i = a.tile
	var casa_b: Vector2i = b.tile
	_ok(casa_a != casa_b, "as duas pecas nao terminam na mesma casa")
	var uma_chegou := casa_a == destino or casa_b == destino
	_ok(uma_chegou, "uma das pecas fica com a casa clicada")
	_ok(not j.rota_da_unidade(int(a.id)).is_empty() or casa_a == destino,
		"a peca com rota longa guarda o que falta andar")
	var antes := str([int(a.movimentos), int(b.movimentos)])
	var de_novo: Dictionary = j.mover_em_grupo([int(a.id), int(b.id)], destino)
	_ok(bool(de_novo.ok) or not de_novo.recusados.is_empty(),
		"repetir a ordem responde alguma coisa, nao fica muda")
	_ok(antes != str([int(a.movimentos), int(b.movimentos)]) or de_novo.plano.is_empty()
		or de_novo.parados.size() > 0,
		"repetir a ordem nao move de graca")


func _conferir_nao_empilha() -> void:
	var j = _partida()
	var campo := _campo(j, 3)
	var minhas := _minhas(j)
	var a: Dictionary = minhas[0]
	var b: Dictionary = minhas[1]
	_plantar(j, a, campo + Vector2i(-2, 0))
	_plantar(j, b, campo + Vector2i(2, 0))
	var plano: Dictionary = j.plano_do_grupo([int(a.id), int(b.id)], campo)
	var casas: Array = []
	for item in plano.plano:
		casas.append(item["destino"])
	_ok(casas.size() == 2, "o plano tem duas casas")
	_ok(casas[0] != casas[1], "o plano nunca promete a mesma casa duas vezes")
	# O rival nao entra na conta: a ordem do jogador nao move peca de outro dono.
	var rivais := _rival(j)
	var casa_rival: Vector2i = rivais[0].tile
	var ordem: Dictionary = j.mover_em_grupo([int(rivais[0].id), int(a.id)], campo)
	_ok(ordem.recusados.size() == 1, "a peca do rival entra na lista de recusadas")
	_ok(int(ordem.recusados[0]["unidade"]) == int(rivais[0].id), "a recusada e a peca do rival")
	_ok(rivais[0].tile == casa_rival, "a peca do rival nao sai do lugar")
	_ok(ordem.feitos.size() == 1, "so a peca do jogador recebe ordem")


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
		print("GRUPO OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false
