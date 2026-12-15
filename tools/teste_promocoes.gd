extends SceneTree

# Prova da regra de promoções: o catálogo das seis, os XP de cada evento de combate, os dois tetos
# (20 vindo de bárbaro, 40 no total), os níveis, os bloqueios de escolha, a matriz de força com e
# sem contexto, o corte da Cobertura, o movimento e os traços civis escolhidos na produção.
# Números da nota 84, seção 1. Nada de cena, nada de esperar quadro: só a conta.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_promocoes.gd

const PROMOCOES := preload("res://scripts/sim/promocoes.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const ACOES := preload("res://scripts/sim/acoes.gd")
const HUD := preload("res://scripts/hud.gd")
# Partida pequena e semente fixa: o cenario da prova em jogo tem de sair igual toda vez.
const SEMENTE := 20261201
const LARGURA := 24
const ALTURA := 18
const TOTAL_ESPERADO := 84

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste das promocoes ==")
	# O cartão e a placa da promoção só entram na árvore depois do primeiro quadro: a suíte
	# inteira roda no adiado por causa dessa parte de tela.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_catalogo()
	_conferir_xp_por_evento()
	_conferir_tetos()
	_conferir_niveis()
	_conferir_bloqueios()
	_conferir_forca()
	_conferir_dano()
	_conferir_movimento()
	_conferir_civis()
	_conferir_em_jogo()
	await _conferir_cartao_da_promocao()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ catalogo

func _conferir_catalogo() -> void:
	_ok(PROMOCOES.IDS.size() == 6, "sao seis promocoes no catalogo", "achei %d" % PROMOCOES.IDS.size())
	var todas := true
	for id in PROMOCOES.IDS:
		if not PROMOCOES.existe(String(id)) or PROMOCOES.ficha(String(id)).is_empty():
			todas = false
	_ok(todas, "toda id de IDS tem ficha e existe() concorda", "ids=%s" % str(PROMOCOES.IDS))
	var militar: Array[String] = PROMOCOES.da_classe("militar")
	var civil: Array[String] = PROMOCOES.da_classe("civil")
	var naval: Array[String] = PROMOCOES.da_classe("naval")
	_ok(militar.size() == 2 and militar.has("choque") and militar.has("cobertura"), "a classe militar tem Choque e Cobertura", "militar=%s" % str(militar))
	_ok(civil.size() == 2 and civil.has("marcha_forcada") and civil.has("pioneiro"), "a classe civil tem Marcha Forcada e Pioneiro", "civil=%s" % str(civil))
	_ok(naval.size() == 2 and naval.has("navegacao_costeira") and naval.has("abordagem"), "a classe naval tem Navegacao Costeira e Abordagem", "naval=%s" % str(naval))
	_ok(PROMOCOES.custo("choque") == 15 and PROMOCOES.custo("navegacao_costeira") == 15, "as duas primeiras promocoes custam 15 de experiencia", "choque=%d naval=%d" % [PROMOCOES.custo("choque"), PROMOCOES.custo("navegacao_costeira")])
	_ok(PROMOCOES.custo("cobertura") == 40 and PROMOCOES.custo("abordagem") == 40, "as duas segundas promocoes custam 40 de experiencia", "cobertura=%d abordagem=%d" % [PROMOCOES.custo("cobertura"), PROMOCOES.custo("abordagem")])
	_ok(PROMOCOES.custo("marcha_forcada") == 0 and PROMOCOES.custo("pioneiro") == 0, "as duas civis nao custam experiencia porque sao traco de producao", "marcha=%d pioneiro=%d" % [PROMOCOES.custo("marcha_forcada"), PROMOCOES.custo("pioneiro")])
	var chaves_ok := true
	for id in PROMOCOES.IDS:
		var ficha: Dictionary = PROMOCOES.ficha(String(id))
		for chave in ["id", "nome", "classe", "custo", "efeito", "valor"]:
			if not ficha.has(chave):
				chaves_ok = false
		if String(ficha.get("id", "")) != String(id) or PROMOCOES.classe(String(id)) != String(ficha.get("classe", "")):
			chaves_ok = false
	_ok(chaves_ok, "toda ficha traz id, nome, classe, custo, efeito e valor, e o id de dentro bate com a chave", "")
	_ok(PROMOCOES.ficha("nao_existe").is_empty() and PROMOCOES.nome("nao_existe") == "" and PROMOCOES.custo("nao_existe") == 0 and not PROMOCOES.existe("nao_existe"), "id desconhecido nao inventa ficha: vazio, sem nome e custo zero", "")


# ------------------------------------------------------------------ experiencia

func _conferir_xp_por_evento() -> void:
	_ok(PROMOCOES.xp_do_ataque(1) == 4, "atacar e causar dano corpo a corpo vale 4", "alcance 1 deu %d" % PROMOCOES.xp_do_ataque(1))
	_ok(PROMOCOES.xp_do_ataque(2) == 2 and PROMOCOES.xp_do_ataque(3) == 2, "atacar a distancia vale 2 em alcance 2 ou mais", "alcance 2 deu %d e 3 deu %d" % [PROMOCOES.xp_do_ataque(2), PROMOCOES.xp_do_ataque(3)])
	_ok(PROMOCOES.xp_de_ser_atacado() == 2 and PROMOCOES.xp_de_destruir() == 2, "sobreviver ao ataque vale 2 e destruir a unidade atacada vale 2", "ser atacado=%d destruir=%d" % [PROMOCOES.xp_de_ser_atacado(), PROMOCOES.xp_de_destruir()])
	_ok(PROMOCOES.xp_de_acampamento() == 5 and PROMOCOES.xp_de_cidade() == 2, "limpar acampamento vale 5 e atacar cidade vale 2", "acampamento=%d cidade=%d" % [PROMOCOES.xp_de_acampamento(), PROMOCOES.xp_de_cidade()])


func _conferir_tetos() -> void:
	var simples: Dictionary = PROMOCOES.somar_xp(0, 0, 4, false)
	_ok(int(simples.get("xp", -1)) == 4 and int(simples.get("ganho", -1)) == 4, "soma simples leva 0 a 4 e informa o ganho", "xp=%d ganho=%d" % [int(simples.get("xp", -1)), int(simples.get("ganho", -1))])
	var quase: Dictionary = PROMOCOES.somar_xp(18, 18, 4, true)
	_ok(int(quase.get("xp", -1)) == 20 and int(quase.get("xp_barbaro", -1)) == 20 and int(quase.get("ganho", -1)) == 2, "contra barbaro o ganho para no teto de 20, e o resto nao entra", "xp=%d barbaro=%d ganho=%d" % [int(quase.get("xp", -1)), int(quase.get("xp_barbaro", -1)), int(quase.get("ganho", -1))])
	var no_teto: Dictionary = PROMOCOES.somar_xp(20, 20, 4, true)
	_ok(int(no_teto.get("ganho", -1)) == 0 and int(no_teto.get("xp", -1)) == 20, "cheio o teto de barbaro, novo combate contra barbaro nao da nada", "xp=%d ganho=%d" % [int(no_teto.get("xp", -1)), int(no_teto.get("ganho", -1))])
	var normal: Dictionary = PROMOCOES.somar_xp(20, 20, 4, false)
	_ok(int(normal.get("xp", -1)) == 24 and int(normal.get("xp_barbaro", -1)) == 20, "combate que nao e contra barbaro continua rendendo e nao mexe no contador de barbaro", "xp=%d barbaro=%d" % [int(normal.get("xp", -1)), int(normal.get("xp_barbaro", -1))])
	var topo: Dictionary = PROMOCOES.somar_xp(38, 0, 4, false)
	_ok(int(topo.get("xp", -1)) == 40 and int(topo.get("ganho", -1)) == 2, "o teto de 40 corta o ganho pela metade", "xp=%d ganho=%d" % [int(topo.get("xp", -1)), int(topo.get("ganho", -1))])
	var cheio: Dictionary = PROMOCOES.somar_xp(40, 0, 4, false)
	_ok(int(cheio.get("xp", -1)) == 40 and int(cheio.get("ganho", -1)) == 0, "unidade em 40 para de acumular", "xp=%d ganho=%d" % [int(cheio.get("xp", -1)), int(cheio.get("ganho", -1))])
	var zero: Dictionary = PROMOCOES.somar_xp(10, 3, 0, false)
	_ok(int(zero.get("xp", -1)) == 10 and int(zero.get("xp_barbaro", -1)) == 3 and int(zero.get("ganho", -1)) == 0, "ganho zero nao mexe em nada", "xp=%d barbaro=%d" % [int(zero.get("xp", -1)), int(zero.get("xp_barbaro", -1))])


func _conferir_niveis() -> void:
	_ok(PROMOCOES.nivel(0) == 0 and PROMOCOES.nivel(14) == 0, "sem 15 de experiencia a unidade e nivel zero", "nivel 0 deu %d e 14 deu %d" % [PROMOCOES.nivel(0), PROMOCOES.nivel(14)])
	_ok(PROMOCOES.nivel(15) == 1 and PROMOCOES.nivel(39) == 1, "de 15 a 39 a unidade e nivel um", "15 deu %d e 39 deu %d" % [PROMOCOES.nivel(15), PROMOCOES.nivel(39)])
	_ok(PROMOCOES.nivel(40) == 2 and PROMOCOES.nivel(60) == 2, "de 40 para cima a unidade e nivel dois e para ali", "40 deu %d e 60 deu %d" % [PROMOCOES.nivel(40), PROMOCOES.nivel(60)])
	_ok(PROMOCOES.proximo_marco(0) == 15 and PROMOCOES.proximo_marco(14) == 15, "abaixo de 15 o proximo marco e 15", "0 deu %d" % PROMOCOES.proximo_marco(0))
	_ok(PROMOCOES.proximo_marco(15) == 40 and PROMOCOES.proximo_marco(40) == -1, "em 15 o proximo marco e 40 e no teto nao ha marco", "15 deu %d e 40 deu %d" % [PROMOCOES.proximo_marco(15), PROMOCOES.proximo_marco(40)])


# ------------------------------------------------------------------ escolha

func _conferir_bloqueios() -> void:
	_ok(PROMOCOES.pode_escolher("choque", "militar", 15, []), "com 15 de experiencia o Choque pode ser escolhido", "bloqueio=%s" % PROMOCOES.bloqueio("choque", "militar", 15, []))
	_ok(PROMOCOES.bloqueio("choque", "militar", 14, []) == "exige 15 de experiencia", "com 14 o motivo diz que faltam 15 de experiencia", "disse '%s'" % PROMOCOES.bloqueio("choque", "militar", 14, []))
	_ok(PROMOCOES.bloqueio("choque", "militar", 40, ["choque"]) == "ja escolhida", "promocao repetida e recusada com motivo", "disse '%s'" % PROMOCOES.bloqueio("choque", "militar", 40, ["choque"]))
	_ok(PROMOCOES.bloqueio("choque", "naval", 40, []) == "nao e desta classe", "promocao militar nao entra em unidade naval", "disse '%s'" % PROMOCOES.bloqueio("choque", "naval", 40, []))
	_ok(PROMOCOES.bloqueio("inventada", "militar", 40, []) == "promocao desconhecida", "id que nao existe e recusado antes de tudo", "disse '%s'" % PROMOCOES.bloqueio("inventada", "militar", 40, []))
	_ok(PROMOCOES.bloqueio("pioneiro", "civil", 0, []) == "escolhida na producao", "promocao civil nao se compra com experiencia, vem da producao", "disse '%s'" % PROMOCOES.bloqueio("pioneiro", "civil", 40, []))


# ------------------------------------------------------------------ combate

func _conferir_forca() -> void:
	_ok(is_equal_approx(PROMOCOES.forca_efetiva(8, [], {}), 8.0), "sem promocao a forca e a de tabela", "deu %f" % PROMOCOES.forca_efetiva(8, [], {}))
	var aberto := {"atacando": true, "campo_aberto": true}
	_ok(is_equal_approx(PROMOCOES.forca_efetiva(8, ["choque"], aberto), 9.6), "Choque atacando em campo aberto sobe a forca em 20 por cento", "deu %f" % PROMOCOES.forca_efetiva(8, ["choque"], aberto))
	var mato := {"atacando": true, "campo_aberto": false}
	_ok(is_equal_approx(PROMOCOES.forca_efetiva(8, ["choque"], mato), 8.0), "Choque em terreno acidentado nao vale nada", "deu %f" % PROMOCOES.forca_efetiva(8, ["choque"], mato))
	var defendendo := {"atacando": false, "campo_aberto": true}
	_ok(is_equal_approx(PROMOCOES.forca_efetiva(8, ["choque"], defendendo), 8.0), "Choque defendendo nao vale nada", "deu %f" % PROMOCOES.forca_efetiva(8, ["choque"], defendendo))
	_ok(is_equal_approx(PROMOCOES.forca_efetiva(8, ["abordagem"], {"alvo_embarcado": true}), 10.0), "Abordagem contra unidade embarcada sobe 25 por cento", "deu %f" % PROMOCOES.forca_efetiva(8, ["abordagem"], {"alvo_embarcado": true}))
	_ok(is_equal_approx(PROMOCOES.forca_efetiva(8, ["abordagem"], {"cidade_costeira": true}), 10.0), "Abordagem contra cidade costeira sobe 25 por cento", "deu %f" % PROMOCOES.forca_efetiva(8, ["abordagem"], {"cidade_costeira": true}))
	_ok(is_equal_approx(PROMOCOES.forca_efetiva(8, ["abordagem"], {"atacando": true, "campo_aberto": true}), 8.0), "Abordagem em ataque terrestre de campo aberto nao vale nada", "deu %f" % PROMOCOES.forca_efetiva(8, ["abordagem"], {"atacando": true, "campo_aberto": true}))
	var duas := {"atacando": true, "campo_aberto": true, "alvo_embarcado": true}
	_ok(is_equal_approx(PROMOCOES.forca_efetiva(8, ["choque", "abordagem"], duas), 10.0), "com as duas, vale a maior e nao a soma das duas", "deu %f" % PROMOCOES.forca_efetiva(8, ["choque", "abordagem"], duas))


func _conferir_dano() -> void:
	_ok(PROMOCOES.dano_recebido(30, ["cobertura"], true) == 22, "Cobertura corta 25 por cento do dano a distancia (30 vira 22)", "deu %d" % PROMOCOES.dano_recebido(30, ["cobertura"], true))
	_ok(PROMOCOES.dano_recebido(1, ["cobertura"], true) == 1, "o corte da Cobertura nunca zera o dano: piso de 1", "deu %d" % PROMOCOES.dano_recebido(1, ["cobertura"], true))
	_ok(PROMOCOES.dano_recebido(30, [], true) == 30, "sem Cobertura o dano a distancia entra inteiro", "deu %d" % PROMOCOES.dano_recebido(30, [], true))
	_ok(PROMOCOES.dano_recebido(30, ["cobertura"], false) == 30, "Cobertura nao vale contra ataque corpo a corpo", "deu %d" % PROMOCOES.dano_recebido(30, ["cobertura"], false))
	_ok(PROMOCOES.dano_recebido(0, ["cobertura"], true) == 0, "ataque sem dano continua sem dano", "deu %d" % PROMOCOES.dano_recebido(0, ["cobertura"], true))


func _conferir_movimento() -> void:
	_ok(PROMOCOES.movimento_efetivo(2, [], false, false) == 2, "sem promocao o movimento e o de tabela", "deu %d" % PROMOCOES.movimento_efetivo(2, [], false, false))
	_ok(PROMOCOES.movimento_efetivo(2, ["marcha_forcada"], false, false) == 3, "Marcha Forcada soma 1 de movimento em terra", "deu %d" % PROMOCOES.movimento_efetivo(2, ["marcha_forcada"], false, false))
	_ok(PROMOCOES.movimento_efetivo(2, ["navegacao_costeira"], true, false) == 3, "Navegacao Costeira soma 1 de movimento em agua", "deu %d" % PROMOCOES.movimento_efetivo(2, ["navegacao_costeira"], true, false))
	_ok(PROMOCOES.movimento_efetivo(2, ["navegacao_costeira"], false, false) == 2, "Navegacao Costeira nao vale em terra", "deu %d" % PROMOCOES.movimento_efetivo(2, ["navegacao_costeira"], false, false))
	_ok(PROMOCOES.custo_do_terreno(2, ["marcha_forcada"], true) == 1 and PROMOCOES.custo_do_terreno(2, [], true) == 2, "Marcha Forcada zera o custo extra de colina e floresta", "com marcha=%d sem=%d" % [PROMOCOES.custo_do_terreno(2, ["marcha_forcada"], true), PROMOCOES.custo_do_terreno(2, [], true)])


# ------------------------------------------------------------------ civis

func _conferir_civis() -> void:
	_ok(PROMOCOES.traco_da_producao("colono") == "pioneiro", "colono nasce Pioneiro porque o trabalho dele e fundar", "deu '%s'" % PROMOCOES.traco_da_producao("colono"))
	_ok(PROMOCOES.traco_da_producao("trabalhador") == "marcha_forcada", "trabalhador nasce com Marcha Forcada porque o trabalho dele e andar", "deu '%s'" % PROMOCOES.traco_da_producao("trabalhador"))
	_ok(PROMOCOES.traco_da_producao("guerreiro") == "", "unidade militar nao nasce com traco civil", "deu '%s'" % PROMOCOES.traco_da_producao("guerreiro"))
	var bonus: Dictionary = PROMOCOES.bonus_da_cidade_fundada("pioneiro")
	_ok(int(bonus.get("producao", -1)) == 1 and int(bonus.get("cultura", -1)) == 1 and int(bonus.get("turnos", -1)) == 10, "cidade fundada por Pioneiro ganha +1 de producao e +1 de cultura por 10 turnos", "bonus=%s" % str(bonus))
	_ok(PROMOCOES.bonus_da_cidade_fundada("marcha_forcada").is_empty(), "traco que nao e Pioneiro nao da bonus na fundacao", "bonus=%s" % str(PROMOCOES.bonus_da_cidade_fundada("marcha_forcada")))


# ------------------------------------------------------------------ em jogo

# A regra acima é pura; esta parte prova que a partida usa a regra. Mesma semente e mesmo mapa,
# ninguém mexe em arquivo: funda as duas cidades, põe um guerreiro de cada lado em campo aberto
# visível, ataca pelo comando de verdade e lê o que a partida guardou.
func _conferir_em_jogo() -> void:
	var j = JOGO.new()
	var iniciou: bool = j.iniciar(SEMENTE, LARGURA, ALTURA)
	_ok(iniciou, "a partida da prova inicia", "iniciar recusou %dx%d" % [LARGURA, ALTURA])
	if not iniciou:
		return
	var colono: Dictionary = {}
	for bruto in j.unidades:
		var unidade: Dictionary = bruto
		if String(unidade.get("tipo", "")) == "colono" and int(unidade.get("dono", -1)) == 0:
			colono = unidade
			break
	var tracos: Array = colono.get("promocoes", []) if not colono.is_empty() else []
	_ok(tracos.has("pioneiro") and int(colono.get("xp", -1)) == 0, "colono nasce com o traco Pioneiro e sem experiencia", "promocoes=%s xp=%d" % [str(tracos), int(colono.get("xp", -1))])
	var cidade_0 := _fundar(j, 0)
	var cidade_1 := _fundar(j, 1)
	_ok(cidade_0 >= 0 and cidade_1 >= 0, "as duas cidades da prova foram fundadas pelo comando de fundar", "cidade_0=%d cidade_1=%d" % [cidade_0, cidade_1])
	var par := _par_de_casas(j)
	_ok(par.size() == 2, "achei duas casas vizinhas de campo aberto com a segunda visivel para quem ataca", "par=%s" % str(par))
	if par.size() != 2:
		return
	var atacante_id: int = j._criar_unidade(0, "guerreiro", Vector2i(par[0]), 2)
	var defensor_id: int = j._criar_unidade(1, "guerreiro", Vector2i(par[1]), 2)
	var nasce: Dictionary = j.unidade_por_id(atacante_id)
	var sem_promocao: Array = nasce.get("promocoes", [])
	_ok(atacante_id >= 0 and defensor_id >= 0 and sem_promocao.is_empty() and int(nasce.get("xp", -1)) == 0, "guerreiro nasce sem promocao e com zero de experiencia", "id=%d outro=%d promo=%s" % [atacante_id, defensor_id, str(sem_promocao)])
	var ataque: Dictionary = j.executar({"tipo": "atacar", "unidade": atacante_id, "alvo": Vector2i(par[1]), "jogador": 0})
	_ok(bool(ataque.get("ok", false)), "o ataque pelo comando acontece", String(ataque.get("motivo", "")))
	var depois: Dictionary = j.unidade_por_id(atacante_id)
	_ok(int(depois.get("xp", -1)) == 4, "atacar de perto creditou 4 de experiencia no atacante", "xp=%d" % int(depois.get("xp", -1)))
	var defensor: Dictionary = j.unidade_por_id(defensor_id)
	_ok(int(defensor.get("xp", -1)) == 2, "o defensor que sobreviveu ao ataque ganhou 2 de experiencia", "xp=%d" % int(defensor.get("xp", -1)))
	# Com 15 de experiencia a unidade compra a primeira promoção. A XP posta à mão aqui é atalho
	# de cena, e o que a prova mede é o que o comando faz com ela.
	depois["xp"] = 15
	# O ataque gastou todo o movimento da unidade; a prova devolve o movimento como numa virada
	# de turno para que a prévia do Choque volte a ser aceita.
	depois["movimentos"] = 2
	var antes_da_previa: int = int(j.previsao_ataque(atacante_id, Vector2i(par[1])).get("dano_no_alvo", -1))
	var comprou: Dictionary = j.executar({"tipo": "promover", "unidade": atacante_id, "promocao": "choque", "jogador": 0})
	_ok(bool(comprou.get("ok", false)) and (comprou.get("promocoes", []) as Array).has("choque"), "com 15 de experiencia o comando compra o Choque", "motivo='%s'" % String(comprou.get("motivo", "")))
	var depois_da_previa: int = int(j.previsao_ataque(atacante_id, Vector2i(par[1])).get("dano_no_alvo", -1))
	_ok(depois_da_previa > antes_da_previa, "o Choque sobe o dano que a previa de ataque anuncia", "antes=%d depois=%d" % [antes_da_previa, depois_da_previa])
	var repetido: Dictionary = j.executar({"tipo": "promover", "unidade": atacante_id, "promocao": "choque", "jogador": 0})
	_ok(not bool(repetido.get("ok", true)) and String(repetido.get("motivo", "")) == "ja escolhida", "comprar a mesma promocao duas vezes e recusado", "motivo='%s'" % String(repetido.get("motivo", "")))
	var sem_xp: Dictionary = j.executar({"tipo": "promover", "unidade": defensor_id, "promocao": "cobertura", "jogador": 1})
	_ok(not bool(sem_xp.get("ok", true)) and String(sem_xp.get("motivo", "")) == "exige 40 de experiencia", "a segunda promocao recusa quem tem 2 de experiencia", "motivo='%s'" % String(sem_xp.get("motivo", "")))
	var cartao: Dictionary = j.promocoes_da_unidade(atacante_id)
	_ok(int(cartao.get("nivel", -1)) == 1 and int(cartao.get("proximo_marco", -1)) == 40, "o cartao le nivel 1 e o proximo marco de 40", "nivel=%d marco=%d" % [int(cartao.get("nivel", -1)), int(cartao.get("proximo_marco", -1))])
	var bloqueio := ""
	for bruto in cartao.get("opcoes", []):
		var opcao: Dictionary = bruto
		if String(opcao.get("id", "")) == "choque":
			bloqueio = String(opcao.get("bloqueio", ""))
	_ok(bloqueio == "ja escolhida", "a opcao ja comprada aparece no cartao travada com o motivo certo", "bloqueio='%s'" % bloqueio)
	_ok(j.assinatura().contains("x%d:15:0:choque" % atacante_id), "a assinatura da partida guarda experiencia e promocao da unidade", "assinatura sem a linha x%d" % atacante_id)
	var arquivo: Dictionary = j.retrato_para_arquivo()
	var outro = JOGO.new()
	var carregou: bool = outro.carregar_retrato(arquivo)
	var relida: Dictionary = outro.unidade_por_id(atacante_id)
	var promo_salva: Array = relida.get("promocoes", [])
	_ok(bool(carregou) and int(relida.get("xp", -1)) == 15 and promo_salva.has("choque"), "carregar o arquivo devolve a unidade com a mesma experiencia e a mesma promocao", "carregou=%s xp=%d promo=%s" % [str(carregou), int(relida.get("xp", -1)), str(promo_salva)])
	# Arquivo anterior a esta fatia: a unidade não tem as chaves novas, e a ausência é XP zero e
	# lista vazia, que é a verdade daquela partida.
	var anterior: Dictionary = arquivo.duplicate(true)
	for bruto in anterior.get("unidades", []):
		var u: Dictionary = bruto
		u.erase("xp")
		u.erase("xp_barbaro")
		u.erase("promocoes")
	var terceiro = JOGO.new()
	var carregou_anterior: bool = terceiro.carregar_retrato(anterior)
	var antiga: Dictionary = terceiro.unidade_por_id(atacante_id)
	_ok(bool(carregou_anterior) and int(antiga.get("xp", -1)) == 0 and (antiga.get("promocoes", []) as Array).is_empty(), "arquivo sem as chaves novas carrega com zero de experiencia e sem promocao", "carregou=%s xp=%d" % [str(carregou_anterior), int(antiga.get("xp", -1))])


func _conferir_cartao_da_promocao() -> void:
	# A tela da promoção, de ponta a ponta: a simulação entrega a lista pronta e o cartão mostra
	# botão, motivo e placa. A XP posta à mão é atalho de cena; quem a gasta é o comando.
	var j = JOGO.new()
	if not j.iniciar(SEMENTE, LARGURA, ALTURA):
		_ok(false, "a partida da prova do cartao inicia")
		return
	var livre := Vector2i(-1, -1)
	for y in range(j.mapa.altura):
		for x in range(j.mapa.largura):
			var p := Vector2i(x, y)
			if j.mapa.passavel(p) and j.unidade_no_tile(p).is_empty() \
					and j.cidade_no_tile(p).is_empty():
				livre = p
				break
		if livre.x >= 0:
			break
	var id: int = j._criar_unidade(0, "guerreiro", livre, 2)
	var cru: Dictionary = j.promocao_do_cartao(id)
	_ok(not bool(cru.get("pode", true)) and String(cru.get("motivo", "")) != "",
		"unidade sem experiencia nao tem promocao livre e o cartao diz o quanto falta",
		"pode=%s motivo='%s'" % [str(cru.get("pode", true)), String(cru.get("motivo", ""))])
	_ok(String(cru.get("motivo", "")) == "Exige 15 de experiência",
		"o motivo do cartao e a frase do jogador, nao a chave da regra",
		"motivo='%s'" % String(cru.get("motivo", "")))
	var unidade: Dictionary = j.unidade_por_id(id)
	unidade["xp"] = 40
	var cheio: Dictionary = j.promocao_do_cartao(id)
	var opcoes: Array = cheio.get("opcoes", [])
	_ok(bool(cheio.get("pode", false)), "com 40 de experiencia o cartao oferece promocao",
		"motivo='%s'" % String(cheio.get("motivo", "")))
	_ok(opcoes.size() == 2, "o guerreiro cheio tem duas opcoes livres, nao tres",
		"opcoes=%d" % opcoes.size())
	var primeira: Dictionary = opcoes[0] if not opcoes.is_empty() else {}
	var id_primeira := String(primeira.get("id", ""))
	_ok(id_primeira != "" and String(primeira.get("nome", "")) != ""
			and String(primeira.get("efeito", "")) == PROMOCOES.efeito_na_tela(id_primeira),
		"a opcao leva nome e efeito da fala de tela do modulo, nao do texto de maquina",
		"id='%s' efeito='%s'" % [id_primeira, String(primeira.get("efeito", ""))])
	var hud = HUD.new()
	get_root().add_child(hud)
	hud.montar()
	await process_frame
	var dados := {
		"id": id, "tipo": "guerreiro", "classe": "militar", "nome": "Guerreiro",
		"vida": 100, "forca": 8, "movimentos": 2, "movimentos_max": 2,
		"tem_rota": false, "fortificado": false, "dormindo": false, "tem_escuro": false,
		"pode_fundar": false, "motivo_do_fundar": "",
		"pode_atacar": true, "motivo_do_ataque": "",
		"pode_melhorar": false, "motivo_da_melhoria": "",
		"promocao": cru,
	}
	hud.mostrar_unidade(dados)
	_ok(hud._btn_promover != null and hud._btn_promover.visible,
		"o cartao do guerreiro tem o botao Promover na fileira")
	_ok(String(hud._btn_promover.text) == String(ACOES.ROTULOS[ACOES.PROMOVER]),
		"o rotulo do Promover e o da tabela de acoes",
		"rotulo='%s'" % String(hud._btn_promover.text))
	_ok(hud._btn_promover.disabled
			and String(hud._lbl_unid_ajuda.text) == "Exige 15 de experiência",
		"apagado, o Promover manda o motivo para a linha de ajuda",
		"ajuda='%s'" % String(hud._lbl_unid_ajuda.text))
	hud.abrir_promocao()
	_ok(not hud.promocao_aberta(), "sem promocao livre a placa nao abre vazia")
	dados["promocao"] = cheio
	hud.mostrar_unidade(dados)
	_ok(not hud._btn_promover.disabled, "com experiencia o Promover nasce aceso")
	hud.abrir_promocao()
	_ok(hud.promocao_aberta() and hud.opcoes_da_promocao() == 2,
		"a placa abre com as duas opcoes livres",
		"aberta=%s opcoes=%d" % [str(hud.promocao_aberta()), hud.opcoes_da_promocao()])
	var pedidos: Array = []
	hud.pedido_promocao.connect(func(dona: int, escolhida: String) -> void:
		pedidos.append([dona, escolhida]))
	hud._escolher_promocao("choque")
	_ok(not hud.promocao_aberta() and pedidos.size() == 1
			and int(pedidos[0][0]) == id and String(pedidos[0][1]) == "choque",
		"escolher na placa emite o pedido com unidade e promocao e fecha a lista",
		"pedidos=%s" % str(pedidos))
	hud.queue_free()


# Funda a cidade do dono com o colono que a partida deu a ele, pelo comando que o painel manda.
func _fundar(j, dono: int) -> int:
	for bruto in j.unidades:
		var unidade: Dictionary = bruto
		if String(unidade.get("tipo", "")) != "colono" or int(unidade.get("dono", -1)) != dono:
			continue
		var casa: Vector2i = unidade.tile
		var resposta: Dictionary = j.executar({"tipo": "fundar", "unidade": int(unidade.id), "jogador": dono})
		if not bool(resposta.get("ok", false)):
			return -1
		var cidade: Dictionary = j.cidade_no_tile(casa)
		return int(cidade.get("id", -1))
	return -1


# Duas casas vizinhas de campo aberto, sem cidade e sem unidade em cima, com a segunda alcançada
# pela visão do dono 0. É o cenário mínimo de um ataque: o mapa é o da partida, não um inventado.
func _par_de_casas(j) -> Array:
	var mapa = j.mapa
	for y in range(ALTURA):
		for x in range(LARGURA):
			var a := Vector2i(x, y)
			if not _campo_livre(mapa, a) or not j.unidades_no_tile(a).is_empty():
				continue
			for bruto in mapa.vizinhos(a):
				var b: Vector2i = bruto
				if not _campo_livre(mapa, b) or not j.unidades_no_tile(b).is_empty():
					continue
				if not j.cidade_no_tile(a).is_empty() or not j.cidade_no_tile(b).is_empty():
					continue
				if not bool(j.visivel_para(0, b)):
					continue
				return [a, b]
	return []


func _campo_livre(mapa, casa: Vector2i) -> bool:
	if not mapa.existe(casa):
		return false
	if String(mapa.tipo(casa)) == "água":
		return false
	return int(mapa.custo_movimento(casa)) <= 1


# ------------------------------------------------------------------ saida

func _ok(condicao: bool, frase: String, motivo: String = "") -> void:
	provas += 1
	if condicao:
		print("ok    %s" % frase)
	else:
		falhas += 1
		print("FALHOU %s%s" % [frase, (" (" + motivo + ")") if not motivo.is_empty() else ""])


func _relatorio() -> bool:
	# O rodador de suites procura estas duas linhas: a contagem de provas e a de falhas.
	print("provas: %d | falhas: %d" % [provas, falhas])
	if provas != TOTAL_ESPERADO:
		print("FALHOU: a suite rodou %d provas, esperava %d; alguma prova saiu do fluxo" % [provas, TOTAL_ESPERADO])
		return false
	if falhas == 0:
		print("PROMOCOES OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false
