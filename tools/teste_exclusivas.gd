extends SceneTree
# Prova das unidades exclusivas por NAÇÃO: o id tem forma no modelo, a base sai da lista de
# produção de quem tem a exclusiva e continua na dos outros povos, a exclusiva é mais forte
# em um eixo só e mais cara, a ficha do dado fecha, o povo do jogador volta do arquivo salvo
# e nenhum id colide com o catálogo comum. O dono da exclusiva é a nação (campo `nacao`), e o
# líder é a pessoa que a governa: quem tem a exclusiva é o Egito, governado por quem for.
# Roda sem tela: Godot --headless --path . --script tools/teste_exclusivas.gd --quit

const JOGO := preload("res://scripts/sim/jogo.gd")
const MODELOS := preload("res://scripts/modelos3d.gd")
const ARQUIVO_EXCLUSIVAS := "res://data/sim/unidades-exclusivas.json"
const ARQUIVO_UNIDADES := "res://data/sim/unidades.json"
# Os três eixos em que a exclusiva pode ser mais forte que a base que ela substitui.
const EIXOS := ["forca", "alcance", "movimento"]
const SEMENTE := 20261204

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 146

var falhas := 0
var provas := 0
var registros := []
var comuns := {}


func _initialize() -> void:
	print("== teste das unidades exclusivas ==")
	registros = _ler_lista(ARQUIVO_EXCLUSIVAS)
	comuns = _indexar_por_id(_ler_lista(ARQUIVO_UNIDADES))
	_ok(registros.size() == 8,
		"unidades-exclusivas.json traz 8 registros, veio %d" % registros.size())
	_ok(comuns.size() == 26,
		"unidades.json traz as 26 unidades comuns, veio %d" % comuns.size())
	var j = JOGO.new()
	var abriu: bool = j.iniciar(SEMENTE, 34, 24)
	_ok(abriu, "a simulação inicia com os dois catálogos carregados")
	if not abriu or registros.is_empty():
		_fechar()
		return
	_conferir_arquetipos()
	_conferir_substituicao(j)
	_conferir_lista_do_dono(j)
	_conferir_lista_de_outro_povo(j)
	_conferir_forca_e_custo(j)
	_conferir_ficha()
	_conferir_round_trip()
	_conferir_colisao()
	_fechar()


func _fechar() -> void:
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DAS UNIDADES EXCLUSIVAS: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DAS UNIDADES EXCLUSIVAS FALHOU")
		quit(1)
	else:
		print("TESTE DAS UNIDADES EXCLUSIVAS OK")
		quit(0)


func _ok(condicao: bool, texto: String) -> void:
	provas += 1
	if not condicao:
		falhas += 1
		print("FALHA: " + texto)


func _ler_lista(caminho: String) -> Array:
	if not FileAccess.file_exists(caminho):
		return []
	var bruto := FileAccess.get_file_as_string(caminho)
	if bruto.strip_edges().is_empty():
		return []
	var dados = JSON.parse_string(bruto)
	if dados == null or not (dados is Array):
		return []
	return dados


func _indexar_por_id(lista: Array) -> Dictionary:
	var indice := {}
	for bruto in lista:
		var item: Dictionary = bruto
		indice[String(item.get("id", ""))] = item
	return indice


# Custo e manutenção chegam do JSON como número: inteiro positivo é número finito, sem casa
# decimal e acima de zero.
func _inteiro_positivo(v) -> bool:
	if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
		return false
	var numero := float(v)
	return is_finite(numero) and numero == floor(numero) and numero > 0.0


# 1. Todo id do dado tem forma em modelos3d: ARQUETIPO é o que liga o id ao GLB do arquétipo,
# e id sem entrada ali entra no mapa invisível.
func _conferir_arquetipos() -> void:
	for bruto in registros:
		var r: Dictionary = bruto
		var id := String(r.get("id", ""))
		_ok(MODELOS.ARQUETIPO.has(id),
			"a exclusiva %s tem entrada em ARQUETIPO de modelos3d" % id)


# 2. A base que a exclusiva substitui existe no catálogo comum, e o jogo guarda a troca nação
# por nação em exclusivas_por_povo. A era igual é o que faz a exclusiva entrar no lugar da
# base, e não uma era à frente dela. O campo é `nacao`: arquivo indexado por líder deixaria a
# exclusiva presa a uma pessoa e sumiria quando o jogador escolhesse o outro líder do povo.
func _conferir_substituicao(j) -> void:
	var fora_da_era := 0
	for bruto in registros:
		var r: Dictionary = bruto
		var id := String(r.get("id", ""))
		var nacao := String(r.get("nacao", ""))
		var base := String(r.get("substitui", ""))
		var da_base: Dictionary = comuns.get(base, {})
		var do_catalogo: Dictionary = j.catalogo_unidades.get(base, {})
		_ok(not da_base.is_empty() and not do_catalogo.is_empty(),
			"a base %s que %s substitui existe no catálogo comum" % [base, id])
		_ok(not r.has("povo"),
			"a exclusiva %s nomeia a nação em `nacao` e não guarda mais o líder em `povo`" % id)
		_ok(j.povos.has(nacao),
			"a nação %s de %s existe no catálogo de povos" % [nacao, id])
		var da_nacao: Dictionary = j.povos.get(nacao, {})
		_ok(String(da_nacao.get("exclusiva", "")) == id,
			"o povo %s anuncia a exclusiva %s, veio %s" % [
				nacao, id, String(da_nacao.get("exclusiva", ""))])
		var tabela: Dictionary = j.exclusivas_por_povo.get(nacao, {})
		_ok(String(tabela.get(base, "")) == id,
			"a troca da nação %s liga a base %s a exclusiva %s, veio %s" % [
				nacao, base, id, String(tabela.get(base, ""))])
		if String(da_base.get("era", "")) != String(r.get("era", "")):
			fora_da_era += 1
	_ok(fora_da_era == 0,
		"as 8 exclusivas ficam na mesma era da base que substituem, fora: %d" % fora_da_era)


# 3. Quem tem a exclusiva não vê mais a base na lista de produção, vê a exclusiva.
func _conferir_lista_do_dono(j) -> void:
	for bruto in registros:
		var r: Dictionary = bruto
		var id := String(r.get("id", ""))
		var nacao := String(r.get("nacao", ""))
		var base := String(r.get("substitui", ""))
		_ok(not j.unidade_na_lista(nacao, base),
			"para a nação %s a base %s sai da lista de produção" % [nacao, base])
		_ok(j.unidade_na_lista(nacao, id),
			"para a nação %s a exclusiva %s entra na lista de produção" % [nacao, id])


# 4. A nação que não é o dono continua com a base na lista e nunca vê a exclusiva das outras.
# A nação de conferência é a seguinte do próprio dado, então a prova não depende de sorteio.
func _conferir_lista_de_outro_povo(j) -> void:
	var nacoes := {}
	var bases := {}
	for bruto in registros:
		var r: Dictionary = bruto
		nacoes[String(r.get("nacao", ""))] = true
		bases[String(r.get("substitui", ""))] = true
	_ok(nacoes.size() == registros.size() and bases.size() == registros.size(),
		"as 8 nações e as 8 bases do dado são distintas, nações: %d, bases: %d" % [
			nacoes.size(), bases.size()])
	for i in range(registros.size()):
		var r: Dictionary = registros[i]
		var id := String(r.get("id", ""))
		var nacao := String(r.get("nacao", ""))
		var base := String(r.get("substitui", ""))
		var seguinte: Dictionary = registros[(i + 1) % registros.size()]
		var alheia := String(seguinte.get("nacao", ""))
		_ok(alheia != nacao and not j.unidade_na_lista(alheia, id),
			"a exclusiva %s não aparece para a nação %s, que não é a dona" % [id, alheia])
		_ok(j.unidade_na_lista(alheia, base),
			"a base %s continua na lista da nação %s" % [base, alheia])


# 5. A troca do Rise of Nations: a exclusiva é mais forte que a base em exatamente um eixo
# (força, alcance ou movimento) e paga por isso custando mais ouro.
func _conferir_forca_e_custo(j) -> void:
	for bruto in registros:
		var r: Dictionary = bruto
		var id := String(r.get("id", ""))
		var base := String(r.get("substitui", ""))
		var da_base: Dictionary = j.catalogo_unidades.get(base, {})
		var eixos_acima := 0
		var medida := PackedStringArray()
		for eixo in EIXOS:
			var da_exclusiva := int(r.get(eixo, 0))
			var valor_da_base := int(da_base.get(eixo, 0))
			if da_exclusiva > valor_da_base:
				eixos_acima += 1
			medida.append("%s %d contra %d" % [eixo, da_exclusiva, valor_da_base])
		_ok(eixos_acima == 1,
			"%s é mais forte que %s em exatamente um eixo, acima em: %d (%s)" % [
				id, base, eixos_acima, ", ".join(medida)])
		_ok(int(r.get("custo", 0)) > int(da_base.get("custo", 0)),
			"a exclusiva %s custa mais que a base %s: %d contra %d" % [
				id, base, int(r.get("custo", 0)), int(da_base.get("custo", 0))])


# 6. A ficha do dado: custo e manutenção são inteiros positivos, a classe é militar ou naval,
# e a nau é a única das oito que exige costa.
func _conferir_ficha() -> void:
	for bruto in registros:
		var r: Dictionary = bruto
		var id := String(r.get("id", ""))
		var custo = r.get("custo", null)
		var manutencao = r.get("manutencao", null)
		_ok(_inteiro_positivo(custo) and _inteiro_positivo(manutencao),
			"o custo e a manutenção de %s são inteiros positivos, custo %s e manutenção %s" % [
				id, str(custo), str(manutencao)])
		var classe := String(r.get("classe", ""))
		_ok(classe == "militar" or classe == "naval",
			"a classe de %s é militar ou naval, veio %s" % [id, classe])
		var costa := bool(r.get("precisa_costa", false))
		_ok(costa == (id == "nau"),
			"só a nau exige costa, %s tem precisa_costa=%s" % [id, str(costa)])


# 7. A nação do jogador sobrevive a salvar e carregar: o retrato vira texto JSON, volta como
# dicionário e carrega na mesma simulação, que é o caminho do F5 e do F9 do main.gd. A nação e
# o líder agora SÃO campos do retrato (`povo_jogador`, `lider_jogador`, `oponentes`,
# `relacoes`), então a prova deixa de depender de carregar na mesma instância: a nação volta
# pelo arquivo, e o oponente também.
func _conferir_round_trip() -> void:
	var primeiro: Dictionary = registros[0]
	var nacao := String(primeiro.get("nacao", ""))
	var id := String(primeiro.get("id", ""))
	var base := String(primeiro.get("substitui", ""))
	var j = JOGO.new()
	var abriu: bool = j.iniciar(SEMENTE, 34, 24, {"povo_jogador": nacao})
	_ok(abriu and String(j.povo_jogador) == nacao,
		"a partida do round-trip nasce com o povo do jogador %s" % nacao)
	if not abriu or String(j.povo_jogador) != nacao:
		return
	_ok(String(j.povo_do_lider(String(j.lider_jogador))) == nacao,
		"o líder do jogador %s é da nação %s" % [String(j.lider_jogador), nacao])
	_ok(j.oponentes.size() == 1 and String(j.oponentes[0]) != nacao,
		"a partida de dois donos tem um oponente, e ele não é o povo do jogador: %s" % str(j.oponentes))
	var rival := String(j.lider_atual)
	var nacao_rival := String(j.oponentes[0]) if not j.oponentes.is_empty() else ""
	var estado: Dictionary = j.retrato_para_arquivo()
	var texto := JSON.stringify(estado)
	var voltou = JSON.parse_string(texto)
	_ok(voltou != null and voltou is Dictionary
		and String(Dictionary(voltou).get("lider", "")) == rival,
		"o retrato em texto JSON traz o rival %s, %d bytes" % [rival, texto.length()])
	if voltou == null or not (voltou is Dictionary):
		return
	# Chave de dono em `relacoes` vira texto no arquivo: a prova lê a chave como texto para não
	# passar por acidente com a conversão que o carregamento faz.
	var relacoes_do_arquivo = Dictionary(voltou).get("relacoes", {})
	_ok(relacoes_do_arquivo is Dictionary and Dictionary(relacoes_do_arquivo).has("1"),
		"o arquivo guarda a relação do dono 1 com a chave em texto")
	_ok(bool(j.carregar_retrato(Dictionary(voltou))),
		"o retrato salvo carrega de volta na simulação")
	_ok(String(j.povo_jogador) == nacao,
		"o povo do jogador continua %s depois de carregar" % nacao)
	_ok(j.unidade_na_lista(nacao, id),
		"a exclusiva %s continua na lista do povo %s depois de carregar" % [id, nacao])
	_ok(not j.unidade_na_lista(nacao, base),
		"a base %s continua fora da lista do povo %s depois de carregar" % [base, nacao])
	_ok(String(j.lider_atual) == rival,
		"o rival volta do arquivo como %s, veio %s" % [rival, String(j.lider_atual)])
	_ok(j.oponentes.size() == 1 and String(j.oponentes[0]) == nacao_rival,
		"o oponente volta do arquivo como %s, veio %s" % [nacao_rival, str(j.oponentes)])
	_ok(j.relacoes.has(1) and relacao_do_rival(j) == rival,
		"a relação do dono 1 volta apontando para o líder %s" % rival)


# Líder que a relação do dono 1 carrega depois de carregar o arquivo. Fica numa função porque
# `relacoes` é dicionário e a prova precisa dizer o que espera em vez de estourar índice.
func relacao_do_rival(j) -> String:
	var r: Dictionary = j.relacao_com(1)
	return String(r.get("lider", ""))


# 8. Nenhum id de exclusiva colide com id de unidade comum: os dois entram no mesmo catálogo
# do jogo e uma colisão sobrescreveria a unidade comum sem aviso.
func _conferir_colisao() -> void:
	var vistos := {}
	for bruto in registros:
		var r: Dictionary = bruto
		var id := String(r.get("id", ""))
		_ok(not comuns.has(id),
			"o id %s da exclusiva não colide com unidade comum" % id)
		vistos[id] = true
	_ok(vistos.size() == registros.size(),
		"os %d ids de exclusiva são distintos, distintos: %d" % [
			registros.size(), vistos.size()])
