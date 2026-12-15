extends SceneTree
# Prova do fluxo de pesquisa: escolher tecnologia, o custo que falta, trocar
# no meio do caminho, cancelar, nó já pesquisado, tecnologia sem
# pré-requisito e fim de era.
#
# Duas camadas, como o jogo separa: a simulação (scripts/sim/jogo.gd, com a
# ordem "pesquisar") e a tela (scripts/hud.gd com o fluxograma de
# scripts/ui/fluxo_pesquisa.gd, que só desenha o que a simulação oferece).
#
# Duas coisas que o pedido nomeia e o código não tinha, resolvidas depois e provadas aqui:
# - Desconto por pré-requisito: a regra mora pura em scripts/sim/tecnologias.gd
#   (custo_com_desconto) e jogo.gd delega, passando o dono na virada de turno. Todo nó com
#   pré-requisito declara 10 por cento desde 08/12/2026, que é a decisão do dono
#   (docs/estudio/58-eureka-e-desconto.md). O que continua existindo no painel é outro
#   desconto, o do acumulado no que falta: o cabeçalho escreve "X de Y acumulados" e os turnos
#   que faltam são ceil((custo - acumulado) / ciência). É isso que _conferir_custo_restante
#   prova, nos dois lados.
# - Cancelar a pesquisa: a ordem "cancelar_pesquisa" para de investir sem perder o que já
#   rendeu. A ciência acumulada fica guardada no nó, no mapa "progresso" de cada dono, e volta
#   quando o jogador escolher aquela tecnologia de novo, como no Civ V. Trocar de pesquisa usa
#   o mesmo mapa. Na tela, o botão "Cancelar pesquisa" só aparece no rodapé do cartão quando há
#   pesquisa em andamento. É isso que _conferir_cancelar prova, da tela ao save.
# - Evento de fim de era: era só o agrupamento do catálogo. O que existe é concluir a última
#   tecnologia da era e ver as da era seguinte entrarem na lista de disponíveis, com o
#   cabeçalho da era marcando "6 de 6", mais o aviso "entrou na era" que a virada de turno
#   emite. É isso que _conferir_fim_de_era prova.
#
# A tela cresceu de 5 para 8 eras: o catálogo tem 48 tecnologias e o grafo mede 2270 px de
# largura contra os 1440 da faixa do cartão, então ele mora num ScrollContainer de rolagem
# horizontal. _conferir_janela_de_oito_eras prova, com 8 eras de 6 nós, que nenhuma coluna
# invade a vizinha, que o conteúdo passa da janela (logo há o que rolar), que a última era
# fica inteira dentro do conteúdo e que a tela abre na primeira era, não no fim.
#
# A tela larga mexeu na altura: em 3166x1323 e em 3440x1440 de tela cheia o quadro lógico fica
# em 789,8 e o cartão de tecnologia encolhe de 840 para 713,8, com a faixa do grafo em 545,8.
# Por isso a rolagem vertical passou de DISABLED para AUTO (o conteúdo tem 598) e
# _conferir_faixa_curta prova as duas pontas: em 1600x900 a barra vertical nem aparece, e na
# faixa curta ela aparece, sobra rolagem e a última era continua alcançável pela roda e pela seta.
#
# As 7 provas originais continuam iguais. A linha final mudou de
# "PESQUISA OK" para "TESTE DE PESQUISA OK", no formato das outras suítes.
#
# O item 10 do feedback do amigo pediu duas coisas que agora têm prova aqui: o ponteiro acende
# a cadeia inteira de pré-requisitos, e as saídas, entradas e trilhos de duas linhas que
# compartilham ponta não coincidem. A prova de desenho lê as 81 arestas do catálogo real e
# falha se dois trechos correm no mesmo y ou x; a de determinismo remonta a mesma árvore e
# compara os pontos.
# Roda sem tela: Godot --headless --path . --script tools/teste_pesquisa.gd --quit

const HUD := preload("res://scripts/hud.gd")
const T := preload("res://scripts/ui/tokens.gd")
const TEMA := preload("res://scripts/ui/tema.gd")
const JOGO := preload("res://scripts/sim/jogo.gd")
const TEC := preload("res://scripts/sim/tecnologias.gd")
const SALVAR := preload("res://scripts/sim/salvar.gd")

const CAMINHO_TECNOLOGIAS := "res://data/sim/tecnologias.json"

const SEMENTE := 20261201

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 224


class JogoFalso:
	var tecnologias := {}


var provas := 0
var falhas := 0
var hud: CanvasLayer
var _pedidos: Array = []
var _escolhas: Array = []


func _initialize() -> void:
	# O HUD só monta de verdade dentro da árvore e depois do primeiro quadro.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	hud = HUD.new()
	get_root().add_child(hud)
	hud.montar()
	hud.pedido_pesquisar.connect(func(tec_id: String) -> void: _pedidos.append(tec_id))
	hud._fluxo_tec.escolhida.connect(func(tec_id: String) -> void: _escolhas.append(tec_id))
	_conferir_tempo_do_no()
	_conferir_sem_rendimento()
	_conferir_concluida()
	_conferir_largura_do_rotulo()
	_conferir_escolha_na_simulacao()
	_conferir_custo_restante()
	_conferir_desconto_por_requisito()
	_conferir_painel_do_desconto()
	_conferir_estados_do_fluxo()
	_conferir_selecao_e_navegacao()
	_conferir_fim_de_era()
	await _conferir_janela_de_oito_eras()
	await _conferir_faixa_curta()
	_conferir_cadeia_do_ponteiro()
	_conferir_desenho_da_arvore()
	_conferir_desenho_deterministico()
	_conferir_cancelar()
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DE PESQUISA: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas == 0:
		print("TESTE DE PESQUISA OK")
		quit(0)
	else:
		print("TESTE DE PESQUISA FALHOU")
		quit(1)


func _ok(condicao: bool, texto: String) -> bool:
	provas += 1
	if condicao:
		return true
	falhas += 1
	print("FALHOU: " + texto)
	return false


# ------------------------------------------------------------------ ajudantes

func _no(id: String, custo: int, estado: String = "disponivel") -> Dictionary:
	return {
		"id": id, "nome": id.capitalize(), "custo": custo, "estado": estado,
		"detalhe": "", "libera": "",
	}


func _no_completo(id: String, nome: String, custo: int, estado: String,
		detalhe: String, libera: String = "") -> Dictionary:
	return {
		"id": id, "nome": nome, "custo": custo, "estado": estado,
		"detalhe": detalhe, "libera": libera,
	}


## Tela de pesquisa com uma era só e a ciência por turno que o império faz.
func _abrir(ciencia: int, nos: Array) -> void:
	hud.mostrar_tecnologia({
		"atual": {"id": "", "nome": "", "acumulado": 0, "custo": 0, "turnos": 0},
		"eras": [{"nome": "Antiguidade", "tecnologias": nos}],
		"disponiveis": [],
		"ciencia": ciencia,
	})


## Cinco eras ainda cabem nos 1440 da faixa do cartão: o passo estica as colunas para
## preencher a vista e a coluna fica nos 248 px. É essa coluna que o nó tem de respeitar.
func _abrir_com_cinco_eras(ciencia: int, custo: int) -> void:
	var eras := []
	for i in range(5):
		eras.append({"nome": "Era %d" % (i + 1),
			"tecnologias": [_no("escrita", custo, "em_pesquisa")]})
	hud.mostrar_tecnologia({
		"atual": {"id": "", "nome": "", "acumulado": 0, "custo": 0, "turnos": 0},
		"eras": eras,
		"disponiveis": [],
		"ciencia": ciencia,
	})



## A tela de verdade: 8 eras com 6 nós cada, o formato do catálogo de hoje, que mede 2270 px
## de largura e não cabe nos 1440 da faixa.
func _abrir_com_oito_eras() -> void:
	var eras := []
	for i in range(8):
		var nos := []
		for j in range(6):
			nos.append(_no("no_%d_%d" % [i, j], 20 + j))
		eras.append({"nome": "Era %d" % (i + 1), "tecnologias": nos})
	hud.mostrar_tecnologia({
		"atual": {"id": "", "nome": "", "acumulado": 0, "custo": 0, "turnos": 0},
		"eras": eras,
		"disponiveis": [],
		"ciencia": 5,
	})


func _abrir_com_atual(atual: Dictionary, disponiveis: Array, eras: Array,
		ciencia: int) -> void:
	hud.mostrar_tecnologia({
		"atual": atual,
		"eras": eras,
		"disponiveis": disponiveis,
		"ciencia": ciencia,
	})


## A tela com o catálogo real inteiro, na ordem das eras. A prova de desenho precisa das 81
## arestas de verdade, inclusive as que compartilham pré-requisito e caem na mesma coluna.
func _abrir_catalogo_real() -> void:
	var bruto = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO_TECNOLOGIAS))
	var lista: Array = bruto if bruto is Array else []
	var ordem := ["antiga", "classica", "medieval", "renascentista", "industrial",
		"moderna", "contemporanea", "futuro"]
	var por_era := {}
	for item in lista:
		var era := String(item["era"])
		if not por_era.has(era):
			por_era[era] = []
		por_era[era].append(item)
	var eras := []
	var disponiveis := []
	var catalogo := {}
	for item in lista:
		catalogo[String(item["id"])] = item
	for era in ordem:
		var nos := []
		for item in por_era.get(era, []):
			nos.append(_no(String(item["id"]), int(item["custo"])))
			disponiveis.append(String(item["id"]))
		eras.append({"nome": String(era).capitalize(), "tecnologias": nos})
	# O grafo lê o "requer" do catálogo da simulação, que em produção é o jogo em mãos.
	# Aqui um jogo falso entrega o mesmo catálogo do arquivo, sem abrir partida inteira.
	var falso := JogoFalso.new()
	falso.tecnologias = catalogo
	hud._jogo = falso
	hud.mostrar_tecnologia({
		"atual": {"id": "", "nome": "", "acumulado": 0, "custo": 0, "turnos": 0},
		"eras": eras,
		"disponiveis": disponiveis,
		"ciencia": 5,
	})


func _custo_de(tec_id: String) -> String:
	var textos: Dictionary = hud._fluxo_tec.custos()
	return String(textos.get(tec_id, ""))


func _cabecalho(era_maiuscula: String) -> String:
	for filho in hud._fluxo_tec.get_children():
		var rotulo := filho as Label
		if rotulo != null and String(rotulo.text).begins_with(era_maiuscula):
			return String(rotulo.text)
	return ""


func _largura_do_texto(texto: String) -> float:
	var fonte := TEMA.fonte_para(T.TEXTO_LEGENDA)
	return fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, T.TEXTO_LEGENDA).x


func _luminancia(cor: Color) -> float:
	# Luminância relativa da WCAG: os canais saem do sRGB e o verde pesa muito mais que o
	# azul, porque é assim que o olho lê o brilho.
	var linear := []
	for canal in [cor.r, cor.g, cor.b]:
		var c: float = canal
		if c <= 0.03928:
			linear.append(c / 12.92)
		else:
			linear.append(pow((c + 0.055) / 1.055, 2.4))
	return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _jogo_novo() -> RefCounted:
	var j = JOGO.new()
	if not bool(j.iniciar(SEMENTE, 34, 24)):
		_ok(false, "a partida inicia para a prova de pesquisa")
	return j


# ------------------------------------------------------------------ provas originais

func _conferir_tempo_do_no() -> void:
	# 22 de ciência a 5 por turno são 5 turnos; 3 de ciência a 5 por turno é 1 turno, e o
	# rótulo escreve no singular.
	_abrir(5, [_no("escrita", 22), _no("ceramica", 3)])
	_ok(_custo_de("escrita") == "Custo 22 · 5 turnos",
		"o nó escreve custo e tempo: %s" % _custo_de("escrita"))
	_ok(_custo_de("ceramica") == "Custo 3 · 1 turno",
		"um turno sai no singular: %s" % _custo_de("ceramica"))
	# Rendimento maior encurta o tempo no mesmo nó: o rótulo não é texto fixo.
	_abrir(11, [_no("escrita", 22), _no("ceramica", 3)])
	_ok(_custo_de("escrita") == "Custo 22 · 2 turnos",
		"com 11 de ciência por turno o mesmo custo cai para 2 turnos: %s" % _custo_de("escrita"))


func _conferir_sem_rendimento() -> void:
	# Ciência zero é "não sei", não "infinito": o rótulo volta a escrever só o custo, sem
	# prometer um tempo que a conta não pode fazer.
	_abrir(0, [_no("escrita", 22)])
	_ok(_custo_de("escrita") == "Custo 22",
		"sem rendimento o nó escreve só o custo: %s" % _custo_de("escrita"))


func _conferir_concluida() -> void:
	# Tecnologia concluída já custou o tempo dela: "5 turnos" ali seria mentira.
	_abrir(5, [_no("escrita", 22, "concluida")])
	_ok(_custo_de("escrita") == "Custo 22",
		"nó concluído não anuncia tempo: %s" % _custo_de("escrita"))


func _conferir_largura_do_rotulo() -> void:
	# O pior caso do catálogo é o custo mais alto (Nacionalismo, 645) no ritmo de ciência do
	# começo da partida, que é quando os turnos ficam com três dígitos. O rótulo divide a
	# linha do custo com a marca do estado, alinhada à direita: ele tem de caber sem
	# reticências na coluna que a tela real usa.
	_abrir_com_cinco_eras(3, 645)
	var rotulo: Label = hud._fluxo_tec._rotulos["escrita"]["custo"]
	var texto := String(rotulo.text)
	var medido := _largura_do_texto(texto)
	_ok(texto == "Custo 645 · 215 turnos",
		"o nó do pior caso escreve custo e tempo: %s" % texto)
	_ok(medido <= rotulo.size.x,
		"o rótulo mais largo mede %.0f px e cabe nos %.0f da coluna"
			% [medido, rotulo.size.x])
	print("rótulo mais largo: %s = %.0f px em %.0f px de coluna"
		% [texto, medido, rotulo.size.x])


# ------------------------------------------------------------------ simulação

func _conferir_escolha_na_simulacao() -> void:
	var j = _jogo_novo()
	_ok(String(j.pesquisa_atual(0)) == "",
		"a partida nasce sem tecnologia escolhida")
	_ok(int(j.estado_pesquisa(0).get("acumulado", -1)) == 0,
		"sem escolha o acumulado começa em zero")
	_ok(j.tecnologias_concluidas(0).is_empty(),
		"a partida nasce sem tecnologia concluída")
	_ok(int(j.rendimento(0).get("ciencia", 0)) == 3,
		"a ciência por turno na largada é 3, a base das contas de falta")
	_ok(str(j.tecnologias_disponiveis(0)) == str(["agricultura", "mineracao", "pastoreio"]),
		"na largada só as três sem pré-requisito estão disponíveis: %s"
			% str(j.tecnologias_disponiveis(0)))
	_ok(j.custo_pesquisa("agricultura") == 22, "agricultura custa 22")
	_ok(j.custo_pesquisa("mineracao") == 25, "mineração custa 25")
	_ok(j.custo_pesquisa("pastoreio") == 28, "pastoreio custa 28")
	_ok(j.custo_pesquisa("nao_existe") == 0,
		"tecnologia inexistente custa 0, não quebra a conta")
	# Escolher tecnologia: a ordem vale e a escolha fica guardada.
	var r: Dictionary = j.executar({"tipo": "pesquisar",
		"tecnologia": "agricultura", "jogador": 0})
	_ok(bool(r.get("ok", false)), "escolher agricultura devolve ok")
	_ok(j.pesquisa_atual(0) == "agricultura",
		"depois de escolher, a pesquisa atual é agricultura")
	_ok(int(j.estado_pesquisa(0).get("acumulado", -1)) == 0,
		"escolher não acumula nada no mesmo turno")
	# Tecnologia sem pré-requisito é recusada, e a escolha não muda.
	r = j.executar({"tipo": "pesquisar", "tecnologia": "escrita", "jogador": 0})
	_ok(not bool(r.get("ok", true))
		and String(r.get("motivo", "")) == "pré-requisito não cumprido",
		"escrita sem cerâmica é recusada por pré-requisito: %s"
			% String(r.get("motivo", "")))
	_ok(j.pesquisa_atual(0) == "agricultura",
		"a recusa não muda a pesquisa atual")
	r = j.executar({"tipo": "pesquisar", "tecnologia": "ceramica", "jogador": 0})
	_ok(not bool(r.get("ok", true))
		and String(r.get("motivo", "")) == "pré-requisito não cumprido",
		"cerâmica sem agricultura é recusada por pré-requisito")
	r = j.executar({"tipo": "pesquisar", "tecnologia": "nao_existe", "jogador": 0})
	_ok(not bool(r.get("ok", true))
		and String(r.get("motivo", "")) == "tecnologia inexistente",
		"tecnologia inexistente é recusada com o motivo certo")
	_ok(j.pesquisa_atual(0) == "agricultura",
		"a recusa de tecnologia inexistente não muda a pesquisa atual")
	# Repetir a escolha não joga fora o acumulado.
	j.estado_pesquisa(0)["acumulado"] = 10
	r = j.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	_ok(bool(r.get("ok", false))
		and int(j.estado_pesquisa(0).get("acumulado", -1)) == 10,
		"escolher de novo a mesma tecnologia mantém os 10 acumulados")
	# Troca de pesquisa no meio do caminho: a escolha muda e o acumulado zera.
	r = j.executar({"tipo": "pesquisar", "tecnologia": "mineracao", "jogador": 0})
	_ok(bool(r.get("ok", false)) and j.pesquisa_atual(0) == "mineracao"
		and int(j.estado_pesquisa(0).get("acumulado", -1)) == 0,
		"trocar para mineração zera o acumulado e muda a pesquisa atual")
	j.estado_pesquisa(0)["acumulado"] = 15
	r = j.executar({"tipo": "pesquisar", "tecnologia": "pastoreio", "jogador": 0})
	_ok(bool(r.get("ok", false)) and j.pesquisa_atual(0) == "pastoreio"
		and int(j.estado_pesquisa(0).get("acumulado", -1)) == 0,
		"trocar com 15 acumulados também zera e muda para pastoreio")
	# Concluir: com 20 de 22 e 3 por turno, um turno basta.
	r = j.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	_ok(bool(r.get("ok", false)), "voltar para agricultura devolve ok")
	j.estado_pesquisa(0)["acumulado"] = 20
	j.avancar_turno()
	_ok(j.tecnologias_concluidas(0).has("agricultura"),
		"o turno com o acumulado cheio conclui agricultura")
	_ok(j.pesquisa_atual(0) == "",
		"a pesquisa concluída deixa a atual vazia, sem próxima escolhida")
	_ok(int(j.estado_pesquisa(0).get("acumulado", -1)) == 0,
		"a conclusão zera o acumulado, a sobra não vira crédito")
	# Nó já pesquisado não se repete: a ordem é recusada e a lista não o traz de volta.
	r = j.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	_ok(not bool(r.get("ok", true))
		and String(r.get("motivo", "")) == "tecnologia já pesquisada",
		"agricultura concluída é recusada com o motivo certo")
	_ok(not j.tecnologias_disponiveis(0).has("agricultura"),
		"agricultura concluída sai da lista de disponíveis")
	_ok(j.tecnologias_disponiveis(0).has("ceramica"),
		"com agricultura concluída, cerâmica entra na lista de disponíveis")
	_ok(not j.tecnologias_disponiveis(0).has("escrita"),
		"escrita continua fora da lista: ainda falta cerâmica")
	_ok(str(j.tecnologias_disponiveis(0).slice(0, 3))
		== str(["mineracao", "pastoreio", "ceramica"]),
		"a lista continua na ordem do arquivo: %s"
			% str(j.tecnologias_disponiveis(0).slice(0, 3)))
	# Sem escolha, o turno passa e a ciência não vira pesquisa.
	var concluidas_antes: int = j.tecnologias_concluidas(0).size()
	j.avancar_turno()
	_ok(int(j.estado_pesquisa(0).get("acumulado", -1)) == 0,
		"sem pesquisa escolhida o acumulado fica em zero depois do turno")
	_ok(j.tecnologias_concluidas(0).size() == concluidas_antes,
		"sem pesquisa escolhida nada é concluído no turno")
	# O resto que falta é a conta de turnos: 24 de 28 a 3 por turno não fecha
	# em um turno e fecha em dois.
	var k = _jogo_novo()
	k.executar({"tipo": "pesquisar", "tecnologia": "pastoreio", "jogador": 0})
	k.estado_pesquisa(0)["acumulado"] = 24
	k.avancar_turno()
	_ok(k.pesquisa_atual(0) == "pastoreio"
		and not k.tecnologias_concluidas(0).has("pastoreio"),
		"24 de 28 a 3 por turno não conclui pastoreio em um turno")
	k.avancar_turno()
	_ok(k.tecnologias_concluidas(0).has("pastoreio"),
		"24 de 28 a 3 por turno conclui pastoreio em dois turnos")


# ------------------------------------------------------------------ custo que falta

func _conferir_custo_restante() -> void:
	# O cabeçalho desconta o acumulado do custo: 30 de 45 com 3 turnos
	# restantes, não 9 turnos do custo cheio.
	_abrir_com_atual(
		{"id": "escrita", "nome": "Escrita", "acumulado": 30, "custo": 45, "turnos": 3},
		[], [{"nome": "Antiguidade", "tecnologias": [_no("escrita", 45, "em_pesquisa")]}], 5)
	_ok(String(hud._lbl_tec_status.text)
		== "Em pesquisa: Escrita   ·   30 de 45 acumulados   ·   faltam 3 turnos",
		"o cabeçalho escreve 30 de 45 e faltam 3 turnos: %s"
			% String(hud._lbl_tec_status.text))
	_abrir_com_atual(
		{"id": "escrita", "nome": "Escrita", "acumulado": 44, "custo": 45, "turnos": 1},
		[], [{"nome": "Antiguidade", "tecnologias": [_no("escrita", 45, "em_pesquisa")]}], 5)
	_ok(String(hud._lbl_tec_status.text).contains("falta 1 turno"),
		"com 44 de 45 falta 1 turno, no singular: %s"
			% String(hud._lbl_tec_status.text))
	_abrir_com_atual(
		{"id": "escrita", "nome": "Escrita", "acumulado": 45, "custo": 45, "turnos": 0},
		[], [{"nome": "Antiguidade", "tecnologias": [_no("escrita", 45, "em_pesquisa")]}], 5)
	_ok(String(hud._lbl_tec_status.text).contains("conclui neste turno"),
		"com 45 de 45 o cabeçalho diz que conclui neste turno: %s"
			% String(hud._lbl_tec_status.text))
	_abrir_com_atual(
		{"id": "", "nome": "", "acumulado": 0, "custo": 0, "turnos": 0},
		["agricultura", "mineracao"],
		[{"nome": "Antiguidade", "tecnologias": [_no("agricultura", 22)]}], 5)
	_ok(String(hud._lbl_tec_status.text)
		== "Nenhuma pesquisa escolhida   ·   2 disponíveis para escolher: clique numa",
		"sem pesquisa o cabeçalho conta os disponíveis: %s"
			% String(hud._lbl_tec_status.text))
	# O nó escreve o custo cheio e o tempo dele: o desconto do acumulado é
	# do cabeçalho, não do nó.
	_abrir(5, [_no("escrita", 45, "em_pesquisa")])
	_ok(_custo_de("escrita") == "Custo 45 · 9 turnos",
		"o nó em pesquisa escreve o custo cheio, 45 a 5 por turno: %s"
			% _custo_de("escrita"))
	# E na simulação o pré-requisito desconta dez por cento em quem o declara: cerâmica custa 35
	# enquanto a agricultura não entra e 31 depois dela, 35 menos 3,5 arredondados para baixo.
	var j = _jogo_novo()
	_ok(j.custo_pesquisa("ceramica") == 35,
		"cerâmica custa 35 sem o pré-requisito")
	j.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	j.estado_pesquisa(0)["acumulado"] = 21
	j.avancar_turno()
	_ok(j.tecnologias_concluidas(0).has("agricultura"),
		"a agricultura conclui no turno para a prova do desconto")
	_ok(j.custo_pesquisa("ceramica") == 31,
		"cerâmica cai de 35 para 31 com agricultura concluída, veio %d"
			% j.custo_pesquisa("ceramica"))


# ------------------------------------------------------------------ desconto por pre-requisito

func _conferir_desconto_por_requisito() -> void:
	# A regra mora em Tecnologias.custo_com_desconto e e pura: o custo sai do par
	# (catalogo, tecnologias conhecidas), sem estado novo e sem segundo desconto.
	var tecno: Dictionary = TEC.carregar(CAMINHO_TECNOLOGIAS)
	# O dado: todo no com pre-requisito declara 10 por cento, e nenhum no sem pre-requisito
	# declara nada. A conta nao olha a era nem o numero de pre-requisitos.
	var declaradas := 0
	var sem_pre_requisito_declarando := ""
	var valor_divergente := ""
	for chave_variante in tecno.keys():
		var chave: String = String(chave_variante)
		var no: Dictionary = tecno[chave]
		var valor: int = TEC.desconto_de(no)
		var tem_requer: bool = not (no.get("requer", []) as Array).is_empty()
		if valor > 0:
			declaradas += 1
			if valor != 10:
				valor_divergente = "%s com %d" % [chave, valor]
		if valor > 0 and not tem_requer:
			sem_pre_requisito_declarando = chave
		if valor == 0 and tem_requer:
			valor_divergente = "%s sem desconto" % chave
	_ok(declaradas == 45,
		"o catalogo declara desconto em 45 tecnologias, as que tem pre-requisito; veio %d"
			% declaradas)
	_ok(valor_divergente == "",
		"todo no com pre-requisito declara 10 por cento e nenhum fica sem; sobrou %s"
			% valor_divergente)
	_ok(sem_pre_requisito_declarando == "",
		"no raiz nao declara desconto, porque nao tem o que descontar: %s"
			% sem_pre_requisito_declarando)
	# Prova 2: no raiz custa o custo do catalogo mesmo com a lista de conhecidas cheia, e no
	# com pre-requisito pendente tambem: o desconto so aparece quando ele conhece o que pedia.
	var sem_desconto_ok := true
	var com_pre_requisito := ["agricultura", "ceramica", "escrita"]
	for chave_variante in ["agricultura", "mineracao", "pastoreio"]:
		var chave: String = String(chave_variante)
		var bruto: int = int(tecno[chave].get("custo", 0))
		if TEC.custo_com_desconto(tecno, chave, []) != bruto:
			sem_desconto_ok = false
		if TEC.custo_com_desconto(tecno, chave, com_pre_requisito) != bruto:
			sem_desconto_ok = false
	_ok(sem_desconto_ok,
		"no raiz custa o custo do catalogo, com ou sem outras tecnologias conhecidas")
	_ok(TEC.custo_com_desconto(tecno, "ceramica", []) == 35,
		"ceramica custa os 35 do catalogo enquanto a agricultura nao entra")
	# Prova 1: antes e depois de conhecer o pre-requisito, na formula do pedido. 10 por cento
	# de 110 sao 11, e o custo cai para 99.
	var antes: int = TEC.custo_com_desconto(tecno, "navegacao", [])
	var depois: int = TEC.custo_com_desconto(tecno, "navegacao", ["comercio"])
	_ok(antes == 110, "navegacao custa 110 antes do pre-requisito, veio %d" % antes)
	_ok(depois == 110 * (100 - 10) / 100,
		"navegacao custa 99 com comercio conhecido, veio %d" % depois)
	_ok(depois < antes, "o desconto derruba o custo de %d para %d" % [antes, depois])
	# As outras contas do catalogo, incluindo o arredondamento para baixo de 423,0 e de
	# 40,5 (escrita) e 31,5 (ceramica), que viram 40 e 31.
	_ok(TEC.custo_com_desconto(tecno, "ferrovia", ["banca"]) == 423,
		"ferrovia com 10 por cento vira 423")
	_ok(TEC.custo_com_desconto(tecno, "mecanica", ["engenharia"]) == 189,
		"mecanica com 10 por cento vira 189")
	_ok(TEC.custo_com_desconto(tecno, "satelite", ["computacao"]) == 954,
		"satelite com 10 por cento vira 954")
	_ok(TEC.custo_com_desconto(tecno, "colonia_orbital", ["biotecnologia"]) == 1422,
		"colonia orbital com 10 por cento vira 1422")
	_ok(TEC.custo_com_desconto(tecno, "escrita", ["ceramica"]) == 40,
		"escrita de 45 com 10 por cento vira 40, arredondando 40,5 para baixo")
	_ok(TEC.custo_com_desconto(tecno, "ceramica", ["agricultura"]) == 31,
		"ceramica de 35 com 10 por cento vira 31, arredondando 31,5 para baixo")
	# Prova 3: o desconto e um so, mesmo com pre-requisito repetido ou varios conhecidos. Dois
	# pre-requisitos conhecidos valem 10 por cento, nao 20: e um desconto por no, nao por chave.
	_ok(TEC.custo_com_desconto(tecno, "navegacao", ["comercio", "comercio"]) == 99,
		"pre-requisito repetido na lista nao desconta duas vezes")
	_ok(TEC.custo_com_desconto(tecno, "navegacao", ["comercio", "alvenaria"]) == 99,
		"dois pre-requisitos conhecidos nao descontam duas vezes")
	_ok(TEC.custo_com_desconto(tecno, "ferrovia", ["maquina_a_vapor", "banca"]) == 423,
		"a ferrovia de dois pre-requisitos com os dois conhecidos custa os mesmos 423")
	_ok(TEC.custo_com_desconto(tecno, "navegacao", ["alvenaria"]) == 99,
		"qualquer pre-requisito conhecido ja vale o desconto inteiro")
	_ok(TEC.custo_com_desconto(tecno, "navegacao", ["agricultura"]) == 110,
		"tecnologia conhecida que nao e pre-requisito nao desconta nada")
	var conhecidas := ["comercio"]
	var primeira: int = TEC.custo_com_desconto(tecno, "navegacao", conhecidas)
	var segunda: int = TEC.custo_com_desconto(tecno, "navegacao", conhecidas)
	_ok(primeira == segunda,
		"consultar o custo duas vezes devolve o mesmo numero: %d" % primeira)
	_ok(conhecidas == ["comercio"],
		"a funcao nao altera a lista de conhecidas: o save nao ganha estado")
	# A economia do catalogo inteiro: 2.690 de 26.880, que e 10,01 por cento.
	var total_do_catalogo := 0
	var economia := 0
	for chave_variante in tecno.keys():
		var chave: String = String(chave_variante)
		var bruto: int = int(tecno[chave].get("custo", 0))
		total_do_catalogo += bruto
		var barato: int = TEC.custo_com_desconto(tecno, chave, tecno[chave].get("requer", []))
		economia += bruto - barato
	_ok(total_do_catalogo == 26880,
		"o catalogo soma 26.880 de custo, veio %d" % total_do_catalogo)
	_ok(economia == 2690,
		"conhecendo todos os pre-requisitos o catalogo economiza 2.690, veio %d" % economia)
	# Piso de 1 e faixa do campo: dado torto nao vira custo zero nem desconto negativo.
	var sintetico := {
		"x": {"id": "x", "custo": 3, "requer": ["y"], "desconto_por_requisito": 100},
		"y": {"id": "y", "custo": 10, "requer": [], "desconto_por_requisito": 0},
	}
	_ok(TEC.custo_com_desconto(sintetico, "x", ["y"]) == 1,
		"desconto de 100 por cento nunca desce abaixo de 1")
	var fora_da_faixa := {"desconto_por_requisito": 250}
	var negativo := {"desconto_por_requisito": -30}
	_ok(TEC.desconto_de(fora_da_faixa) == 100,
		"desconto acima de 100 e preso em 100")
	_ok(TEC.desconto_de(negativo) == 0,
		"desconto negativo vale zero, que e sem desconto")
	_ok(TEC.custo_com_desconto(tecno, "nao_existe", []) == 0,
		"tecnologia inexistente custa 0 tambem com o desconto")


# ------------------------------------------------------------------ painel do desconto

func _conferir_painel_do_desconto() -> void:
	# Prova 4: o texto do painel e coerente com o preco cobrado. O HUD do cartao chama
	# jogo.custo_pesquisa(atual) (cartão de pesquisa do HUD) e a virada de turno cobra o mesmo
	# numero (func custo_pesquisa em jogo.gd), entao a prova le a funcao, desenha com ela e
	# confere que o turno fecha exatamente nesse preco. Vale antes e depois de jogo.gd
	# passar a delegar o desconto: a prova le o numero, nao escreve o numero.
	var tecno: Dictionary = TEC.carregar(CAMINHO_TECNOLOGIAS)
	var j = _jogo_novo()
	var custo: int = j.custo_pesquisa("ferrovia")
	_abrir_com_atual(
		{"id": "ferrovia", "nome": "Ferrovia", "acumulado": 0, "custo": custo,
			"turnos": int(ceil(float(custo) / 3.0))},
		[], [{"nome": "Industrial", "tecnologias": [_no("ferrovia", custo, "em_pesquisa")]}], 3)
	_ok(String(hud._lbl_tec_status.text).contains("0 de %d acumulados" % custo),
		"o cabecalho escreve o custo que jogo.custo_pesquisa devolve (%d): %s"
			% [custo, String(hud._lbl_tec_status.text)])
	# O rotulo do no aceita o preco com desconto e calcula o tempo a partir dele: 423 a
	# 5 por turno sao 85 turnos, nao os 94 do catalogo.
	_abrir(5, [_no("ferrovia", TEC.custo_com_desconto(tecno, "ferrovia", ["banca"]))])
	_ok(_custo_de("ferrovia") == "Custo 423 · 85 turnos",
		"o no escreve o preco com desconto e o tempo dele: %s" % _custo_de("ferrovia"))
	# A simulacao delega o desconto: o mesmo pedido custa menos depois de o pre-requisito entrar
	# nas concluidas do dono, sem campo novo no save. Se jogo.gd parar de delegar, esta prova cai.
	var d = _jogo_novo()
	var cheio: int = d.custo_pesquisa("navegacao")
	var ja_conhecidas: Array = d.estado_pesquisa(0).get("concluidas", [])
	ja_conhecidas.append("comercio")
	var barato: int = d.custo_pesquisa("navegacao")
	_ok(cheio == 110 and barato == 99,
		"jogo.custo_pesquisa cai de %d para %d com o pre-requisito conhecido" % [cheio, barato])
	# A simulacao cobra o numero da funcao: com um a menos que o preco o turno nao fecha,
	# com o preco cheio fecha. E o mesmo numero que o painel escreveu acima.
	var k = _jogo_novo()
	var brutas = k.estado_pesquisa(0).get("concluidas", [])
	if brutas is Array:
		brutas.append("maquina_a_vapor")
		brutas.append("banca")
	var preco: int = k.custo_pesquisa("ferrovia")
	var r: Dictionary = k.executar({"tipo": "pesquisar", "tecnologia": "ferrovia",
		"jogador": 0})
	_ok(bool(r.get("ok", false)) and k.pesquisa_atual(0) == "ferrovia",
		"com os pre-requisitos conhecidos a ferrovia entra na pesquisa")
	k.estado_pesquisa(0)["acumulado"] = preco - 4
	k.avancar_turno()
	_ok(not k.tecnologias_concluidas(0).has("ferrovia"),
		"com o preco menos quatro o turno nao conclui: o desconto nao e cobrado a mais")
	k.estado_pesquisa(0)["acumulado"] = preco - 1
	k.avancar_turno()
	_ok(k.tecnologias_concluidas(0).has("ferrovia"),
		"com o preco cheio acumulado a ferrovia conclui: o painel e o turno usam o mesmo preco")


# ------------------------------------------------------------------ estados do fluxo

func _conferir_estados_do_fluxo() -> void:
	_abrir_com_atual(
		{"id": "ceramica", "nome": "Cerâmica", "acumulado": 10, "custo": 35, "turnos": 5},
		["agricultura"],
		[
			{"nome": "Antiguidade", "tecnologias": [
				_no_completo("escrita", "Escrita", 22, "concluida", "Concluída"),
				_no_completo("ceramica", "Cerâmica", 35, "em_pesquisa", "Em pesquisa"),
				_no_completo("agricultura", "Agricultura", 22, "disponivel",
					"Clique para pesquisar", "Libera: Celeiro, Granja"),
			]},
			{"nome": "Clássica", "tecnologias": [
				_no_completo("filosofia", "Filosofia", 125, "bloqueada", "Falta Escrita"),
				_no_completo("matematica", "Matemática", 140, "fora_de_alcance", "Outra era"),
			]},
		], 5)
	var estados: Dictionary = hud._fluxo_tec.estados()
	_ok(String(estados.get("escrita", "")) == "concluida",
		"o nó concluído tem estado concluída")
	_ok(String(estados.get("ceramica", "")) == "em_pesquisa",
		"o nó em andamento tem estado em pesquisa")
	_ok(String(estados.get("agricultura", "")) == "disponivel",
		"o nó que dá para escolher tem estado disponível")
	_ok(String(estados.get("filosofia", "")) == "bloqueada",
		"o nó com pré-requisito pendente tem estado bloqueada")
	_ok(String(estados.get("matematica", "")) == "fora_de_alcance",
		"o nó de outra era tem estado fora de alcance")
	_ok(hud.estado_do_no("escrita") == "concluida",
		"o HUD lê o estado concluída do nó")
	_ok(hud.texto_do_no("escrita").contains("concluída"),
		"o nó concluído escreve a marca concluída: %s" % hud.texto_do_no("escrita"))
	_ok(hud.texto_do_no("ceramica").contains("em pesquisa"),
		"o nó em pesquisa escreve a marca em pesquisa")
	_ok(hud.texto_do_no("agricultura").contains("disponível"),
		"o nó disponível escreve a marca disponível")
	_ok(hud.texto_do_no("filosofia").contains("bloqueada"),
		"o nó bloqueado escreve a marca bloqueada")
	_ok(hud.texto_do_no("filosofia").contains("Falta Escrita"),
		"o nó bloqueado escreve o pré-requisito que falta")
	_ok(hud.texto_do_no("agricultura").contains("Libera: Celeiro, Granja"),
		"o nó escreve o que a tecnologia libera")
	_ok(hud.tecnologia_escolhivel("agricultura")
		and not hud.tecnologia_escolhivel("filosofia")
		and not hud.tecnologia_escolhivel("escrita"),
		"só o nó da lista da simulação é escolhível")
	_ok(hud._fluxo_tec.colunas() == 2, "o grafo tem 2 colunas de era")
	_ok(hud._fluxo_tec.total_de_nos() == 5, "o grafo tem 5 nós")
	_ok(hud._fluxo_tec.concluidas() == 1, "o grafo conta 1 concluída")
	_ok(_cabecalho("ANTIGUIDADE") == "ANTIGUIDADE   1 de 3",
		"o cabeçalho da era conta 1 de 3: %s" % _cabecalho("ANTIGUIDADE"))
	_ok(_cabecalho("CLÁSSICA") == "CLÁSSICA   0 de 2",
		"o cabeçalho da era seguinte conta 0 de 2: %s" % _cabecalho("CLÁSSICA"))
	_ok(String(hud._lbl_tec_rodape.text) == "1 de 5 concluídas",
		"o rodapé conta 1 de 5 concluídas: %s" % String(hud._lbl_tec_rodape.text))
	_ok(_custo_de("filosofia") == "Custo 125 · 25 turnos",
		"o nó bloqueado também escreve custo e tempo: %s" % _custo_de("filosofia"))


# ------------------------------------------------------------------ seleção e navegação

func _conferir_selecao_e_navegacao() -> void:
	var catalogo := {
		"agricultura": {"requer": []},
		"mineracao": {"requer": []},
		"ceramica": {"requer": ["agricultura"]},
		"alvenaria": {"requer": ["mineracao"]},
	}
	var defs := {
		"atual": {"id": "", "nome": "", "acumulado": 0, "custo": 0, "turnos": 0},
		"eras": [
			{"nome": "Antiguidade", "tecnologias": [
				_no("agricultura", 22), _no("mineracao", 25)]},
			{"nome": "Clássica", "tecnologias": [
				_no("ceramica", 35), _no("alvenaria", 55)]},
		],
		"disponiveis": ["agricultura", "mineracao", "ceramica", "alvenaria"],
		"ciencia": 5,
	}
	hud.mostrar_tecnologia(defs)
	hud._fluxo_tec.definir_tecnologias(defs, catalogo)
	var fluxo = hud._fluxo_tec
	_escolhas.clear()
	fluxo.focar_primeira()
	_ok(fluxo.selecionado() == "agricultura",
		"abrir a tela deixa a seleção no primeiro escolhível, agricultura")
	fluxo._ao_apertar("ceramica")
	_ok(fluxo.selecionado() == "ceramica",
		"clicar no nó muda a seleção para cerâmica")
	_ok(_escolhas.has("ceramica"),
		"clicar no nó emite a escolha de cerâmica")
	fluxo._passar_para(-1, 0)
	_ok(fluxo.selecionado() == "agricultura",
		"a seta para a esquerda segue a aresta de volta para agricultura")
	fluxo._passar_para(1, 0)
	_ok(fluxo.selecionado() == "ceramica",
		"a seta para a direita segue a aresta para cerâmica")
	fluxo._passar_para(-1, 0)
	fluxo._passar_para(0, 1)
	_ok(fluxo.selecionado() == "mineracao",
		"a seta para baixo desce para mineração na mesma coluna")
	fluxo._passar_para(0, -1)
	_ok(fluxo.selecionado() == "agricultura",
		"a seta para cima volta para agricultura")
	fluxo._passar_para(0, 1)
	fluxo._passar_para(0, 1)
	_ok(fluxo.selecionado() == "mineracao",
		"a seta para baixo no último nó da coluna não sai do lugar")
	# O definir_tecnologias direto deixou as cópias do HUD com os botões
	# antigos: reabrir pela tela repõe as cópias, com os mesmos nós, e a
	# pintura passa a ser lida pelo HUD.
	hud.mostrar_tecnologia(defs)
	fluxo.marcar_estado("agricultura", "concluida")
	_ok(String(fluxo.estados().get("agricultura", "")) == "concluida",
		"marcar_estado troca o estado do nó sem reconstruir o grafo")
	_ok(hud.texto_do_no("agricultura").contains("concluída"),
		"marcar_estado repinta a marca do nó")
	_ok(fluxo.concluidas() == 0,
		"marcar_estado não muda a contagem de concluídas, só a pintura")
	fluxo._selecionar("nao_existe")
	_ok(fluxo.selecionado() == "mineracao",
		"selecionar id desconhecido não muda a seleção, que fica em mineração")


# ------------------------------------------------------------------ fim de era

func _conferir_fim_de_era() -> void:
	var j = _jogo_novo()
	var antiga := ["agricultura", "mineracao", "pastoreio", "ceramica",
		"escrita", "alvenaria"]
	var concluidas: Array = j.estado_pesquisa(0)["concluidas"]
	for tec_id in antiga:
		concluidas.append(tec_id)
	_ok(j.tecnologias_disponiveis(0).has("arco_e_flecha"),
		"com a era antiga inteira, arco e flecha entra na lista")
	_ok(j.tecnologias_disponiveis(0).has("metalurgia"),
		"com a era antiga inteira, metalurgia entra na lista")
	_ok(j.tecnologias_disponiveis(0).has("comercio"),
		"com a era antiga inteira, comércio entra na lista")
	_ok(j.tecnologias_disponiveis(0).has("filosofia"),
		"com a era antiga inteira, filosofia entra na lista")
	var sobrou_antiga := false
	for tec_id in antiga:
		if j.tecnologias_disponiveis(0).has(tec_id):
			sobrou_antiga = true
	_ok(not sobrou_antiga, "nenhuma tecnologia antiga fica na lista de disponíveis")
	# O grafo com o catálogo de verdade: 8 eras, 48 nós, antiga 6 de 6.
	var tecno: Dictionary = TEC.carregar("res://data/sim/tecnologias.json")
	var eras: Array = TEC.eras(tecno)
	var arvore: Dictionary = TEC.arvore(tecno)
	var lista: Array = []
	for era in eras:
		var nos: Array = []
		for bruto_id in arvore.get(String(era), []):
			var tec_id := String(bruto_id)
			var estado := "concluida" if concluidas.has(tec_id) else (
				"disponivel" if j.tecnologias_disponiveis(0).has(tec_id) else "bloqueada")
			nos.append(_no(tec_id, int(tecno[tec_id].get("custo", 0)), estado))
		lista.append({"nome": String(era), "tecnologias": nos})
	_abrir_com_atual(
		{"id": "", "nome": "", "acumulado": 0, "custo": 0, "turnos": 0},
		j.tecnologias_disponiveis(0), lista, 3)
	_ok(hud._fluxo_tec.colunas() == eras.size(),
		"o grafo do catálogo tem uma coluna por era: %d" % hud._fluxo_tec.colunas())
	_ok(hud._fluxo_tec.total_de_nos() == tecno.size(),
		"o grafo do catálogo tem um nó por tecnologia: %d" % hud._fluxo_tec.total_de_nos())
	_ok(hud._fluxo_tec.concluidas() == 6, "o grafo conta 6 concluídas")
	_ok(_cabecalho("ANTIGA") == "ANTIGA   6 de 6",
		"o cabeçalho da era antiga marca 6 de 6: %s" % _cabecalho("ANTIGA"))
	_ok(_cabecalho("CLASSICA") == "CLASSICA   0 de 6",
		"o cabeçalho da era clássica marca 0 de 6: %s" % _cabecalho("CLASSICA"))
	_ok(String(hud._lbl_tec_rodape.text) == "6 de %d concluídas" % tecno.size(),
		"o rodapé conta 6 de %d concluídas: %s" % [tecno.size(), String(hud._lbl_tec_rodape.text)])
	# A última da era, concluída de verdade: falta só alvenaria, com 54 de
	# 55 e 3 por turno, um turno basta e a clássica abre.
	var k = _jogo_novo()
	var concluidas_k: Array = k.estado_pesquisa(0)["concluidas"]
	for tec_id in ["agricultura", "mineracao", "pastoreio", "ceramica", "escrita"]:
		concluidas_k.append(tec_id)
	_ok(not k.tecnologias_disponiveis(0).has("metalurgia"),
		"sem alvenaria, metalurgia continua fora da lista")
	k.executar({"tipo": "pesquisar", "tecnologia": "alvenaria", "jogador": 0})
	k.estado_pesquisa(0)["acumulado"] = 54
	k.avancar_turno()
	_ok(k.tecnologias_concluidas(0).has("alvenaria"),
		"o turno conclui alvenaria, a última da era antiga")
	_ok(k.tecnologias_disponiveis(0).has("metalurgia"),
		"com alvenaria concluída, metalurgia entra na lista")
	_ok(k.tecnologias_disponiveis(0).has("arco_e_flecha"),
		"com a era antiga fechada, arco e flecha também entra na lista")
	# O aviso de fim de era: o turno que conclui a última tecnologia da era publica uma
	# notícia própria, com o nome da era na tela, e uma só. O gancho é derivado da lista de
	# concluídas, então não existe campo novo para salvar nem carimbo para manter.
	_ok(k.era_fechada_por(0, "alvenaria") == "antiga",
		"alvenaria fecha a era antiga: %s" % k.era_fechada_por(0, "alvenaria"))
	var avisos_de_era: Array = []
	for evento in k.eventos:
		if String(evento.get("tipo", "")) == "era" and int(evento.get("dono", -1)) == 0:
			avisos_de_era.append(String(evento.get("texto", "")))
	_ok(avisos_de_era.size() == 1,
		"o turno que fecha a era antiga publica um aviso de era, não dois: %d"
		% avisos_de_era.size())
	_ok(avisos_de_era.size() == 1 and avisos_de_era[0].contains("entrou na era Antiga"),
		"o aviso de era escreve o nome da era como a tela escreve: %s"
		% (avisos_de_era[0] if avisos_de_era.size() > 0 else ""))
	# O meio da era não anuncia nada: cinco de seis concluídas ainda é era aberta, e a
	# tecnologia que fecha a era sem estar concluída também não conta.
	var n = _jogo_novo()
	var concluidas_n: Array = n.estado_pesquisa(0)["concluidas"]
	for tec_id in ["agricultura", "mineracao", "pastoreio", "ceramica", "escrita"]:
		concluidas_n.append(tec_id)
	_ok(n.era_fechada_por(0, "escrita") == "",
		"com cinco de seis, a quinta tecnologia da era não fecha a era")
	_ok(n.era_fechada_por(0, "alvenaria") == "",
		"a tecnologia que falta não fecha a era antes de ser concluída")
	var o = _jogo_novo()
	_ok(o.era_fechada_por(0, "nao_existe") == "" and o.era_fechada_por(0, "agricultura") == "",
		"tecnologia desconhecida e tecnologia ainda não concluída não fecham era nenhuma")


# ------------------------------------------------------------------ janela de oito eras

func _conferir_janela_de_oito_eras() -> void:
	# O grafo com as 8 eras desenha 2270 px de conteúdo numa faixa de 1440: a coluna mantém
	# os 248 px e o que não cabe rola para o lado. O que a prova mede é o desenho, não a
	# intenção: o vão entre as colunas, a sobra de largura e o fim da última era.
	hud.esconder_tecnologia()
	_abrir_com_oito_eras()
	var fluxo = hud._fluxo_tec
	_ok(fluxo.colunas() == 8, "o grafo de oito eras tem 8 colunas: %d" % fluxo.colunas())
	_ok(fluxo.total_de_nos() == 48,
		"o grafo de oito eras tem 48 nós: %d" % fluxo.total_de_nos())
	# 248 px é a coluna do desenho, a mesma das 5 eras: nenhuma coluna encolheu para caber.
	_ok(is_equal_approx(fluxo.largura_da_coluna(), 248.0),
		"com 8 eras a coluna fica nos 248 px, em vez de encolher: %.0f px"
			% fluxo.largura_da_coluna())
	var menor_vao := 10000.0
	for coluna in range(fluxo.colunas() - 1):
		var vao: float = fluxo.x_da_coluna(coluna + 1) \
			- (fluxo.x_da_coluna(coluna) + fluxo.largura_da_coluna())
		menor_vao = minf(menor_vao, vao)
	_ok(menor_vao > 0.0,
		"com 8 eras nenhuma coluna invade a vizinha: o menor vão mediu %.0f px" % menor_vao)
	# 2*24 de margem + 8*248 de coluna + 7*34 de vão = 2270.
	_ok(is_equal_approx(fluxo.largura_do_conteudo(), 2270.0),
		"o conteúdo do grafo mede 2270 px: %.0f px" % fluxo.largura_do_conteudo())
	_ok(fluxo.largura_do_conteudo() > fluxo.largura_visivel(),
		"o conteúdo passa da janela, então há o que rolar: %.0f px em %.0f px"
			% [fluxo.largura_do_conteudo(), fluxo.largura_visivel()])
	_ok(is_equal_approx(fluxo.rolagem_horizontal(), 830.0),
		"sobram 830 px de rolagem horizontal: %.0f px" % fluxo.rolagem_horizontal())
	var fim_da_ultima: float = fluxo.x_da_coluna(7) + fluxo.largura_da_coluna() + fluxo.MARGEM
	_ok(fim_da_ultima <= fluxo.largura_do_conteudo(),
		"a última era fica inteira dentro do conteúdo: termina em %.0f de %.0f px"
			% [fim_da_ultima, fluxo.largura_do_conteudo()])
	# Cabeçalho de 20 + 6 linhas de 88 + 5 respiros de 10 = 598, dentro dos 612 da faixa:
	# por isso a rolagem é só horizontal e a era mais baixa da árvore não fica cortada.
	_ok(fluxo.altura_do_conteudo() == 598.0,
		"o conteúdo tem 598 px de altura, dentro dos 612 da faixa: %.0f px"
			% fluxo.altura_do_conteudo())
	# Um quadro depois da montagem, com o leiaute feito, é o que mede a janela de verdade.
	await process_frame
	var rolo: ScrollContainer = fluxo.get_parent() as ScrollContainer
	_ok(rolo != null, "o grafo mora num ScrollContainer, que é quem rola")
	if rolo == null:
		return
	# A rolagem vertical existe e está em AUTO, e não desligada: em 1600x900 a faixa tem 612 e
	# o conteúdo 598, então a barra nem aparece; em tela larga o cartão de tecnologia encolhe e a
	# era de baixo passa a precisar dela. Quem prova a faixa curta é _conferir_faixa_curta.
	var barra_v := rolo.get_v_scroll_bar()
	_ok(rolo.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO,
		"a rolagem vertical está em AUTO, para a faixa curta de tela larga")
	_ok(barra_v.max_value <= barra_v.page + 0.5,
		"em 1600x900 os 598 px de conteúdo cabem nos 612 da faixa e a barra vertical não aparece: trilho de %.0f px para página de %.0f"
			% [barra_v.max_value, barra_v.page])
	var barra := rolo.get_h_scroll_bar()
	# A barra com trilho maior que a página é a pista de que existe era fora da vista: sem
	# ela o jogador vê a oitava coluna cortada na beirada e não sabe que o resto está ali.
	_ok(barra.max_value > barra.page,
		"a barra horizontal mostra que há mais conteúdo: trilho de %.0f px para uma página de %.0f"
			% [barra.max_value, barra.page])
	# O polegar é a única peça que o jogador vê: com 3:1 contra o trilho ele conta como
	# componente de interface visível, que é a regra de contraste de peça não textual.
	var trilho := barra.get_theme_stylebox("scroll") as StyleBoxFlat
	var polegar := barra.get_theme_stylebox("grabber") as StyleBoxFlat
	_ok(trilho != null and polegar != null,
		"a barra tem trilho e polegar do tema, em vez do cinza do motor")
	if trilho != null and polegar != null:
		var contraste := _contraste(polegar.bg_color, trilho.bg_color)
		_ok(contraste >= 3.0,
			"o polegar da barra se distingue do trilho: contraste %.2f:1" % contraste)
	_ok(rolo.get_global_rect().encloses(barra.get_global_rect()),
		"a barra fica dentro da faixa do grafo, sem invadir o rodapé do cartão")
	# A barra começa em 602 (612 da faixa menos os 10 dela) e o grafo tem de terminar antes:
	# com EXPAND_FILL ele media 608 e os últimos 6 px passavam por baixo da barra.
	_ok(is_equal_approx(fluxo.size.y, fluxo.altura_do_conteudo()),
		"o grafo fica com a altura do conteúdo, sem passar por baixo da barra: %.0f de %.0f"
			% [fluxo.size.y, fluxo.altura_do_conteudo()])
	_ok(barra.position.y + barra.size.y <= rolo.size.y,
		"a barra cabe nos 612 px da faixa: termina em %.0f de %.0f"
			% [barra.position.y + barra.size.y, rolo.size.y])
	# A tela abre na primeira era: a vista começa no começo da árvore, não no fim.
	_ok(rolo.scroll_horizontal == 0,
		"a tela abre na primeira era, não no fim: rolagem em %d" % rolo.scroll_horizontal)
	# O follow_focus mostra o filho focado, que é o grafo inteiro, e não o nó: mediu 830 px
	# de salto para o fim da árvore, então fica desligado. Quem mantém o nó na vista é
	# _trazer_para_a_vista, chamada pela seleção a cada seta.
	_ok(not rolo.follow_focus,
		"o follow_focus fica desligado: ele arrastaria a vista para o fim do grafo")
	fluxo._selecionar("no_7_0")
	await process_frame
	var caixa: Rect2 = fluxo._retangulo_do_no("no_7_0")
	var esquerda: float = caixa.position.x - float(rolo.scroll_horizontal)
	_ok(esquerda >= 0.0 and esquerda + caixa.size.x <= fluxo.largura_visivel(),
		"a seta até a última era traz o nó para a vista: caixa de %.0f a %.0f em %.0f px de janela"
			% [esquerda, esquerda + caixa.size.x, fluxo.largura_visivel()])
	# A roda do mouse sobre o grafo rola para o lado: o polegar é a pista de que há mais
	# conteúdo, a roda é o gesto, e nenhum dos dois exige acertar a barra com o ponteiro.
	# O evento entra pelo mesmo caminho do jogador.
	rolo.scroll_horizontal = 0
	var roda := InputEventMouseButton.new()
	roda.button_index = MOUSE_BUTTON_WHEEL_DOWN
	roda.pressed = true
	roda.position = Vector2(400.0, 400.0)
	get_root().push_input(roda)
	await process_frame
	_ok(rolo.scroll_horizontal > 0,
		"a roda do mouse rola o grafo para o lado: rolagem em %d px" % rolo.scroll_horizontal)

	rolo.scroll_horizontal = 0


# ------------------------------------------------------------------ faixa curta de tela larga

# Em tela mais larga que 16:9 o quadro lógico fica mais baixo que os 856 que o cartão pede, e o
# cartão de tecnologia encolhe (scripts/hud.gd, altura_do_cartao_tec): em 3166x1323 e em 3440x1440
# de tela cheia a altura lógica é 789,8, então o cartão fica em 713,8 e a faixa do grafo em 545,8.
# Aqui a prova chama o ajuste com o número da tela larga, sem redimensionar o viewport: o headless
# mede 1600x1600, e mexer nele derrubaria as provas de geometria da base.
func _conferir_faixa_curta() -> void:
	# A conta da altura sai da tela: no headless (1600x1600) o teto de 780 está abaixo dos
	# 1600 - 60 - 16, então o cartão vale o teto, o mesmo de 1600x900.
	_ok(is_equal_approx(hud.altura_do_cartao_tec(), 780.0),
		"com quadro lógico de 1600 o cartão de tecnologia fica no teto de 780: %.1f px"
			% hud.altura_do_cartao_tec())
	_ok(is_equal_approx(hud.altura_do_cartao_tec(), HUD.TEC_ALTURA),
		"e o teto é o TEC_ALTURA do const, não um número solto: %.1f px" % HUD.TEC_ALTURA)
	# O cartão pede 780, o mesmo número que scripts/ui/escala.gd guarda em ALTURA_NECESSARIA, e não
	# menos que a borda de baixo do painel da cidade (72 + 700 = 772): é essa igualdade que deixa o
	# teto do fator em 900/780. Pediu 840 até esta rodada, e os 60 px a mais seguravam a interface
	# em 1,0714 em tela larga.
	_ok(is_equal_approx(HUD.TEC_ALTURA, 780.0)
		and HUD.TEC_ALTURA >= HUD.CIDADE_Y + HUD.CIDADE_ALTURA,
		"o cartão pede 780 px, o teto de escala.gd, e não menos que os %.0f do painel da cidade: %.1f"
			% [HUD.CIDADE_Y + HUD.CIDADE_ALTURA, HUD.TEC_ALTURA])
	var base_medidas: Dictionary = hud._medidas_da_tecnologia(780.0)
	_ok(is_equal_approx(float(base_medidas["divisor"]), 700.0)
		and is_equal_approx(float(base_medidas["rodape"]), 722.0),
		"em 780 as medidas dão o divisor de 700 e o rodapé de 722, os números da base: %.1f e %.1f"
			% [base_medidas["divisor"], base_medidas["rodape"]])
	_ok(is_equal_approx(float(base_medidas["faixa"]), 612.0),
		"em 780 a faixa do grafo continua nos 612 px: %.1f px" % base_medidas["faixa"])
	var larga_medidas: Dictionary = hud._medidas_da_tecnologia(713.8)
	_ok(is_equal_approx(float(larga_medidas["faixa"]), 545.8),
		"em 713,8 a faixa encolhe para 545,8 px: %.1f px" % larga_medidas["faixa"])
	_ok(is_equal_approx(float(larga_medidas["rodape"]), 655.8)
		and is_equal_approx(float(larga_medidas["divisor"]), 633.8),
		"e o rodapé sobe junto, para 655,8 com o divisor em 633,8: %.1f e %.1f"
			% [larga_medidas["rodape"], larga_medidas["divisor"]])

	# Ida e volta de verdade: abre as oito eras, encolhe o cartão com o número da tela larga,
	# confere o leiaute, e devolve ao tamanho da base, para as provas seguintes verem a base.
	hud.esconder_tecnologia()
	_abrir_com_oito_eras()
	await process_frame
	var rolo: ScrollContainer = hud._rolo_tec
	var fluxo = hud._fluxo_tec
	_ok(rolo != null and rolo.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO,
		"o grafo lê a faixa do cartão e liga a rolagem vertical em AUTO")
	if rolo == null:
		return
	hud.ajustar_a_tecnologia(713.8)
	await process_frame
	await process_frame
	_ok(is_equal_approx(hud._cartao_tec.size.y, 713.8),
		"o cartão encolhe para 713,8 px: %.1f px" % hud._cartao_tec.size.y)
	_ok(is_equal_approx(rolo.size.y, 545.8),
		"e a faixa do grafo fica nos 545,8 px: %.1f px" % rolo.size.y)
	_ok(is_equal_approx(hud._btn_tec_fechar.position.y, 655.8)
		and is_equal_approx(hud._btn_tec_cancelar.position.y, 655.8),
		"os dois botões do rodapé sobem com a faixa, para 655,8: %.1f e %.1f"
			% [hud._btn_tec_fechar.position.y, hud._btn_tec_cancelar.position.y])
	# O cartão termina em 60 + 713,8 = 773,8, dentro dos 789,8 do quadro lógico da tela larga.
	_ok(hud._cartao_tec.position.y + hud._cartao_tec.size.y <= 789.8,
		"o cartão termina dentro do quadro lógico de 789,8 da tela larga: em %.1f"
			% (hud._cartao_tec.position.y + hud._cartao_tec.size.y))
	# O conteúdo do grafo não encolhe com a faixa: quem rola é a barra, e a era de baixo continua
	# inteira no desenho. Encolher o conteúdo é o que cortaria a última tecnologia da árvore.
	_ok(is_equal_approx(fluxo.altura_do_conteudo(), 598.0),
		"o grafo desenha a mesma altura de conteúdo, 598 px: %.0f px" % fluxo.altura_do_conteudo())
	var barra_v := rolo.get_v_scroll_bar()
	_ok(barra_v.max_value > barra_v.page,
		"a barra vertical aparece na faixa curta: trilho de %.0f px para página de %.0f"
			% [barra_v.max_value, barra_v.page])
	# A página da barra tem 545,8 da faixa menos os 10 px da barra horizontal: 535,8, e sobra a
	# diferença até os 598 do conteúdo.
	_ok(absf((barra_v.max_value - barra_v.page) - 62.2) <= 1.5,
		"sobram 62 px de rolagem vertical (598 de conteúdo em página de %.0f): %.1f px"
			% [barra_v.page, barra_v.max_value - barra_v.page])
	# Rolar até o fim tem de mostrar a era de baixo inteira: é a promessa de que a última era
	# continua alcançável em tela larga, e não só a primeira. O nó medido é o de baixo da era
	# (linha 5, de 510 a 598), e não o do topo (linha 0, de 20 a 108): o do topo já está na
	# vista em qualquer rolagem, então não diz nada sobre o eixo vertical.
	rolo.scroll_vertical = int(barra_v.max_value)
	await process_frame
	await process_frame
	var caixa: Rect2 = fluxo._retangulo_do_no("no_7_5")
	var fim: float = caixa.position.y + caixa.size.y - float(rolo.scroll_vertical)
	_ok(fim <= float(barra_v.page) + 0.5,
		"rolado até o fim, o nó de baixo da última era termina em %.0f de %.0f px de página"
			% [fim, barra_v.page])
	_ok(rolo.scroll_vertical > 0,
		"a rolagem vertical chegou a %d px, então a faixa curta rola de verdade"
			% rolo.scroll_vertical)
	# O teclado tem de alcançar a era de baixo sozinho, sem o jogador achar a barra: a seta
	# seleciona e o grafo pede a rolagem até o nó, nos dois eixos. O alvo é o nó de baixo da
	# última coluna, o único que exige rolar nos dois eixos: no topo da era o eixo vertical
	# não tem para onde andar (20 a 108 já cabe na página de 535,8) e a prova veria zero sem
	# nada estar quebrado.
	rolo.scroll_vertical = 0
	rolo.scroll_horizontal = 0
	await process_frame
	fluxo._selecionar("no_7_5")
	await process_frame
	await process_frame
	var barra_h := rolo.get_h_scroll_bar()
	var janela := Vector2(barra_h.page, barra_v.page)
	var desvio := Vector2(float(barra_h.value), float(barra_v.value))
	var esq := caixa.position.x - desvio.x
	var dir := janela.x - (caixa.position.x + caixa.size.x - desvio.x)
	var topo := caixa.position.y - desvio.y
	var base := janela.y - (caixa.position.y + caixa.size.y - desvio.y)
	var pior := minf(minf(esq, dir), minf(topo, base))
	_ok(barra_h.value > 0.0 and barra_v.value > 0.0 and pior >= -0.5,
		("a seleção pela seta rola os dois eixos e deixa o nó de baixo inteiro na vista: "
			+ "horizontal %.0f, vertical %.0f, folga mínima de %.1f px")
			% [barra_h.value, barra_v.value, pior])
	# Volta à base: o cartão tem de aceitar o tamanho de volta, senão as provas seguintes
	# mediriam um cartão de tela larga.
	hud.ajustar_a_tecnologia(780.0)
	rolo.scroll_vertical = 0
	rolo.scroll_horizontal = 0
	await process_frame
	await process_frame
	_ok(is_equal_approx(rolo.size.y, 612.0) and is_equal_approx(hud._cartao_tec.size.y, 780.0)
		and barra_v.max_value <= barra_v.page + 0.5,
		"o ajuste volta à base: cartão de 780, faixa de 612 e a barra vertical some de novo")
	hud.esconder_tecnologia()


# ------------------------------------------------------------------ cadeia e desenho

func _conferir_cadeia_do_ponteiro() -> void:
	# Grafo de mentira com losango: d exige b e c, e b e c exigem a. A cadeia de d tem de
	# trazer a, b, c e d, mas não e, que é o que d destrava, não o que d exige.
	var catalogo := {
		"a": {"requer": []},
		"b": {"requer": ["a"]},
		"c": {"requer": ["a"]},
		"d": {"requer": ["b", "c"]},
		"e": {"requer": ["d"]},
	}
	var defs := {
		"atual": {"id": "", "nome": "", "acumulado": 0, "custo": 0, "turnos": 0},
		"eras": [
			{"nome": "Antiga", "tecnologias": [_no("a", 10), _no("b", 20), _no("c", 30)]},
			{"nome": "Clássica", "tecnologias": [_no("d", 40), _no("e", 50)]},
		],
		"disponiveis": ["a", "b", "c", "d", "e"],
		"ciencia": 5,
	}
	hud.mostrar_tecnologia(defs)
	var fluxo = hud._fluxo_tec
	fluxo.definir_tecnologias(defs, catalogo)
	fluxo._ao_entrar("d")
	var cadeia: Dictionary = fluxo.cadeia_destacada()
	_ok(cadeia.size() == 4 and cadeia.has("a") and cadeia.has("b")
		and cadeia.has("c") and cadeia.has("d") and not cadeia.has("e"),
		"a cadeia de d tem a, b, c e d, sem e: %s" % str(cadeia.keys()))
	var destacadas := []
	for aresta in fluxo.arestas():
		if bool(aresta["destaque"]):
			destacadas.append("%s>%s" % [String(aresta["de"]), String(aresta["para"])])
	_ok(destacadas.size() == 4 and destacadas.has("a>b") and destacadas.has("a>c")
		and destacadas.has("b>d") and destacadas.has("c>d")
		and not destacadas.has("d>e"),
		"as quatro arestas da cadeia ficam acesas e a que sai de d não: %s" % str(destacadas))
	_ok(fluxo.sob_o_ponteiro() == "d",
		"o ponteiro em d fica registrado no grafo")
	fluxo._ao_sair("d")
	var apagadas := true
	for aresta in fluxo.arestas():
		if bool(aresta["destaque"]):
			apagadas = false
	_ok(fluxo.cadeia_destacada().is_empty() and apagadas,
		"sair de d apaga a cadeia e todas as arestas acesas")
	fluxo._ao_entrar("e")
	_ok(fluxo.cadeia_destacada().size() == 5,
		"a cadeia de e alcança os quatro pré-requisitos e o próprio e")
	# Repõe o catálogo real para as provas seguintes, que contam as arestas de verdade.
	_abrir_catalogo_real()


func _conferir_desenho_da_arvore() -> void:
	_abrir_catalogo_real()
	var fluxo = hud._fluxo_tec
	var arestas: Array = fluxo.arestas()
	_ok(arestas.size() == 81, "o catálogo real desenha as 81 arestas, contou %d"
		% arestas.size())
	var saidas_repetidas := _repeticoes_de_ponta(arestas, "de", "saida")
	_ok(saidas_repetidas.is_empty(),
		"duas arestas do mesmo pré-requisito saem em y distintos: %s"
			% str(saidas_repetidas.slice(0, 4)))
	var entradas_repetidas := _repeticoes_de_ponta(arestas, "para", "entrada")
	_ok(entradas_repetidas.is_empty(),
		"duas arestas que caem no mesmo nó entram em y distintos: %s"
			% str(entradas_repetidas.slice(0, 4)))
	var canais_de_saida := _canais_repetidos(arestas, "de")
	_ok(canais_de_saida.is_empty(),
		"duas saídas do mesmo pré-requisito não dividem o mesmo trilho: %s"
			% str(canais_de_saida.slice(0, 4)))
	var canais_de_entrada := _canais_repetidos(arestas, "para")
	_ok(canais_de_entrada.is_empty(),
		"duas entradas no mesmo nó não dividem o mesmo trilho: %s"
			% str(canais_de_entrada.slice(0, 4)))
	var colisoes := _colisoes_collineares(arestas)
	_ok(colisoes.is_empty(),
		"nenhuma linha corre por cima de outra no mesmo y ou x: %s"
			% str(colisoes.slice(0, 4)))


func _conferir_desenho_deterministico() -> void:
	# A mesma árvore, montada duas vezes, tem de dar os mesmos pontos: se a ordem de um
	# Dictionary decidisse canal ou faixa, a captura de tela mudaria sem o catálogo mudar.
	_abrir_catalogo_real()
	var primeira := _assinatura_do_desenho(hud._fluxo_tec.arestas())
	_abrir_catalogo_real()
	var segunda := _assinatura_do_desenho(hud._fluxo_tec.arestas())
	_ok(primeira == segunda, "as 81 arestas saem nos mesmos pontos em duas montagens")


func _repeticoes_de_ponta(arestas: Array, chave: String, campo: String) -> Array:
	var vistos := {}
	var repetidas := []
	for aresta in arestas:
		var marca := "%s|%.3f" % [String(aresta[chave]), float(aresta[campo])]
		if vistos.has(marca):
			repetidas.append(marca)
		vistos[marca] = true
	return repetidas


func _canais_repetidos(arestas: Array, chave: String) -> Array:
	# O trilho de saída (ou de entrada) é o x do primeiro trecho vertical. Arestas da mesma
	# ponta têm de usar x distintos, mesmo quando os y nem se encostam, senão o jogador vê
	# duas linhas nascendo do mesmo ponto do nó.
	var vistos := {}
	var repetidos := []
	for aresta in arestas:
		var pontos: PackedVector2Array = aresta["pontos"]
		if pontos.size() < 2:
			continue
		var primeiro := pontos[0]
		var segundo := pontos[1]
		if not is_equal_approx(primeiro.y, segundo.y):
			continue
		var marca := "%s|%.3f" % [String(aresta[chave]), float(segundo.x)]
		if vistos.has(marca):
			repetidos.append(marca)
		vistos[marca] = true
	return repetidos


func _segmentos_da_aresta(aresta: Dictionary) -> Array:
	var pontos: PackedVector2Array = aresta["pontos"]
	var segmentos := []
	for i in range(pontos.size() - 1):
		var a := pontos[i]
		var b := pontos[i + 1]
		if a.is_equal_approx(b):
			continue
		if is_equal_approx(a.y, b.y):
			segmentos.append({"tipo": "h", "y": a.y,
				"x0": minf(a.x, b.x), "x1": maxf(a.x, b.x)})
		elif is_equal_approx(a.x, b.x):
			segmentos.append({"tipo": "v", "x": a.x,
				"y0": minf(a.y, b.y), "y1": maxf(a.y, b.y)})
	return segmentos


func _colisoes_collineares(arestas: Array) -> Array:
	# Duas linhas se sobrepõem quando correm no mesmo y (ou x) e os intervalos se cruzam.
	# Encostar na ponta conta, porque o olho vê um traço contínuo no pixel compartilhado.
	var horizontais := []
	var verticais := []
	for indice in range(arestas.size()):
		for segmento in _segmentos_da_aresta(arestas[indice]):
			segmento["aresta"] = indice
			if String(segmento["tipo"]) == "h":
				horizontais.append(segmento)
			else:
				verticais.append(segmento)
	var colisoes := []
	for i in range(horizontais.size()):
		var a: Dictionary = horizontais[i]
		for j in range(i + 1, horizontais.size()):
			var b: Dictionary = horizontais[j]
			if int(a["aresta"]) == int(b["aresta"]):
				continue
			if is_equal_approx(float(a["y"]), float(b["y"])) \
				and not (float(a["x1"]) < float(b["x0"]) \
					or float(b["x1"]) < float(a["x0"])):
				colisoes.append("h y=%.1f" % float(a["y"]))
	for i in range(verticais.size()):
		var a: Dictionary = verticais[i]
		for j in range(i + 1, verticais.size()):
			var b: Dictionary = verticais[j]
			if int(a["aresta"]) == int(b["aresta"]):
				continue
			if is_equal_approx(float(a["x"]), float(b["x"])) \
				and not (float(a["y1"]) < float(b["y0"]) \
					or float(b["y1"]) < float(a["y0"])):
				colisoes.append("v x=%.1f" % float(a["x"]))
	return colisoes


func _assinatura_do_desenho(arestas: Array) -> String:
	var texto := ""
	for aresta in arestas:
		texto += "%s>%s:" % [String(aresta["de"]), String(aresta["para"])]
		for ponto in aresta["pontos"]:
			texto += "%.2f,%.2f;" % [float(ponto.x), float(ponto.y)]
	return texto


# ------------------------------------------------------------------ cancelar

func _conferir_cancelar() -> void:
	# O clique num nó bloqueado chega ao grafo, explica na tela e não vira pedido de pesquisa.
	_abrir_com_atual(
		{"id": "agricultura", "nome": "Agricultura", "acumulado": 0, "custo": 22, "turnos": 8},
		["agricultura"],
		[
			{"nome": "Antiguidade", "tecnologias": [
				_no_completo("agricultura", "Agricultura", 22, "em_pesquisa", "Em pesquisa"),
				_no_completo("escrita", "Escrita", 45, "bloqueada", "Falta Cerâmica"),
			]},
		], 3)
	_pedidos.clear()
	_escolhas.clear()
	hud._fluxo_tec._ao_apertar("escrita")
	_ok(_escolhas.has("escrita"),
		"o clique no nó bloqueado chega ao grafo e emite a escolha")
	_ok(_pedidos.is_empty(),
		"o clique no nó bloqueado não vira pedido de pesquisa")
	_ok(String(hud._lbl_tec_aviso.text).contains("não está disponível"),
		"o clique no nó bloqueado explica na tela: %s"
			% String(hud._lbl_tec_aviso.text))
	hud._fluxo_tec._ao_apertar("agricultura")
	_ok(_pedidos.has("agricultura"),
		"o clique no nó disponível vira pedido de pesquisa")
	# O botão do rodapé existe quando há pesquisa em andamento, fica à esquerda da dica e pede
	# o cancelamento pelo mesmo caminho de sinal da escolha.
	var cancelamentos: Array = []
	hud.pedido_cancelar_pesquisa.connect(func() -> void: cancelamentos.append(true))
	_abrir_com_atual(
		{"id": "agricultura", "nome": "Agricultura", "acumulado": 0, "custo": 22, "turnos": 8},
		["agricultura"],
		[
			{"nome": "Antiguidade", "tecnologias": [
				_no_completo("agricultura", "Agricultura", 22, "em_pesquisa", "Em pesquisa"),
				_no_completo("escrita", "Escrita", 45, "bloqueada", "Falta Cerâmica"),
			]},
		], 3)
	_ok(hud.cancelar_pesquisa_em_exibicao(),
		"com pesquisa em andamento o botão de cancelar aparece no cartão")
	var bbox: Rect2 = hud._btn_tec_cancelar.get_global_rect()
	var cartao: Rect2 = hud._cartao_tec.get_global_rect()
	_ok(bbox.position.x >= cartao.position.x and bbox.position.y >= cartao.position.y
		and bbox.end.x <= cartao.end.x and bbox.end.y <= cartao.end.y,
		"o botão de cancelar fica dentro do cartão: %s em %s" % [bbox, cartao])
	_ok(bbox.end.x <= 312.0,
		"o botão de cancelar termina antes da dica, que começa em 312: termina em %.1f"
			% bbox.end.x)
	_ok(bbox.intersects(hud._btn_tec_fechar.get_global_rect()) == false,
		"o botão de cancelar não encosta no fechar")
	cancelamentos.clear()
	hud._btn_tec_cancelar.pressed.emit()
	_ok(cancelamentos.size() == 1,
		"o clique no botão de cancelar emite o pedido de cancelar pesquisa")
	# Sem pesquisa, o botão desaparece: não há o que cancelar.
	_abrir(3, [_no("agricultura", 22)])
	_ok(not hud.cancelar_pesquisa_em_exibicao(),
		"sem pesquisa em andamento o botão de cancelar não aparece")
	# Na simulação, cancelar guarda o acumulado no nó e para de investir.
	var j = _jogo_novo()
	j.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	j.estado_pesquisa(0)["acumulado"] = 10
	var r: Dictionary = j.executar({"tipo": "cancelar_pesquisa", "jogador": 0})
	_ok(bool(r.get("ok", false)), "cancelar a pesquisa em andamento é aceito")
	_ok(j.pesquisa_atual(0) == "",
		"depois de cancelar o dono não tem pesquisa escolhida")
	_ok(int(j.estado_pesquisa(0).get("acumulado", -1)) == 0,
		"o acumulado da pesquisa atual volta a zero, porque não há pesquisa atual")
	_ok(j.progresso_pesquisa("agricultura") == 10,
		"os 10 acumulados ficam guardados no nó, veio %d"
			% j.progresso_pesquisa("agricultura"))
	# Cancelar sem pesquisa não é aceito e não mexe em nada.
	var sem_pesquisa: Dictionary = j.executar({"tipo": "cancelar_pesquisa", "jogador": 0})
	_ok(not bool(sem_pesquisa.get("ok", true)),
		"cancelar sem pesquisa em andamento é recusado")
	_ok(String(sem_pesquisa.get("motivo", "")) == "nenhuma pesquisa em andamento",
		"a recusa diz por quê: %s" % String(sem_pesquisa.get("motivo", "")))
	_ok(j.progresso_pesquisa("agricultura") == 10,
		"a recusa não perde a sobra que já estava guardada")
	# Escolher de novo o mesmo nó retoma de onde parou, em vez de começar do zero.
	j.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	_ok(j.pesquisa_atual(0) == "agricultura"
		and int(j.estado_pesquisa(0).get("acumulado", -1)) == 10,
		"escolher o nó cancelado retoma os 10 acumulados")
	_ok(j.progresso_pesquisa("agricultura") == 10,
		"enquanto o nó é a pesquisa atual a leitura devolve o próprio acumulado")
	# Trocar de pesquisa também guarda: a sobra da agricultura não some quando a mineração entra.
	j.executar({"tipo": "pesquisar", "tecnologia": "mineracao", "jogador": 0})
	_ok(j.pesquisa_atual(0) == "mineracao"
		and int(j.estado_pesquisa(0).get("acumulado", -1)) == 0,
		"trocar de pesquisa entra no nó novo sem sobra")
	_ok(j.progresso_pesquisa("agricultura") == 10,
		"a sobra da agricultura continua guardada depois da troca")
	j.estado_pesquisa(0)["acumulado"] = 5
	j.executar({"tipo": "cancelar_pesquisa", "jogador": 0})
	_ok(j.progresso_pesquisa("mineracao") == 5,
		"o segundo nó cancelado guarda os 5 dele")
	_ok(j.progresso_pesquisa("agricultura") == 10,
		"as sobras de nós diferentes convivem no mesmo mapa")
	# Turno sem pesquisa escolhida não acumula e não come a sobra guardada.
	var antes_do_turno: int = j.progresso_pesquisa("agricultura")
	j.avancar_turno()
	_ok(j.pesquisa_atual(0) == "",
		"o turno passa sem pesquisa escolhida depois do cancelamento")
	_ok(j.progresso_pesquisa("agricultura") == antes_do_turno,
		"o turno sem pesquisa não mexe na sobra guardada")
	# Voltar aos dois nós devolve a sobra de cada um.
	j.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	_ok(int(j.estado_pesquisa(0).get("acumulado", -1)) == 10,
		"a agricultura volta com os 10 que ela tinha")
	j.executar({"tipo": "pesquisar", "tecnologia": "mineracao", "jogador": 0})
	_ok(int(j.estado_pesquisa(0).get("acumulado", -1)) == 5,
		"a mineração volta com os 5 que ela tinha")
	# Tecnologia concluída não guarda sobra: o nó sai do mapa quando entra na lista.
	var k = _jogo_novo()
	k.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	var custo: int = k.custo_pesquisa("agricultura")
	k.estado_pesquisa(0)["acumulado"] = custo - 1
	k.executar({"tipo": "cancelar_pesquisa", "jogador": 0})
	_ok(k.progresso_pesquisa("agricultura") == custo - 1,
		"a sobra de um nó a um ponto de concluir fica guardada")
	k.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	k.avancar_turno()
	_ok(k.tecnologias_concluidas(0).has("agricultura"),
		"retomando a sobra a tecnologia conclui no turno")
	_ok(k.pesquisa_atual(0) == "" and k.progresso_pesquisa("agricultura") == 0,
		"tecnologia concluída não guarda sobra nenhuma")
	# O mapa sobrevive ao retrato que o save grava: é estado, e estado que não volta não existe.
	var m = _jogo_novo()
	m.executar({"tipo": "pesquisar", "tecnologia": "agricultura", "jogador": 0})
	m.estado_pesquisa(0)["acumulado"] = 7
	m.executar({"tipo": "cancelar_pesquisa", "jogador": 0})
	m.executar({"tipo": "pesquisar", "tecnologia": "mineracao", "jogador": 0})
	m.estado_pesquisa(0)["acumulado"] = 4
	var arquivo: Dictionary = m.retrato_para_arquivo()
	var salvo: Dictionary = arquivo.duplicate(true)
	var n = _jogo_novo()
	_ok(bool(n.carregar_retrato(salvo)), "o retrato com sobras guardadas carrega")
	_ok(n.progresso_pesquisa("agricultura") == 7,
		"a sobra de 7 volta do arquivo, veio %d" % n.progresso_pesquisa("agricultura"))
	_ok(n.pesquisa_atual(0) == "mineracao"
		and int(n.estado_pesquisa(0).get("acumulado", -1)) == 4,
		"a pesquisa atual e o acumulado dela voltam do arquivo")
	n.executar({"tipo": "cancelar_pesquisa", "jogador": 0})
	_ok(n.progresso_pesquisa("mineracao") == 4,
		"cancelar depois de carregar guarda a sobra do nó que estava em pesquisa")
	# O save subiu para 6 porque o mapa passa a ser gravado; arquivo de 5 para trás não tem o
	# campo e carrega com o mapa vazio, que é o que aqueles arquivos sabiam. A versão 7 manteve
	# o mapa, então a prova aceita 6 ou posterior em vez de fixar o número de hoje.
	_ok(SALVAR.versao() >= 6,
		"o save é da versão 6 ou posterior, a que grava a sobra por nó")
	var velho: Dictionary = m.retrato_para_arquivo()
	var pesquisa_velha: Dictionary = velho.get("pesquisa", {})
	var entrada: Dictionary = pesquisa_velha.get(0, {})
	if entrada.has("progresso"):
		entrada.erase("progresso")
	var antigo = _jogo_novo()
	_ok(bool(antigo.carregar_retrato(velho)),
		"retrato sem o mapa de sobras carrega, como um arquivo da versão 5")
	_ok(antigo.progresso_pesquisa("agricultura") == 0,
		"arquivo antigo volta com o mapa vazio e não inventa sobra")
