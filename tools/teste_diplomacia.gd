extends SceneTree
# Prova da fase 7: as oito nações e os dezesseis perfis de lider (dois por nação), memoria com
# decaimento, opiniao em cinco faixas, promessa verificavel com prazo, tratado com trava, as seis
# acoes e a integracao com a partida (comando de diplomacia, ataque barrado por tratado, save com
# relacao).
# Roda sem tela:
# Godot --headless --path . --script tools/teste_diplomacia.gd --quit

const DIPLOMACIA := preload("res://scripts/sim/diplomacia.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const ARQUIVO_LIDERES := "res://data/sim/lideres.json"
const ARQUIVO_POVOS := "res://data/sim/povos.json"

# Cor, emblema, adorno e silhueta sao desenho, mas moram no dado pelo mesmo motivo que
# o eixo: a tela le daqui em vez de inventar, e o lider sem identidade visual fica sem
# como aparecer no cartao. O campo `povo` e o que prende o lider a nacao dele: sao duas
# escolhas na tela de partida nova, e sem esta chave o lider nao teria de quem ser.
const CAMPOS_DO_LIDER := ["id", "nome", "povo", "titulo", "genero", "cor", "papel_cor", "emblema",
	"adorno", "silhueta", "eixos", "promessa", "prazo_promessa", "segredo"]
# Campos da nacao. A unidade exclusiva mora no arquivo de povos: e a nacao que a tem, e nao
# o lider, porque trocar de lider nao pode trocar a peca que o povo constroi. Os nomes das
# cidades tambem sao da nacao: e por eles que a cidade do Brasil nao se chama Roma.
const CAMPOS_DO_POVO := ["id", "nome", "cor", "papel_cor", "emblema", "unidade_exclusiva", "cidades", "resumo"]
const PAPEIS_DA_COR := ["texto", "marca"]
const CINCO_FAIXAS := ["hostil", "cauteloso", "neutro", "cordial", "aliado"]

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 1183

var provas := 0
var falhas := 0
var lideres_do_arquivo := []
var povos_do_arquivo := []


func _initialize() -> void:
	print("== teste da diplomacia ==")
	_conferir_dados()
	_conferir_constantes()
	_conferir_relacao_nova()
	_conferir_tipo_de_promessa()
	_conferir_faixas()
	_conferir_memoria()
	_conferir_leituras()
	_conferir_traco()
	_conferir_politica()
	_conferir_avaliacao()
	_conferir_promessa()
	_conferir_acoes()
	_conferir_resumo()
	_conferir_generos()
	_conferir_partida()
	_conferir_salvar()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DA DIPLOMACIA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DA DIPLOMACIA FALHOU")
		quit(1)
	else:
		print("TESTE DA DIPLOMACIA OK")
		quit(0)


# ------------------------------------------------------------------ instrumentos

func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _igual(esperado: Variant, veio: Variant, texto: String) -> void:
	_ok(esperado == veio, "%s, esperado %s e veio %s" % [texto, str(esperado), str(veio)])


func _entre(valor: int, minimo: int, maximo: int, texto: String) -> void:
	_ok(valor >= minimo and valor <= maximo, "%s, veio %d" % [texto, valor])


func _erro(texto: String, veio: Variant) -> void:
	_ok(false, "%s, veio %s" % [texto, str(veio)])


func _tem_em_dash(texto: String) -> bool:
	return texto.find(String.chr(0x2014)) != -1


# ------------------------------------------------------------------ montagem

func _eixos(dominante: String = "", valor: int = 0) -> Dictionary:
	var eixos := {}
	for eixo in DIPLOMACIA.EIXOS:
		eixos[eixo] = valor if eixo == dominante else 0
	return eixos


func _eixos_uniformes(valor: int) -> Dictionary:
	var eixos := {}
	for eixo in DIPLOMACIA.EIXOS:
		eixos[eixo] = valor
	return eixos


func _lider(eixos: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var perfil := {
		"id": "lider_de_teste",
		"nome": "Lider de Teste",
		"titulo": "Senhor do Teste",
		"eixos": eixos,
		"promessa": "Prometo nao atacar sua fronteira.",
		"prazo_promessa": 10,
		"segredo": "Segredo de teste guardado ha anos.",
	}
	for chave in extra.keys():
		perfil[chave] = extra[chave]
	return perfil


func _jogador(id: int, ouro: int = 40, cultura: int = 120) -> Dictionary:
	return {
		"id": id, "nome": "Jogador %d" % id, "cor": "verde", "ouro": ouro,
		"ciencia": 1, "cultura": cultura, "cultura_total": cultura,
	}


func _cidade(dono: int, nome: String, populacao: int = 2, casas: int = 7) -> Dictionary:
	var tiles := []
	for i in casas:
		tiles.append(Vector2i(i, dono))
	return {
		"id": 100 + dono * 10 + nome.length(), "dono": dono, "nome": nome,
		"populacao": populacao, "tiles": tiles,
	}


# Mundo equilibrado: dois lados iguais em cidade, tropa, populacao e tecnologia.
func _retrato_base() -> Dictionary:
	var cidades := [
		_cidade(0, "Norte"), _cidade(0, "Sul"),
		_cidade(1, "Leste"), _cidade(1, "Oeste"),
	]
	var unidades := []
	for i in 2:
		unidades.append({"dono": 0, "classe": "militar"})
		unidades.append({"dono": 1, "classe": "militar"})
	return {
		"turno": 10,
		"jogadores": [_jogador(0), _jogador(1)],
		"cidades": cidades,
		"unidades": unidades,
		"pesquisa": {
			0: {"concluidas": ["agricultura"]},
			1: {"concluidas": ["agricultura"]},
		},
	}


# ------------------------------------------------------------------ 1: dados

func _conferir_dados() -> void:
	var bytes := FileAccess.get_file_as_bytes(ARQUIVO_LIDERES)
	_ok(bytes.size() > 0, "lideres.json existe e tem conteudo")
	_ok(bytes.size() > 3 and bytes[0] == 0x5B, "lideres.json comeca em lista, sem BOM")
	_ok(bytes.size() > 3 and not (bytes[0] == 0xEF and bytes[1] == 0xBB and bytes[2] == 0xBF),
		"lideres.json sem BOM de UTF-8")
	var texto := bytes.get_string_from_utf8()
	_ok(not _tem_em_dash(texto), "lideres.json sem travessao")
	_ok(texto.find("\t") == -1, "lideres.json sem tabulacao")
	var dados = JSON.parse_string(texto)
	if typeof(dados) != TYPE_ARRAY:
		_erro("lideres.json deveria ser uma lista", typeof(dados))
		return
	lideres_do_arquivo = dados
	_igual(16, lideres_do_arquivo.size(), "dezesseis lideres no arquivo")

	# O catalogo de nações é o outro lado da escolha da partida nova: o líder pertence a uma
	# nação, e a unidade exclusiva é dela. Antes desta fase eram oito líderes e a nação era o
	# próprio líder; a prova de oito itens virou oito nações mais dezesseis líderes.
	var regex := RegEx.new()
	regex.compile("^[a-z][a-z0-9_]*$")
	var regex_cor := RegEx.new()
	regex_cor.compile("^#[0-9A-F]{6}$")
	var bytes_povos := FileAccess.get_file_as_bytes(ARQUIVO_POVOS)
	_ok(bytes_povos.size() > 0, "povos.json existe e tem conteudo")
	_ok(bytes_povos.size() > 3 and bytes_povos[0] == 0x5B, "povos.json comeca em lista, sem BOM")
	_ok(bytes_povos.size() > 3 and not (bytes_povos[0] == 0xEF and bytes_povos[1] == 0xBB
		and bytes_povos[2] == 0xBF), "povos.json sem BOM de UTF-8")
	var texto_povos := bytes_povos.get_string_from_utf8()
	_ok(not _tem_em_dash(texto_povos), "povos.json sem travessao")
	var dados_povos = JSON.parse_string(texto_povos)
	if typeof(dados_povos) != TYPE_ARRAY:
		_erro("povos.json deveria ser uma lista", typeof(dados_povos))
		return
	povos_do_arquivo = dados_povos
	_igual(8, povos_do_arquivo.size(), "oito nacoes no arquivo")
	var nacoes := {}
	var cores_das_nacoes := {}
	var emblemas_das_nacoes := {}
	for bruto_povo in povos_do_arquivo:
		if typeof(bruto_povo) != TYPE_DICTIONARY:
			_erro("cada nacao deveria ser um objeto", typeof(bruto_povo))
			continue
		var nacao_da_vez: Dictionary = bruto_povo
		var id_da_nacao := String(nacao_da_vez.get("id", ""))
		_ok(not nacoes.has(id_da_nacao), "id de nacao repetido: " + id_da_nacao)
		nacoes[id_da_nacao] = nacao_da_vez
		var chaves_da_nacao := nacao_da_vez.keys()
		chaves_da_nacao.sort()
		var esperadas_da_nacao: Array = CAMPOS_DO_POVO.duplicate()
		esperadas_da_nacao.sort()
		_igual(esperadas_da_nacao, chaves_da_nacao, "campos exatos da nacao " + id_da_nacao)
		_entre(String(nacao_da_vez.get("nome", "")).length(), 2, 30, "nome da nacao " + id_da_nacao)
		var cor_da_nacao := String(nacao_da_vez.get("cor", ""))
		_ok(regex_cor.search(cor_da_nacao) != null, "cor da nacao em #RRGGBB: " + id_da_nacao)
		var papel_da_nacao := String(nacao_da_vez.get("papel_cor", ""))
		_ok(PAPEIS_DA_COR.has(papel_da_nacao), "papel da cor da nacao em texto ou marca: " + id_da_nacao)
		var emblema_da_nacao := String(nacao_da_vez.get("emblema", ""))
		_ok(regex.search(emblema_da_nacao) != null, "emblema da nacao em snake_case: " + id_da_nacao)
		var exclusiva_da_nacao := String(nacao_da_vez.get("unidade_exclusiva", ""))
		_ok(regex.search(exclusiva_da_nacao) != null,
			"unidade exclusiva da nacao em snake_case: " + id_da_nacao)
		_entre(String(nacao_da_vez.get("resumo", "")).length(), 10, 200, "resumo da nacao " + id_da_nacao)
		_ok(not _tem_em_dash(String(nacao_da_vez.get("resumo", ""))),
			"resumo da nacao sem travessao: " + id_da_nacao)
		_ok(not cores_das_nacoes.has(cor_da_nacao), "cor repetida entre nações: " + id_da_nacao)
		cores_das_nacoes[cor_da_nacao] = id_da_nacao
		_ok(not emblemas_das_nacoes.has(emblema_da_nacao),
			"emblema repetido entre nações: " + id_da_nacao)
		emblemas_das_nacoes[emblema_da_nacao] = id_da_nacao

	var vistos := {}
	# Os dominantes ficam por nação: com dois líderes por nação, a unicidade global de eixo
	# deixou de caber (oito eixos para dezesseis líderes).
	var dominantes := {}
	var lideres_por_nacao := {}
	var cores := {}
	var emblemas := {}
	for bruto in lideres_do_arquivo:
		if typeof(bruto) != TYPE_DICTIONARY:
			_erro("cada lider deveria ser um objeto", typeof(bruto))
			continue
		var perfil: Dictionary = bruto
		var id := String(perfil.get("id", ""))
		_ok(regex.search(id) != null, "id de lider em snake_case: " + id)
		_ok(not vistos.has(id), "id de lider repetido: " + id)
		vistos[id] = true
		# O líder pertence a uma nação existente. Sem isto, trocar de líder na tela poderia
		# procurar uma nação que o catálogo não tem e a partida abriria sem unidade exclusiva.
		var nacao := String(perfil.get("povo", ""))
		_ok(nacoes.has(nacao), "o lider %s pertence a uma nacao do catalogo: \"%s\"" % [id, nacao])
		lideres_por_nacao[nacao] = int(lideres_por_nacao.get(nacao, 0)) + 1

		var chaves := perfil.keys()
		chaves.sort()
		var esperadas: Array = CAMPOS_DO_LIDER.duplicate()
		esperadas.sort()
		_igual(esperadas, chaves, "campos exatos do lider " + id)

		var nome := String(perfil.get("nome", ""))
		var titulo := String(perfil.get("titulo", ""))
		var promessa := String(perfil.get("promessa", ""))
		var segredo := String(perfil.get("segredo", ""))
		_entre(nome.length(), 2, 60, "nome do lider " + id)
		_entre(titulo.length(), 2, 60, "titulo do lider " + id)
		_entre(promessa.length(), 10, 160, "promessa do lider " + id)
		_entre(segredo.length(), 10, 160, "segredo do lider " + id)
		_ok(not _tem_em_dash(nome + titulo + promessa + segredo), "texto sem travessao: " + id)
		_entre(int(perfil.get("prazo_promessa", 0)), 5, 30, "prazo da promessa: " + id)

		var cor := String(perfil.get("cor", ""))
		_ok(regex_cor.search(cor) != null, "cor em #RRGGBB: " + id)
		_ok(not cores.has(cor), "cor repetida entre lideres: " + id)
		cores[cor] = id
		var papel := String(perfil.get("papel_cor", ""))
		_ok(PAPEIS_DA_COR.has(papel), "papel da cor em texto ou marca: " + id)
		var emblema := String(perfil.get("emblema", ""))
		_ok(regex.search(emblema) != null, "emblema em snake_case: " + id)
		# A forma separa os dois líderes da MESMA nação, não as nações entre si: são oito formas
		# para dezesseis líderes, e a repetição entre nações é de propósito, como diz validar.gd.
		# A unicidade global entre líderes que esta prova fazia antes deixou de valer.
		var emblemas_da_nacao: Array = emblemas.get(nacao, [])
		_ok(not emblemas_da_nacao.has(emblema),
			"emblema repetido na nacao %s: %s" % [nacao, emblema])
		emblemas_da_nacao.append(emblema)
		emblemas[nacao] = emblemas_da_nacao
		var adorno := String(perfil.get("adorno", ""))
		_ok(adorno.length() >= 3, "adorno de cabeca escrito: " + id)
		var silhueta := String(perfil.get("silhueta", ""))
		_ok(silhueta.length() >= 3, "silhueta escrita: " + id)

		var eixos: Dictionary = perfil.get("eixos", {})
		_igual(DIPLOMACIA.EIXOS.size(), eixos.size(), "oito eixos no lider " + id)
		for eixo in DIPLOMACIA.EIXOS:
			_ok(eixos.has(eixo), "eixo %s presente no lider %s" % [eixo, id])
			_entre(int(eixos.get(eixo, -1)), 0, 10, "eixo %s do lider %s entre 0 e 10" % [eixo, id])

		var dominante := DIPLOMACIA.eixo_dominante(eixos)
		_ok(dominante != "", "lider %s tem eixo dominante" % id)
		# A unicidade é dentro da nação: os dois líderes dela precisam de temperamentos
		# diferentes, senão a segunda escolha da tela de partida nova não muda nada.
		var dominantes_da_nacao: Array = dominantes.get(nacao, [])
		_ok(not dominantes_da_nacao.has(dominante),
			"eixo dominante repetido na nacao %s: %s" % [nacao, dominante])
		dominantes_da_nacao.append(dominante)
		dominantes[nacao] = dominantes_da_nacao
		_igual(9, int(eixos.get(dominante, -1)), "lider %s com dominante em 9" % id)
		var segundo := 0
		for eixo in DIPLOMACIA.EIXOS:
			if eixo != dominante:
				segundo = maxi(segundo, int(eixos.get(eixo, 0)))
		_ok(segundo < 9, "lider %s com um unico eixo em 9" % id)
	_igual(8, dominantes.size(), "as oito nações com eixo dominante registrado")
	# A prova antiga dizia que os oito líderes cobriam os oito eixos, um cada. Com dezesseis
	# líderes isso não cabe mais; o equivalente forte é a cobertura pelos oito líderes PADRÃO,
	# que são os primeiros da nação e os que a partida usa quando ninguém escolhe o líder.
	var padroes := {}
	for bruto_povo in povos_do_arquivo:
		var nacao_padrao := String(bruto_povo.get("id", ""))
		for bruto_lider in lideres_do_arquivo:
			if String(bruto_lider.get("povo", "")) != nacao_padrao:
				continue
			padroes[DIPLOMACIA.eixo_dominante(bruto_lider.get("eixos", {}))] = nacao_padrao
			break
	_igual(DIPLOMACIA.EIXOS.size(), padroes.size(),
		"os oito lideres padrao cobrem os oito eixos, um por nacao")
	for nacao_chave in nacoes:
		_igual(2, int(lideres_por_nacao.get(nacao_chave, 0)),
			"a nacao %s tem dois lideres para escolher" % nacao_chave)
		_ok(dominantes.has(nacao_chave), "a nacao %s tem eixo dominante nos lideres" % nacao_chave)
	var soma_dos_lideres := 0
	for nacao_chave in lideres_por_nacao:
		soma_dos_lideres += int(lideres_por_nacao[nacao_chave])
	_igual(lideres_do_arquivo.size(), soma_dos_lideres, "todo lider pertence a uma nacao")
	var formas := {}
	for nacao_chave in emblemas:
		for forma in emblemas[nacao_chave]:
			formas[forma] = true
	_igual(8, formas.size(), "oito formas de emblema para dezesseis lideres")


# ------------------------------------------------------------------ 2: constantes

func _conferir_constantes() -> void:
	_igual(8, DIPLOMACIA.EIXOS.size(), "oito eixos")
	var vistos := {}
	for eixo in DIPLOMACIA.EIXOS:
		_ok(not vistos.has(eixo), "eixo repetido: " + eixo)
		vistos[eixo] = true
	_igual(6, DIPLOMACIA.ACOES.size(), "seis acoes diplomaticas")
	for acao in [DIPLOMACIA.TRATADO, DIPLOMACIA.TRIBUTO, DIPLOMACIA.PROMETER,
			DIPLOMACIA.RECUSAR, DIPLOMACIA.DENUNCIA, DIPLOMACIA.GUERRA]:
		_ok(DIPLOMACIA.ACOES.has(acao), "acao listada: " + acao)
	_igual(0, DIPLOMACIA.OPINIAO_MIN, "opiniao minima")
	_igual(100, DIPLOMACIA.OPINIAO_MAX, "opiniao maxima")
	_igual(50, DIPLOMACIA.OPINIAO_INICIAL, "opiniao inicial")
	_ok(DIPLOMACIA.TETO_DE_DANO < 0, "teto de dano negativo")
	_igual(12, DIPLOMACIA.MEMORIA_MAX, "memoria de 12 registros")
	_igual(20, DIPLOMACIA.TURNOS_DE_MEIA_VIDA, "meia vida de 20 turnos")
	_igual(20, DIPLOMACIA.TRAVA_DE_TRATADO, "trava de tratado de 20 turnos")
	_ok(DIPLOMACIA.PESO_TRATADO > 0, "tratado soma")
	_ok(DIPLOMACIA.PESO_ATAQUE < 0, "ataque subtrai")
	_ok(DIPLOMACIA.PESO_GUERRA < DIPLOMACIA.PESO_ATAQUE, "guerra pesa mais que ataque")
	_ok(DIPLOMACIA.PESO_PROMESSA_QUEBRADA < DIPLOMACIA.PESO_DENUNCIA, "promessa quebrada pesa mais que denuncia")
	_ok(DIPLOMACIA.PESO_PROMESSA_CUMPRIDA > 0, "promessa cumprida soma")
	_igual(4, DIPLOMACIA.QUEBRA_DA_PROMESSA.size(), "quatro tipos de promessa")


# ------------------------------------------------------------------ 3: relacao nova

func _conferir_relacao_nova() -> void:
	var r := DIPLOMACIA.nova_relacao("rainha_do_rio", 5)
	_igual("rainha_do_rio", String(r.get("lider", "")), "relacao guarda o lider")
	_igual(DIPLOMACIA.OPINIAO_INICIAL, int(r.get("opiniao", -1)), "relacao comeca neutra")
	_igual(0, (r.get("memoria", []) as Array).size(), "relacao comeca sem memoria")
	_igual(0, (r.get("promessa", {}) as Dictionary).size(), "relacao comeca sem promessa")
	var tratado: Dictionary = r.get("tratado", {})
	_igual(false, bool(tratado.get("ativo", true)), "relacao comeca sem tratado")
	_igual(0, int(tratado.get("desde", -1)), "tratado sem data de inicio")
	_igual(0, int(tratado.get("trava_ate", -1)), "tratado sem trava")
	_igual(false, bool(r.get("guerra", true)), "relacao comeca em paz")
	_igual(false, bool(r.get("segredo_revelado", true)), "segredo comeca oculto")
	_igual(0, int(r.get("ultimo_tributo", -1)), "nenhum tributo pago")
	_igual(5, int(r.get("criada_em", -1)), "relacao sabe quando nasceu")
	_ok(r.has("versao"), "relacao tem versao de formato")

	# Duas relacoes novas sao independentes: mexer numa nao mexe na outra.
	var a := DIPLOMACIA.nova_relacao("lider_a", 1)
	var b := DIPLOMACIA.nova_relacao("lider_b", 1)
	a["guerra"] = true
	_igual(false, bool(b.get("guerra", true)), "relacoes novas nao compartilham estado")


# ------------------------------------------------------------------ 4: tipo de promessa

func _conferir_tipo_de_promessa() -> void:
	var esperado := {
		"expansao": DIPLOMACIA.PROMESSA_FRONTEIRA,
		"ecologia": DIPLOMACIA.PROMESSA_FRONTEIRA,
		"militar": DIPLOMACIA.PROMESSA_GUERRA,
		"fe": DIPLOMACIA.PROMESSA_GUERRA,
		"ciencia": DIPLOMACIA.PROMESSA_TROPAS,
		"industria": DIPLOMACIA.PROMESSA_TROPAS,
		"cultura": DIPLOMACIA.PROMESSA_TRATADO,
		"comercio": DIPLOMACIA.PROMESSA_TRATADO,
	}
	for eixo in esperado.keys():
		_igual(String(esperado[eixo]), DIPLOMACIA.tipo_de_promessa(String(eixo)),
			"promessa do eixo " + String(eixo))
	_igual(DIPLOMACIA.PROMESSA_TRATADO, DIPLOMACIA.tipo_de_promessa("eixo_que_nao_existe"),
		"eixo desconhecido cai na promessa de tratado")

	_igual("comercio", DIPLOMACIA.eixo_dominante(_eixos("comercio", 9)), "dominante unico")
	_igual("expansao", DIPLOMACIA.eixo_dominante(_eixos_uniformes(0)), "sem valor, vence o primeiro eixo")
	_igual("expansao", DIPLOMACIA.eixo_dominante(_eixos_uniformes(5)), "empate resolve pela ordem do primeiro eixo")
	var misto := _eixos("cultura", 9)
	misto["militar"] = 4
	_igual("cultura", DIPLOMACIA.eixo_dominante(misto), "o maior vence o segundo")


# ------------------------------------------------------------------ 5: faixas

func _conferir_faixas() -> void:
	_igual(DIPLOMACIA.HOSTIL, DIPLOMACIA.faixa(0), "zero e hostil")
	_igual(DIPLOMACIA.HOSTIL, DIPLOMACIA.faixa(19), "dezenove e hostil")
	_igual(DIPLOMACIA.CAUTELOSO, DIPLOMACIA.faixa(20), "vinte e cauteloso")
	_igual(DIPLOMACIA.CAUTELOSO, DIPLOMACIA.faixa(39), "trinta e nove e cauteloso")
	_igual(DIPLOMACIA.NEUTRO, DIPLOMACIA.faixa(40), "quarenta e neutro")
	_igual(DIPLOMACIA.NEUTRO, DIPLOMACIA.faixa(50), "cinquenta e neutro")
	_igual(DIPLOMACIA.NEUTRO, DIPLOMACIA.faixa(59), "cinquenta e nove e neutro")
	_igual(DIPLOMACIA.CORDIAL, DIPLOMACIA.faixa(60), "sessenta e cordial")
	_igual(DIPLOMACIA.CORDIAL, DIPLOMACIA.faixa(79), "setenta e nove e cordial")
	_igual(DIPLOMACIA.ALIADO, DIPLOMACIA.faixa(80), "oitenta e aliado")
	_igual(DIPLOMACIA.ALIADO, DIPLOMACIA.faixa(100), "cem e aliado")
	var vistos := {}
	for i in range(0, 101):
		vistos[DIPLOMACIA.faixa(i)] = true
	_igual(5, vistos.size(), "cinco faixas cobrem a escala inteira")


# ------------------------------------------------------------------ 6: memoria

func _conferir_memoria() -> void:
	var r := DIPLOMACIA.nova_relacao("lider", 0)
	_ok(DIPLOMACIA.registrar(r, "ataque", -12, 3, "Voce atacou."), "primeiro registro entra")
	_igual(1, (r.get("memoria", []) as Array).size(), "memoria com um registro")
	var memoria: Array = r.get("memoria", [])
	var registro: Dictionary = memoria[0]
	_igual("ataque", String(registro.get("tipo", "")), "registro guarda o tipo")
	_igual(3, int(registro.get("turno", 0)), "registro guarda o turno")
	_igual(-12, int(registro.get("peso", 0)), "registro guarda o peso")
	_igual("Voce atacou.", String(registro.get("texto", "")), "registro guarda o texto")

	_ok(not DIPLOMACIA.registrar(r, "ataque", -12, 3, "Voce atacou de novo."),
		"mesmo ato no mesmo turno nao entra duas vezes")
	_igual(1, (r.get("memoria", []) as Array).size(), "memoria segue com um registro")
	_ok(DIPLOMACIA.registrar(r, "tributo", 10, 3, "Voce pagou tributo."),
		"ato diferente no mesmo turno entra")
	_ok(DIPLOMACIA.registrar(r, "ataque", -12, 4, "Voce atacou outro."),
		"mesmo ato em outro turno entra")
	_igual(3, (r.get("memoria", []) as Array).size(), "memoria com tres registros")

	for i in range(0, 20):
		DIPLOMACIA.registrar(r, "ato_%d" % i, 1, 10 + i, "Ato %d." % i)
	memoria = r.get("memoria", [])
	_igual(DIPLOMACIA.MEMORIA_MAX, memoria.size(), "memoria para no teto de 12")
	var ultimo: Dictionary = memoria[memoria.size() - 1]
	_igual("ato_19", String(ultimo.get("tipo", "")), "o mais novo fica na memoria")
	var primeiro: Dictionary = memoria[0]
	_ok(String(primeiro.get("tipo", "")) != "ataque", "o mais antigo sai da memoria")

	# Decaimento: metade a cada 20 turnos, arredondado para inteiro.
	_igual(20, DIPLOMACIA.peso_decaido({"peso": 20, "turno": 0}, 0), "peso cheio no mesmo turno")
	_igual(10, DIPLOMACIA.peso_decaido({"peso": 20, "turno": 0}, 20), "metade em 20 turnos")
	_igual(5, DIPLOMACIA.peso_decaido({"peso": 20, "turno": 0}, 40), "um quarto em 40 turnos")
	_igual(1, DIPLOMACIA.peso_decaido({"peso": 1, "turno": 0}, 200), "peso positivo nao vira zero")
	_igual(-1, DIPLOMACIA.peso_decaido({"peso": -1, "turno": 0}, 200), "peso negativo nao vira zero")
	_igual(0, DIPLOMACIA.peso_decaido({"peso": 0, "turno": 0}, 200), "peso zero continua zero")
	_igual(30, DIPLOMACIA.peso_decaido({"peso": 30, "turno": 50}, 40), "data futura nao envelhece o registro")

	var somavel := DIPLOMACIA.nova_relacao("lider", 0)
	DIPLOMACIA.registrar(somavel, "a", 10, 0, "A.")
	DIPLOMACIA.registrar(somavel, "b", 6, 0, "B.")
	_igual(16, DIPLOMACIA.total_da_memoria(somavel, 0), "soma da memoria")
	_igual(8, DIPLOMACIA.total_da_memoria(somavel, 20), "soma com decaimento")

	var fundo := DIPLOMACIA.nova_relacao("lider", 0)
	for i in range(0, DIPLOMACIA.MEMORIA_MAX):
		DIPLOMACIA.registrar(fundo, "ruim_%d" % i, -20, 0, "Ruim.")
	_igual(DIPLOMACIA.TETO_DE_DANO, DIPLOMACIA.total_da_memoria(fundo, 0),
		"teto de dano limita a soma dos atos ruins")

	var vazia := DIPLOMACIA.nova_relacao("lider", 0)
	_igual(0, DIPLOMACIA.total_da_memoria(vazia, 0), "memoria vazia soma zero")


# ------------------------------------------------------------------ 7: leituras

func _conferir_leituras() -> void:
	var retrato := _retrato_base()
	var r := DIPLOMACIA.nova_relacao("lider", 10)
	var leituras: Dictionary = DIPLOMACIA.leituras(retrato, r)
	_igual(DIPLOMACIA.EIXOS.size(), leituras.size(), "oito leituras, uma por eixo")
	for eixo in DIPLOMACIA.EIXOS:
		_ok(leituras.has(eixo), "leitura do eixo " + eixo)
		var leitura: Dictionary = leituras.get(eixo, {})
		_igual(eixo, String(leitura.get("eixo", "")), "leitura sabe seu eixo: " + eixo)
		var v := float(leitura.get("v", 9.0))
		_ok(v >= -1.0 and v <= 1.0, "leitura %s entre -1 e 1, veio %f" % [eixo, v])
		_ok(String(leitura.get("texto", "")).length() > 0, "leitura com frase: " + eixo)

	# Mundo equilibrado: cidade, tropa, populacao e tecnologia empatadas.
	_igual(0.0, float(leituras["expansao"]["v"]), "expansao empatada")
	_igual(0.0, float(leituras["militar"]["v"]), "militar empatado")
	_igual(0.0, float(leituras["ciencia"]["v"]), "ciencia empatada")
	_igual(0.0, float(leituras["industria"]["v"]), "populacao empatada")
	_igual(0.0, float(leituras["cultura"]["v"]), "cultura de 120 e neutra")
	_igual(0.0, float(leituras["fe"]["v"]), "paz sem tratado e neutra para a fe")
	_ok(float(leituras["comercio"]["v"]) < 0.0, "sem rota, comercio desagrada")
	_igual(1.0, float(leituras["ecologia"]["v"]), "duas cidades nao agridem a ecologia")

	# Tratado muda fe e comercio; guerra muda fe para o pior valor.
	var com_tratado := DIPLOMACIA.nova_relacao("lider", 10)
	com_tratado["tratado"] = {"ativo": true, "desde": 5, "trava_ate": 0}
	var leituras_tratado: Dictionary = DIPLOMACIA.leituras(retrato, com_tratado)
	_igual(0.6, float(leituras_tratado["fe"]["v"]), "tratado agrada a fe")
	_igual(1.0, float(leituras_tratado["comercio"]["v"]), "tratado abre o comercio")
	var com_guerra := DIPLOMACIA.nova_relacao("lider", 10)
	com_guerra["guerra"] = true
	var leituras_guerra: Dictionary = DIPLOMACIA.leituras(retrato, com_guerra)
	_igual(-1.0, float(leituras_guerra["fe"]["v"]), "guerra desagrada a fe")
	var com_tributo := DIPLOMACIA.nova_relacao("lider", 10)
	com_tributo["ultimo_tributo"] = 7
	var leituras_tributo: Dictionary = DIPLOMACIA.leituras(retrato, com_tributo)
	_igual(0.2, float(leituras_tributo["comercio"]["v"]), "tributo recente melhora o comercio")

	# Ecologia: cada cidade alem da terceira pesa, e a leitura para no limite.
	var muitas := _retrato_base()
	for i in range(0, 5):
		muitas["cidades"].append(_cidade(0, "Extra %d" % i))
	var leituras_muitas: Dictionary = DIPLOMACIA.leituras(muitas, r)
	_igual(-1.0, float(leituras_muitas["ecologia"]["v"]), "sete cidades ja saturam a ecologia")
	_ok(String(leituras_muitas["ecologia"]["texto"]).find("7") != -1,
		"a frase da ecologia conta as cidades do jogador")

	# Expansao compara com o rival nos dois sentidos.
	var cidade_so_do_rival := _retrato_base()
	cidade_so_do_rival["cidades"].append(_cidade(1, "Rival Extra"))
	var leituras_rival: Dictionary = DIPLOMACIA.leituras(cidade_so_do_rival, r)
	_ok(float(leituras_rival["expansao"]["v"]) > 0.0, "rival com mais cidade agrada quem expande")
	_ok(String(leituras_rival["expansao"]["texto"]).find("você tem") != -1,
		"a frase da expansao diz o numero dos dois lados")

	# Unidade civil nao conta como militar.
	var civis := _retrato_base()
	civis["unidades"].append({"dono": 0, "classe": "civil"})
	var leituras_civis: Dictionary = DIPLOMACIA.leituras(civis, r)
	_igual(0.0, float(leituras_civis["militar"]["v"]), "unidade civil nao entra na conta militar")


# ------------------------------------------------------------------ 8: traco

func _conferir_traco() -> void:
	var retrato := _retrato_base()
	var r := DIPLOMACIA.nova_relacao("lider", 10)
	var sem_eixos: Dictionary = DIPLOMACIA.traco(retrato, r, _eixos_uniformes(0))
	_igual(0, int(sem_eixos["total"]), "lider sem eixo nao tem traco")
	_igual(0, (sem_eixos["linhas"] as Array).size(), "lider sem eixo nao gera motivo")

	for eixo in DIPLOMACIA.EIXOS:
		var eixos := _eixos(eixo, 10)
		var traco: Dictionary = DIPLOMACIA.traco(retrato, r, eixos)
		var total := int(traco["total"])
		_ok(total >= -5 and total <= 5, "traco de um eixo so rende ate 5 pontos: %s deu %d" % [eixo, total])
		for bruto in traco["linhas"]:
			var linha: Dictionary = bruto
			_ok(absi(int(linha.get("delta", 0))) <= 5, "delta de linha ate 5 pontos")
			_ok(String(linha.get("texto", "")).length() > 0, "linha de traco com frase")
			_ok(String(linha.get("texto", "")).find(String(linha.get("eixo", ""))) != -1,
				"a frase do motivo cita o eixo")

	var todos_em_cinco: Dictionary = DIPLOMACIA.traco(retrato, r, _eixos_uniformes(5))
	var total_cinco := int(todos_em_cinco["total"])
	_ok(total_cinco >= -40 and total_cinco <= 40, "traco inteiro entre -40 e 40")

	# Ecologia com uma cidade so: o lider ama, e o traco fica no maximo positivo.
	var pequeno := _retrato_base()
	var cidades := []
	for bruto in pequeno["cidades"]:
		if int(bruto["dono"]) == 0 and cidades.size() == 1:
			continue
		cidades.append(bruto)
	pequeno["cidades"] = cidades
	var traco_eco: Dictionary = DIPLOMACIA.traco(pequeno, r, _eixos("ecologia", 10))
	_igual(5, int(traco_eco["total"]), "uma cidade agrada o guardiao da ecologia em cheio")

	# Expansao do rival: o lider de expansao tambem nao gosta de ficar atras.
	var traco_exp: Dictionary = DIPLOMACIA.traco(retrato, r, _eixos("expansao", 10))
	_igual(0, int(traco_exp["total"]), "expansao empatada nao rende traco")


# ------------------------------------------------------------------ 9: politica

func _conferir_politica() -> void:
	var r := DIPLOMACIA.nova_relacao("lider", 10)
	var limpa: Dictionary = DIPLOMACIA.politica(r)
	_igual(0, int(limpa["total"]), "sem guerra nem tratado, politica soma zero")
	_igual(0, (limpa["linhas"] as Array).size(), "sem estado, nenhuma linha de politica")

	r["guerra"] = true
	var guerra: Dictionary = DIPLOMACIA.politica(r)
	_ok(int(guerra["total"]) < 0, "guerra pesa negativo")
	_ok(String(guerra["linhas"][0]["texto"]).find("guerra") != -1, "a linha da guerra diz guerra")
	r["guerra"] = false

	r["tratado"] = {"ativo": true, "desde": 4, "trava_ate": 0}
	var tratado: Dictionary = DIPLOMACIA.politica(r)
	_igual(DIPLOMACIA.PESO_TRATADO, int(tratado["total"]), "tratado soma o peso do tratado")
	_ok(String(tratado["linhas"][0]["texto"]).find("4") != -1, "a linha do tratado cita o turno")

	r["tratado"] = {"ativo": false, "desde": 4, "trava_ate": 30}
	var travada: Dictionary = DIPLOMACIA.politica(r)
	_ok(int(travada["total"]) < 0, "trava pesa negativo")
	_ok(String(travada["linhas"][0]["texto"]).find("30") != -1, "a linha da trava cita o turno")

	r["tratado"] = {"ativo": false, "desde": 0, "trava_ate": 0}
	r["ultimo_tributo"] = 8
	var tributo: Dictionary = DIPLOMACIA.politica(r)
	_igual(DIPLOMACIA.PESO_TRIBUTO, int(tributo["total"]), "tributo soma o peso do tributo")
	_ok(String(tributo["linhas"][0]["texto"]).find("8") != -1, "a linha do tributo cita o turno")

	r["guerra"] = true
	r["tratado"] = {"ativo": true, "desde": 4, "trava_ate": 0}
	var tudo: Dictionary = DIPLOMACIA.politica(r)
	_igual(3, (tudo["linhas"] as Array).size(), "guerra, tratado e tributo somam tres linhas")
	var soma := 0
	for bruto in tudo["linhas"]:
		soma += int(bruto["delta"])
	_igual(soma, int(tudo["total"]), "o total da politica e a soma das linhas")


# ------------------------------------------------------------------ 10: avaliacao

func _conferir_avaliacao() -> void:
	var retrato := _retrato_base()
	var r := DIPLOMACIA.nova_relacao("lider", 10)
	var neutro := _lider(_eixos_uniformes(0))
	var avaliacao: Dictionary = DIPLOMACIA.avaliar(retrato, r, neutro, 10)
	_igual(50, int(avaliacao["opiniao"]), "lider sem eixo ve o jogador em 50")
	_igual(DIPLOMACIA.NEUTRO, String(avaliacao["faixa"]), "cinquenta e neutro")
	_igual(0, int(avaliacao["perfil"]), "perfil neutro soma zero")
	_igual(0, int(avaliacao["politica"]), "politica neutra soma zero")
	_igual(0, int(avaliacao["memoria"]), "memoria vazia soma zero")
	_igual(0, (avaliacao["motivos"] as Array).size(), "sem motivo, nenhuma linha")

	# A formula da opiniao e 50 + perfil + politica + memoria, presa em 0..100.
	var com_memoria := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.registrar(com_memoria, "ataque", -12, 9, "Voce atacou.")
	var avaliacao_memoria: Dictionary = DIPLOMACIA.avaliar(retrato, com_memoria, neutro, 10)
	_igual(38, int(avaliacao_memoria["opiniao"]), "ataque de -12 tira 12 da opiniao")
	_igual(-12, int(avaliacao_memoria["memoria"]), "memoria do ataque vale -12")
	_igual(1, (avaliacao_memoria["motivos"] as Array).size(), "um ato, um motivo")
	var motivo: Dictionary = avaliacao_memoria["motivos"][0]
	_igual(9, int(motivo["turno"]), "o motivo carrega o turno do ato")
	_igual(-12, int(motivo["delta"]), "o motivo carrega o peso do ato")
	_ok(String(motivo["texto"]).find("turno 9") != -1, "o motivo cita o turno na frase")

	var avaliacao_soma: Dictionary = DIPLOMACIA.avaliar(retrato, com_memoria, neutro, 10)
	var soma := DIPLOMACIA.OPINIAO_INICIAL + int(avaliacao_soma["perfil"])
	soma += int(avaliacao_soma["politica"]) + int(avaliacao_soma["memoria"])
	_igual(clampi(soma, DIPLOMACIA.OPINIAO_MIN, DIPLOMACIA.OPINIAO_MAX),
		int(avaliacao_soma["opiniao"]), "opiniao e a soma presa na escala")

	# Piso: guerra mais muitos atos ruins chega em zero, nunca negativo.
	var fundo := DIPLOMACIA.nova_relacao("lider", 10)
	fundo["guerra"] = true
	for i in range(0, DIPLOMACIA.MEMORIA_MAX):
		DIPLOMACIA.registrar(fundo, "ruim_%d" % i, -20, 9, "Ruim.")
	var avaliacao_fundo: Dictionary = DIPLOMACIA.avaliar(retrato, fundo, _lider(_eixos_uniformes(10)), 10)
	_igual(DIPLOMACIA.OPINIAO_MIN, int(avaliacao_fundo["opiniao"]), "a opiniao nao passa de zero para baixo")
	_igual(DIPLOMACIA.HOSTIL, String(avaliacao_fundo["faixa"]), "fundo do poco e hostil")
	_ok((avaliacao_fundo["motivos"] as Array).size() <= 8, "no maximo oito motivos na tela")

	# Teto: tratado mais promessa cumprida em lider que ama chega em cem.
	var alto := DIPLOMACIA.nova_relacao("lider", 10)
	alto["tratado"] = {"ativo": true, "desde": 2, "trava_ate": 0}
	alto["ultimo_tributo"] = 8
	DIPLOMACIA.registrar(alto, "tratado_aberto", 18, 2, "Tratado.")
	var avaliacao_alto: Dictionary = DIPLOMACIA.avaliar(retrato, alto, _lider(_eixos_uniformes(10)), 10)
	_entre(int(avaliacao_alto["opiniao"]), 0, 100, "a opiniao fica na escala")

	# A lista de motivos sai ordenada pelo tamanho do efeito.
	var misto := DIPLOMACIA.nova_relacao("lider", 10)
	misto["guerra"] = true
	DIPLOMACIA.registrar(misto, "tributo", 10, 9, "Tributo.")
	DIPLOMACIA.registrar(misto, "ataque", -12, 9, "Ataque.")
	DIPLOMACIA.registrar(misto, "cidade_perto", -6, 9, "Cidade perto.")
	var avaliacao_mista: Dictionary = DIPLOMACIA.avaliar(retrato, misto, neutro, 10)
	var motivos: Array = avaliacao_mista["motivos"]
	var ordenado := true
	for i in range(1, motivos.size()):
		var antes: Dictionary = motivos[i - 1]
		var depois: Dictionary = motivos[i]
		if absi(int(antes["delta"])) < absi(int(depois["delta"])):
			ordenado = false
	_ok(ordenado, "os motivos saem do maior efeito para o menor")
	_igual(-30, int(motivos[0]["delta"]), "a guerra e o maior efeito e aparece primeiro")
	_igual(-12, int(motivos[1]["delta"]), "o ataque vem depois da guerra")
	for bruto in motivos:
		var m: Dictionary = bruto
		_ok(String(m.get("texto", "")).length() > 0, "todo motivo tem frase")
		_ok(int(m.get("turno", -1)) >= 0, "todo motivo tem turno")

	# O retrato nao e alterado por avaliar nem por leituras.
	var antes_retrato: Dictionary = retrato.duplicate(true)
	DIPLOMACIA.avaliar(retrato, misto, neutro, 10)
	DIPLOMACIA.leituras(retrato, misto)
	_igual(antes_retrato, retrato, "avaliar e leituras nao mexem no retrato")


# ------------------------------------------------------------------ 11: promessa

func _conferir_promessa() -> void:
	var retrato := _retrato_base()
	var r := DIPLOMACIA.nova_relacao("lider", 10)
	var lider := _lider(_eixos("militar", 9), {"prazo_promessa": 12, "promessa": "Nao ataque enquanto eu olho."})
	_igual({}, DIPLOMACIA.verificar_promessa(r, 10), "sem promessa, nada a verificar")

	var proposta: Dictionary = DIPLOMACIA.propor_promessa(r, lider, 10)
	_igual(DIPLOMACIA.PROMESSA_GUERRA, String(proposta["tipo"]), "lider militar pede promessa de guerra")
	_igual(10, int(proposta["inicio"]), "promessa comeca hoje")
	_igual(12, int(proposta["prazo"]), "promessa usa o prazo do lider")
	_igual(String(lider["promessa"]), String(proposta["texto"]), "promessa usa o texto do lider")

	var permissao: Dictionary = DIPLOMACIA.aceitaria(retrato, r, lider, DIPLOMACIA.PROMETER, 10)
	_ok(bool(permissao["ok"]), "ele aceita promessa nova")
	var aplicada: Dictionary = DIPLOMACIA.aplicar(retrato, r, lider, DIPLOMACIA.PROMETER, 10)
	_ok(bool(aplicada["ok"]), "aplicar promessa funciona")
	_igual(0, int(aplicada["custo"]), "promessa nao custa ouro")
	var correndo: Dictionary = DIPLOMACIA.verificar_promessa(r, 10)
	_igual("correndo", String(correndo["estado"]), "promessa recem-feita esta correndo")
	_igual(12, int(correndo["faltam"]), "faltam doze turnos no comeco")
	_igual(22, int(correndo["fim"]), "prazo termina no turno 22")
	_ok(not bool(DIPLOMACIA.aceitaria(retrato, r, lider, DIPLOMACIA.PROMETER, 10)["ok"]),
		"nao aceita segunda promessa com uma correndo")

	# Quebra dentro da janela: declarar guerra e ato proibido para promessa de guerra.
	DIPLOMACIA.registrar(r, "guerra_declarada", DIPLOMACIA.PESO_GUERRA, 14, "Voce declarou guerra.")
	var quebrada: Dictionary = DIPLOMACIA.verificar_promessa(r, 14)
	_igual("quebrada", String(quebrada["estado"]), "ato proibido quebra a promessa")
	_igual(14, int(quebrada["quebrada_em"]), "a promessa sabe em que turno quebrou")

	# Ato proibido fora da janela nao conta.
	var fora := DIPLOMACIA.nova_relacao("lider", 10)
	fora["promessa"] = {"tipo": DIPLOMACIA.PROMESSA_GUERRA, "inicio": 10, "prazo": 5, "texto": "Nao ataque."}
	DIPLOMACIA.registrar(fora, "guerra_declarada", DIPLOMACIA.PESO_GUERRA, 8, "Guerra antiga.")
	_igual("correndo", String(DIPLOMACIA.verificar_promessa(fora, 10)["estado"]),
		"ato antes do prazo da promessa nao quebra nada")
	DIPLOMACIA.registrar(fora, "guerra_declarada", DIPLOMACIA.PESO_GUERRA, 20, "Guerra depois.")
	_igual("cumprida", String(DIPLOMACIA.verificar_promessa(fora, 16)["estado"]),
		"ato depois do prazo nao transforma promessa cumprida em quebrada")

	# Cumprida: o prazo passa sem quebra.
	var cumprida := DIPLOMACIA.nova_relacao("lider", 10)
	cumprida["promessa"] = {"tipo": DIPLOMACIA.PROMESSA_GUERRA, "inicio": 10, "prazo": 5, "texto": "Nao ataque."}
	var depois: Dictionary = DIPLOMACIA.verificar_promessa(cumprida, 16)
	_igual("cumprida", String(depois["estado"]), "prazo vencido sem quebra e promessa cumprida")
	_igual(0, int(depois["faltam"]), "promessa cumprida nao tem contagem")

	# Fechar cumprida: credito uma vez, com frase.
	var eventos: Array = DIPLOMACIA.fechar_promessas(cumprida, lider, 16)
	_igual(1, eventos.size(), "promessa cumprida gera um evento")
	_ok(String(eventos[0]).find("cumpriu") != -1, "o evento diz que cumpriu")
	var memoria_cumprida: Array = cumprida.get("memoria", [])
	_igual(1, memoria_cumprida.size(), "cumprir entra na memoria")
	var registro_cumprida: Dictionary = memoria_cumprida[0]
	_igual("promessa_cumprida", String(registro_cumprida["tipo"]), "registro de promessa cumprida")
	_igual(DIPLOMACIA.PESO_PROMESSA_CUMPRIDA, int(registro_cumprida["peso"]), "peso do credito")
	_igual(0, DIPLOMACIA.fechar_promessas(cumprida, lider, 18).size(),
		"promessa ja fechada nao credita de novo")

	# Fechar quebrada: multa, trava de tratado e segredo revelado.
	var furioso := DIPLOMACIA.nova_relacao("lider", 10)
	furioso["promessa"] = {"tipo": DIPLOMACIA.PROMESSA_GUERRA, "inicio": 10, "prazo": 5, "texto": "Nao ataque."}
	DIPLOMACIA.registrar(furioso, "guerra_declarada", DIPLOMACIA.PESO_GUERRA, 12, "Voce declarou guerra.")
	_igual("quebrada", String(DIPLOMACIA.verificar_promessa(furioso, 12)["estado"]), "promessa quebrada")
	var eventos_quebra: Array = DIPLOMACIA.fechar_promessas(furioso, lider, 12)
	_igual(1, eventos_quebra.size(), "promessa quebrada gera um evento")
	_ok(String(eventos_quebra[0]).find("quebrou") != -1, "o evento diz que quebrou")
	var tratado_furioso: Dictionary = furioso.get("tratado", {})
	_igual(12 + DIPLOMACIA.TRAVA_DE_TRATADO, int(tratado_furioso.get("trava_ate", 0)),
		"quebrar promessa trava tratado por 20 turnos")
	_igual(true, bool(furioso.get("segredo_revelado", false)), "quebrar promessa revela o segredo")
	var tipos := {}
	for bruto in furioso.get("memoria", []):
		tipos[String(bruto["tipo"])] = true
	_ok(tipos.has("promessa_quebrada"), "quebrar entra na memoria")
	_igual(0, DIPLOMACIA.fechar_promessas(furioso, lider, 13).size(),
		"promessa quebrada tambem fecha uma vez so")

	# Recusar promessa tambem deixa marca.
	var recusa := DIPLOMACIA.nova_relacao("lider", 10)
	recusa["promessa"] = {"tipo": DIPLOMACIA.PROMESSA_GUERRA, "inicio": 10, "prazo": 5, "texto": "Nao ataque."}
	_ok(bool(DIPLOMACIA.aceitaria(retrato, recusa, lider, DIPLOMACIA.RECUSAR, 10)["ok"]),
		"com promessa pendente, recusar e aceito")
	var aplicada_recusa: Dictionary = DIPLOMACIA.aplicar(retrato, recusa, lider, DIPLOMACIA.RECUSAR, 10)
	_ok(bool(aplicada_recusa["ok"]), "aplicar recusa funciona")
	_igual(0, (recusa.get("promessa", {}) as Dictionary).size(), "recusar limpa a promessa")
	var registros_recusa: Array = recusa.get("memoria", [])
	_igual(1, registros_recusa.size(), "recusar entra na memoria")
	_igual("promessa_recusada", String(registros_recusa[0]["tipo"]), "registro de recusa")


# ------------------------------------------------------------------ 12: acoes

func _conferir_acoes() -> void:
	var retrato := _retrato_base()
	var neutro := _lider(_eixos_uniformes(0))

	# Tratado: aceito com opiniao 50, custa 20, assina e limpa guerra.
	var r := DIPLOMACIA.nova_relacao("lider", 10)
	var permissao: Dictionary = DIPLOMACIA.aceitaria(retrato, r, neutro, DIPLOMACIA.TRATADO, 10)
	_ok(bool(permissao["ok"]), "opiniao 50 aceita tratado")
	_igual(DIPLOMACIA.CUSTO_DO_TRATADO, int(permissao["custo"]), "tratado custa 20 de ouro")
	var aplicada: Dictionary = DIPLOMACIA.aplicar(retrato, r, neutro, DIPLOMACIA.TRATADO, 12)
	_ok(bool(aplicada["ok"]), "aplicar tratado funciona")
	_igual(DIPLOMACIA.CUSTO_DO_TRATADO, int(aplicada["custo"]), "aplicar devolve o custo")
	_igual(1, (aplicada["eventos"] as Array).size(), "tratado gera um evento")
	var tratado: Dictionary = r.get("tratado", {})
	_igual(true, bool(tratado["ativo"]), "tratado fica ativo")
	_igual(12, int(tratado["desde"]), "tratado guarda o turno de inicio")
	_igual(false, bool(r.get("guerra", true)), "tratado encerra a guerra")
	_igual(12, int(r.get("ultima_acao", 0)), "a relacao sabe do ultimo ato")
	var memoria: Array = r.get("memoria", [])
	_igual("tratado_aberto", String(memoria[0]["tipo"]), "assinar tratado entra na memoria")
	_ok(not bool(DIPLOMACIA.aceitaria(retrato, r, neutro, DIPLOMACIA.TRATADO, 13)["ok"]),
		"nao assina tratado que ja existe")
	_ok(String(DIPLOMACIA.aceitaria(retrato, r, neutro, DIPLOMACIA.TRATADO, 13)["motivo"]).find("já") != -1,
		"o motivo do tratado repetido e claro")

	# Guerra impede tratado.
	var em_guerra := DIPLOMACIA.nova_relacao("lider", 10)
	em_guerra["guerra"] = true
	_ok(not bool(DIPLOMACIA.aceitaria(retrato, em_guerra, neutro, DIPLOMACIA.TRATADO, 10)["ok"]),
		"ninguem assina tratado em guerra")
	_ok(String(DIPLOMACIA.aceitaria(retrato, em_guerra, neutro, DIPLOMACIA.TRATADO, 10)["motivo"]).find("guerra") != -1,
		"o motivo da recusa em guerra diz guerra")

	# Trava impede tratado ate o turno certo.
	var travada := DIPLOMACIA.nova_relacao("lider", 10)
	travada["tratado"] = {"ativo": false, "desde": 0, "trava_ate": 25}
	_ok(not bool(DIPLOMACIA.aceitaria(retrato, travada, neutro, DIPLOMACIA.TRATADO, 10)["ok"]),
		"trava barra tratado")
	_ok(String(DIPLOMACIA.aceitaria(retrato, travada, neutro, DIPLOMACIA.TRATADO, 10)["motivo"]).find("25") != -1,
		"o motivo da trava cita o turno")
	_ok(bool(DIPLOMACIA.aceitaria(retrato, travada, neutro, DIPLOMACIA.TRATADO, 26)["ok"]),
		"passada a trava, o tratado volta a ser possivel")

	# Opiniao baixa impede tratado.
	var hostil := DIPLOMACIA.nova_relacao("lider", 10)
	for i in range(0, 4):
		DIPLOMACIA.registrar(hostil, "ruim_%d" % i, -10, 10, "Ruim.")
	var permissao_hostil: Dictionary = DIPLOMACIA.aceitaria(retrato, hostil, neutro, DIPLOMACIA.TRATADO, 10)
	_ok(not bool(permissao_hostil["ok"]), "opiniao baixa recusa tratado")
	_ok(String(permissao_hostil["motivo"]).find("(%s)" % DIPLOMACIA.faixa(
		int(DIPLOMACIA.avaliar(retrato, hostil, neutro, 10)["opiniao"]))) != -1,
		"o motivo da recusa mostra o numero e a faixa")

	# Tributo: exige ouro, custa 15, uma vez por turno.
	var sem_ouro := _retrato_base()
	sem_ouro["jogadores"][0]["ouro"] = 0
	_ok(not bool(DIPLOMACIA.aceitaria(sem_ouro, DIPLOMACIA.nova_relacao("l", 10), neutro,
		DIPLOMACIA.TRIBUTO, 10)["ok"]), "sem ouro nao paga tributo")
	var r_tributo := DIPLOMACIA.nova_relacao("lider", 10)
	var permissao_tributo: Dictionary = DIPLOMACIA.aceitaria(retrato, r_tributo, neutro, DIPLOMACIA.TRIBUTO, 10)
	_ok(bool(permissao_tributo["ok"]), "com ouro, tributo e aceito")
	_igual(DIPLOMACIA.CUSTO_DO_TRIBUTO, int(permissao_tributo["custo"]), "tributo custa 15")
	var aplicada_tributo: Dictionary = DIPLOMACIA.aplicar(retrato, r_tributo, neutro, DIPLOMACIA.TRIBUTO, 10)
	_ok(bool(aplicada_tributo["ok"]), "aplicar tributo funciona")
	_igual(10, int(r_tributo.get("ultimo_tributo", 0)), "tributo guarda o turno")
	_ok(not bool(DIPLOMACIA.aceitaria(retrato, r_tributo, neutro, DIPLOMACIA.TRIBUTO, 10)["ok"]),
		"um tributo por turno")
	_ok(bool(DIPLOMACIA.aceitaria(retrato, r_tributo, neutro, DIPLOMACIA.TRIBUTO, 11)["ok"]),
		"no turno seguinte o tributo volta")

	# Denuncia: so com tratado, rompe e trava.
	var sem_tratado := DIPLOMACIA.nova_relacao("lider", 10)
	_ok(not bool(DIPLOMACIA.aceitaria(retrato, sem_tratado, neutro, DIPLOMACIA.DENUNCIA, 10)["ok"]),
		"nao denuncia tratado que nao existe")
	var r_denuncia := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.aplicar(retrato, r_denuncia, neutro, DIPLOMACIA.TRATADO, 10)
	var aplicada_denuncia: Dictionary = DIPLOMACIA.aplicar(retrato, r_denuncia, neutro, DIPLOMACIA.DENUNCIA, 14)
	_ok(bool(aplicada_denuncia["ok"]), "denunciar tratado funciona")
	var tratado_rompido: Dictionary = r_denuncia.get("tratado", {})
	_igual(false, bool(tratado_rompido["ativo"]), "denuncia derruba o tratado")
	_igual(14 + DIPLOMACIA.TRAVA_DE_TRATADO, int(tratado_rompido["trava_ate"]), "denuncia trava por 20 turnos")
	var tipos := {}
	for bruto in r_denuncia.get("memoria", []):
		tipos[String(bruto["tipo"])] = true
	_ok(tipos.has("denuncia"), "denuncia entra na memoria")

	# Guerra: declarada uma vez, rompe tratado e trava.
	var r_guerra := DIPLOMACIA.nova_relacao("lider", 10)
	var aplicada_guerra: Dictionary = DIPLOMACIA.aplicar(retrato, r_guerra, neutro, DIPLOMACIA.GUERRA, 14)
	_ok(bool(aplicada_guerra["ok"]), "declarar guerra funciona")
	_igual(true, bool(r_guerra.get("guerra", false)), "guerra fica ligada")
	_ok(not bool(DIPLOMACIA.aceitaria(retrato, r_guerra, neutro, DIPLOMACIA.GUERRA, 15)["ok"]),
		"nao declara guerra duas vezes")
	_igual(14 + DIPLOMACIA.TRAVA_DE_TRATADO, int((r_guerra.get("tratado", {}) as Dictionary)["trava_ate"]),
		"guerra tambem trava tratado")

	# Acao desconhecida e recusada com motivo.
	var desconhecida: Dictionary = DIPLOMACIA.aceitaria(retrato, DIPLOMACIA.nova_relacao("l", 10),
		neutro, "inventada", 10)
	_igual(false, bool(desconhecida["ok"]), "acao desconhecida e recusada")
	_ok(String(desconhecida["motivo"]).length() > 0, "acao desconhecida tem motivo")

	# Aplicar recusado nao mexe em nada.
	var intocada := DIPLOMACIA.nova_relacao("lider", 10)
	intocada["guerra"] = true
	var antes: Dictionary = intocada.duplicate(true)
	var recusado: Dictionary = DIPLOMACIA.aplicar(retrato, intocada, neutro, DIPLOMACIA.TRATADO, 10)
	_igual(false, bool(recusado["ok"]), "aplicar respeita a recusa")
	_igual(0, int(recusado["custo"]), "recusa nao cobra")
	_igual(0, (recusado["eventos"] as Array).size(), "recusa nao gera evento")
	_igual(antes, intocada, "aplicar recusado nao mexe na relacao")

	# O modulo nao mexe em ouro: quem cobra e a partida.
	var retrato_antes: Dictionary = retrato.duplicate(true)
	DIPLOMACIA.aplicar(retrato, DIPLOMACIA.nova_relacao("l", 10), neutro, DIPLOMACIA.TRATADO, 10)
	_igual(retrato_antes, retrato, "o modulo de diplomacia nao mexe no retrato")

	# Registrar ataque: vira guerra, rompe tratado e denuncia.
	var atacada := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.aplicar(retrato, atacada, neutro, DIPLOMACIA.TRATADO, 10)
	DIPLOMACIA.registrar_ataque(atacada, neutro, 12)
	_igual(true, bool(atacada.get("guerra", false)), "atacar liga a guerra")
	_igual(false, bool((atacada.get("tratado", {}) as Dictionary)["ativo"]), "atacar derruba o tratado")
	_igual(12 + DIPLOMACIA.TRAVA_DE_TRATADO,
		int((atacada.get("tratado", {}) as Dictionary)["trava_ate"]), "atacar trava o tratado")
	var tipos_ataque := {}
	for bruto in atacada.get("memoria", []):
		tipos_ataque[String(bruto["tipo"])] = true
	_ok(tipos_ataque.has("ataque"), "ataque entra na memoria")
	_ok(tipos_ataque.has("denuncia"), "romper tratado ao atacar tambem entra como denuncia")

	# Cidade fundada perto e cidade capturada entram na memoria; longe nao entra.
	var memoria_cidade := DIPLOMACIA.nova_relacao("lider", 10)
	_igual(false, DIPLOMACIA.registrar_cidade_fundada(memoria_cidade, neutro, 10, false, "Longe"),
		"cidade fundada longe nao entra na memoria")
	_ok(DIPLOMACIA.registrar_cidade_fundada(memoria_cidade, neutro, 10, true, "Perto"),
		"cidade fundada perto entra na memoria")
	_ok(DIPLOMACIA.registrar_tropa_na_fronteira(memoria_cidade, neutro, 11),
		"tropa na fronteira entra na memoria")
	DIPLOMACIA.registrar_cidade_capturada(memoria_cidade, neutro, 12, "Tomada")
	_igual(true, bool(memoria_cidade.get("guerra", false)), "tomar cidade liga a guerra")
	_ok(DIPLOMACIA.registrar_cidade_fundada(memoria_cidade, neutro, 13, true, "Perto"),
		"primeira cidade fundada no turno entra na memoria")
	_ok(not DIPLOMACIA.registrar_cidade_fundada(memoria_cidade, neutro, 13, true, "Perto de novo"),
		"a segunda cidade perto no mesmo turno nao conta duas vezes")
	var no_turno_13 := 0
	for bruto in memoria_cidade.get("memoria", []):
		if String(bruto["tipo"]) == "cidade_perto" and int(bruto["turno"]) == 13:
			no_turno_13 += 1
	_igual(1, no_turno_13, "so um registro de cidade perto no turno 13")


# ------------------------------------------------------------------ 16: genero

# O lider pode ser rainha, e o dossie fala dele em terceira pessoa. O campo `genero` e o dado
# que decide isso; o id nao serve de pista, porque engana nos dois sentidos: `senhora_das_estradas`
# e o Thomas Jefferson e `forjador_do_vale` e a Rainha Vitoria.
const LIDERES_FEMININAS := ["forjador_do_vale", "rainha_do_rio", "voz_das_aldeias"]


func _conferir_generos() -> void:
	var femininas: Array[String] = []
	for lider in lideres_do_arquivo:
		var do_arquivo := String(lider.get("id", ""))
		var genero := String(lider.get("genero", ""))
		_ok(genero == "m" or genero == "f",
			"o lider %s tem genero m ou f, veio \"%s\"" % [do_arquivo, genero])
		if genero == "f":
			femininas.append(do_arquivo)
	femininas.sort()
	var esperadas: Array[String] = []
	for do_nome in LIDERES_FEMININAS:
		esperadas.append(String(do_nome))
	esperadas.sort()
	_igual(esperadas, femininas, "as tres rainhas do catalogo")
	# A prosa do segredo ja concordava antes de o campo existir: e a contraprova de que o dado
	# novo descreve a mesma pessoa que o texto ja descrevia.
	for lider in lideres_do_arquivo:
		var do_arquivo := String(lider.get("id", ""))
		var segredo := String(lider.get("segredo", ""))
		var esperado := "Ela " if String(lider.get("genero", "m")) == "f" else "Ele "
		_ok(segredo.begins_with(esperado), "o segredo de %s comeca com \"%s\", veio \"%s\"" % [
			do_arquivo, esperado, segredo.substr(0, 12)])

	# As quatro palavras do pronome, nas duas vozes, e o que acontece sem o campo.
	_igual("Ela", DIPLOMACIA.ele("f"), "feminino no comeco da frase")
	_igual("ela", DIPLOMACIA.o_ele("f"), "feminino no meio da frase")
	_igual("dela", DIPLOMACIA.dele("f"), "posse no feminino")
	_igual("Ele", DIPLOMACIA.ele("m"), "masculino no comeco da frase")
	_igual("ele", DIPLOMACIA.o_ele("m"), "masculino no meio da frase")
	_igual("dele", DIPLOMACIA.dele("m"), "posse no masculino")
	_igual("m", DIPLOMACIA.genero_de({}), "lider sem o campo cai no masculino")
	_igual("f", DIPLOMACIA.genero_de({"genero": "F"}), "o campo aceita maiuscula")

	# O dossie inteiro, nos dezesseis e em tres relacoes diferentes: nenhuma frase que fala do
	# lider troca de pronome. As relacoes cobrem paz, guerra com trava de tratado e opiniao
	# baixa o bastante para a recusa do tratado aparecer escrita.
	var do_masculino := RegEx.new()
	do_masculino.compile("\\b(Ele|ele|dele)\\b")
	var do_feminino := RegEx.new()
	do_feminino.compile("\\b(Ela|ela|dela)\\b")
	# A busca precisa morder, senao a varredura abaixo passaria por nao achar nada. E precisa
	# ser por palavra inteira, para "tabela" e "aquela" nao passarem por "ela".
	_ok(do_masculino.search("Ele ainda guarda um segredo.") != null, "a busca acha \"Ele\"")
	_ok(do_feminino.search("Ela pede: paz.") != null, "a busca acha \"Ela\"")
	_igual(null, do_feminino.search("tabela e aquela"), "a busca nao le \"ela\" dentro de outra palavra")
	for lider in lideres_do_arquivo:
		var do_arquivo := String(lider.get("id", ""))
		var da_rainha := String(lider.get("genero", "m")) == "f"
		var proibido := do_masculino if da_rainha else do_feminino
		var erradas: Array[String] = []
		for cenario in _relacoes_de_prova(do_arquivo):
			var resumo: Dictionary = DIPLOMACIA.resumo(_retrato_base(), cenario, lider, 10)
			var frases: Array[String] = []
			for bruto in resumo.get("motivos", []):
				frases.append(String((bruto as Dictionary).get("texto", "")))
			for acao in DIPLOMACIA.ACOES:
				frases.append(String(((resumo["acoes"] as Dictionary)[acao] as Dictionary).get("motivo", "")))
			for frase in frases:
				if proibido.search(frase) != null and not erradas.has(frase):
					erradas.append(frase)
		_ok(erradas.is_empty(), "o dossie de %s nao troca o pronome: %s" % [
			do_arquivo, str(erradas)])


func _relacoes_de_prova(do_lider: String) -> Array:
	var em_paz: Dictionary = DIPLOMACIA.nova_relacao(do_lider, 10)
	var em_guerra: Dictionary = DIPLOMACIA.nova_relacao(do_lider, 10)
	em_guerra["guerra"] = true
	em_guerra["tratado"] = {"ativo": false, "desde": 0, "trava_ate": 20}
	var magoada: Dictionary = DIPLOMACIA.nova_relacao(do_lider, 10)
	for turno in [6, 7, 8]:
		DIPLOMACIA.registrar(magoada, "ataque", DIPLOMACIA.PESO_ATAQUE, turno, "Você atacou.")
	return [em_paz, em_guerra, magoada]


# ------------------------------------------------------------------ 13: resumo da tela

func _conferir_resumo() -> void:
	var retrato := _retrato_base()
	var lider := _lider(_eixos("comercio", 9))
	var r := DIPLOMACIA.nova_relacao("lider_de_teste", 10)
	var resumo: Dictionary = DIPLOMACIA.resumo(retrato, r, lider, 10)
	for chave in ["lider", "nome", "titulo", "eixos", "dominante", "opiniao", "faixa",
			"motivos", "promessa", "promessa_proposta", "segredo", "segredo_revelado",
			"tratado_ativo", "tratado_desde", "trava_ate", "guerra", "acoes"]:
		_ok(resumo.has(chave), "resumo tem a chave " + chave)
	_igual("Lider de Teste", String(resumo["nome"]), "resumo traz o nome do lider")
	_igual("Senhor do Teste", String(resumo["titulo"]), "resumo traz o titulo do lider")
	_igual("comercio", String(resumo["dominante"]), "resumo traz o eixo dominante")
	_igual(String(lider["promessa"]), String(resumo["promessa_proposta"]), "resumo traz a promessa do lider")
	_igual("", String(resumo["segredo"]), "segredo escondido ate ser revelado")
	_igual(false, bool(resumo["segredo_revelado"]), "resumo diz que o segredo esta oculto")
	_igual(false, bool(resumo["tratado_ativo"]), "resumo sem tratado")
	_igual(false, bool(resumo["guerra"]), "resumo em paz")
	_igual(6, (resumo["acoes"] as Dictionary).size(), "resumo traz as seis acoes")
	for acao in DIPLOMACIA.ACOES:
		var permissao: Dictionary = (resumo["acoes"] as Dictionary)[acao]
		_ok(permissao.has("ok"), "a acao %s diz se e aceita" % acao)
		_ok(String(permissao.get("motivo", "")).length() > 0, "a acao %s tem motivo" % acao)
	_entre(int(resumo["opiniao"]), 0, 100, "resumo com opiniao na escala")
	_ok(CINCO_FAIXAS.has(String(resumo["faixa"])), "resumo com faixa conhecida")

	r["segredo_revelado"] = true
	var revelado: Dictionary = DIPLOMACIA.resumo(retrato, r, lider, 10)
	_igual(String(lider["segredo"]), String(revelado["segredo"]), "revelado, o resumo mostra o segredo")
	_igual(true, bool(revelado["segredo_revelado"]), "resumo marca o segredo como revelado")

	# Resumo e avaliacao contam a mesma opiniao.
	_igual(int(DIPLOMACIA.avaliar(retrato, r, lider, 10)["opiniao"]), int(resumo["opiniao"]),
		"resumo e avaliacao concordam na opiniao")


# ------------------------------------------------------------------ 14: partida

func _nova_partida(semente: int) -> RefCounted:
	var jogo: RefCounted = JOGO.new()
	jogo.iniciar(semente)
	return jogo


func _conferir_partida() -> void:
	var jogo := _nova_partida(20261201)
	_ok(jogo.lider_atual != "", "a partida sorteia um lider para o rival")
	_ok(jogo.lideres.has(jogo.lider_atual), "o lider sorteado existe no catalogo")
	_igual(jogo.lider_atual, String(jogo.relacao.get("lider", "")), "a relacao aponta para o lider sorteado")
	_igual(DIPLOMACIA.OPINIAO_INICIAL, int(jogo.relacao.get("opiniao", -1)),
		"a relacao da partida comeca neutra")

	var visao: Dictionary = jogo.visao_diplomacia()
	_igual(true, bool(visao.get("ok", false)), "a partida entrega a visao de diplomacia")
	_igual("", String(visao.get("motivo", "x")), "visao sem motivo de erro")
	_ok(String(visao.get("nome", "")).length() > 0, "visao com nome do lider")
	_entre(int(visao.get("opiniao", -1)), 0, 100, "visao com opiniao na escala")
	_ok(CINCO_FAIXAS.has(String(visao.get("faixa", ""))), "visao com faixa conhecida")
	_ok((visao.get("motivos", []) as Array).size() <= 8, "visao com no maximo oito motivos")
	_igual(jogo.turno, int(visao.get("turno", -1)), "visao sabe o turno")

	# Tributo: o ouro sai do jogador e entra no rival.
	var jogo_tributo := _nova_partida(20261201)
	var ouro_antes := int(jogo_tributo.jogadores[0].ouro)
	var ouro_rival_antes := int(jogo_tributo.jogadores[1].ouro)
	var resultado: Dictionary = jogo_tributo.executar_diplomacia(DIPLOMACIA.TRIBUTO)
	_ok(bool(resultado.get("ok", false)), "a partida aceita o comando de tributo")
	_igual(ouro_antes - DIPLOMACIA.CUSTO_DO_TRIBUTO, int(jogo_tributo.jogadores[0].ouro),
		"o tributo sai do ouro do jogador")
	_igual(ouro_rival_antes + DIPLOMACIA.CUSTO_DO_TRIBUTO, int(jogo_tributo.jogadores[1].ouro),
		"o tributo entra no ouro do rival")
	var repetido: Dictionary = jogo_tributo.executar_diplomacia(DIPLOMACIA.TRIBUTO)
	_igual(false, bool(repetido.get("ok", true)), "a partida barra o segundo tributo no mesmo turno")
	_ok(String(repetido.get("motivo", "")).length() > 0, "a recusa do tributo tem motivo")
	_entre((jogo_tributo.relacao.get("memoria", []) as Array).size(), 1, 12,
		"o tributo entra na memoria da partida")

	# Ato sem ouro: recusado com motivo de ouro.
	var jogo_pobre := _nova_partida(20261201)
	jogo_pobre.jogadores[0].ouro = 0
	var sem_ouro: Dictionary = jogo_pobre.executar_diplomacia(DIPLOMACIA.TRIBUTO)
	_igual(false, bool(sem_ouro.get("ok", true)), "sem ouro a partida recusa o tributo")
	_ok(String(sem_ouro.get("motivo", "")).find("ouro") != -1, "o motivo da recusa fala de ouro")

	# Ouro insuficiente para o custo: quem cobra e a partida, com mensagem propria.
	var jogo_curto := _nova_partida(20261201)
	jogo_curto.jogadores[0].ouro = 5
	var curto: Dictionary = jogo_curto.executar_diplomacia(DIPLOMACIA.TRIBUTO)
	_igual(false, bool(curto.get("ok", true)), "ouro abaixo do custo barra o tributo")
	_ok(String(curto.get("motivo", "")).find("Ouro insuficiente") != -1,
		"a partida avisa o custo quando falta ouro")
	_igual(5, int(jogo_curto.jogadores[0].ouro), "o tributo barrado nao cobra nada")

	# Acao desconhecida nao derruba nada.
	var inventada: Dictionary = jogo.executar_diplomacia("inventada")
	_igual(false, bool(inventada.get("ok", true)), "acao desconhecida e recusada pela partida")
	_ok(String(inventada.get("motivo", "")).length() > 0, "acao desconhecida tem motivo")

	# Tratado em vigor barra o ataque dos dois lados.
	var jogo_tratado := _nova_partida(20261201)
	jogo_tratado.relacao["tratado"] = {"ativo": true, "desde": 1, "trava_ate": 0}
	_igual(true, jogo_tratado._tem_tratado(), "a partida sabe que ha tratado")
	var unidade_jogador := {}
	for u in jogo_tratado.unidades:
		if int(u.dono) == JOGO.DONO_DA_VEZ:
			unidade_jogador = u
			break
	_ok(not unidade_jogador.is_empty(), "a partida tem unidade do jogador")
	var ataque: Dictionary = jogo_tratado.executar({
		"tipo": "atacar", "jogador": JOGO.DONO_DA_VEZ,
		"unidade": int(unidade_jogador.get("id", -1)), "alvo": Vector2i(0, 0),
	})
	_igual(false, bool(ataque.get("ok", true)), "o tratado barra o ataque")
	_ok(String(ataque.get("motivo", "")).find("tratado") != -1, "o motivo do ataque barrado fala de tratado")

	# Sem tratado, o tratado nao interfere no ataque (o motivo passa a ser outro).
	var jogo_livre := _nova_partida(20261201)
	_igual(false, jogo_livre._tem_tratado(), "partida nova nao tem tratado")
	var unidade_livre := {}
	for u in jogo_livre.unidades:
		if int(u.dono) == JOGO.DONO_DA_VEZ:
			unidade_livre = u
			break
	var ataque_livre: Dictionary = jogo_livre.executar({
		"tipo": "atacar", "jogador": JOGO.DONO_DA_VEZ,
		"unidade": int(unidade_livre.get("id", -1)), "alvo": Vector2i(0, 0),
	})
	if String(ataque_livre.get("motivo", "")).find("tratado") != -1:
		_erro("sem tratado, o motivo do ataque nao pode falar de tratado", ataque_livre.get("motivo"))

	# Unidade do rival no retrato carrega a classe que a diplomacia le.
	var retrato_vitoria: Dictionary = jogo.estado_para_vitoria()
	for bruto in retrato_vitoria.get("unidades", []):
		_ok(bruto.has("classe"), "unidade do retrato tem classe")
		_ok(["militar", "civil"].has(String(bruto.get("classe", ""))), "classe conhecida no retrato")
		break

	# Sorteio deterministico: mesma semente, mesmo lider; sementes diferentes variam.
	_igual(String(_nova_partida(20261201).lider_atual), String(_nova_partida(20261201).lider_atual),
		"mesma semente sorteia o mesmo lider")
	var vistos := {}
	for i in range(0, 8):
		vistos[String(_nova_partida(20261201 + i * 7).lider_atual)] = true
	_ok(vistos.size() >= 2, "sementes diferentes sorteiam lideres diferentes")

	# Avancar turno fecha promessa vencida e avisa.
	var jogo_promessa := _nova_partida(20261201)
	var lider_da_vez: Dictionary = jogo_promessa.lider()
	jogo_promessa.relacao["promessa"] = {
		"tipo": DIPLOMACIA.PROMESSA_GUERRA, "inicio": jogo_promessa.turno, "prazo": 1,
		"texto": String(lider_da_vez.get("promessa", "")),
	}
	jogo_promessa.relacao["promessa_fechada"] = false
	for i in range(0, 3):
		jogo_promessa.avancar_turno()
	var tipos_promessa := {}
	for bruto in jogo_promessa.relacao.get("memoria", []):
		tipos_promessa[String(bruto["tipo"])] = true
	_ok(tipos_promessa.has("promessa_cumprida"), "a partida fecha a promessa cumprida ao virar o turno")

	# A assinatura carrega a diplomacia: duas partidas iguais batem, uma acao muda.
	_igual(String(_nova_partida(20261201).assinatura()), String(_nova_partida(20261201).assinatura()),
		"duas partidas novas tem a mesma assinatura")
	var jogo_assinado := _nova_partida(20261201)
	var antes_assinatura := String(jogo_assinado.assinatura())
	jogo_assinado.executar_diplomacia(DIPLOMACIA.TRIBUTO)
	_ok(String(jogo_assinado.assinatura()) != antes_assinatura, "ato diplomatico muda a assinatura")


# ------------------------------------------------------------------ 15: salvar e carregar

func _conferir_salvar() -> void:
	var jogo := _nova_partida(20261201)
	jogo.executar_diplomacia(DIPLOMACIA.TRIBUTO)
	jogo.executar_diplomacia(DIPLOMACIA.PROMETER)
	jogo.relacao["guerra"] = true
	jogo.relacao["segredo_revelado"] = true
	jogo.relacao["tratado"] = {"ativo": false, "desde": 3, "trava_ate": 40}

	var arquivo: Dictionary = jogo.retrato_para_arquivo()
	_ok(arquivo.has("lider"), "o arquivo guarda o lider")
	_ok(arquivo.has("relacao"), "o arquivo guarda a relacao")

	# Simula a volta do JSON: tudo vira texto ou numero com ponto flutuante.
	var texto := JSON.stringify(arquivo)
	var volta = JSON.parse_string(texto)
	if typeof(volta) != TYPE_DICTIONARY:
		_erro("o arquivo deveria voltar como objeto", typeof(volta))
		return
	var carregado: RefCounted = JOGO.new()
	_ok(carregado.carregar_retrato(volta), "a partida carrega o arquivo salvo")
	_igual(jogo.lider_atual, String(carregado.lider_atual), "o lider sobrevive ao save")
	_igual(String(jogo.relacao.get("lider", "")), String(carregado.relacao.get("lider", "")),
		"a relacao carregada aponta para o mesmo lider")
	_igual(true, bool(carregado.relacao.get("guerra", false)), "a guerra sobrevive ao save")
	_igual(true, bool(carregado.relacao.get("segredo_revelado", false)), "o segredo revelado sobrevive ao save")
	_igual(40, int((carregado.relacao.get("tratado", {}) as Dictionary).get("trava_ate", 0)),
		"a trava de tratado sobrevive ao save")
	_igual((jogo.relacao.get("memoria", []) as Array).size(),
		(carregado.relacao.get("memoria", []) as Array).size(), "a memoria sobrevive ao save")
	var promessa_salva: Dictionary = carregado.relacao.get("promessa", {})
	_igual(4, promessa_salva.size(), "a promessa sobrevive ao save com os quatro campos")
	_igual(DIPLOMACIA.tipo_de_promessa(DIPLOMACIA.eixo_dominante(jogo.lider()["eixos"])),
		String(promessa_salva.get("tipo", "")), "o tipo da promessa sobrevive ao save")
	_igual(int(jogo.relacao["promessa"]["inicio"]), int(promessa_salva.get("inicio", -1)),
		"a promessa guarda o turno de inicio")
	_igual(int(jogo.relacao["promessa"]["prazo"]), int(promessa_salva.get("prazo", -1)),
		"a promessa guarda o prazo")
	for bruto in carregado.relacao.get("memoria", []):
		var registro: Dictionary = bruto
		_ok(registro.get("turno") is int, "o turno do registro volta como inteiro")
		_ok(registro.get("peso") is int, "o peso do registro volta como inteiro")
		break
	_igual(String(jogo.assinatura()), String(carregado.assinatura()),
		"a partida carregada tem a mesma assinatura da salva")
	_igual(int(jogo.visao_diplomacia()["opiniao"]), int(carregado.visao_diplomacia()["opiniao"]),
		"a opiniao da tela sobrevive ao save")

	# Save antigo, sem lider e sem relacao: carrega e nasce uma relacao nova. O arquivo de hoje
	# grava uma relacao por dono em `relacoes`; o save de antes dos cinco jogadores gravava uma
	# so, em `relacao`. Apagar apenas `relacao` deixaria `relacoes` de pé e o teste estaria
	# medindo a relação guardada, e não a que nasce: por isso as duas chaves saem juntas.
	var velho: Dictionary = jogo.retrato_para_arquivo()
	velho.erase("lider")
	velho.erase("relacao")
	velho.erase("relacoes")
	var antigo: RefCounted = JOGO.new()
	_ok(antigo.carregar_retrato(velho), "save antigo carrega")
	_ok(String(antigo.lider_atual) != "", "save antigo ganha lider sorteado da semente")
	_ok(not antigo.relacao.is_empty(), "save antigo ganha relacao nova")
	_igual(DIPLOMACIA.OPINIAO_INICIAL, int(antigo.relacao.get("opiniao", -1)),
		"relacao do save antigo comeca neutra")
	_igual(false, bool(antigo.relacao.get("guerra", true)), "relacao do save antigo comeca em paz")

	# Relacao truncada no arquivo nao pode derrubar o carregamento.
	var truncado: Dictionary = jogo.retrato_para_arquivo()
	truncado.erase("relacoes")
	truncado["relacao"] = {"lider": jogo.lider_atual, "opiniao": 137, "memoria": "isso nao e lista"}
	var torto: RefCounted = JOGO.new()
	_ok(torto.carregar_retrato(truncado), "relacao truncada nao derruba o carregamento")
	_entre(int(torto.relacao.get("opiniao", -1)), 0, 100, "opiniao fora da escala volta presa")
	_igual(0, (torto.relacao.get("memoria", []) as Array).size(), "memoria invalida vira lista vazia")
