# Diplomacia: perfil de lider, memoria com decaimento, promessa verificavel, tratado,
# tributo, denuncia e guerra, em matematica pura.
#
# Como o modulo de vitoria, este nao conhece a partida: recebe o retrato em Dictionary
# (o mesmo de `jogo.gd.estado_para_vitoria()`), a relacao diplomatica em Dictionary e o
# perfil do lider em Dictionary, e devolve Dictionary. Sem sorteio, sem relogio e sem
# estado global, para a prova poder comparar duas chamadas iguais.
#
# A relacao e um Dictionary que o save guarda inteiro: opiniao nao e recalculada do zero
# a cada turno, ela e a soma de tres fontes visiveis na tela (perfil, memoria e estado
# politico). Toda variacao tem frase com motivo e turno, porque sistema de opiniao sem
# explicacao vira caixa-preta.
extends RefCounted
class_name Diplomacia

const EIXOS: Array[String] = [
	"expansao", "militar", "ciencia", "cultura", "fe", "comercio", "industria", "ecologia",
]

const OPINIAO_INICIAL := 50
const OPINIAO_MIN := 0
const OPINIAO_MAX := 100

# Teto de dano: por mais atos ruins que o jogador junte, os atos sozinhos nunca somam
# menos que isso. E o que garante caminho de volta em toda partida.
const TETO_DE_DANO := -40

# Memoria: no maximo 12 registros por lider e metade do peso a cada 20 turnos, o que da
# rancor que envelhece, perdao que existe e historico consultavel de tamanho fixo.
const MEMORIA_MAX := 12
const TURNOS_DE_MEIA_VIDA := 20

# Depois de quebrar promessa, o lider nao assina tratado por 20 turnos.
const TRAVA_DE_TRATADO := 20

const PESO_TRATADO := 18
const PESO_TRATADO_ROMPIDO := -22
const PESO_TRIBUTO := 10
const PESO_DENUNCIA := -22
const PESO_GUERRA := -30
const PESO_ATAQUE := -12
const PESO_CIDADE_CAPTURADA := -20
const PESO_CIDADE_PERTO := -6
const PESO_PROMESSA_CUMPRIDA := 12
const PESO_PROMESSA_QUEBRADA := -25
const PESO_PROMESSA_RECUSADA := -4

# Custo em ouro das acoes que o jogador propoe.
const CUSTO_DO_TRATADO := 20
const CUSTO_DO_TRIBUTO := 15

const HOSTIL := "hostil"
const CAUTELOSO := "cauteloso"
const NEUTRO := "neutro"
const CORDIAL := "cordial"
const ALIADO := "aliado"

const TRATADO := "tratado"
const TRIBUTO := "tributo"
const DENUNCIA := "denuncia"
const GUERRA := "guerra"
const PROMETER := "prometer"
const RECUSAR := "recusar"
const ACOES: Array[String] = [TRATADO, TRIBUTO, PROMETER, RECUSAR, DENUNCIA, GUERRA]

# ---------------------------------------------------------------- genero

# O lider em terceira pessoa. O genero e dado do personagem, e nao do id: `senhora_das_estradas`
# e o Thomas Jefferson e `forjador_do_vale` e a Rainha Vitoria, entao o id engana nos dois
# sentidos. O padrao masculino e o que o arquivo antigo, sem o campo, ja escrevia: nenhum dos
# dezesseis lideres muda de texto por causa desta funcao.
static func feminino(genero: String) -> bool:
	return genero.to_lower().begins_with("f")

static func genero_de(lider: Dictionary) -> String:
	# Sempre "m" ou "f", e nao o texto cru do arquivo: o dossie escolhe as palavras por
	# `feminino`, entao "F" ou "feminino" nao podem virar um terceiro caso pela porta dos fundos.
	return "f" if feminino(String(lider.get("genero", "m"))) else "m"

static func ele(genero: String) -> String:
	return "Ela" if feminino(genero) else "Ele"

static func o_ele(genero: String) -> String:
	return "ela" if feminino(genero) else "ele"

static func dele(genero: String) -> String:
	return "dela" if feminino(genero) else "dele"

# Tipos de promessa. O eixo dominante do lider decide o que ele cobra, e a verificacao
# le a memoria: cada ato do jogador ja entra la com tipo e turno.
const PROMESSA_FRONTEIRA := "fronteira"
const PROMESSA_GUERRA := "guerra"
const PROMESSA_TROPAS := "tropas"
const PROMESSA_TRATADO := "tratado"

# Registros de memoria que quebram cada tipo de promessa.
const QUEBRA_DA_PROMESSA := {
	PROMESSA_FRONTEIRA: ["cidade_perto"],
	PROMESSA_GUERRA: ["guerra_declarada"],
	PROMESSA_TROPAS: ["tropa_na_fronteira"],
	PROMESSA_TRATADO: ["denuncia", "guerra_declarada"],
}


# O eixo dominante do lider diz o que ele cobra do jogador.
static func tipo_de_promessa(dominante: String) -> String:
	match dominante:
		"expansao", "ecologia":
			return PROMESSA_FRONTEIRA
		"militar", "fe":
			return PROMESSA_GUERRA
		"ciencia", "industria":
			return PROMESSA_TROPAS
		"cultura", "comercio":
			return PROMESSA_TRATADO
	return PROMESSA_TRATADO


# Eixo dominante do perfil. Empate resolve pela ordem de EIXOS, que e estavel.
static func eixo_dominante(eixos: Dictionary) -> String:
	var escolhido := ""
	var maior := -1
	for eixo in EIXOS:
		var valor := int(eixos.get(eixo, 0))
		if valor > maior:
			maior = valor
			escolhido = eixo
	return escolhido


# Faixa de opiniao: a tela mostra sempre o numero e a palavra, nunca so a cor.
static func faixa(opiniao: int) -> String:
	if opiniao < 20:
		return HOSTIL
	if opiniao < 40:
		return CAUTELOSO
	if opiniao < 60:
		return NEUTRO
	if opiniao < 80:
		return CORDIAL
	return ALIADO


# Relacao nova: neutralidade, memoria vazia, sem tratado, sem promessa e segredo oculto.
static func nova_relacao(lider_id: String, turno: int) -> Dictionary:
	return {
		"lider": lider_id,
		"opiniao": OPINIAO_INICIAL,
		"memoria": [],
		"promessa": {},
		"tratado": {"ativo": false, "desde": 0, "trava_ate": 0},
		"guerra": false,
		"segredo_revelado": false,
		"ultimo_tributo": 0,
		"ultima_acao": 0,
		"versao": 1,
		"criada_em": turno,
	}


# Acrescenta um registro na memoria, sem passar de MEMORIA_MAX: sai o mais antigo.
# Devolve falso quando o mesmo ato ja foi registrado neste turno, para uma acao repetida
# no mesmo turno nao contar duas vezes.
static func registrar(relacao: Dictionary, tipo_registro: String, peso: int, turno: int, texto: String) -> bool:
	var memoria: Array = relacao.get("memoria", [])
	# Varre a memoria inteira, e nao so o ultimo registro: sem isso dois atos iguais no
	# mesmo turno contariam duas vezes so porque outro ato entrou no meio.
	for bruto in memoria:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var antigo: Dictionary = bruto
		if String(antigo.get("tipo", "")) == tipo_registro and int(antigo.get("turno", -1)) == turno:
			return false
	memoria.append({"tipo": tipo_registro, "turno": turno, "peso": peso, "texto": texto})
	while memoria.size() > MEMORIA_MAX:
		memoria.pop_front()
	relacao["memoria"] = memoria
	return true


# Peso de um registro hoje: metade a cada 20 turnos. O sinal se mantem, o tamanho nao.
static func peso_decaido(registro: Dictionary, turno_atual: int) -> int:
	var peso := int(registro.get("peso", 0))
	var idade := maxi(0, turno_atual - int(registro.get("turno", 0)))
	if idade == 0 or peso == 0:
		return peso
	var fator := pow(0.5, float(idade) / float(TURNOS_DE_MEIA_VIDA))
	var decaido := int(round(float(peso) * fator))
	# Arredondar para zero apagaria o registro da tela antes de ele sair da memoria.
	if decaido == 0:
		return 1 if peso > 0 else -1
	return decaido


# Soma da memoria com decaimento, respeitando o teto de dano.
static func total_da_memoria(relacao: Dictionary, turno_atual: int) -> int:
	var total := 0
	for bruto in relacao.get("memoria", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		total += peso_decaido(bruto, turno_atual)
	return maxi(total, TETO_DE_DANO)


# Opiniao completa hoje: base, perfil, politica e memoria. E a mesma conta que `avaliar`
# faz, exposta para quem so quer o numero. `dono_do_lider` diz de quem e a relacao: 1 e o
# rival de sempre, e e o padrao para nao mudar nenhuma chamada antiga.
static func opiniao_atual(retrato: Dictionary, relacao: Dictionary, lider: Dictionary, turno_atual: int, dono_do_lider := 1) -> int:
	return int(avaliar(retrato, relacao, lider, turno_atual, dono_do_lider)["opiniao"])


# ---------------------------------------------------------------- leitura do retrato

# Fatos do retrato que o perfil do lider compara, por dono. Tudo que a personalidade le
# sai daqui: se um fato nao existe no retrato, ele vira zero e a frase diz isso.
static func fatos(retrato: Dictionary, dono: int) -> Dictionary:
	var cidades := 0
	var populacao := 0
	var tiles := 0
	for bruto in retrato.get("cidades", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = bruto
		if int(c.get("dono", -1)) != dono:
			continue
		cidades += 1
		populacao += int(c.get("populacao", 0))
		tiles += (c.get("tiles", []) as Array).size()
	var militares := 0
	var unidades := 0
	for bruto in retrato.get("unidades", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var u: Dictionary = bruto
		if int(u.get("dono", -1)) != dono:
			continue
		unidades += 1
		if String(u.get("classe", "militar")) != "civil":
			militares += 1
	var tecnologias := 0
	var cultura := 0
	var ouro := 0
	for bruto in retrato.get("jogadores", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var j: Dictionary = bruto
		if int(j.get("id", -1)) != dono:
			continue
		cultura = int(j.get("cultura_total", j.get("cultura", 0)))
		ouro = int(j.get("ouro", 0))
	var pesquisa: Dictionary = retrato.get("pesquisa", {})
	var p = pesquisa.get(dono, pesquisa.get(str(dono), {}))
	if typeof(p) == TYPE_DICTIONARY:
		tecnologias = (p.get("concluidas", []) as Array).size()
	return {
		"cidades": cidades, "populacao": populacao, "tiles": tiles,
		"unidades": unidades, "militares": militares,
		"tecnologias": tecnologias, "cultura": cultura, "ouro": ouro,
	}


# Um eixo vira uma leitura de -5 a +5 (antes do peso do eixo): o quanto o jogador agrada
# o lider naquele assunto. `v` e a comparacao crua em -1 a +1 e o texto explica o numero.
static func _leitura(eixo: String, v: float, texto: String) -> Dictionary:
	return {"eixo": eixo, "v": clampf(v, -1.0, 1.0), "texto": texto}


static func _comparar(nome_nosso: String, nosso: int, dele: int, escala: float, gosta_de_estar_acima: bool, genero := "m") -> Dictionary:
	var diferenca := float(nosso - dele) if gosta_de_estar_acima else float(dele - nosso)
	var v := clampf(diferenca / escala, -1.0, 1.0)
	var texto := "%s: você tem %d e %s tem %d." % [nome_nosso, nosso, o_ele(genero), dele]
	return {"v": v, "texto": texto}


# Leitura do jogador em cada um dos oito eixos, na voz do sistema (a tela mostra o texto).
# O jogador e sempre o dono 0; o outro lado e `dono_do_lider`, que e 1 quando a partida tem
# dois donos e passa a ser 2, 3... quando a mesa cresce. A conta nao muda com o numero: o
# perfil compara os fatos do jogador com os fatos do dono da relacao.
static func leituras(retrato: Dictionary, relacao: Dictionary, dono_do_lider := 1, genero := "m") -> Dictionary:
	var meus: Dictionary = fatos(retrato, 0)
	# `alheios` e nao `dele`: o pronome virou funcao deste arquivo, e um local com o mesmo
	# nome esconde a funcao em toda a funcao.
	var alheios: Dictionary = fatos(retrato, int(dono_do_lider))
	var guerra := bool(relacao.get("guerra", false))
	var tratado: Dictionary = relacao.get("tratado", {})
	var com_tratado := bool(tratado.get("ativo", false))
	var tem_tributo := int(relacao.get("ultimo_tributo", 0)) > 0
	var saida := {}

	var cidades := _comparar("Cidades", int(meus["cidades"]), int(alheios["cidades"]), 3.0, false, genero)
	saida["expansao"] = _leitura("expansao", float(cidades["v"]), String(cidades["texto"]))
	var militares := _comparar("Unidades militares", int(meus["militares"]), int(alheios["militares"]), 4.0, false, genero)
	saida["militar"] = _leitura("militar", float(militares["v"]), String(militares["texto"]))
	var tecnologias := _comparar("Tecnologias", int(meus["tecnologias"]), int(alheios["tecnologias"]), 3.0, true, genero)
	saida["ciencia"] = _leitura("ciencia", float(tecnologias["v"]), String(tecnologias["texto"]))
	var populacao := _comparar("População", int(meus["populacao"]), int(alheios["populacao"]), 6.0, true, genero)
	saida["industria"] = _leitura("industria", float(populacao["v"]), String(populacao["texto"]))

	var cultura := int(meus["cultura"])
	saida["cultura"] = _leitura("cultura", (float(cultura) - 120.0) / 180.0,
		"Cultura acumulada sua: %d." % cultura)

	saida["fe"] = _leitura("fe", -1.0 if guerra else (0.6 if com_tratado else 0.0),
		"%s reza pela paz: %s." % [ele(genero),
			("você está em guerra com " + o_ele(genero)) if guerra
			else ("há tratado em vigor" if com_tratado else "nem tratado, nem guerra")])

	saida["comercio"] = _leitura("comercio",
		1.0 if com_tratado else (0.2 if tem_tributo else -0.3),
		"Comércio: %s." % ("rota e tratado abertos" if com_tratado
			else ("tributo recente" if tem_tributo else "nenhuma rota aberta")))

	var excesso := maxi(0, int(meus["cidades"]) - 3)
	saida["ecologia"] = _leitura("ecologia", 1.0 - float(excesso) / 2.0,
		"Cidades suas: %d; a partir da quarta o território pesa." % int(meus["cidades"]))
	return saida


# Traco: soma ponderada das oito leituras pelo perfil do lider. Cada eixo rende no maximo
# 5 pontos, entao o perfil inteiro rende de -40 a +40.
static func traco(retrato: Dictionary, relacao: Dictionary, eixos: Dictionary, dono_do_lider := 1, genero := "m") -> Dictionary:
	var leituras_do_jogador: Dictionary = leituras(retrato, relacao, dono_do_lider, genero)
	var linhas := []
	var total := 0
	for eixo in EIXOS:
		var valor := int(eixos.get(eixo, 0))
		var leitura: Dictionary = leituras_do_jogador.get(eixo, {})
		var v := float(leitura.get("v", 0.0))
		var peso := float(valor) / 10.0
		var delta := int(round(v * 5.0 * peso))
		if delta == 0:
			continue
		total += delta
		linhas.append({
			"eixo": eixo, "delta": delta,
			"texto": "%s (%s %d): %s" % [
				"Gosta" if delta > 0 else "Não gosta", eixo, valor, String(leitura.get("texto", ""))],
		})
	return {"total": clampi(total, -40, 40), "linhas": linhas}


# Estado politico: o que ja existe entre os dois, sem depender de ato nenhum.
static func politica(relacao: Dictionary, genero := "m") -> Dictionary:
	var linhas := []
	var total := 0
	if bool(relacao.get("guerra", false)):
		linhas.append({"delta": -30, "texto": "Vocês estão em guerra."})
		total -= 30
	var tratado: Dictionary = relacao.get("tratado", {})
	if bool(tratado.get("ativo", false)):
		linhas.append({"delta": PESO_TRATADO, "texto": "Há tratado em vigor desde o turno %d." % int(tratado.get("desde", 0))})
		total += PESO_TRATADO
	var trava := int(tratado.get("trava_ate", 0))
	if trava > 0:
		linhas.append({"delta": -6, "texto": "%s não assina tratado novo até o turno %d." % [ele(genero), trava]})
		total -= 6
	if int(relacao.get("ultimo_tributo", 0)) > 0:
		linhas.append({"delta": PESO_TRIBUTO, "texto": "Você pagou tributo no turno %d." % int(relacao.get("ultimo_tributo", 0))})
		total += PESO_TRIBUTO
	return {"total": total, "linhas": linhas}


# Avaliacao completa: numero, faixa e a lista de motivos que a tela mostra. `dono_do_lider`
# escolhe de qual dono da IA sao os fatos comparados, e o padrao 1 mantem a avaliacao de dois
# donos identica a de antes.
static func avaliar(retrato: Dictionary, relacao: Dictionary, lider: Dictionary, turno_atual: int, dono_do_lider := 1) -> Dictionary:
	var eixos: Dictionary = lider.get("eixos", {})
	var genero := genero_de(lider)
	var perfil: Dictionary = traco(retrato, relacao, eixos, dono_do_lider, genero)
	var estado: Dictionary = politica(relacao, genero)
	var da_memoria := total_da_memoria(relacao, turno_atual)
	var opiniao := clampi(OPINIAO_INICIAL + int(perfil["total"]) + int(estado["total"]) + da_memoria,
		OPINIAO_MIN, OPINIAO_MAX)
	var motivos := []
	for bruto in perfil["linhas"]:
		var linha: Dictionary = bruto
		motivos.append({"turno": turno_atual, "delta": int(linha["delta"]), "texto": String(linha["texto"])})
	for bruto in estado["linhas"]:
		var linha: Dictionary = bruto
		motivos.append({"turno": turno_atual, "delta": int(linha["delta"]), "texto": String(linha["texto"])})
	for bruto in relacao.get("memoria", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var registro: Dictionary = bruto
		var peso := peso_decaido(registro, turno_atual)
		if peso == 0:
			continue
		motivos.append({
			"turno": int(registro.get("turno", 0)), "delta": peso,
			"texto": "%s (turno %d, hoje vale %d)" % [
				String(registro.get("texto", "")), int(registro.get("turno", 0)), peso],
		})
	# Ordem por tamanho do efeito: o que mais pesou aparece primeiro, e a tela corta em 8.
	motivos.sort_custom(func(a, b) -> bool: return absi(int(a["delta"])) > absi(int(b["delta"])))
	while motivos.size() > 8:
		motivos.pop_back()
	return {
		"lider": String(relacao.get("lider", "")),
		"opiniao": opiniao,
		"faixa": faixa(opiniao),
		"perfil": int(perfil["total"]),
		"memoria": da_memoria,
		"politica": int(estado["total"]),
		"motivos": motivos,
		"promessa": verificar_promessa(relacao, turno_atual),
	}


# ---------------------------------------------------------------- promessa

# A promessa fica pendente ate o prazo vencer. Ela e quebrada por um registro de memoria
# do tipo proibido dentro da janela, e cumprida quando o prazo passa sem quebra.
static func verificar_promessa(relacao: Dictionary, turno_atual: int) -> Dictionary:
	var promessa: Dictionary = relacao.get("promessa", {})
	if promessa.is_empty():
		return {}
	var tipo := String(promessa.get("tipo", ""))
	var inicio := int(promessa.get("inicio", 0))
	var prazo := int(promessa.get("prazo", 0))
	var fim := inicio + prazo
	var proibidos: Array = QUEBRA_DA_PROMESSA.get(tipo, [])
	var quebrada_em := 0
	for bruto in relacao.get("memoria", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var registro: Dictionary = bruto
		var quando := int(registro.get("turno", 0))
		if quando < inicio or quando > fim:
			continue
		if proibidos.has(String(registro.get("tipo", ""))) and quebrada_em == 0:
			quebrada_em = quando
	var estado := "correndo"
	var faltam := maxi(0, fim - turno_atual)
	if quebrada_em > 0:
		estado = "quebrada"
	elif turno_atual > fim:
		estado = "cumprida"
		faltam = 0
	return {
		"tipo": tipo, "inicio": inicio, "prazo": prazo, "fim": fim,
		"estado": estado, "faltam": faltam, "quebrada_em": quebrada_em,
		"texto": String(promessa.get("texto", "")),
	}


# Fecha a promessa que venceu: cumprida credita, quebrada penaliza e trava tratado.
# Devolve os eventos do turno, para a barra de avisos contar o que aconteceu.
static func fechar_promessas(relacao: Dictionary, lider: Dictionary, turno_atual: int) -> Array:
	var eventos := []
	var promessa: Dictionary = verificar_promessa(relacao, turno_atual)
	if promessa.is_empty():
		return eventos
	var estado := String(promessa.get("estado", ""))
	# O aviso fala da relação, e não do personagem: o sujeito aqui é o nome da nação
	# ("Roma", "Os Estados Unidos", "Egito"), que tem gênero e número próprios e não caberia
	# num adjetivo que só sabe escolher entre "satisfeito" e "satisfeita".
	if estado == "cumprida" and not bool(relacao.get("promessa_fechada", false)):
		relacao["promessa_fechada"] = true
		registrar(relacao, "promessa_cumprida", PESO_PROMESSA_CUMPRIDA, turno_atual,
			"Você cumpriu a promessa feita a %s." % String(lider.get("nome", "ele")))
		eventos.append("Você cumpriu a promessa: a opinião de %s subiu." % String(lider.get("nome", "ele")))
	elif estado == "quebrada" and not bool(relacao.get("promessa_fechada", false)):
		relacao["promessa_fechada"] = true
		registrar(relacao, "promessa_quebrada", PESO_PROMESSA_QUEBRADA, turno_atual,
			"Você quebrou a promessa feita a %s." % String(lider.get("nome", "ele")))
		var tratado: Dictionary = relacao.get("tratado", {})
		tratado["ativo"] = false
		tratado["trava_ate"] = turno_atual + TRAVA_DE_TRATADO
		relacao["tratado"] = tratado
		relacao["segredo_revelado"] = true
		eventos.append("Você quebrou a promessa: a opinião de %s caiu e o segredo foi revelado." % String(lider.get("nome", "ele")))
	return eventos


static func propor_promessa(relacao: Dictionary, lider: Dictionary, turno_atual: int) -> Dictionary:
	var dominante := eixo_dominante(lider.get("eixos", {}))
	return {
		"tipo": tipo_de_promessa(dominante),
		"inicio": turno_atual,
		"prazo": int(lider.get("prazo_promessa", 10)),
		"texto": String(lider.get("promessa", "")),
	}


# ---------------------------------------------------------------- acoes

static func aceitaria(retrato: Dictionary, relacao: Dictionary, lider: Dictionary, acao: String, turno_atual: int, dono_do_lider := 1) -> Dictionary:
	var avaliacao: Dictionary = avaliar(retrato, relacao, lider, turno_atual, dono_do_lider)
	var opiniao := int(avaliacao["opiniao"])
	var tratado: Dictionary = relacao.get("tratado", {})
	var com_tratado := bool(tratado.get("ativo", false))
	var guerra := bool(relacao.get("guerra", false))
	var trava := int(tratado.get("trava_ate", 0))
	var genero := genero_de(lider)
	match acao:
		TRATADO:
			if com_tratado:
				return {"ok": false, "motivo": "O tratado com %s já está em vigor." % String(lider.get("nome", "ele"))}
			if guerra:
				return {"ok": false, "motivo": "%s não assina tratado em guerra. Faça a paz primeiro." % ele(genero)}
			if trava > turno_atual:
				return {"ok": false, "motivo": "%s não assina tratado até o turno %d, porque você quebrou uma promessa." % [ele(genero), trava]}
			if opiniao < 40:
				return {"ok": false, "motivo": "%s recusa tratado: a opinião %s sobre você é %d (%s)." % [ele(genero), dele(genero), opiniao, faixa(opiniao)]}
			return {"ok": true, "motivo": "%s aceita o tratado." % ele(genero), "custo": CUSTO_DO_TRATADO}
		TRIBUTO:
			# Um tributo por turno: sem isso o jogador compraria opinião pagando 15 de ouro
			# quantas vezes quisesse dentro do mesmo turno.
			if int(relacao.get("ultimo_tributo", 0)) == turno_atual:
				return {"ok": false, "motivo": "Você já pagou tributo neste turno."}
			# O ouro do jogador mora no retrato por jogador, não na raiz do retrato.
			if int(fatos(retrato, 0).get("ouro", 0)) <= 0:
				return {"ok": false, "motivo": "Você não tem ouro para o tributo."}
			return {"ok": true, "motivo": "%s aceita o tributo." % ele(genero), "custo": CUSTO_DO_TRIBUTO}
		PROMETER:
			var promessa: Dictionary = verificar_promessa(relacao, turno_atual)
			if not promessa.is_empty() and String(promessa.get("estado", "")) == "correndo":
				return {"ok": false, "motivo": "Já existe uma promessa correndo com %s." % o_ele(genero)}
			return {"ok": true, "motivo": "%s aceita a promessa." % ele(genero), "custo": 0}
		RECUSAR:
			var pendente: Dictionary = verificar_promessa(relacao, turno_atual)
			if pendente.is_empty() or String(pendente.get("estado", "")) != "correndo":
				return {"ok": false, "motivo": "Não há promessa pendente para recusar."}
			return {"ok": true, "motivo": "Você recusa a promessa.", "custo": 0}
		DENUNCIA:
			if not com_tratado:
				return {"ok": false, "motivo": "Não há tratado para denunciar."}
			return {"ok": true, "motivo": "Você denuncia o tratado.", "custo": 0}
		GUERRA:
			if guerra:
				return {"ok": false, "motivo": "Você já está em guerra com %s." % o_ele(genero)}
			return {"ok": true, "motivo": "Você declara guerra.", "custo": 0}
	return {"ok": false, "motivo": "Ação desconhecida."}


# Aplica a acao na relacao. Nao mexe em ouro nem em tropa: quem controla recurso e a
# partida, e o modulo devolve o custo para ela cobrar.
static func aplicar(retrato: Dictionary, relacao: Dictionary, lider: Dictionary, acao: String, turno_atual: int) -> Dictionary:
	var permissao: Dictionary = aceitaria(retrato, relacao, lider, acao, turno_atual)
	if not bool(permissao.get("ok", false)):
		return {"ok": false, "motivo": String(permissao.get("motivo", "")), "custo": 0, "eventos": []}
	var nome := String(lider.get("nome", "ele"))
	var eventos := []
	var tratado: Dictionary = relacao.get("tratado", {})
	match acao:
		TRATADO:
			tratado["ativo"] = true
			tratado["desde"] = turno_atual
			relacao["tratado"] = tratado
			relacao["guerra"] = false
			registrar(relacao, "tratado_aberto", PESO_TRATADO, turno_atual, "Você assinou tratado com %s." % nome)
			eventos.append("Tratado assinado com %s no turno %d." % [nome, turno_atual])
		TRIBUTO:
			relacao["ultimo_tributo"] = turno_atual
			registrar(relacao, "tributo", PESO_TRIBUTO, turno_atual, "Você pagou tributo a %s." % nome)
			eventos.append("Tributo pago a %s no turno %d." % [nome, turno_atual])
		PROMETER:
			relacao["promessa"] = propor_promessa(relacao, lider, turno_atual)
			relacao["promessa_fechada"] = false
			eventos.append("Promessa aceita com %s: %s" % [nome, String(lider.get("promessa", ""))])
		RECUSAR:
			relacao["promessa"] = {}
			relacao["promessa_fechada"] = true
			registrar(relacao, "promessa_recusada", PESO_PROMESSA_RECUSADA, turno_atual, "Você recusou a promessa de %s." % nome)
			eventos.append("Você recusou a promessa de %s." % nome)
		DENUNCIA:
			tratado["ativo"] = false
			tratado["trava_ate"] = turno_atual + TRAVA_DE_TRATADO
			relacao["tratado"] = tratado
			registrar(relacao, "denuncia", PESO_DENUNCIA, turno_atual, "Você denunciou o tratado com %s." % nome)
			eventos.append("Tratado com %s denunciado no turno %d." % [nome, turno_atual])
		GUERRA:
			tratado["ativo"] = false
			tratado["trava_ate"] = turno_atual + TRAVA_DE_TRATADO
			relacao["tratado"] = tratado
			relacao["guerra"] = true
			registrar(relacao, "guerra_declarada", PESO_GUERRA, turno_atual, "Você declarou guerra a %s." % nome)
			eventos.append("Guerra declarada a %s no turno %d." % [nome, turno_atual])
	relacao["ultima_acao"] = turno_atual
	return {
		"ok": true, "motivo": String(permissao.get("motivo", "")),
		"custo": int(permissao.get("custo", 0)), "eventos": eventos,
	}


# Ataque sem declaracao: a partida registra aqui e a relacao passa a guerra.
static func registrar_ataque(relacao: Dictionary, lider: Dictionary, turno_atual: int) -> void:
	var nome := String(lider.get("nome", "ele"))
	relacao["guerra"] = true
	var tratado: Dictionary = relacao.get("tratado", {})
	if bool(tratado.get("ativo", false)):
		tratado["ativo"] = false
		tratado["trava_ate"] = turno_atual + TRAVA_DE_TRATADO
		relacao["tratado"] = tratado
		registrar(relacao, "denuncia", PESO_DENUNCIA, turno_atual,
			"Você rompeu o tratado ao atacar %s." % nome)
	registrar(relacao, "ataque", PESO_ATAQUE, turno_atual, "Você atacou %s." % nome)


static func registrar_cidade_fundada(relacao: Dictionary, lider: Dictionary, turno_atual: int, perto: bool, nome_da_cidade: String) -> bool:
	if not perto:
		return false
	return registrar(relacao, "cidade_perto", PESO_CIDADE_PERTO, turno_atual,
		"Você fundou %s perto da fronteira %s." % [nome_da_cidade, dele(genero_de(lider))])


static func registrar_tropa_na_fronteira(relacao: Dictionary, lider: Dictionary, turno_atual: int) -> bool:
	return registrar(relacao, "tropa_na_fronteira", PESO_CIDADE_PERTO, turno_atual,
		"Há unidade sua dentro da fronteira %s." % dele(genero_de(lider)))


static func registrar_cidade_capturada(relacao: Dictionary, lider: Dictionary, turno_atual: int, nome_da_cidade: String) -> void:
	relacao["guerra"] = true
	registrar(relacao, "cidade_capturada", PESO_CIDADE_CAPTURADA, turno_atual,
		"Você tomou %s %s." % [nome_da_cidade, dele(genero_de(lider))])


# O que a tela de diplomacia desenha. Sem estado escondido: o texto de cada motivo ja vem
# pronto e a tela nao recalcula opiniao. `dono_do_lider` diz de quem e a relacao, e o padrao 1
# e o rival de sempre.
static func resumo(retrato: Dictionary, relacao: Dictionary, lider: Dictionary, turno_atual: int, dono_do_lider := 1) -> Dictionary:
	var avaliacao: Dictionary = avaliar(retrato, relacao, lider, turno_atual, dono_do_lider)
	var acoes := {}
	for acao in ACOES:
		acoes[acao] = aceitaria(retrato, relacao, lider, acao, turno_atual, dono_do_lider)
	var tratado: Dictionary = relacao.get("tratado", {})
	var segredo := String(lider.get("segredo", ""))
	return {
		"lider": String(lider.get("id", "")),
		"nome": String(lider.get("nome", "")),
		"titulo": String(lider.get("titulo", "")),
		"eixos": lider.get("eixos", {}),
		"dominante": eixo_dominante(lider.get("eixos", {})),
		"opiniao": int(avaliacao["opiniao"]),
		"faixa": String(avaliacao["faixa"]),
		"motivos": avaliacao["motivos"],
		"promessa": avaliacao["promessa"],
		"promessa_proposta": String(lider.get("promessa", "")),
		"segredo": segredo if bool(relacao.get("segredo_revelado", false)) else "",
		"segredo_revelado": bool(relacao.get("segredo_revelado", false)),
		"tratado_ativo": bool(tratado.get("ativo", false)),
		"tratado_desde": int(tratado.get("desde", 0)),
		"trava_ate": int(tratado.get("trava_ate", 0)),
		"guerra": bool(relacao.get("guerra", false)),
		"acoes": acoes,
	}
