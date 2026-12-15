extends SceneTree
# Prova da fase 7: as oito nações e os dezesseis perfis de lider (dois por nação), memoria com
# decaimento, opiniao em cinco faixas, promessa verificavel com prazo, tratado com trava, as sete
# acoes (incluindo o pedido de paz), quem declarou cada guerra e a integracao com a partida
# (comando de diplomacia, ataque barrado por tratado, save com relacao). No fim, o dossie da
# tela: o lider na linha maior, o povo na menor e na placa do retrato.
# Roda sem tela:
# Godot --headless --path . --script tools/teste_diplomacia.gd --quit

const DIPLOMACIA := preload("res://scripts/sim/diplomacia.gd")
const IA_RIVAL := preload("res://scripts/sim/ia_rival.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const HUD := preload("res://scripts/hud.gd")
const CONFIG := preload("res://scripts/ui/config.gd")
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
const TOTAL_ESPERADO := 1407

var provas := 0
var falhas := 0
var lideres_do_arquivo := []
var povos_do_arquivo := []
var hud: CanvasLayer


func _initialize() -> void:
	print("== teste da diplomacia ==")
	# O dossie da tela e provado num HUD de verdade, e o HUD so entra na arvore depois do
	# primeiro quadro: sem ele o viewport e nulo e o cartao nao pode pedir foco.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	hud = HUD.new()
	# O objeto de configuracoes e do main, e a tela le dele: aqui ele nasce vazio, sem tocar
	# em user://config.cfg, para a prova nao depender do arquivo do jogador.
	hud.config = CONFIG.new()
	get_root().add_child(hud)
	hud.montar()
	hud.mostrar_menu(false)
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
	_conferir_declaracao()
	_conferir_paz()
	_conferir_desgaste()
	_conferir_paz_inicial()
	_conferir_tela_do_lider()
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


# Tipos de registro que a memoria guarda hoje, para as provas falarem de tipo em vez de indice.
func _tipos_de_registro(relacao: Dictionary) -> Dictionary:
	var tipos := {}
	for bruto in relacao.get("memoria", []):
		if typeof(bruto) == TYPE_DICTIONARY:
			tipos[String((bruto as Dictionary).get("tipo", ""))] = true
	return tipos


# Peso cru do registro do tipo pedido; -999 quando o tipo nao esta na memoria, para a prova que
# espera um peso falhar com numero visivel em vez de passar por ausencia.
func _peso_do_registro(relacao: Dictionary, tipo: String) -> int:
	for bruto in relacao.get("memoria", []):
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		if String((bruto as Dictionary).get("tipo", "")) == tipo:
			return int((bruto as Dictionary).get("peso", 0))
	return -999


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
	var nomes_trocados: Array = []
	var titulos_sem_lider: Array = []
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
		# O dossiê mostra o líder na linha maior: `titulo` é o líder com epíteto e `nome` é o
		# povo, que a placa do retrato repete. A prova prende essa leitura porque trocar os
		# dois campos devolveria o defeito que a tela tinha.
		var nome_do_povo := String((nacoes.get(nacao, {}) as Dictionary).get("nome", ""))
		if nome_do_povo == "" or nome != nome_do_povo:
			nomes_trocados.append(id)
		if titulo == nome or not titulo.contains(",") or titulo.begins_with(nome):
			titulos_sem_lider.append(id)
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
	_ok(nomes_trocados.is_empty(),
		"o campo nome de todo lider e o nome do povo: %s" % str(nomes_trocados))
	_ok(titulos_sem_lider.is_empty(),
		"o campo titulo de todo lider comeca pelo lider, com epiteto: %s" % str(titulos_sem_lider))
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
	_igual(7, DIPLOMACIA.ACOES.size(), "sete acoes diplomaticas")
	for acao in [DIPLOMACIA.TRATADO, DIPLOMACIA.TRIBUTO, DIPLOMACIA.PROMETER,
			DIPLOMACIA.RECUSAR, DIPLOMACIA.PAZ, DIPLOMACIA.DENUNCIA, DIPLOMACIA.GUERRA]:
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
	_igual(30, DIPLOMACIA.OPINIAO_MINIMA_DA_PAZ, "abaixo de 30 de opiniao o lider nao assina paz")
	_ok(DIPLOMACIA.CUSTO_DA_PAZ_CARA > DIPLOMACIA.CUSTO_DA_PAZ, "a paz cara custa mais que a barata")
	_ok(DIPLOMACIA.OPINIAO_DA_PAZ_BARATA > DIPLOMACIA.OPINIAO_MINIMA_DA_PAZ,
		"a paz barata pede mais opiniao que o minimo")
	_ok(DIPLOMACIA.OPINIAO_DA_PAZ_DE_GRACA > DIPLOMACIA.OPINIAO_DA_PAZ_BARATA,
		"a paz de graca pede mais opiniao que a barata")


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
	_igual(DIPLOMACIA.SEM_DECLARACAO, DIPLOMACIA.quem_declarou(r),
		"relacao nova nao tem guerra de ninguem")

	# As dezesseis relacoes novas nascem em paz, e nenhuma delas tem declarante conhecido.
	var fora_da_paz := 0
	for lider in lideres_do_arquivo:
		var nova: Dictionary = DIPLOMACIA.nova_relacao(String(lider.get("id", "")), 3)
		if bool(nova.get("guerra", true)) or DIPLOMACIA.quem_declarou(nova) != DIPLOMACIA.SEM_DECLARACAO:
			fora_da_paz += 1
	_igual(0, fora_da_paz, "as dezesseis relacoes novas nascem em paz")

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
	var ainda_travada: Dictionary = DIPLOMACIA.politica(r, "m", 29)
	_ok(int(ainda_travada["total"]) < 0, "trava ainda pesa no turno anterior ao dela")
	var passada: Dictionary = DIPLOMACIA.politica(r, "m", 30)
	_igual(0, int(passada["total"]), "passada a trava, o peso some")
	_igual(0, (passada["linhas"] as Array).size(), "passada a trava, a linha some")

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
			"tratado_ativo", "tratado_desde", "trava_ate", "guerra", "declarante", "acoes"]:
		_ok(resumo.has(chave), "resumo tem a chave " + chave)
	# O fixture e sintetico e nao segue a convencao do arquivo (nome = povo, titulo = lider); o
	# que se prova aqui e que o resumo repassa os dois campos sem trocar nem renomear.
	_igual("Lider de Teste", String(resumo["nome"]), "resumo repassa o campo nome do lider")
	_igual("Senhor do Teste", String(resumo["titulo"]), "resumo repassa o campo titulo do lider")
	_igual("comercio", String(resumo["dominante"]), "resumo traz o eixo dominante")
	_igual(String(lider["promessa"]), String(resumo["promessa_proposta"]), "resumo traz a promessa do lider")
	_igual("", String(resumo["segredo"]), "segredo escondido ate ser revelado")
	_igual(false, bool(resumo["segredo_revelado"]), "resumo diz que o segredo esta oculto")
	_igual(false, bool(resumo["tratado_ativo"]), "resumo sem tratado")
	_igual(false, bool(resumo["guerra"]), "resumo em paz")
	_igual(DIPLOMACIA.SEM_DECLARACAO, String(resumo["declarante"]), "resumo em paz nao tem declarante")
	_igual(7, (resumo["acoes"] as Dictionary).size(), "resumo traz as sete acoes")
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


# ------------------------------------------------------------------ 13b: dossie na tela

func _conferir_tela_do_lider() -> void:
	# O dossie recebe o mesmo par que a cena monta: em `nome` vai o povo e em `titulo` vai o
	# lider com epiteto. A prova abre um HUD de verdade e le o que a tela desenhou, para a
	# hierarquia nao voltar a trocar sem uma prova vermelha.
	var vitoria := {}
	for bruto in lideres_do_arquivo:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		if String((bruto as Dictionary).get("id", "")) == "forjador_do_vale":
			vitoria = bruto
			break
	_ok(not vitoria.is_empty(), "o lider forjador_do_vale esta no arquivo")
	# A identidade e o filtro de sete campos que o main manda: so o que o retrato e o texto usam.
	var identidade := {
		"id": String(vitoria.get("id", "")),
		"nome": String(vitoria.get("nome", "")),
		"genero": String(vitoria.get("genero", "m")),
		"cor": String(vitoria.get("cor", "")),
		"emblema": String(vitoria.get("emblema", "")),
		"adorno": String(vitoria.get("adorno", "")),
		"silhueta": String(vitoria.get("silhueta", "")),
	}
	var nome_do_povo := String(vitoria.get("nome", ""))
	var titulo_do_lider := String(vitoria.get("titulo", ""))
	hud.mostrar_diplomacia({
		"nome": nome_do_povo,
		"titulo": titulo_do_lider,
		"lider": identidade,
		"opiniao": 50,
		"faixa": DIPLOMACIA.NEUTRO,
		"motivos": [],
		"acoes": {},
	})
	var linhas: Array[String] = hud.linhas_do_lider_na_tela()
	_ok(linhas.size() == 2, "o dossie escreve duas linhas de cabecalho: %d" % linhas.size())
	_igual(titulo_do_lider, linhas[0] if linhas.size() > 0 else "",
		"a linha maior do dossie mostra o lider")
	_igual(nome_do_povo, linhas[1] if linhas.size() > 1 else "",
		"a linha menor do dossie mostra o povo")
	# O povo entra entre parenteses: o titulo ja traz virgula e artigo ("a Rainha do Imperio"),
	# entao uma segunda virgula viraria "da ... da" e leria como outro titulo.
	_igual("%s (%s)" % [titulo_do_lider, nome_do_povo], hud.texto_do_lider(),
		"a frase comeca pelo lider e nomeia o povo depois")
	_igual(nome_do_povo.to_upper(), String(hud.placa_do_lider().get("povo_na_placa", "")),
		"a placa ao lado do retrato continua com o povo")
	hud.esconder_diplomacia()
	# O cartao de erro da cena manda `titulo` vazio e "Rival" em `nome`: sem lider, o povo sobe
	# para a linha maior em vez de o dossie abrir com um buraco no topo.
	hud.mostrar_diplomacia({"nome": "Rival", "titulo": ""})
	linhas = hud.linhas_do_lider_na_tela()
	_ok(linhas.size() == 2 and linhas[0] == "Rival" and linhas[1] == "",
		"sem titulo, o povo ocupa a linha maior e a menor fica vazia: %s" % str(linhas))
	_igual("Rival", hud.texto_do_lider(), "e a frase fica so com o povo, sem parenteses vazios")
	hud.esconder_diplomacia()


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

	# Paz pedida pela partida: com a opiniao no teto ela sai de graca e desliga a guerra; em paz,
	# o segundo pedido e barrado pelo estado, e nao pelo ouro.
	var jogo_paz := _nova_partida(20261201)
	jogo_paz.relacao["guerra"] = true
	for i in range(DIPLOMACIA.MEMORIA_MAX):
		DIPLOMACIA.registrar(jogo_paz.relacao, "ajuda_%d" % i, 20, jogo_paz.turno, "Ajuda.")
	var ouro_da_paz := int(jogo_paz.jogadores[0].ouro)
	var paz: Dictionary = jogo_paz.executar_diplomacia(DIPLOMACIA.PAZ)
	_ok(bool(paz.get("ok", false)), "a partida aceita o pedido de paz")
	_igual(0, int(paz.get("custo", -1)), "a paz com a opiniao no teto e de graca")
	_igual(ouro_da_paz, int(jogo_paz.jogadores[0].ouro), "a paz de graca nao cobra ouro")
	_igual(false, bool(jogo_paz.relacao.get("guerra", true)), "a paz desliga a guerra da partida")
	_ok(_tipos_de_registro(jogo_paz.relacao).has(DIPLOMACIA.PAZ_ASSINADA),
		"a paz entra na memoria da partida")
	var paz_de_novo: Dictionary = jogo_paz.executar_diplomacia(DIPLOMACIA.PAZ)
	_igual(false, bool(paz_de_novo.get("ok", true)), "ja em paz, a partida recusa o segundo pedido")
	_ok(String(paz_de_novo.get("motivo", "")).length() > 0, "a recusa do segundo pedido tem motivo")

	# Opiniao no chao: a partida recusa a paz e nao cobra nada.
	var jogo_duro := _nova_partida(20261201)
	jogo_duro.relacao["guerra"] = true
	for i in range(DIPLOMACIA.MEMORIA_MAX):
		DIPLOMACIA.registrar(jogo_duro.relacao, "ataque_%d" % i, DIPLOMACIA.PESO_GUERRA,
			jogo_duro.turno, "Ataque.")
	var ouro_do_duro := int(jogo_duro.jogadores[0].ouro)
	var duro: Dictionary = jogo_duro.executar_diplomacia(DIPLOMACIA.PAZ)
	_igual(false, bool(duro.get("ok", true)), "com a opiniao no chao a partida recusa a paz")
	_ok(String(duro.get("motivo", "")).length() > 0, "a recusa da paz na partida tem motivo")
	_igual(true, bool(jogo_duro.relacao.get("guerra", false)), "a guerra continua depois da recusa")
	_igual(ouro_do_duro, int(jogo_duro.jogadores[0].ouro), "a recusa da paz nao cobra ouro")

	# A barra da paz que a tela mostra e a do nivel jogado, e nao so o preco da mesa: com 42 de
	# opiniao a branda ja assina e o normal ainda recusa. Antes desta prova a tela dizia "precisa
	# de 30" e o clique recusava por 55, que e o mesmo defeito que o dono relatou como "nao achei
	# como pedir paz" (ressalva 10).
	var jogo_da_barra := _nova_partida(20261201)
	jogo_da_barra.relacao["guerra"] = true
	# A opiniao da partida nova nao e 50: o retrato ja pesa eixos e historia. A prova le o numero
	# e sobe por memoria ate 42, que fica acima do preco da mesa (30) e da branda (40) e abaixo
	# do normal (55): e essa faixa estreita que separa os dois niveis.
	var base_da_barra := int(jogo_da_barra.visao_diplomacia()["opiniao"])
	DIPLOMACIA.registrar(jogo_da_barra.relacao, "ajuste_da_prova", 42 - base_da_barra,
		jogo_da_barra.turno, "Ajuste da prova.")
	jogo_da_barra.jogadores[0].ouro = 500
	var barra_normal: Dictionary = jogo_da_barra.visao_diplomacia()
	var opiniao_da_barra := int(barra_normal["opiniao"])
	_igual(42, opiniao_da_barra, "a opiniao da prova da barra da paz e 42")
	var paz_normal: Dictionary = barra_normal["acoes"][DIPLOMACIA.PAZ]
	_igual(false, bool(paz_normal.get("ok", true)), "no normal a tela nao promete paz abaixo de 55")
	_ok(String(paz_normal.get("motivo", "")).find("55") != -1,
		"a recusa da tela cita a barra do normal e nao so o preco de 30")
	jogo_da_barra.dificuldade_do_rival = IA_RIVAL.DIFICULDADE_BRANDA
	var barra_branda: Dictionary = jogo_da_barra.visao_diplomacia()
	var paz_branda: Dictionary = barra_branda["acoes"][DIPLOMACIA.PAZ]
	_igual(true, bool(paz_branda.get("ok", false)), "na branda a tela libera a paz com a opiniao em 42")
	var clique_da_paz: Dictionary = jogo_da_barra.executar_diplomacia(DIPLOMACIA.PAZ)
	_ok(bool(clique_da_paz.get("ok", false)), "o clique que a tela liberou tambem e aceito pela partida")
	_igual(false, bool(jogo_da_barra.relacao.get("guerra", true)), "a paz liberada na branda desliga a guerra")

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
	# A guerra entra pela declaracao do lider, e nao por um campo escrito a mao: e a memoria da
	# declaracao que precisa sobreviver ao save para o declarante continuar sabido na volta.
	DIPLOMACIA.registrar_declaracao_do_lider(jogo.relacao, jogo.lider(), jogo.turno)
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
	_igual(1, int(carregado.relacao.get("guerra_desde", 0)), "o inicio da guerra sobrevive ao save")
	_igual(DIPLOMACIA.DECLAROU_O_LIDER, DIPLOMACIA.quem_declarou(carregado.relacao),
		"quem declarou a guerra sobrevive ao save pela memoria")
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

	# O relogio do desgaste e estado da relacao e volta do save. A guerra comeca no turno 10 e o
	# retrato e salvo no 30: o inicio guardado e o mesmo, e o desgaste de 20 forma preco e motivo
	# iguais antes e depois de passar pelo JSON.
	var jogo_tardio := _nova_partida(20261201)
	jogo_tardio.turno = 10
	DIPLOMACIA.registrar_declaracao_do_lider(jogo_tardio.relacao, jogo_tardio.lider(), 10)
	jogo_tardio.turno = 30
	var base_tardia := int(DIPLOMACIA.opiniao_atual(jogo_tardio.retrato(), jogo_tardio.relacao, jogo_tardio.lider(), 30))
	DIPLOMACIA.registrar(jogo_tardio.relacao, "ajuste_da_prova", 40 - base_tardia, 30, "Ajuste da prova.")
	var pedido_antes := DIPLOMACIA.pedido_de_paz(jogo_tardio.retrato(), jogo_tardio.relacao, jogo_tardio.lider(), 30)
	_igual(40, int(pedido_antes["opiniao"]), "o ajuste da prova deixa a opiniao em 40")
	_igual(20, int(pedido_antes["desgaste"]), "a guerra de 20 turnos tem desgaste no teto")
	_igual(10, int(pedido_antes["preco"]), "e a paz custa 10 antes do save")
	var arquivo_tardio: Dictionary = jogo_tardio.retrato_para_arquivo()
	var volta_tardia = JSON.parse_string(JSON.stringify(arquivo_tardio))
	var carregado_tardio: RefCounted = JOGO.new()
	_ok(carregado_tardio.carregar_retrato(volta_tardia), "save de guerra longa carrega")
	_igual(10, int(carregado_tardio.relacao.get("guerra_desde", 0)), "o inicio da guerra longa sobrevive ao save")
	_igual(20, DIPLOMACIA.desgaste_de_guerra(carregado_tardio.relacao, 30), "o desgaste de 20 turnos sobrevive ao save")
	var pedido_depois := DIPLOMACIA.pedido_de_paz(carregado_tardio.retrato(), carregado_tardio.relacao, carregado_tardio.lider(), 30)
	_igual(int(pedido_antes["opiniao"]), int(pedido_depois["opiniao"]), "a opiniao com desgaste sobrevive ao save")
	_igual(int(pedido_antes["preco"]), int(pedido_depois["preco"]), "o preco com desgaste sobrevive ao save")
	_igual(String(pedido_antes["motivo"]), String(pedido_depois["motivo"]), "o motivo com desgaste sobrevive ao save")
	_igual(int(pedido_antes["desgaste"]), int(pedido_depois["desgaste"]), "o proprio desgaste sobrevive ao save")

	# Save anterior a 1.2.0 em guerra, sem `guerra_desde`: o relogio nasce no turno carregado e nao
	# ha desgaste retroativo. O ajuste deixa a opiniao em 20, que e a conta sem os 20 devolvidos.
	var velho_tardio: Dictionary = jogo_tardio.retrato_para_arquivo()
	(velho_tardio["relacao"] as Dictionary).erase("guerra_desde")
	var relacoes_velhas: Dictionary = velho_tardio["relacoes"]
	(relacoes_velhas["1"] as Dictionary).erase("guerra_desde")
	var volta_velha = JSON.parse_string(JSON.stringify(velho_tardio))
	var carregado_velho: RefCounted = JOGO.new()
	_ok(carregado_velho.carregar_retrato(volta_velha), "save anterior a 1.2.0 em guerra carrega")
	_igual(30, int(carregado_velho.relacao.get("guerra_desde", 0)), "save antigo em guerra comeca o relogio no turno carregado")
	_igual(0, DIPLOMACIA.desgaste_de_guerra(carregado_velho.relacao, 30), "save antigo em guerra nao ganha desgaste retroativo")
	_igual(20, DIPLOMACIA.opiniao_atual(carregado_velho.retrato(), carregado_velho.relacao, carregado_velho.lider(), 30), "e a opiniao fica nos 20 de antes do desgaste")

	# Campo de guerra em paz ou no futuro tambem e normalizado na volta: em paz zera, e inicio
	# depois do turno carregado fica preso ao turno, para o relogio nunca andar para tras.
	var em_paz_salva: Dictionary = DIPLOMACIA.nova_relacao("lider", 10)
	em_paz_salva["guerra_desde"] = 10
	var paz_carregada: Dictionary = JOGO.new()._relacao_do_arquivo(em_paz_salva, "lider", 30)
	_igual(0, int(paz_carregada.get("guerra_desde", -1)), "relacao em paz zera o relogio de guerra no carregamento")
	var futuro := DIPLOMACIA.nova_relacao("lider", 10)
	futuro["guerra"] = true
	futuro["guerra_desde"] = 50
	var futuro_carregado: Dictionary = JOGO.new()._relacao_do_arquivo(futuro, "lider", 30)
	_igual(30, int(futuro_carregado.get("guerra_desde", 0)), "inicio de guerra no futuro fica preso ao turno carregado")


# ------------------------------------------------------------------ 17: quem declarou a guerra

# A queixa do dono: atacar uma unidade de quem declarou guerra contra ele nao pode custar
# opiniao. O modulo nao ganha campo novo para isso, porque o save monta a relacao campo por
# campo e uma chave nova sumiria na volta: o declarante e deduzido da memoria, e o ultimo ato
# que decide o estado da guerra manda.
func _conferir_declaracao() -> void:
	var retrato := _retrato_base()
	var neutro := _lider(_eixos_uniformes(0))

	# Guerra declarada pelo jogador: atacar depois disso continua sendo ataque que cobra.
	var do_jogador := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.aplicar(retrato, do_jogador, neutro, DIPLOMACIA.GUERRA, 10)
	_igual(DIPLOMACIA.DECLAROU_O_JOGADOR, DIPLOMACIA.quem_declarou(do_jogador),
		"guerra declarada pelo jogador e do jogador")
	DIPLOMACIA.registrar_ataque(do_jogador, neutro, 11)
	_ok(_tipos_de_registro(do_jogador).has("ataque"), "na guerra do jogador o ataque entra como ataque")
	_ok(not _tipos_de_registro(do_jogador).has(DIPLOMACIA.ATAQUE_NA_GUERRA_DELE),
		"na guerra do jogador o ataque nao entra como revide")
	_igual(DIPLOMACIA.PESO_ATAQUE, _peso_do_registro(do_jogador, "ataque"),
		"atacar na guerra do jogador custa os 12 de sempre")

	# Guerra declarada pelo lider: o revide do jogador nao custa nada.
	var do_lider := DIPLOMACIA.nova_relacao("lider", 10)
	_ok(DIPLOMACIA.registrar_declaracao_do_lider(do_lider, neutro, 10),
		"a declaracao do lider entra na relacao")
	_igual(true, bool(do_lider.get("guerra", false)), "a declaracao do lider liga a guerra")
	_igual(DIPLOMACIA.DECLAROU_O_LIDER, DIPLOMACIA.quem_declarou(do_lider), "quem declarou foi o lider")
	_ok(not DIPLOMACIA.registrar_declaracao_do_lider(do_lider, neutro, 11),
		"o lider nao declara guerra duas vezes")
	_igual(0, _peso_do_registro(do_lider, DIPLOMACIA.GUERRA_CONTRA_VOCE),
		"a declaracao do lider nao cobra peso: a politica ja cobra os 30 da guerra")
	_igual(10, int(do_lider.get("ultima_acao", 0)), "a declaracao do lider entra como ultimo ato")
	DIPLOMACIA.registrar_ataque(do_lider, neutro, 12)
	_ok(_tipos_de_registro(do_lider).has(DIPLOMACIA.ATAQUE_NA_GUERRA_DELE),
		"o revide entra na memoria com tipo proprio")
	_ok(not _tipos_de_registro(do_lider).has("ataque"), "o revide nao entra como ataque que cobra")
	_igual(0, _peso_do_registro(do_lider, DIPLOMACIA.ATAQUE_NA_GUERRA_DELE),
		"revidar guerra declarada pelo lider nao custa opiniao")
	_igual(DIPLOMACIA.DECLAROU_O_LIDER, DIPLOMACIA.quem_declarou(do_lider),
		"e a guerra continua sendo do lider")

	# Guerra ligada direto, sem memoria: foi o golpe da IA, que nao registrava nada.
	var da_ia := DIPLOMACIA.nova_relacao("lider", 10)
	da_ia["guerra"] = true
	_igual(DIPLOMACIA.DECLAROU_O_LIDER, DIPLOMACIA.quem_declarou(da_ia),
		"guerra ligada sem ato do jogador e do lider")
	DIPLOMACIA.registrar_ataque(da_ia, neutro, 12)
	_igual(0, _peso_do_registro(da_ia, DIPLOMACIA.ATAQUE_NA_GUERRA_DELE),
		"revide em guerra sem declaracao registrada tambem nao custa")

	# Depois da paz, atacar de novo volta a ser ataque do jogador.
	var depois := DIPLOMACIA.aceite_de_paz(do_lider, neutro, 13)
	_ok(bool(depois["ok"]), "a paz assinada no meio da guerra funciona")
	DIPLOMACIA.registrar_ataque(do_lider, neutro, 14)
	_igual(DIPLOMACIA.PESO_ATAQUE, _peso_do_registro(do_lider, "ataque"),
		"depois da paz, atacar volta a custar os 12")
	_igual(DIPLOMACIA.DECLAROU_O_JOGADOR, DIPLOMACIA.quem_declarou(do_lider),
		"e a guerra nova passa a ser do jogador")

	# Tratado em pe: quem rompe e o lider, e o jogador nao paga denuncia nem trava.
	var com_tratado := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.aplicar(retrato, com_tratado, neutro, DIPLOMACIA.TRATADO, 10)
	_ok(DIPLOMACIA.registrar_declaracao_do_lider(com_tratado, neutro, 11),
		"o lider declara guerra com tratado em pe")
	_igual(false, bool((com_tratado.get("tratado", {}) as Dictionary).get("ativo", true)),
		"a declaracao do lider derruba o tratado")
	_igual(0, int((com_tratado.get("tratado", {}) as Dictionary).get("trava_ate", -1)),
		"e nao deixa trava, porque quem rompeu o tratado foi ele")
	_ok(not _tipos_de_registro(com_tratado).has("denuncia"),
		"a declaracao do lider nao vira denuncia do jogador")

	# Cidade capturada conta como ato do jogador: sitiar e escalar, nao revidar.
	var conquistada := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.registrar_cidade_capturada(conquistada, neutro, 10, "Tomada")
	_igual(DIPLOMACIA.DECLAROU_O_JOGADOR, DIPLOMACIA.quem_declarou(conquistada),
		"tomar cidade e ato do jogador")


# ------------------------------------------------------------------ 18: pedido de paz

# A outra queixa do dono: nao havia como pedir paz. A paz e um acordo de dois lados, com preco
# que sobe quando a opiniao cai, recusa com motivo e um aceite que desliga a guerra sem virar
# tratado nem render opiniao.
func _conferir_paz() -> void:
	var retrato := _retrato_base()
	var neutro := _lider(_eixos_uniformes(0))

	# Escada do preco: de graca, barata e cara.
	_igual(0, DIPLOMACIA.preco_da_paz(60), "opiniao 60 assina a paz de graca")
	_igual(0, DIPLOMACIA.preco_da_paz(100), "opiniao 100 assina a paz de graca")
	_igual(DIPLOMACIA.CUSTO_DA_PAZ, DIPLOMACIA.preco_da_paz(45), "opiniao 45 paga a paz barata")
	_igual(DIPLOMACIA.CUSTO_DA_PAZ, DIPLOMACIA.preco_da_paz(59), "opiniao 59 paga a paz barata")
	_igual(DIPLOMACIA.CUSTO_DA_PAZ_CARA, DIPLOMACIA.preco_da_paz(30), "opiniao 30 paga a paz cara")
	_igual(DIPLOMACIA.CUSTO_DA_PAZ_CARA, DIPLOMACIA.preco_da_paz(44), "opiniao 44 paga a paz cara")

	# A condicao escrita mostra a mesma conta, sem pronome nenhum.
	_ok(DIPLOMACIA.condicao_da_paz(20).find("%d" % DIPLOMACIA.OPINIAO_MINIMA_DA_PAZ) != -1,
		"com opiniao baixa a condicao fala do minimo")
	_ok(DIPLOMACIA.condicao_da_paz(50).find("%d" % DIPLOMACIA.CUSTO_DA_PAZ) != -1,
		"com opiniao media a condicao fala do preco barato")
	_ok(DIPLOMACIA.condicao_da_paz(70).find("graça") != -1,
		"com opiniao alta a condicao diz que sai de graça")

	# Em paz, pedir paz e recusado antes de qualquer conta.
	var em_paz := DIPLOMACIA.nova_relacao("lider", 10)
	var permissao_em_paz: Dictionary = DIPLOMACIA.aceitaria(retrato, em_paz, neutro, DIPLOMACIA.PAZ, 10)
	_igual(false, bool(permissao_em_paz["ok"]), "aceitaria recusa paz de quem ja esta em paz")
	_igual("Vocês já estão em paz.", String(permissao_em_paz["motivo"]), "e diz que ja estao em paz")
	var pedido_em_paz: Dictionary = DIPLOMACIA.pedido_de_paz(retrato, em_paz, neutro, 10)
	_igual(false, bool(pedido_em_paz["pode"]), "em paz o jogador nao pode pedir paz")
	_igual(false, bool(pedido_em_paz["aceita"]), "e o pedido nao aparece como aceito")
	_igual(DIPLOMACIA.SEM_DECLARACAO, String(pedido_em_paz["declarante"]),
		"pedido em paz nao tem declarante")

	# Guerra com perfil zero e sem memoria: opiniao 20, recusa com motivo e sem cobrar.
	var sem_opiniao := DIPLOMACIA.nova_relacao("lider", 10)
	sem_opiniao["guerra"] = true
	var congelada: Dictionary = sem_opiniao.duplicate(true)
	var pedido_recusado: Dictionary = DIPLOMACIA.pedido_de_paz(retrato, sem_opiniao, neutro, 10)
	_igual(20, int(pedido_recusado["opiniao"]), "guerra sem memoria derruba a opiniao para 20")
	_igual(true, bool(pedido_recusado["pode"]), "em guerra o jogador pode pedir paz")
	_igual(false, bool(pedido_recusado["aceita"]), "com opiniao 20 o lider recusa a paz")
	_igual(0, int(pedido_recusado["preco"]), "a recusa nao cobra preco")
	_ok(String(pedido_recusado["motivo"]).length() > 0, "a recusa da paz tem motivo")
	_ok(String(pedido_recusado["condicao"]).find("%d" % DIPLOMACIA.OPINIAO_MINIMA_DA_PAZ) != -1,
		"a condicao da recusa diz quanto falta de opiniao")
	_igual(DIPLOMACIA.DECLAROU_O_LIDER, String(pedido_recusado["declarante"]),
		"a guerra ligada direto e do lider")
	_igual(congelada, sem_opiniao, "pedir paz nao mexe na relacao")

	# Uma ajuda de 10 leva a opiniao ao minimo, e a paz sai pelo preco caro.
	var cara := DIPLOMACIA.nova_relacao("lider", 10)
	cara["guerra"] = true
	DIPLOMACIA.registrar(cara, "ajuda", 10, 10, "Ajuda.")
	var pedido_caro: Dictionary = DIPLOMACIA.pedido_de_paz(retrato, cara, neutro, 10)
	_igual(30, int(pedido_caro["opiniao"]), "guerra com uma ajuda deixa a opiniao no minimo")
	_igual(true, bool(pedido_caro["aceita"]), "no minimo de opiniao o lider ja aceita")
	_igual(DIPLOMACIA.CUSTO_DA_PAZ_CARA, int(pedido_caro["preco"]), "e cobra os 20 da paz cara")

	# Duas ajudas somam 35 e levam a opiniao a 55: aceita pelo preco barato.
	var barata := DIPLOMACIA.nova_relacao("lider", 10)
	barata["guerra"] = true
	for ajuda in [["ajuda_grande", 20], ["ajuda_pequena", 15]]:
		DIPLOMACIA.registrar(barata, String(ajuda[0]), int(ajuda[1]), 10, "Ajuda.")
	var pedido_barato: Dictionary = DIPLOMACIA.pedido_de_paz(retrato, barata, neutro, 10)
	_igual(55, int(pedido_barato["opiniao"]), "guerra com 35 de memoria deixa a opiniao em 55")
	_igual(true, bool(pedido_barato["aceita"]), "com opiniao 55 o lider aceita a paz")
	_igual(DIPLOMACIA.CUSTO_DA_PAZ, int(pedido_barato["preco"]), "e cobra os 10 da paz barata")

	# Opiniao no teto: a paz sai de graca.
	var de_graca := DIPLOMACIA.nova_relacao("lider", 10)
	de_graca["guerra"] = true
	for i in range(DIPLOMACIA.MEMORIA_MAX):
		DIPLOMACIA.registrar(de_graca, "ajuda_%d" % i, 20, 10, "Ajuda.")
	var pedido_graca: Dictionary = DIPLOMACIA.pedido_de_paz(retrato, de_graca, neutro, 10)
	_igual(100, int(pedido_graca["opiniao"]), "doze ajudas levam a opiniao ao teto")
	_igual(true, bool(pedido_graca["aceita"]), "a opiniao no teto assina a paz")
	_igual(0, int(pedido_graca["preco"]), "e a paz sai de graca")
	_ok(String(pedido_graca["motivo"]).find("graça") != -1, "o motivo diz que a paz e de graça")

	# Aceite: desliga a guerra, guarda o ultimo ato e registra a paz sem peso.
	var antes_da_paz := DIPLOMACIA.opiniao_atual(retrato, barata, neutro, 11)
	var aplicada: Dictionary = DIPLOMACIA.aplicar(retrato, barata, neutro, DIPLOMACIA.PAZ, 11)
	_ok(bool(aplicada["ok"]), "aplicar paz funciona")
	_igual(DIPLOMACIA.CUSTO_DA_PAZ, int(aplicada["custo"]), "aplicar paz devolve o custo")
	_igual(1, (aplicada["eventos"] as Array).size(), "a paz gera um evento")
	_igual(false, bool(barata.get("guerra", true)), "a paz desliga a guerra")
	_igual(11, int(barata.get("ultima_acao", 0)), "a relacao sabe do ultimo ato depois da paz")
	_ok(_tipos_de_registro(barata).has(DIPLOMACIA.PAZ_ASSINADA), "a paz entra na memoria")
	_igual(0, _peso_do_registro(barata, DIPLOMACIA.PAZ_ASSINADA), "a paz nao rende opiniao")
	var depois_da_paz := DIPLOMACIA.opiniao_atual(retrato, barata, neutro, 11)
	_igual(30, depois_da_paz - antes_da_paz, "a paz devolve os 30 da politica de guerra")

	# Recusa no aplicar: a guerra continua e nada muda.
	var congelada_recusa: Dictionary = sem_opiniao.duplicate(true)
	var recusada_aplicada: Dictionary = DIPLOMACIA.aplicar(retrato, sem_opiniao, neutro, DIPLOMACIA.PAZ, 11)
	_igual(false, bool(recusada_aplicada["ok"]), "aplicar paz respeita a recusa")
	_igual(true, bool(sem_opiniao.get("guerra", false)), "e a guerra continua")
	_igual(congelada_recusa, sem_opiniao, "aplicar recusado nao mexe na relacao")

	# Sem guerra nao ha paz a assinar.
	var sem_guerra := DIPLOMACIA.nova_relacao("lider", 10)
	var nada: Dictionary = DIPLOMACIA.aceite_de_paz(sem_guerra, neutro, 10)
	_igual(false, bool(nada["ok"]), "aceite de paz sem guerra nao faz nada")
	_igual(0, (nada["eventos"] as Array).size(), "e nao gera evento")


# ------------------------------------------------------------------ 18: desgaste de guerra

# O desgaste e derivado de `guerra_desde` e do turno, nao da memoria: cada turno completo
# devolve um dos 30 pontos da politica de guerra, ate 20, e a paz fica mais barata sem nunca
# sair de graca para quem ainda nao tem opiniao. As provas fixam o relogio, a tabela de preco,
# a recusa legivel, o tributo que continua valendo e o limite do teto.
func _conferir_desgaste() -> void:
	var retrato := _retrato_base()
	var neutro := _lider(_eixos_uniformes(0))

	# O relogio nasce na declaracao, nao na memoria, e so a paz o zera.
	var nova := DIPLOMACIA.nova_relacao("lider", 10)
	_igual(0, int(nova.get("guerra_desde", -1)), "relacao nova nasce sem relogio de guerra")
	var longa := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.registrar_declaracao_do_lider(longa, neutro, 10)
	_igual(10, int(longa.get("guerra_desde", 0)), "declaracao do lider abre o relogio no turno")
	_igual(0, DIPLOMACIA.turnos_de_guerra(longa, 10), "no turno da declaracao ainda nao ha turno completo")
	_igual(1, DIPLOMACIA.desgaste_de_guerra(longa, 11), "um turno completo devolve um ponto")
	_igual(10, DIPLOMACIA.desgaste_de_guerra(longa, 20), "dez turnos devolvem dez pontos")
	_igual(20, DIPLOMACIA.turnos_de_guerra(longa, 30), "vinte turnos completos")
	_igual(20, DIPLOMACIA.desgaste_de_guerra(longa, 30), "vinte turnos batem no teto")
	_igual(20, DIPLOMACIA.desgaste_de_guerra(longa, 100), "o desgaste nao passa do teto")
	_igual(0, DIPLOMACIA.desgaste_de_guerra(nova, 30), "em paz nao ha desgaste")
	_igual(0, DIPLOMACIA.turnos_de_guerra(longa, 5), "turno anterior a declaracao nao gera turno negativo")
	var so_relogio := {"guerra": true, "guerra_desde": 10}
	_igual(20, DIPLOMACIA.desgaste_de_guerra(so_relogio, 30), "o desgaste nao depende da memoria")

	var por_guerra := DIPLOMACIA.nova_relacao("lider", 10)
	var declarada: Dictionary = DIPLOMACIA.aplicar(retrato, por_guerra, neutro, DIPLOMACIA.GUERRA, 10)
	_ok(bool(declarada["ok"]), "aplicar guerra funciona")
	_igual(10, int(por_guerra.get("guerra_desde", 0)), "a declaracao do jogador abre o relogio no turno")
	var por_ataque := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.registrar_ataque(por_ataque, neutro, 7)
	_igual(7, int(por_ataque.get("guerra_desde", 0)), "ataque sem guerra abre o relogio no turno do ataque")
	var por_cidade := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.registrar_cidade_capturada(por_cidade, neutro, 9, "Cidade")
	_igual(9, int(por_cidade.get("guerra_desde", 0)), "tomada de cidade abre o relogio no turno da tomada")

	var com_revide := longa.duplicate(true)
	DIPLOMACIA.registrar_ataque(com_revide, neutro, 20)
	_igual(10, int(com_revide.get("guerra_desde", 0)), "ataque no meio da guerra nao reinicia o relogio")
	_igual(true, bool(com_revide.get("guerra", false)), "e a guerra continua ligada")
	var encerrada := longa.duplicate(true)
	var paz: Dictionary = DIPLOMACIA.aceite_de_paz(encerrada, neutro, 30)
	_ok(bool(paz["ok"]), "aceite de paz funciona")
	_igual(0, int(encerrada.get("guerra_desde", -1)), "a paz zera o relogio de guerra")
	_igual(false, bool(encerrada.get("guerra", true)), "e desliga a guerra")
	var sem_relogio := DIPLOMACIA.nova_relacao("lider", 10)
	sem_relogio["guerra"] = true
	_igual(0, DIPLOMACIA.desgaste_de_guerra(sem_relogio, 30), "guerra sem relogio nao inventa desgaste")
	_igual(0, int(sem_relogio.get("guerra_desde", -1)), "e o campo continua zerado")

	# Tabela do preco: a escada de 0, 10 e 20 continua; o desgaste desconta ate 10, proporcional.
	_igual(20, DIPLOMACIA.preco_da_paz(30, 0), "opiniao 30 paga os 20 sem desgaste")
	_igual(15, DIPLOMACIA.preco_da_paz(30, 10), "metade do desgaste abate 5")
	_igual(10, DIPLOMACIA.preco_da_paz(30, 20), "desgaste no teto abate 10")
	_igual(10, DIPLOMACIA.preco_da_paz(30, 40), "desgaste acima do teto nao abate mais")
	_igual(10, DIPLOMACIA.preco_da_paz(50, 0), "opiniao 50 paga os 10 sem desgaste")
	_igual(5, DIPLOMACIA.preco_da_paz(50, 10), "metade do desgaste abate 5 da paz barata")
	_igual(0, DIPLOMACIA.preco_da_paz(50, 20), "desgaste no teto zera a paz barata")
	_igual(20, DIPLOMACIA.preco_da_paz(30, 1), "um ponto de desgaste ainda nao vira desconto")
	_igual(19, DIPLOMACIA.preco_da_paz(30, 2), "dois pontos de desgaste abatem um de ouro")
	_igual(10, DIPLOMACIA.preco_da_paz(44, 20), "opiniao 44 no teto paga 10")
	_igual(0, DIPLOMACIA.preco_da_paz(60, 0), "opiniao 60 continua de graca")

	# A condicao escrita acompanha a mesma conta; a opiniao minima continua na frente.
	_ok(DIPLOMACIA.condicao_da_paz(30).find("custa 20 de ouro") != -1, "condicao sem desgaste mantem os 20")
	_ok(DIPLOMACIA.condicao_da_paz(30).find("desgaste") == -1, "condicao sem desgaste nao cita desgaste")
	_ok(DIPLOMACIA.condicao_da_paz(30, 20).find("custa 10 de ouro") != -1, "condicao com desgaste no teto cita os 10")
	_ok(DIPLOMACIA.condicao_da_paz(30, 20).find("abateu 10") != -1, "e diz que o desgaste abateu 10")
	_ok(DIPLOMACIA.condicao_da_paz(50, 20).find("de graça") != -1, "condicao barata com desgaste no teto fala de graca")
	_ok(DIPLOMACIA.condicao_da_paz(50, 20).find("desgaste") != -1, "e cita o desgaste")
	_ok(DIPLOMACIA.condicao_da_paz(20, 20).find("A paz exige opinião 30") != -1, "a opiniao minima continua na frente do desconto")
	_ok(DIPLOMACIA.condicao_da_paz(20, 20).find("desgaste") == -1, "e a recusa por opiniao baixa nao promete desconto")

	# Guerra longa: 20 turnos devolvem 20 dos 30 da politica; a paz cai de 20 para 10 e o lider
	# aceita, mas a barra normal ainda exige 55. A barra branda aceita e cobra os 10.
	var pedido_10 := DIPLOMACIA.pedido_de_paz(retrato, longa, neutro, 10)
	_igual(false, bool(pedido_10["aceita"]), "no turno da declaracao a paz e recusada")
	_igual(0, int(pedido_10["desgaste"]), "e o pedido ainda nao tem desgaste")
	_ok(String(pedido_10["motivo"]).find("30") != -1, "a recusa no inicio fala do minimo de 30")
	var pedido_30 := DIPLOMACIA.pedido_de_paz(retrato, longa, neutro, 30)
	_igual(40, int(pedido_30["opiniao"]), "vinte turnos de guerra devolvem 20 dos 30 da politica")
	_igual(20, int(pedido_30["desgaste"]), "o pedido expoe o desgaste que formou a conta")
	_igual(10, int(pedido_30["preco"]), "a paz longa custa 10 em vez de 20")
	_igual(true, bool(pedido_30["aceita"]), "com 40 e desgaste no teto o lider aceita a paz")
	_ok(String(pedido_30["motivo"]).find("10") != -1, "o motivo cita o preco de 10")
	_ok(String(pedido_30["motivo"]).find("desgaste") != -1, "o motivo cita o desgaste")
	_igual(DIPLOMACIA.DECLAROU_O_LIDER, String(pedido_30["declarante"]), "o declarante continua sendo o lider")
	var visao_branda := DIPLOMACIA.resumo(retrato, longa, neutro, 30, 1, IA_RIVAL.LIMIAR_DE_PAZ[IA_RIVAL.DIFICULDADE_BRANDA])
	_igual(true, bool(visao_branda["acoes"][DIPLOMACIA.PAZ]["ok"]), "a barra branda aceita a paz longa com 40")
	_igual(10, int(visao_branda["acoes"][DIPLOMACIA.PAZ]["custo"]), "e cobra os 10 do preco com desgaste")
	var visao_normal := DIPLOMACIA.resumo(retrato, longa, neutro, 30, 1, IA_RIVAL.LIMIAR_DE_PAZ[IA_RIVAL.DIFICULDADE_NORMAL])
	_igual(false, bool(visao_normal["acoes"][DIPLOMACIA.PAZ]["ok"]), "a barra normal ainda recusa a paz com 40")
	_ok(String(visao_normal["acoes"][DIPLOMACIA.PAZ]["motivo"]).find("55") != -1, "e a recusa diz que o normal exige 55")

	# Guerra curta: dois turnos ainda nao compram a paz; dez turnos ja aceitam, mas custam 15 e
	# a barra branda continua barrando. O desconto existe, a paz de graca nao.
	var pedido_12 := DIPLOMACIA.pedido_de_paz(retrato, longa, neutro, 12)
	_igual(22, int(pedido_12["opiniao"]), "dois turnos de guerra deixam a opiniao em 22")
	_igual(2, int(pedido_12["desgaste"]), "dois turnos devolvem dois pontos")
	_igual(false, bool(pedido_12["aceita"]), "guerra curta nao entrega paz de graca")
	_ok(String(pedido_12["motivo"]).find("30") != -1, "e a recusa curta ainda fala do minimo de 30")
	_igual(19, DIPLOMACIA.preco_da_paz(22, 2), "a tabela curta abate apenas um de ouro")
	var pedido_20 := DIPLOMACIA.pedido_de_paz(retrato, longa, neutro, 20)
	_igual(30, int(pedido_20["opiniao"]), "dez turnos de guerra deixam a opiniao no minimo")
	_igual(10, int(pedido_20["desgaste"]), "e o desgaste fica na metade do teto")
	_igual(15, int(pedido_20["preco"]), "a paz curta custa 15 e nao 20")
	_igual(true, bool(pedido_20["aceita"]), "no minimo o lider ja aceita a mesa")
	_ok(String(pedido_20["motivo"]).find("15") != -1, "o motivo cita os 15")
	_ok(String(pedido_20["motivo"]).find("desgaste") != -1, "e cita o desgaste")
	var visao_curta := DIPLOMACIA.resumo(retrato, longa, neutro, 20, 1, IA_RIVAL.LIMIAR_DE_PAZ[IA_RIVAL.DIFICULDADE_BRANDA])
	_igual(false, bool(visao_curta["acoes"][DIPLOMACIA.PAZ]["ok"]), "a barra branda ainda barra a paz curta com 30")
	_ok(String(visao_curta["acoes"][DIPLOMACIA.PAZ]["motivo"]).find("40") != -1, "e diz que a branda exige 40")

	# A memoria continua decaindo durante a guerra: a ajuda de 20 vira 10 em 20 turnos e 5 em 40.
	var decai := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.registrar_declaracao_do_lider(decai, neutro, 10)
	DIPLOMACIA.registrar(decai, "ajuda", 20, 10, "Ajuda.")
	var registro := {}
	for bruto in decai.get("memoria", []):
		if typeof(bruto) == TYPE_DICTIONARY and String((bruto as Dictionary).get("tipo", "")) == "ajuda":
			registro = bruto
	_igual(20, int(registro.get("peso", 0)), "a ajuda entra na memoria com peso 20")
	_igual(true, bool(decai.get("guerra", false)), "a guerra continua durante o decaimento")
	_igual(10, DIPLOMACIA.peso_decaido(registro, 30), "em 20 turnos a ajuda de 20 vira 10")
	_igual(5, DIPLOMACIA.peso_decaido(registro, 50), "em 40 turnos a ajuda de 20 vira 5")
	_igual(10, DIPLOMACIA.total_da_memoria(decai, 30), "a declaracao de peso zero nao altera a soma")

	# O tributo continua funcionando durante a guerra: um pagamento soma 20 (10 de politica e 10
	# de memoria), leva a opiniao de 40 para 60 e fecha a paz ate no nivel normal.
	var com_tributo := longa.duplicate(true)
	var tributo_aplicado: Dictionary = DIPLOMACIA.aplicar(retrato, com_tributo, neutro, DIPLOMACIA.TRIBUTO, 30)
	_ok(bool(tributo_aplicado["ok"]), "o tributo continua aceito durante a guerra")
	_igual(30, int(com_tributo.get("ultimo_tributo", 0)), "o tributo guarda o turno em que foi pago")
	_ok(_tipos_de_registro(com_tributo).has("tributo"), "o tributo entra na memoria")
	var pedido_tributo := DIPLOMACIA.pedido_de_paz(retrato, com_tributo, neutro, 30)
	_igual(60, int(pedido_tributo["opiniao"]), "um tributo leva a opiniao de 40 para 60")
	_igual(0, int(pedido_tributo["preco"]), "com 60 a paz sai de graca")
	_igual(true, bool(pedido_tributo["aceita"]), "e o lider aceita a paz")
	_ok(String(pedido_tributo["motivo"]).find("graça") != -1, "o motivo diz que a paz e de graça")
	var visao_com_tributo := DIPLOMACIA.resumo(retrato, com_tributo, neutro, 30, 1, IA_RIVAL.LIMIAR_DE_PAZ[IA_RIVAL.DIFICULDADE_NORMAL])
	_igual(true, bool(visao_com_tributo["acoes"][DIPLOMACIA.PAZ]["ok"]), "com o tributo o normal aceita a paz")
	_igual(0, int(visao_com_tributo["acoes"][DIPLOMACIA.PAZ]["custo"]), "e nao cobra nada")
	var politica_tributo: Dictionary = DIPLOMACIA.politica(com_tributo, "m", 30)
	_igual(-10, int(politica_tributo["linhas"][0]["delta"]), "a guerra longa pesa -10 e nao -30")
	_ok(String(politica_tributo["linhas"][0]["texto"]).find("20 turnos") != -1, "a linha da guerra cita os 20 turnos")
	_ok(String(politica_tributo["linhas"][1]["texto"]).find("tributo no turno 30") != -1, "a politica cita o tributo no turno 30")
	_igual(0, int(politica_tributo["total"]), "a guerra longa e o tributo se anulam na politica")

	# Quem declara guerra paga a memoria de -30: com o desgaste no teto a opiniao fica em 25 e a
	# paz continua recusada. E o custo do agressor, que o desgaste nao apaga. A prova zera a trava
	# de tratado que `aplicar(GUERRA)` tambem cria, para medir so o desgaste; a trava e outra regra.
	var agressor := DIPLOMACIA.nova_relacao("lider", 10)
	DIPLOMACIA.aplicar(retrato, agressor, neutro, DIPLOMACIA.GUERRA, 10)
	var tratado_agressor: Dictionary = agressor.get("tratado", {})
	tratado_agressor["trava_ate"] = 0
	var pedido_agressor := DIPLOMACIA.pedido_de_paz(retrato, agressor, neutro, 30)
	_igual(25, int(pedido_agressor["opiniao"]), "quem declara guerra paga a memoria de -30 e o desgaste")
	_igual(false, bool(pedido_agressor["aceita"]), "com 25 o agressor ainda nao compra a paz")
	_ok(String(pedido_agressor["motivo"]).find("30") != -1, "e a recusa cita o minimo de 30")


func _conferir_paz_inicial() -> void:
	# Ressalva 2 do dono: "todos os jogadores, com exceção dos bárbaros, começam em paz". A prova
	# é na partida e não só na relação nova: cada dono da IA nasce com relação em paz, sem
	# declarante, e o bárbaro não é parte da diplomacia, então a hostilidade dele é combate e
	# nunca guerra declarada. Sem isto o painel podia dizer "Em guerra" no turno 1 sem ninguém
	# ter declarado nada.
	var jogo := _nova_partida(20261213)
	var em_guerra: Array = []
	var com_declarante: Array = []
	for dono in jogo.relacoes.keys():
		var r: Dictionary = jogo.relacoes[dono]
		if bool(r.get("guerra", true)):
			em_guerra.append(int(dono))
		if DIPLOMACIA.quem_declarou(r) != DIPLOMACIA.SEM_DECLARACAO:
			com_declarante.append(int(dono))
	_ok(jogo.relacoes.size() >= 1, "a partida abre relacao para cada dono da IA: %d" % jogo.relacoes.size())
	_igual(0, em_guerra.size(), "nenhum dono da IA começa em guerra")
	_igual(0, com_declarante.size(), "e nenhuma relação nasce com guerra declarada")
	_igual(false, jogo.relacoes.has(-1), "o bárbaro não é parte da diplomacia")
	_igual(false, jogo.relacoes.has(0), "o jogador também não: a relação é sempre do dono da IA")
	# O turno 1 numa partida de verdade: ninguém nasce em guerra, e guerra que aparecer depois
	# tem autor gravado, porque guerra sem declarante é exatamente o defeito que a ressalva
	# aponta. O painel tem de contar a mesma história que a relação do rival.
	var jogo_2 := _nova_partida(20261213)
	jogo_2.avancar_turno()
	var sem_autor := 0
	for dono in jogo_2.relacoes.keys():
		var r: Dictionary = jogo_2.relacoes[dono]
		if bool(r.get("guerra", false)) and DIPLOMACIA.quem_declarou(r) == DIPLOMACIA.SEM_DECLARACAO:
			sem_autor += 1
	_igual(0, sem_autor, "depois do primeiro turno nenhuma guerra aparece sem declarante")
	var visao: Dictionary = jogo_2.visao_diplomacia()
	_igual(bool(jogo_2.relacao.get("guerra", false)), bool(visao.get("guerra", false)),
		"e o painel da diplomacia diz a mesma coisa que a relação do rival")
