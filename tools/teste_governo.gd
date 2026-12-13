extends SceneTree

# Prova do governo dentro da partida: a politica social e a doutrina por era ligadas no jogo.gd,
# do comando ao numero que o painel le.
# As suites teste_politicas.gd e teste_doutrinas.gd provam os modulos sozinhos, contra a tabela da
# nota 84. Esta prova nao repete a tabela: ela pergunta a partida. Cultura sai do saldo, a fila do
# ramo barra, a recusa chega em texto de tela, o bonus entra em rendimento, comida, felicidade,
# producao, custo de unidade, XP, movimento naval e forca de defesa, a assinatura e o retrato levam
# a escolha, e a IA escolhe pelo mesmo comando do jogador.
# Sobe partidas pequenas de 24x18 com JOGO.new(): nada de tela, nada de esperar quadro, nenhum
# arquivo escrito. Imprime so ASCII.
# Rodar: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/teste_governo.gd

const JOGO := preload("res://scripts/sim/jogo.gd")
const POLITICAS := preload("res://scripts/sim/politicas.gd")
const DOUTRINAS := preload("res://scripts/sim/doutrinas.gd")

const SEMENTE := 20261212
const LARGURA := 24
const ALTURA := 18
# A partida nasce com o dono 0 humano e o dono 1 de IA. As duas escolhas de governo sao do imperio,
# nao da cidade, entao a prova funda a capital so quando o numero medido depende dela.
const DONO := 0
const RIVAL := 1
const TOTAL_ESPERADO := 105

var provas := 0
var falhas := 0


func _initialize() -> void:
	print("== teste do governo: politica e doutrina na partida ==")
	_nascimento()
	_recusa_por_cultura()
	_fila_do_ramo()
	_efeito_no_rendimento()
	_doutrina_por_era()
	_efeito_por_cidade()
	_custo_de_unidade()
	_producao_e_maravilha()
	_xp_movimento_e_defesa()
	_assinatura()
	_retrato()
	_catalogo_da_tela()
	_ia()
	quit(0 if _relatorio() else 1)


# ------------------------------------------------------------------ nascimento

func _nascimento() -> void:
	var j = _nova()
	_ok(j.jogadores.size() == 2, "a partida da prova nasce com dois donos")
	var p0: Array = j.jogador(DONO).get("politicas", ["sentinela"])
	var d0: Array = j.jogador(DONO).get("doutrinas", ["sentinela"])
	_ok(p0.is_empty() and d0.is_empty(), "o dono humano nasce sem politica e sem doutrina")
	var p1: Array = j.jogador(RIVAL).get("politicas", ["sentinela"])
	var d1: Array = j.jogador(RIVAL).get("doutrinas", ["sentinela"])
	_ok(p1.is_empty() and d1.is_empty(), "o rival tambem nasce sem escolha de governo")
	var bonus: Dictionary = j.bonus_das_escolhas(DONO)
	_ok(bonus.size() == DOUTRINAS.CHAVES.size() + 1,
		"o bonus do dono tem as dezoito chaves de doutrina mais a de maravilha",
		"veio %d" % bonus.size())
	var soma := 0
	for chave in bonus.keys():
		soma += absi(int(bonus[chave]))
	_ok(soma == 0, "o bonus do dono sem escolha nenhuma e todo zero")
	var sem_dono: Dictionary = j.bonus_das_escolhas(-1)
	var soma_sem_dono := 0
	for chave in sem_dono.keys():
		soma_sem_dono += absi(int(sem_dono[chave]))
	_ok(sem_dono.size() == bonus.size() and soma_sem_dono == 0,
		"bonus de dono que nao existe devolve as mesmas chaves zeradas, sem falhar")
	_ok(j.era_do_dono(DONO) == "antiga", "quem nao concluiu tecnologia nenhuma esta na era antiga")


# ------------------------------------------------------------------ recusa

func _recusa_por_cultura() -> void:
	var j = _nova()
	_fundar(j, DONO)
	_definir_cultura(j, DONO, 10)
	var r: Dictionary = _adotar(j, DONO, "ordem_abertura")
	_ok(not bool(r.get("ok", false)) and String(r.get("motivo", "")) == "exige 15 de cultura",
		"com 10 de cultura a abertura de Ordem e recusada pelo preco dela",
		String(r.get("motivo", "sem motivo")))
	_ok(String(r.get("motivo_jogador", "")) == "Exige 15 de cultura",
		"a recusa chega a tela em portugues acentuado",
		String(r.get("motivo_jogador", "sem texto")))
	_ok(int(j.jogador(DONO).get("cultura", 0)) == 10, "recusa nao cobra cultura do dono")
	_ok(Array(j.jogador(DONO).get("politicas", [])).is_empty(), "recusa nao entra na lista do dono")
	var inexistente: Dictionary = _adotar(j, DONO, "politica_que_nao_existe")
	_ok(String(inexistente.get("motivo", "")) == "politica que nao existe",
		"id fora da tabela e recusado como politica que nao existe")
	_ok(String(inexistente.get("motivo_jogador", "")) == "Política que não existe",
		"a politica inexistente tambem tem texto de tela")
	var dono_errado: Dictionary = j.executar(
		{"tipo": "adotar_politica", "politica": "ordem_abertura", "jogador": 99})
	_ok(not bool(dono_errado.get("ok", false)) and String(dono_errado.get("motivo", "")) == "jogador invalido",
		"comando de dono que nao existe e recusado")
	_definir_cultura(j, DONO, 15)
	var pago: Dictionary = _adotar(j, DONO, "ordem_abertura")
	_ok(bool(pago.get("ok", false)), "com 15 de cultura a abertura de Ordem e aceita",
		String(pago.get("motivo", "")))
	_ok(int(j.jogador(DONO).get("cultura", -1)) == 0, "adotar cobra o preco exato da tabela")
	_ok(Array(j.jogador(DONO).get("politicas", [])) == ["ordem_abertura"],
		"a adotada entra na lista do dono na ordem da escolha")


# ------------------------------------------------------------------ fila do ramo

func _fila_do_ramo() -> void:
	var j = _nova()
	_definir_cultura(j, DONO, 5000)
	var salto: Dictionary = _adotar(j, DONO, "ordem_celeiro_comum")
	_ok(String(salto.get("motivo", "")) == "a anterior deste ramo ainda nao foi escolhida",
		"a terceira de Ordem e recusada enquanto a segunda nao foi adotada")
	_ok(String(salto.get("motivo_jogador", "")) == "A anterior deste ramo ainda não foi adotada",
		"a recusa da fila tem texto de tela proprio")
	_ok(bool(_adotar(j, DONO, "ordem_abertura").get("ok", false)), "a primeira de Ordem e aceita")
	_ok(int(j.jogador(DONO).get("cultura", -1)) == 5000 - 15, "a abertura de Ordem custou 15")
	var repetida: Dictionary = _adotar(j, DONO, "ordem_abertura")
	_ok(String(repetida.get("motivo", "")) == "ja escolhida", "a mesma politica nao entra duas vezes")
	_ok(bool(_adotar(j, DONO, "ordem_burocracia").get("ok", false)), "a segunda de Ordem abre depois da primeira")
	_ok(int(j.jogador(DONO).get("cultura", -1)) == 5000 - 15 - 40, "a segunda de Ordem custou 40")
	_ok(bool(_adotar(j, DONO, "fronteira_abertura").get("ok", false)),
		"a fila de Fronteira nao depende da fila de Ordem")
	_ok(POLITICAS.quantas_do_ramo("ordem", j.jogador(DONO).get("politicas", [])) == 2,
		"o dono tem duas politicas do ramo Ordem")
	var total := POLITICAS.custo_do_ramo("ordem") + POLITICAS.custo_do_ramo("fronteira") \
		+ POLITICAS.custo_do_ramo("armas")
	_ok(total == 2855, "as dezoito politicas somam 2855 de cultura", "somou %d" % total)


# ------------------------------------------------------------------ rendimento

func _efeito_no_rendimento() -> void:
	var j = _nova()
	var capital := _fundar(j, DONO)
	# A alavanca de diagnostico multiplica a ciencia inteira: com ela ligada, a conta exata do
	# percentual mediria a alavanca e nao a doutrina. Aqui ela volta ao neutro, sem tolerancia.
	j.multiplicador_de_ciencia = 1.0
	var antes: Dictionary = j.rendimento(DONO)
	_definir_cultura(j, DONO, 100)
	_ok(bool(_adotar(j, DONO, "ordem_abertura").get("ok", false)), "a abertura de Ordem entra sem custo medivel")
	var texto_sem_chave: Dictionary = j.bonus_das_escolhas(DONO)
	_ok(int(texto_sem_chave.get("producao_pct", -1)) == 0 and int(texto_sem_chave.get("cultura_na_capital", -1)) == 0,
		"politica de efeito so na prosa nao mexe em chave numerica nenhuma")
	var escolhida: Dictionary = _doutrinar(j, DONO, "culto_da_fogueira")
	_ok(bool(escolhida.get("ok", false)), "a doutrina da era antiga e aceita na era antiga",
		String(escolhida.get("motivo", "")))
	var depois: Dictionary = j.rendimento(DONO)
	_ok(int(depois.get("cultura", 0)) == int(antes.get("cultura", 0)) + 2,
		"a doutrina de +2 de cultura na capital soma no rendimento do dono",
		"%d para %d" % [int(antes.get("cultura", 0)), int(depois.get("cultura", 0))])
	_ok(int(depois.get("ouro", 0)) == int(antes.get("ouro", 0))
		and int(depois.get("ciencia", 0)) == int(antes.get("ciencia", 0)),
		"a doutrina de cultura nao mexe em ouro nem em ciencia")
	_ok(j.capital_do_dono(DONO) == capital, "a capital continua sendo a cidade fundada")


# ------------------------------------------------------------------ doutrina por era

func _doutrina_por_era() -> void:
	var j = _nova()
	_fundar(j, DONO)
	var fora: Dictionary = _doutrinar(j, DONO, "legado_da_guilda")
	_ok(String(fora.get("motivo", "")) == "exige a era Medieval", "doutrina de era futura e recusada")
	_ok(String(fora.get("motivo_jogador", "")) == "Exige a era Medieval",
		"a recusa de era chega a tela com o nome da era")
	_definir_cultura(j, DONO, 300)
	var antes_da_escolha := int(j.jogador(DONO).get("cultura", -1))
	_ok(bool(_doutrinar(j, DONO, "culto_da_pedra").get("ok", false)), "a primeira doutrina antiga e aceita")
	_ok(int(j.jogador(DONO).get("cultura", -1)) == antes_da_escolha, "doutrina nao custa cultura")
	_levar_a_era(j, DONO, "medieval")
	_ok(j.era_do_dono(DONO) == "medieval", "com tecnologia medieval concluida o dono esta na era medieval",
		j.era_do_dono(DONO))
	var medieval: Dictionary = _doutrinar(j, DONO, "legado_da_guilda")
	_ok(bool(medieval.get("ok", false)), "na era medieval a doutrina medieval e aceita",
		String(medieval.get("motivo", "")))
	var antiga_de_novo: Dictionary = _doutrinar(j, DONO, "culto_da_pedra")
	_ok(String(antiga_de_novo.get("motivo", "")) == "ja escolhida", "a mesma doutrina nao entra duas vezes")
	var bonus: Dictionary = j.bonus_das_escolhas(DONO)
	_ok(int(bonus.get("producao_por_cidade", 0)) == 1, "a soma do dono leva a producao por cidade da doutrina",
		str(bonus.get("producao_por_cidade", 0)))
	_ok(int(bonus.get("ouro_por_cidade", 0)) == 1, "a soma do dono leva o ouro por cidade da segunda doutrina")


# ------------------------------------------------------------------ efeitos por cidade

func _efeito_por_cidade() -> void:
	var j = _nova()
	var capital := _fundar(j, DONO)
	var producao_antes: int = j.producao_turno(capital)
	_ok(bool(_doutrinar(j, DONO, "culto_da_pedra").get("ok", false)), "a doutrina de producao por cidade e aceita")
	_ok(j.producao_turno(capital) == producao_antes + 1,
		"a doutrina de +1 de producao em cada cidade soma na producao do turno",
		"%d para %d" % [producao_antes, j.producao_turno(capital)])
	var felicidade_antes: int = j.felicidade_da_cidade(capital)
	var partes_antes: Dictionary = j._partes_da_felicidade(capital)
	_levar_a_era(j, DONO, "contemporanea")
	_ok(bool(_doutrinar(j, DONO, "legado_do_reator").get("ok", false)), "a doutrina contemporanea e aceita na era dela")
	_ok(j.felicidade_da_cidade(capital) == felicidade_antes + 1,
		"a doutrina de +1 de felicidade em cada cidade sobe a felicidade da cidade",
		"%d para %d" % [felicidade_antes, j.felicidade_da_cidade(capital)])
	_ok(int(j._partes_da_felicidade(capital).get("escolhas", 0)) == int(partes_antes.get("escolhas", 0)) + 1,
		"a felicidade da escolha tem parcela propria no painel da cidade")
	_ok(int(j.bonus_das_escolhas(DONO).get("producao_pct", 0)) == 10,
		"o +10% de producao da doutrina entra na chave percentual", str(j.bonus_das_escolhas(DONO).get("producao_pct", 0)))
	var base: int = j.producao_turno(capital)
	var esperado := roundi(float(base) * j.multiplicador_da_felicidade(capital) * 1.10)
	_ok(j.producao_efetiva(capital) == esperado,
		"a producao efetiva aplica o percentual da doutrina sobre a producao com felicidade",
		"veio %d, esperava %d" % [j.producao_efetiva(capital), esperado])


# ------------------------------------------------------------------ custo de unidade

func _custo_de_unidade() -> void:
	var j = _nova()
	var capital := _fundar(j, DONO)
	var colono_base := int(j.catalogo_unidades.get("colono", {}).get("custo", 0))
	_ok(colono_base > 0, "o catalogo tem preco de colono para a conta do desconto")
	_ok(j.custo_de_unidade("colono", DONO) == colono_base, "sem politica, o colono custa o preco do catalogo")
	_definir_cultura(j, DONO, 3000)
	_ok(bool(_adotar(j, DONO, "fronteira_abertura").get("ok", false)), "a abertura de Fronteira e aceita")
	_ok(bool(_adotar(j, DONO, "fronteira_colonizacao").get("ok", false)), "a Colonizacao entra depois da abertura")
	var com_desconto: int = j.custo_de_unidade("colono", DONO)
	_ok(com_desconto == roundi(float(colono_base) * 0.75),
		"a Colonizacao baixa o colono em 25 por cento",
		"%d para %d" % [colono_base, com_desconto])
	_ok(com_desconto < colono_base, "o colono com desconto custa menos que o de catalogo")
	_ok(int(j._item_do_catalogo("colono", DONO).get("custo", -1)) == com_desconto,
		"a lista do dono anuncia o mesmo preco que a cidade cobra")
	_ok(int(j._item_do_catalogo("colono").get("custo", -1)) == colono_base,
		"sem dono a lista continua anunciando o preco de catalogo")
	var anunciado := -1
	for linha_bruta in j.opcoes_da_cidade(capital):
		var linha: Dictionary = linha_bruta
		if String(linha.get("id", "")) == "colono":
			anunciado = int(linha.get("custo", -1))
	_ok(anunciado == com_desconto, "o painel da cidade mostra o colono ja com desconto",
		"painel %d, cidade %d" % [anunciado, com_desconto])


# ------------------------------------------------------------------ producao e maravilha

func _producao_e_maravilha() -> void:
	var j = _nova()
	var capital := _fundar(j, DONO)
	j.multiplicador_de_ciencia = 1.0
	_definir_cultura(j, DONO, 5000)
	for id_bruto in POLITICAS.do_ramo("ordem"):
		_adotar(j, DONO, String(id_bruto))
	_ok(POLITICAS.quantas_do_ramo("ordem", j.jogador(DONO).get("politicas", [])) == POLITICAS.POR_RAMO,
		"o ramo Ordem inteiro foi adotado na prova")
	_ok(int(j.bonus_das_escolhas(DONO).get("producao_de_maravilha_pct", 0)) == 25,
		"as Obras Publicas poem 25 por cento na chave de maravilha")
	_ok(int(j.bonus_das_escolhas(DONO).get("producao_pct", 0)) == 0,
		"o percentual de obra nao vaza para a chave de producao geral")
	var c: Dictionary = j.cidade_por_id(capital)
	var base: int = j.producao_turno(capital)
	var com_felicidade := roundi(float(base) * j.multiplicador_da_felicidade(capital))
	c["fila"] = "monumento"
	_ok(j.producao_efetiva(capital) == com_felicidade,
		"fila de edificio nao recebe o percentual de maravilha",
		"veio %d, esperava %d" % [j.producao_efetiva(capital), com_felicidade])
	var obra := String(j.catalogo_maravilhas.keys()[0])
	c["fila"] = obra
	_ok(j.producao_efetiva(capital) == roundi(float(com_felicidade) * 1.25),
		"fila de maravilha recebe os 25 por cento das Obras Publicas",
		"veio %d, esperava %d" % [j.producao_efetiva(capital), roundi(float(com_felicidade) * 1.25)])
	c["fila"] = ""
	var comida_base := maxi(1, int(j.rendimento_da_cidade(capital).get("comida", 0)))
	_ok(j.comida_da_cidade(capital) == roundi(float(comida_base) * 1.15),
		"a Conclusao da Ordem aplica 15 por cento de comida na cidade",
		"veio %d, esperava %d" % [j.comida_da_cidade(capital), roundi(float(comida_base) * 1.15)])


# ------------------------------------------------------------------ XP, movimento, defesa

func _xp_movimento_e_defesa() -> void:
	var j = _nova()
	var capital := _fundar(j, DONO)
	var casa: Vector2i = j.cidade_por_id(capital).tile
	# A era do dono so anda para a frente, entao as tres doutrinas desta prova entram na ordem das
	# eras: classica (defesa), renascentista (movimento naval) e moderna (XP inicial).
	var militar: int = j._criar_unidade(DONO, "guerreiro", casa, 2)
	_ok(militar >= 0, "a prova poe uma unidade militar no mapa")
	var defesa: Dictionary = j.unidade_por_id(militar)
	var sem_bonus := int(defesa.get("forca", 0))
	_levar_a_era(j, DONO, "classica")
	_ok(bool(_doutrinar(j, DONO, "legado_da_falange").get("ok", false)),
		"a doutrina de defesa e aceita na era classica")
	_ok(j._forca_de_defesa(defesa) == roundi(float(sem_bonus) * 1.10),
		"a forca de defesa sobe 10 por cento com a doutrina",
		"veio %d, esperava %d" % [j._forca_de_defesa(defesa), roundi(float(sem_bonus) * 1.10)])
	var naval := _criar_no_mar(j)
	_ok(naval >= 0, "a prova achou agua para por a peca naval")
	var movimentos_antes := int(j.unidade_por_id(naval).get("movimentos_max", -1))
	_levar_a_era(j, DONO, "renascentista")
	_ok(bool(_doutrinar(j, DONO, "legado_do_estaleiro").get("ok", false)),
		"a doutrina de movimento naval e aceita na era renascentista")
	var outra := _criar_no_mar(j)
	_ok(outra >= 0 and int(j.unidade_por_id(outra).get("movimentos_max", -2)) == movimentos_antes + 1,
		"a doutrina de estaleiro da um movimento naval a mais no nascimento",
		"%d para %d" % [movimentos_antes, int(j.unidade_por_id(outra).get("movimentos_max", -2))])
	_levar_a_era(j, DONO, "moderna")
	_ok(bool(_doutrinar(j, DONO, "legado_do_estado_maior").get("ok", false)),
		"a doutrina de XP inicial e aceita na era dela")
	var com_xp: int = j._criar_unidade(DONO, "guerreiro", casa, 2)
	_ok(com_xp >= 0 and int(j.unidade_por_id(com_xp).get("xp", -1)) == 10,
		"a unidade militar nasce com os 10 de XP da doutrina",
		str(int(j.unidade_por_id(com_xp).get("xp", -1))))
	var civil: int = j._criar_unidade(DONO, "colono", casa, 2)
	_ok(civil >= 0 and int(j.unidade_por_id(civil).get("xp", -1)) == 0,
		"a unidade civil nasce sem o XP da doutrina",
		str(int(j.unidade_por_id(civil).get("xp", -1))))


# ------------------------------------------------------------------ assinatura

func _assinatura() -> void:
	var j = _nova()
	var limpa: String = j.assinatura()
	var outra: String = _nova().assinatura()
	_ok(limpa == outra, "duas partidas sem escolha assinam igual, como antes da familia B")
	_fundar(j, DONO)
	_definir_cultura(j, DONO, 500)
	var r: Dictionary = _adotar(j, DONO, "ordem_abertura")
	_ok(bool(r.get("ok", false)), "a politica da prova de assinatura entrou")
	var assinada: String = j.assinatura()
	_ok(assinada != limpa, "adotar politica muda a assinatura do estado")
	_ok(assinada.contains("e0:ordem_abertura"), "a assinatura leva o id da politica do dono",
		assinada.substr(maxi(0, assinada.length() - 40)))
	_doutrinar(j, DONO, "culto_da_pedra")
	_ok(j.assinatura().contains("ordem_abertura,culto_da_pedra"),
		"a assinatura leva politica e doutrina na mesma linha do dono")


# ------------------------------------------------------------------ retrato

func _retrato() -> void:
	var j = _nova()
	_fundar(j, DONO)
	_definir_cultura(j, DONO, 500)
	_adotar(j, DONO, "ordem_abertura")
	_doutrinar(j, DONO, "culto_da_pedra")
	var salvo: Dictionary = j.retrato()
	salvo["largura"] = LARGURA
	salvo["altura"] = ALTURA
	var bonus_antes: Dictionary = j.bonus_das_escolhas(DONO)
	var k = JOGO.new()
	_ok(bool(k.carregar_retrato(salvo)), "o retrato com escolhas de governo carrega")
	_ok(Array(k.jogador(DONO).get("politicas", [])) == ["ordem_abertura"],
		"a politica volta do retrato")
	_ok(Array(k.jogador(DONO).get("doutrinas", [])) == ["culto_da_pedra"],
		"a doutrina volta do retrato")
	_ok(k.bonus_das_escolhas(DONO) == bonus_antes, "a soma do bonus carregado e a mesma de antes de salvar")
	var velho: Dictionary = salvo.duplicate(true)
	for bruto in velho.get("jogadores", []):
		var jd: Dictionary = bruto
		jd.erase("politicas")
		jd.erase("doutrinas")
	var m = JOGO.new()
	_ok(bool(m.carregar_retrato(velho)), "retrato de antes da familia B carrega")
	_ok(Array(m.jogador(DONO).get("politicas", [])).is_empty()
		and Array(m.jogador(DONO).get("doutrinas", [])).is_empty(),
		"save antigo volta com as duas listas vazias, que e o estado honesto dele")


# ------------------------------------------------------------------ catalogo da tela

func _catalogo_da_tela() -> void:
	var j = _nova()
	_definir_cultura(j, DONO, 0)
	var politicas: Dictionary = j.catalogo_de_politicas(DONO)
	_ok(Array(politicas.get("secoes", [])).size() == POLITICAS.RAMOS.size(),
		"a tela de politicas tem uma secao por ramo")
	var total := 0
	var itens_ordem: Array = []
	for bruto in politicas.get("secoes", []):
		var secao: Dictionary = bruto
		total += Array(secao.get("itens", [])).size()
		if String(secao.get("titulo", "")) == "Ordem":
			itens_ordem = secao.get("itens", [])
	_ok(total == POLITICAS.IDS.size(), "a tela de politicas lista as dezoito", "%d" % total)
	_ok(String(politicas.get("resumo", "")) == "0 de 18 adotadas", "o resumo da tela diz quantas foram adotadas",
		String(politicas.get("resumo", "")))
	_ok(String(politicas.get("saldo", "")) == "0 de cultura", "o saldo da tela e a cultura do dono",
		String(politicas.get("saldo", "")))
	var primeira: Dictionary = itens_ordem[0] if itens_ordem.size() > 0 else {}
	_ok(String(primeira.get("estado", "")) == "bloqueada" and String(primeira.get("motivo", "")) == "Exige 15 de cultura",
		"sem cultura a primeira politica aparece bloqueada com o preco em texto")
	_definir_cultura(j, DONO, 15)
	var ricas: Dictionary = j.catalogo_de_politicas(DONO)
	var secao_ordem: Array = ricas.get("secoes", [])[0].get("itens", [])
	_ok(String(secao_ordem[0].get("estado", "")) == "livre", "com cultura a primeira politica aparece livre")
	_ok(String(secao_ordem[1].get("motivo", "")) == "A anterior deste ramo ainda não foi adotada",
		"a segunda aparece bloqueada pela fila do ramo")
	_adotar(j, DONO, "ordem_abertura")
	var depois: Dictionary = j.catalogo_de_politicas(DONO)
	var adotada: Dictionary = depois.get("secoes", [])[0].get("itens", [])[0]
	_ok(String(adotada.get("estado", "")) == "adotada" and String(adotada.get("motivo", "")) == "",
		"a adotada aparece marcada e sem motivo de bloqueio")
	_ok(String(depois.get("resumo", "")) == "1 de 18 adotadas", "o resumo conta a adotada")
	var doutrinas: Dictionary = j.catalogo_de_doutrinas(DONO)
	_ok(Array(doutrinas.get("secoes", [])).size() == DOUTRINAS.ERAS.size(),
		"a tela de doutrinas mostra as oito eras")
	var titulos: Array = []
	var itens_primeira: Array = []
	for bruto in doutrinas.get("secoes", []):
		var secao: Dictionary = bruto
		titulos.append(String(secao.get("titulo", "")))
		if itens_primeira.is_empty():
			itens_primeira = secao.get("itens", [])
	_ok(String(doutrinas.get("saldo", "")) == "Era Antiga", "a tela de doutrinas diz a era do dono",
		String(doutrinas.get("saldo", "")))
	var com_era_atual := 0
	for titulo_bruto in titulos:
		if String(titulo_bruto).contains("era atual"):
			com_era_atual += 1
	_ok(com_era_atual == 1, "so a era do dono aparece marcada como atual", "%d marcadas" % com_era_atual)
	_ok(String(itens_primeira[0].get("estado", "")) == "livre", "a primeira doutrina da era atual aparece livre")
	var segunda_era: Array = doutrinas.get("secoes", [])[1].get("itens", [])
	_ok(String(segunda_era[0].get("motivo", "")) == "Exige a era Clássica",
		"a doutrina da era seguinte aparece bloqueada com o nome da era")


# ------------------------------------------------------------------ IA

func _ia() -> void:
	var j = _nova()
	_fundar(j, RIVAL)
	_definir_cultura(j, RIVAL, 5000)
	j._adotar_escolhas_da_ia(RIVAL)
	_ok(Array(j.jogador(RIVAL).get("politicas", [])) == ["ordem_abertura"],
		"a IA adota a politica mais barata do catalogo",
		str(j.jogador(RIVAL).get("politicas", [])))
	_ok(Array(j.jogador(RIVAL).get("doutrinas", [])) == ["culto_da_pedra"],
		"a IA escolhe a primeira doutrina da era dela")
	_ok(Array(j.jogador(DONO).get("politicas", [])).is_empty(),
		"a adocao da IA nao mexe no dono humano")
	j._adotar_escolhas_da_ia(RIVAL)
	_ok(Array(j.jogador(RIVAL).get("politicas", [])).size() == 2
		and Array(j.jogador(RIVAL).get("doutrinas", [])).size() == 2,
		"cada chamada da IA adota no maximo uma politica e uma doutrina")
	var repetido = _nova()
	_fundar(repetido, RIVAL)
	_definir_cultura(repetido, RIVAL, 5000)
	repetido._adotar_escolhas_da_ia(RIVAL)
	_ok(Array(repetido.jogador(RIVAL).get("politicas", [])) == ["ordem_abertura"]
		and Array(repetido.jogador(RIVAL).get("doutrinas", [])) == ["culto_da_pedra"],
		"a mesma semente da a mesma primeira escolha para a IA")
	var reserva_jogo = _nova()
	var capital := _fundar(reserva_jogo, RIVAL)
	var reserva := int(reserva_jogo.cultura_para_expandir(capital))
	_definir_cultura(reserva_jogo, RIVAL, reserva + 10)
	reserva_jogo._adotar_escolhas_da_ia(RIVAL)
	_ok(Array(reserva_jogo.jogador(RIVAL).get("politicas", [])).is_empty(),
		"a IA nao gasta a cultura que a proxima casa de fronteira precisa",
		"cultura %d, reserva %d" % [int(reserva_jogo.jogador(RIVAL).get("cultura", 0)), reserva])
	_ok(Array(reserva_jogo.jogador(RIVAL).get("doutrinas", [])) == ["culto_da_pedra"],
		"a doutrina, que e de graca, a IA escolhe mesmo sem sobra de cultura")


# ------------------------------------------------------------------ apoio

func _nova():
	var j = JOGO.new()
	var iniciou: bool = j.iniciar(SEMENTE, LARGURA, ALTURA)
	if not iniciou:
		print("FALHOU a partida de %dx%d da prova de governo nao iniciou" % [LARGURA, ALTURA])
	return j


func _fundar(j, dono: int) -> int:
	var colono: Dictionary = {}
	for bruto in j.unidades:
		var unidade: Dictionary = bruto
		if String(unidade.get("tipo", "")) == "colono" and int(unidade.get("dono", -1)) == dono:
			colono = unidade
			break
	if colono.is_empty():
		return -1
	var casa: Vector2i = colono.tile
	var resposta: Dictionary = j.executar({"tipo": "fundar", "unidade": int(colono.id), "jogador": dono})
	if not bool(resposta.get("ok", false)):
		return -1
	var c: Dictionary = j.cidade_no_tile(casa)
	if c.is_empty():
		return -1
	return int(c.id)


func _definir_cultura(j, dono: int, valor: int) -> void:
	var jd: Dictionary = j.jogador(dono)
	if not jd.is_empty():
		jd["cultura"] = valor


func _adotar(j, dono: int, id: String) -> Dictionary:
	return j.executar({"tipo": "adotar_politica", "politica": id, "jogador": dono})


func _doutrinar(j, dono: int, id: String) -> Dictionary:
	return j.executar({"tipo": "escolher_doutrina", "doutrina": id, "jogador": dono})


# A tecnologia entra na lista de concluidas do dono, que e a fonte que era_do_dono() le. Pesquisar
# de verdade custaria dezenas de turnos por era, e o que esta prova mede e o que muda depois dela.
func _levar_a_era(j, dono: int, alvo: String) -> void:
	var limite := DOUTRINAS.ERAS.find(alvo)
	if limite < 0:
		return
	var de_todos: Dictionary = j.pesquisa
	if not de_todos.has(dono):
		return
	var do_dono: Dictionary = de_todos[dono]
	var prontas: Array = do_dono.get("concluidas", [])
	var tecnologias: Dictionary = j.tecnologias
	for tec_bruta in tecnologias.keys():
		var tec_id := String(tec_bruta)
		var era := String(tecnologias[tec_bruta].get("era", ""))
		var posicao := DOUTRINAS.ERAS.find(era)
		if posicao < 0 or posicao > limite:
			continue
		if not prontas.has(tec_id):
			prontas.append(tec_id)
	do_dono["concluidas"] = prontas


# Peca naval precisa de agua: a prova varre o mapa e devolve o id da unidade criada, ou -1 quando o
# mapa nao tem agua nenhuma, o que seria falha do mapa e nao da regra. Primeira agua ocupada (por
# barbaro ou guarnicao de cidade-estado, C7 e C8) nao serve: sem agua livre em nenhuma casa, o
# retorno seria -1 e a prova morreria por falta de casa, nao por causa da doutrina.
func _criar_no_mar(j) -> int:
	for y in range(ALTURA):
		for x in range(LARGURA):
			var casa := Vector2i(x, y)
			if not bool(j.mapa.existe(casa)):
				continue
			if String(j.mapa.tipo(casa)) != "água":
				continue
			if not j.unidade_no_tile(casa).is_empty():
				continue
			var criada: int = j._criar_unidade(DONO, "trirreme", casa, 3)
			if criada >= 0:
				return criada
	return -1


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
		print("GOVERNO OK: %d provas" % provas)
		return true
	print("FALHOU: %d de %d provas" % [falhas, provas])
	return false
