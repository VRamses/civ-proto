extends SceneTree
# Prova das ações por unidade e das ordens de postura (P8 de 05/12/2026).
# Roda sem tela: Godot --headless --path . --script tools/teste_acoes.gd --quit
#
# O que o dono pediu, palavra por palavra: "Anteriormente eu pedi para você implementar ações
# únicas por unidades, mas isso não foi feito. Segue um exemplo de como é no civ v".
#
# A prova tem dois lados. O primeiro é a tabela de `scripts/sim/acoes.gd`: cada tipo recebe
# exatamente a fileira que o cartão desenha, e a fileira antiga (Atacar, Fundar, Parar) é
# reconstruída aqui para servir de contraprova: ela não tinha Fortificar, Explorar, Dormir nem
# Desbandar em unidade nenhuma, então a prova não passa com o código de ontem.
# O segundo lado é a simulação: fortificar vale 1,5x na conta do combate e cai ao sair da casa,
# dormir acorda com inimigo a duas casas, explorar revela o escuro, desbandar tira a peça do
# mapa e nenhuma dessas ordens aceita unidade de outro jogador.

const JOGO := preload("res://scripts/sim/jogo.gd")
const ACOES := preload("res://scripts/sim/acoes.gd")
const HUD := preload("res://scripts/hud.gd")
const ARQUIVO_UNIDADES := "res://data/sim/unidades.json"
const SEMENTE := 20261206

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 219

var falhas := 0
var provas := 0


func _initialize() -> void:
	print("== teste das acoes por unidade ==")
	# O cartão do trabalhador é montado num HUD de verdade, e HUD só entra na árvore depois do
	# primeiro quadro: a suíte inteira roda no adiado por causa disso.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_tabela()
	_conferir_motivos()
	_conferir_contraprova_da_fileira_antiga()
	_conferir_catalogo_real()
	_conferir_fortificar()
	_conferir_fortificar_no_combate()
	_conferir_dormir()
	_conferir_despertar_no_turno()
	_conferir_explorar()
	_conferir_desbandar()
	_conferir_dono_errado()
	await _conferir_cartao_do_trabalhador()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DAS ACOES: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DAS ACOES FALHOU")
		quit(1)
	else:
		print("TESTE DAS ACOES OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _contexto(tipo: String, classe: String, forca: int, extra := {}) -> Dictionary:
	# Contexto completo e neutro: tudo o que a tabela lê está aqui, e cada caso muda só o campo
	# que a prova está julgando.
	var c := {
		"tipo": tipo, "classe": classe, "forca": forca, "movimentos": 2,
		"pode_atacar": true, "motivo_do_ataque": "",
		"pode_fundar": true, "motivo_do_fundar": "",
		"pode_melhorar": false, "motivo_da_melhoria": "",
		"tem_rota": false, "fortificado": false, "dormindo": false, "tem_escuro": true,
	}
	for chave in extra.keys():
		c[chave] = extra[chave]
	return c


func _ids(contexto: Dictionary) -> Array:
	return ACOES.ids_da_unidade(contexto)


func _item(contexto: Dictionary, id: String) -> Dictionary:
	for acao in ACOES.da_unidade(contexto):
		if String(acao.get("id", "")) == id:
			return acao
	return {}


func _mesma_lista(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if String(a[i]) != String(b[i]):
			return false
	return true


func _conferir_tabela() -> void:
	# A fileira de cada tipo, na ordem em que o cartão desenha. Tem_rota fica falso: a rota é
	# estado do momento e ganha uma prova própria, aqui interessa a lista da classe.
	_ok(_mesma_lista(_ids(_contexto("colono", "civil", 0)),
		["fundar", "dormir", "desbandar"]),
		"colono tem Fundar, Dormir e Desbandar, nessa ordem")
	_ok(_mesma_lista(_ids(_contexto("trabalhador", "civil", 0)),
		["melhorar", "dormir", "desbandar"]),
		"trabalhador tem Construir, Dormir e Desbandar, nessa ordem")
	_ok(_mesma_lista(_ids(_contexto("batedor", "militar", 4)),
		["atacar", "explorar", "fortificar", "promover", "dormir", "desbandar"]),
		"batedor tem Atacar, Explorar, Fortificar, Promover, Dormir e Desbandar, nessa ordem")
	_ok(_mesma_lista(_ids(_contexto("guerreiro", "militar", 8)),
		["atacar", "fortificar", "promover", "dormir", "desbandar"]),
		"guerreiro tem Atacar, Fortificar, Promover, Dormir e Desbandar")
	_ok(_mesma_lista(_ids(_contexto("arqueiro", "militar", 6)),
		_ids(_contexto("guerreiro", "militar", 8))),
		"arqueiro e guerreiro têm a mesma fileira")
	_ok(_mesma_lista(_ids(_contexto("trirreme", "naval", 0)),
		["explorar", "dormir", "desbandar"]),
		"navio sem força não ataca e explora")
	_ok(_mesma_lista(_ids(_contexto("galera", "naval", 12)),
		["atacar", "explorar", "promover", "dormir", "desbandar"]),
		"navio com força ataca, explora, promove, dorme e desbanda")
	_ok(_ids(_contexto("guerreiro", "militar", 8, {"tem_rota": true})).has("parar"),
		"unidade com rota ganha Parar")
	_ok(not _ids(_contexto("guerreiro", "militar", 8)).has("parar"),
		"unidade parada não ganha Parar")
	# Rótulo e tecla: todo item tem os dois, a tecla é única na fileira da unidade e o rótulo
	# termina nela. Duas ações com a mesma tecla no mesmo cartão seria duas ordens num clique.
	for tipo in ["colono", "trabalhador", "batedor", "guerreiro", "trirreme"]:
		var classe := "civil"
		var forca := 0
		if tipo == "batedor":
			classe = "militar"
			forca = 4
		elif tipo == "guerreiro":
			classe = "militar"
			forca = 8
		elif tipo == "trirreme":
			classe = "naval"
		var vistas := {}
		for acao in ACOES.da_unidade(_contexto(tipo, classe, forca)):
			var tecla := String(acao.get("tecla", ""))
			var rotulo := String(acao.get("rotulo", ""))
			_ok(tecla != "" and rotulo.ends_with(tecla),
				"rotulo de %s termina na tecla %s" % [String(acao.get("id", "")), tecla])
			vistas[tecla] = int(vistas.get(tecla, 0)) + 1
		for tecla in vistas.keys():
			_ok(int(vistas[tecla]) == 1,
				"tecla %s aparece em um botão só no cartão do %s" % [tecla, tipo])


func _conferir_motivos() -> void:
	# Ação que a classe tem e o momento recusa continua na fileira, apagada e com o motivo: é
	# o que ensina a regra. Ação que a classe não tem não nasce.
	var fortificado := _contexto("guerreiro", "militar", 8, {"fortificado": true})
	_ok(not bool(_item(fortificado, "fortificar").get("disponivel", true)),
		"guerreiro já fortificado tem Fortificar apagado")
	_ok(String(_item(fortificado, "fortificar").get("motivo", "")) == "Já fortificado aqui",
		"motivo do Fortificar apagado é o estado da casa")
	var dormindo := _contexto("guerreiro", "militar", 8, {"dormindo": true})
	_ok(not bool(_item(dormindo, "dormir").get("disponivel", true)),
		"unidade dormindo tem Dormir apagado")
	var sem_mov := _contexto("batedor", "militar", 4, {"movimentos": 0})
	_ok(String(_item(sem_mov, "explorar").get("motivo", "")) == "Sem movimento neste turno",
		"explorar sem movimento escreve o motivo")
	var sem_escuro := _contexto("batedor", "militar", 4, {"tem_escuro": false})
	_ok(String(_item(sem_escuro, "explorar").get("motivo", "")) == "Nada a revelar por perto",
		"explorar sem escuro por perto escreve o motivo")
	var sem_alvo := _contexto("guerreiro", "militar", 8,
		{"pode_atacar": false, "motivo_do_ataque": "Sem alvo ao alcance"})
	_ok(not bool(_item(sem_alvo, "atacar").get("disponivel", true))
		and String(_item(sem_alvo, "atacar").get("motivo", "")) == "Sem alvo ao alcance",
		"Atacar apagado carrega o motivo da simulação")
	var cidade_aqui := _contexto("colono", "civil", 0,
		{"pode_fundar": false, "motivo_do_fundar": "Já existe cidade aqui"})
	_ok(not bool(_item(cidade_aqui, "fundar").get("disponivel", true))
		and String(_item(cidade_aqui, "fundar").get("motivo", "")) == "Já existe cidade aqui",
		"Fundar sobre cidade existente fica apagado com motivo")
	_ok(bool(_item(_contexto("trabalhador", "civil", 0), "desbandar").get("disponivel", false)),
		"Desbandar nasce aceso para qualquer unidade")
	# O Construir do trabalhador segue a mesma doutrina do Fundar do colono: o botão é da classe
	# e existe sempre, aceso quando a casa aceita a obra e apagado com o motivo quando não.
	var com_obra := _contexto("trabalhador", "civil", 0,
		{"pode_melhorar": true, "motivo_da_melhoria": ""})
	_ok(bool(_item(com_obra, "melhorar").get("disponivel", false)),
		"trabalhador com melhoria possível tem Construir aceso")
	var sem_obra := _contexto("trabalhador", "civil", 0,
		{"pode_melhorar": false, "motivo_da_melhoria": "Exige a tecnologia agricultura"})
	_ok(not bool(_item(sem_obra, "melhorar").get("disponivel", true))
		and String(_item(sem_obra, "melhorar").get("motivo", "")) == "Exige a tecnologia agricultura",
		"Construir sem melhoria possível fica apagado com o motivo da regra")
	_ok(_mesma_lista(_ids(sem_obra), ["melhorar", "dormir", "desbandar"]),
		"o botão apagado continua na fileira: só o motivo muda")
	# Promover segue a mesma doutrina, com uma diferença: quem ainda não lutou não é erro, é
	# unidade nova. O botão existe apagado e a ajuda diz quanto falta de experiência.
	var com_promocao := _contexto("guerreiro", "militar", 8,
		{"pode_promover": true, "motivo_da_promocao": ""})
	_ok(bool(_item(com_promocao, "promover").get("disponivel", false)),
		"guerreiro com promoção livre tem Promover aceso")
	var sem_promocao := _contexto("guerreiro", "militar", 8,
		{"pode_promover": false, "motivo_da_promocao": "Exige 15 de experiência"})
	_ok(not bool(_item(sem_promocao, "promover").get("disponivel", true))
		and String(_item(sem_promocao, "promover").get("motivo", "")) == "Exige 15 de experiência",
		"Promover apagado escreve o quanto falta de experiência")
	_ok(not _ids(_contexto("trirreme", "naval", 0)).has("promover"),
		"navio sem força não ganha Promover: não luta, não promove")


func _fileira_antiga(contexto: Dictionary) -> Array:
	# Como o cartão era antes desta entrega (hud.gd de 04/12/2026): três botões fixos, Atacar
	# para quem tem força, Fundar para o colono e Parar para quem tem rota. Nada mais existia.
	var lista := []
	if int(contexto.get("forca", 0)) > 0:
		lista.append("atacar")
	if String(contexto.get("tipo", "")) == "colono":
		lista.append("fundar")
	if bool(contexto.get("tem_rota", false)):
		lista.append("parar")
	return lista


func _conferir_contraprova_da_fileira_antiga() -> void:
	# Contraprova: a fileira de ontem não tinha nenhuma das quatro ações novas em unidade
	# nenhuma. Sem esta conferência, uma prova que só dissesse "tem Fortificar" passaria com o
	# código antigo por acidente de nome.
	var casos := [
		_contexto("guerreiro", "militar", 8),
		_contexto("batedor", "militar", 4),
		_contexto("colono", "civil", 0),
		_contexto("galera", "naval", 12),
	]
	for contexto in casos:
		var antiga := _fileira_antiga(contexto)
		var nova := _ids(contexto)
		for id in ["fortificar", "explorar", "dormir", "desbandar"]:
			if nova.has(id):
				_ok(not antiga.has(id),
					"a fileira antiga não tinha %s para %s" % [id, String(contexto["tipo"])])
		_ok(nova.size() > antiga.size(),
			"a fileira de %s cresceu em relação à antiga" % String(contexto["tipo"]))
	_ok(not _fileira_antiga(_contexto("guerreiro", "militar", 8)).has("fortificar"),
		"contraprova direta: guerreiro não tinha Fortificar antes desta entrega")


func _conferir_catalogo_real() -> void:
	# A tabela também é julgada contra o catálogo de verdade: nenhum tipo do arquivo fica sem
	# fileira, todo mundo dorme e desbanda, civil não ataca e quem tem força ataca.
	var texto := FileAccess.get_file_as_string(ARQUIVO_UNIDADES)
	var dados = JSON.parse_string(texto)
	_ok(dados is Array, "catálogo de unidades abriu")
	if not (dados is Array):
		return
	var unidades: Array = dados
	var total := 0
	var civis := 0
	var com_forca := 0
	for ficha in unidades:
		if not (ficha is Dictionary):
			continue
		total += 1
		var tipo := String(ficha.get("id", ""))
		var classe := String(ficha.get("classe", ""))
		var forca := int(ficha.get("forca", 0))
		var lista := _ids(_contexto(tipo, classe, forca))
		_ok(not lista.is_empty(), "tipo %s tem fileira" % tipo)
		_ok(lista.has("dormir") and lista.has("desbandar"),
			"tipo %s dorme e desbanda" % tipo)
		if classe == "civil":
			civis += 1
			_ok(not lista.has("atacar") and not lista.has("fortificar"),
				"tipo civil %s não ataca nem fortifica" % tipo)
		if tipo == "trabalhador":
			_ok(lista.has("melhorar"), "trabalhador do catálogo tem Construir")
		if forca > 0 and classe == "militar":
			com_forca += 1
			_ok(lista.has("atacar") and lista.has("fortificar"),
				"tipo militar %s com força ataca e fortifica" % tipo)
	_ok(total >= 18, "catálogo tem pelo menos 18 tipos (achei %d)" % total)
	_ok(civis >= 2, "catálogo tem pelo menos 2 tipos civis (achei %d)" % civis)
	_ok(com_forca >= 8, "catálogo tem pelo menos 8 militares com força (achei %d)" % com_forca)


func _novo() -> Object:
	var j = JOGO.new()
	j.iniciar(SEMENTE, 30, 22, {"oponentes": 2})
	return j


func _livres(j: Object) -> Array:
	var saida := []
	for y in range(j.mapa.altura):
		for x in range(j.mapa.largura):
			var p := Vector2i(x, y)
			if not j.mapa.passavel(p):
				continue
			if not j.unidade_no_tile(p).is_empty():
				continue
			if not j.cidade_no_tile(p).is_empty():
				continue
			saida.append(p)
	return saida


func _vizinho_livre(j: Object, casa: Vector2i) -> Vector2i:
	for bruta in j.mapa.vizinhos(casa):
		var p: Vector2i = bruta
		if not j.mapa.passavel(p):
			continue
		if not j.unidade_no_tile(p).is_empty():
			continue
		if not j.cidade_no_tile(p).is_empty():
			continue
		return p
	return Vector2i(-1, -1)


func _conferir_fortificar() -> void:
	var j := _novo()
	var livres := _livres(j)
	_ok(livres.size() > 20, "mapa novo tem casas livres para o teste")
	var id := int(j._criar_unidade(0, "guerreiro", livres[0], 2))
	var r: Dictionary = j.executar({"tipo": "fortificar", "unidade": id, "jogador": 0})
	_ok(bool(r.get("ok", false)), "fortificar aceito para guerreiro do jogador")
	var u: Dictionary = j.unidade_por_id(id)
	_ok(bool(u.get("fortificado", false)), "guerreiro ficou fortificado")
	_ok(int(u.get("movimentos", -1)) == 0, "fortificar gastou o movimento do turno")
	var base := int(u.get("forca", 0))
	_ok(int(j._forca_de_defesa(u)) == base + int(floor(float(base) * 0.5)),
		"defesa fortificada vale 1,5x a força (%d de %d)" % [int(j._forca_de_defesa(u)), base])
	# Sair da casa larga a postura: a defesa maior é daquela casa, não da unidade.
	u.movimentos = 2
	var passo := _vizinho_livre(j, u.tile)
	var m: Dictionary = j.executar({"tipo": "mover", "unidade": id, "destino": passo})
	_ok(bool(m.get("ok", false)), "guerreiro fortificado andou uma casa")
	_ok(not bool(j.unidade_por_id(id).get("fortificado", true)),
		"mover larga a fortificação")
	# Civil não fortifica: a recusa é da simulação, não da tela.
	var colono := int(j._criar_unidade(0, "colono", livres[1], 2))
	var rc: Dictionary = j.executar({"tipo": "fortificar", "unidade": colono, "jogador": 0})
	_ok(not bool(rc.get("ok", true)), "colono não fortifica")
	_ok(String(rc.get("motivo", "")) == "unidade civil nao fortifica",
		"motivo da recusa civil é explícito")


func _conferir_fortificar_no_combate() -> void:
	# A conta do combate é a dona da prova: a previsão de dano do atacante cai quando o
	# defensor está fortificado, e a retaliação dele sobe.
	var j := _novo()
	var livres := _livres(j)
	var casa_a: Vector2i = livres[0]
	var casa_b := _vizinho_livre(j, casa_a)
	_ok(casa_b.x >= 0, "achei duas casas vizinhas livres")
	var atacante := int(j._criar_unidade(0, "guerreiro", casa_a, 2))
	var defensor := int(j._criar_unidade(1, "guerreiro", casa_b, 2))
	var ua: Dictionary = j.unidade_por_id(atacante)
	var d: Dictionary = j.unidade_por_id(defensor)
	var sem: Dictionary = j._resolver_ataque(ua, casa_b, false)
	d.fortificado = true
	var com: Dictionary = j._resolver_ataque(ua, casa_b, false)
	_ok(int(com.get("dano_no_alvo", 0)) < int(sem.get("dano_no_alvo", 0)),
		"previsão de dano cai contra defensor fortificado (%d para %d)" % [
			int(sem.get("dano_no_alvo", 0)), int(com.get("dano_no_alvo", 0))])
	_ok(int(com.get("dano_no_atacante", 0)) > int(sem.get("dano_no_atacante", 0)),
		"retaliação do defensor fortificado sobe (%d para %d)" % [
			int(sem.get("dano_no_atacante", 0)), int(com.get("dano_no_atacante", 0))])
	# Contraprova: a previsão não muda se o defensor não está fortificado.
	d.fortificado = false
	var de_novo: Dictionary = j._resolver_ataque(ua, casa_b, false)
	_ok(int(de_novo.get("dano_no_alvo", 0)) == int(sem.get("dano_no_alvo", 0)),
		"sem fortificação a previsão volta ao valor de antes")


func _conferir_dormir() -> void:
	var j := _novo()
	var livres := _livres(j)
	var id := int(j._criar_unidade(0, "guerreiro", livres[0], 2))
	var r: Dictionary = j.executar({"tipo": "dormir", "unidade": id, "jogador": 0})
	_ok(bool(r.get("ok", false)), "dormir aceito")
	var u: Dictionary = j.unidade_por_id(id)
	_ok(bool(u.get("dormindo", false)), "unidade ficou dormindo")
	_ok(int(u.get("movimentos", -1)) == 2, "dormir não gasta movimento")
	# Sem inimigo por perto, a sentinela continua dormindo na virada do turno.
	j._posturas_do_turno()
	_ok(bool(j.unidade_por_id(id).get("dormindo", false)),
		"sem inimigo a duas casas a unidade continua dormindo")
	# Inimigo a duas casas acorda a sentinela.
	var perto := _casa_a_distancia(j, j.unidade_por_id(id).tile, 2)
	_ok(perto.x >= 0, "achei casa livre a duas casas de distância")
	j._criar_unidade(1, "guerreiro", perto, 2)
	j._posturas_do_turno()
	_ok(not bool(j.unidade_por_id(id).get("dormindo", true)),
		"inimigo a duas casas acorda a unidade que dormia")
	# Despertar é ordem explícita e não gasta movimento.
	j.executar({"tipo": "dormir", "unidade": id, "jogador": 0})
	var rd: Dictionary = j.executar({"tipo": "despertar", "unidade": id, "jogador": 0})
	_ok(bool(rd.get("ok", false))
		and not bool(j.unidade_por_id(id).get("dormindo", true)),
		"despertar tira a unidade do sono")


func _casa_a_distancia(j: Object, casa: Vector2i, passos: int) -> Vector2i:
	# Casa passável e livre a exatamente `passos` de hexágono da origem, varrendo o mapa.
	for y in range(j.mapa.altura):
		for x in range(j.mapa.largura):
			var p := Vector2i(x, y)
			if int(j._distancia_hex(casa, p)) != passos:
				continue
			if not j.mapa.passavel(p):
				continue
			if not j.unidade_no_tile(p).is_empty():
				continue
			if not j.cidade_no_tile(p).is_empty():
				continue
			return p
	return Vector2i(-1, -1)


func _conferir_despertar_no_turno() -> void:
	# A virada do turno passa pelas posturas: quem está explorando e sem rota recebe rota nova
	# e anda no mesmo turno em que o movimento volta.
	var j := _novo()
	var livres := _livres(j)
	var id := int(j._criar_unidade(0, "batedor", livres[0], 2))
	var u: Dictionary = j.unidade_por_id(id)
	u.explorando = true
	u.rota = []
	u.movimentos = 0
	var antes := int(j.explorado_do_jogador.size())
	j.avancar_turno()
	var depois := int(j.explorado_do_jogador.size())
	_ok(depois > antes, "a virada do turno fez o batedor explorar (%d para %d)" % [antes, depois])


func _conferir_explorar() -> void:
	var j := _novo()
	var livres := _livres(j)
	var batedor := int(j._criar_unidade(0, "batedor", livres[0], 2))
	var casa_inicial: Vector2i = j.unidade_por_id(batedor).tile
	var r: Dictionary = j.executar({"tipo": "explorar", "unidade": batedor, "jogador": 0})
	_ok(bool(r.get("ok", false)), "explorar aceito para batedor")
	_ok(bool(j.unidade_por_id(batedor).get("explorando", false)),
		"batedor ficou marcado como explorando")
	# A ordem anda no mesmo turno: a peça sai da casa em que estava. A visão só é refeita na
	# virada do turno, e é lá que a prova do escuro revelado acontece (a de baixo).
	var casa_depois: Vector2i = j.unidade_por_id(batedor).tile
	_ok(casa_depois != casa_inicial, "explorar andou no mesmo turno: %s -> %s" % [
		str(casa_inicial), str(casa_depois)])
	# Contraprova: guerreiro não explora, mesmo com o mesmo mapa e o mesmo jogador.
	var g := int(j._criar_unidade(0, "guerreiro", livres[1], 2))
	var rg: Dictionary = j.executar({"tipo": "explorar", "unidade": g, "jogador": 0})
	_ok(not bool(rg.get("ok", true)), "guerreiro não recebe explorar")
	# E batedor sem movimento também não: a recusa nomeia o movimento.
	var b2 := int(j._criar_unidade(0, "batedor", livres[2], 0))
	var rb: Dictionary = j.executar({"tipo": "explorar", "unidade": b2, "jogador": 0})
	_ok(not bool(rb.get("ok", true))
		and String(rb.get("motivo", "")) == "sem movimento",
		"explorar sem movimento é recusado com motivo")
	# Andar à mão cancela a exploração: a ordem do jogador manda.
	j.unidade_por_id(batedor).movimentos = 2
	var passo := _vizinho_livre(j, j.unidade_por_id(batedor).tile)
	j.executar({"tipo": "mover", "unidade": batedor, "destino": passo})
	_ok(not bool(j.unidade_por_id(batedor).get("explorando", true)),
		"mover à mão cancela o explorar")


func _conferir_desbandar() -> void:
	var j := _novo()
	var livres := _livres(j)
	var id := int(j._criar_unidade(0, "guerreiro", livres[0], 2))
	var antes := int(j.unidades.size())
	var r: Dictionary = j.executar({"tipo": "desbandar", "unidade": id, "jogador": 0})
	_ok(bool(r.get("ok", false)), "desbandar aceito para unidade do jogador")
	_ok(int(j.unidades.size()) == antes - 1, "desbandar tirou a unidade da lista")
	_ok(j.unidade_por_id(id).is_empty(), "desbandar apagou o id da unidade")
	var rf: Dictionary = j.executar({"tipo": "desbandar", "unidade": id, "jogador": 0})
	_ok(not bool(rf.get("ok", true)), "desbandar duas vezes é recusado")
	_ok(String(rf.get("motivo", "")) == "unidade inexistente",
		"motivo do desbandar repetido é explícito")


func _conferir_dono_errado() -> void:
	# Nenhuma ordem de postura aceita unidade de outro jogador: quem manda é o dono da peça.
	var j := _novo()
	var livres := _livres(j)
	var alheia := int(j._criar_unidade(1, "guerreiro", livres[0], 2))
	for id in ["fortificar", "dormir", "despertar", "explorar", "desbandar"]:
		var r: Dictionary = j.executar({"tipo": id, "unidade": alheia, "jogador": 0})
		_ok(not bool(r.get("ok", true)), "%s recusa unidade de outro jogador" % id)
		_ok(String(r.get("motivo", "")) == "unidade de outro jogador",
			"%s nomeia o dono errado" % id)


func _conferir_cartao_do_trabalhador() -> void:
	# O botão do jogador é o do cartão, não o item da tabela: monta o HUD de verdade, entrega o
	# retrato do trabalhador e mede o que ele recebe. Sem "acoes" no retrato, o cartão reconstrói
	# a fileira com os campos que vieram, que é o mesmo caminho de `_dados_da_unidade`.
	var hud = HUD.new()
	get_root().add_child(hud)
	hud.montar()
	await process_frame
	var dados := {
		"id": 7, "tipo": "trabalhador", "classe": "civil", "nome": "Trabalhador",
		"vida": 60, "forca": 0, "movimentos": 2, "movimentos_max": 2,
		"tem_rota": false, "fortificado": false, "dormindo": false, "tem_escuro": false,
		"pode_fundar": false, "motivo_do_fundar": "",
		"pode_atacar": false, "motivo_do_ataque": "",
		"pode_melhorar": true, "motivo_da_melhoria": "",
		"melhoria_sugerida": {"id": "fazenda", "nome": "Fazenda", "turnos": 4},
	}
	hud.mostrar_unidade(dados)
	_ok(hud._btn_melhorar != null, "o cartão do trabalhador tem o botão Construir")
	_ok(hud._btn_melhorar.visible, "o botão Construir entra na fileira do trabalhador")
	_ok(not hud._btn_melhorar.disabled, "com melhoria possível o Construir nasce aceso")
	_ok(String(hud._btn_melhorar.text) == "Construir Fazenda  M",
		"o rótulo do Construir diz o que vai ser erguido, como no Civ V: %s"
			% String(hud._btn_melhorar.text))
	_ok(String(hud._btn_melhorar.text).ends_with("M"),
		"e continua terminando na tecla M, como todos os rótulos da fileira")
	var retangulo: Rect2 = hud._btn_melhorar.get_rect()
	_ok(retangulo.size.x > hud.UNIDADE_LARGURA_DA_GRADE + 1.0,
		"o botão pede duas colunas da grade para caber o nome da obra: %.0f px" % retangulo.size.x)
	_ok(retangulo.end.x <= hud._cartao_unidade.size.x - float(8.0)
			and retangulo.size.x <= hud._cartao_unidade.size.x - 2.0 * float(8.0),
		"e as duas colunas cabem dentro do cartão: termina em %.0f de %.0f" % [
			retangulo.end.x, hud._cartao_unidade.size.x])
	_ok(hud.melhoria_do_cartao() == "fazenda",
		"o cartão entrega o id da melhoria para a cena montar a obra")
	_ok(String(hud._lbl_unid_ajuda.text) == "Fazenda: 4 turnos de obra",
		"com o botão aceso a ajuda diz o que a obra vai ser e quanto custa")
	# A casa que não aceita melhoria não esconde o botão: ele fica apagado e o motivo vai para a
	# linha de ajuda. É o caso que o jogador encontra na maior parte do mapa no começo.
	dados["pode_melhorar"] = false
	dados["motivo_da_melhoria"] = "Exige a tecnologia agricultura"
	dados["melhoria_sugerida"] = {}
	hud.mostrar_unidade(dados)
	_ok(hud._btn_melhorar.visible and hud._btn_melhorar.disabled,
		"sem melhoria possível o Construir fica apagado, e não some")
	_ok(String(hud._lbl_unid_ajuda.text) == "Exige a tecnologia agricultura",
		"a linha de ajuda escreve o motivo do Construir apagado")
	_ok(String(hud._btn_melhorar.text) == String(ACOES.ROTULOS[ACOES.MELHORAR]),
		"sem obra possível o rótulo volta ao genérico da tabela: Construir")
	_ok(is_equal_approx(hud._btn_melhorar.size.x, hud.UNIDADE_LARGURA_DA_GRADE),
		"e o botão volta à largura de uma coluna: %.0f px" % hud._btn_melhorar.size.x)
	_ok(hud.melhoria_do_cartao() == "",
		"apagado, o cartão não entrega melhoria nenhuma para a cena")
	# O caminho da cena: um trabalhador de verdade numa partida de verdade, para o veredito do
	# cartão ser montado pelas regras (obra, centro, território, catálogo, tecnologia), e não por
	# um retrato escrito à mão aqui.
	var j := _novo()
	var id := int(j._criar_unidade(0, "trabalhador", _livres(j)[0], 2))
	hud.atualizar(j, j.unidade_por_id(id))
	_ok(hud._btn_melhorar.visible,
		"no caminho da cena o trabalhador também ganha o Construir")
	_ok(hud._btn_melhorar.disabled,
		"sem tecnologia e na casa errada o Construir fica apagado")
	_ok(String(hud._lbl_unid_ajuda.text) != "",
		"o cartão diz por que o Construir está apagado: %s" % String(hud._lbl_unid_ajuda.text))
	hud.queue_free()
