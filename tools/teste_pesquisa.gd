extends SceneTree
# Prova de que o nó da árvore de pesquisa escreve custo e tempo, não só custo. "Custo 22"
# não responde a pergunta que o jogador faz ao escolher entre dois nós: quanto tempo cada um
# leva no ritmo de ciência do império. A prova cobre o plural, o singular, o caso sem
# rendimento conhecido, o nó já concluído e a largura do rótulo no pior caso do catálogo.
# Roda sem tela: Godot --headless --path . --script tools/teste_pesquisa.gd --quit

const HUD := preload("res://scripts/hud.gd")
const T := preload("res://scripts/ui/tokens.gd")
const TEMA := preload("res://scripts/ui/tema.gd")

var provas := 0
var falhas := 0
var hud: CanvasLayer


func _initialize() -> void:
	# O HUD só monta de verdade dentro da árvore e depois do primeiro quadro.
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	hud = HUD.new()
	get_root().add_child(hud)
	hud.montar()
	_conferir_tempo_do_no()
	_conferir_sem_rendimento()
	_conferir_concluida()
	_conferir_largura_do_rotulo()
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas == 0:
		print("PESQUISA OK")
		quit(0)
	else:
		print("PESQUISA FALHOU")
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


## Tela de pesquisa com uma era só e a ciência por turno que o império faz.
func _abrir(ciencia: int, nos: Array) -> void:
	hud.mostrar_tecnologia({
		"atual": {"id": "", "nome": "", "acumulado": 0, "custo": 0, "turnos": 0},
		"eras": [{"nome": "Antiguidade", "tecnologias": nos}],
		"disponiveis": [],
		"ciencia": ciencia,
	})


## A tela real espalha as cinco eras na horizontal: é essa coluna que o nó tem de respeitar.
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


func _custo_de(tec_id: String) -> String:
	var textos: Dictionary = hud._fluxo_tec.custos()
	return String(textos.get(tec_id, ""))


func _largura_do_texto(texto: String) -> float:
	var fonte := TEMA.fonte_para(T.TEXTO_LEGENDA)
	return fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, T.TEXTO_LEGENDA).x


# ------------------------------------------------------------------ provas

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
