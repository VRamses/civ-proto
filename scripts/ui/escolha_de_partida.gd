## Tela de partida nova (T17): a nação do jogador, o líder dela e as adversárias.
##
## A tela é um Control de tela inteira com um cartão de papel centrado. O HUD a embute num
## CanvasLayer próprio e só repassa o estado; toda a medida e a navegação por teclado moram
## aqui para a cena não precisar conhecer botão nenhum.
##
## Não lê JSON: recebe a lista de nações de Jogo.povos_para_escolha(), que já traz cor,
## emblema, unidade exclusiva e os líderes de cada nação. Uma lista só, um contrato só.
extends Control

signal comecar(semente: int, largura: int, altura: int, povo: String, lider: String,
	oponentes: Array, opcoes: Dictionary)
signal voltar

const T := preload("res://scripts/ui/tokens.gd")
const Tema := preload("res://scripts/ui/tema.gd")
const SIM := preload("res://scripts/sim/jogo.gd")
const EMBLEMA := preload("res://scripts/ui/emblema.gd")
const RETRATO := preload("res://scripts/ui/retrato.gd")
# A tela lê do módulo de vitória o tamanho da corrida e a meta de tecnologias: escrever 4 e
# 14 aqui deixaria a nota das regras mentindo na primeira vez que a corrida mudasse.
const VITORIA := preload("res://scripts/sim/vitoria.gd")
# O seletor de dificuldade lê os níveis e os números do próprio módulo da IA: a tela não repete
# tabela, e o texto que explica o nível sai do que o rival vai fazer de verdade (ressalva 6).
const IA_RIVAL := preload("res://scripts/sim/ia_rival.gd")

# O cartão é fechado em 880 x 760 para caber na altura lógica mínima de 780 (escala.gd) sem
# encostar nas bordas. A altura acomoda as nove linhas de nação e o bloco de dificuldade
# embaixo delas, na mesma coluna; antes o bloco ficava no vão que só existia para sete linhas.
# As três colunas somam 812 e deixam 34 de margem interna de cada lado: 268 + 16 + 268 +
# 16 + 244 = 812, e 880 - 812 = 68.
const LARGURA_CARTAO := 880.0
const ALTURA_CARTAO := 760.0
const MARGEM := 34.0
const COLUNA_NAO := 268.0
const COLUNA_LIDER := 268.0
const COLUNA_ADVERSARIA := 244.0
const VAO := 16.0
const X_NAO := MARGEM
const X_LIDER := X_NAO + COLUNA_NAO + VAO
const X_ADVERSARIA := X_LIDER + COLUNA_LIDER + VAO
const Y_CABECALHO := 104.0
const Y_LINHAS := 132.0
const ALTURA_LINHA := 40.0
const PASSO_LINHA := 41.0
const ALTURA_CARTAO_LIDER := 124.0
const PASSO_CARTAO_LIDER := 134.0
# A nona linha de nação (Sortear + oito povos) termina em 500. O bloco de dificuldade começa
# 14 px abaixo, com 24 de rótulo (o mínimo que a fonte do tema pede é 23), 4 de vão, 32 de
# botões, 6 de vão e 50 de nota: termina em 630, com 16 px de folga até o divisor.
const Y_DIFICULDADE := 514.0
const ALTURA_ROTULO_DIFICULDADE := 24.0
const Y_BOTOES_DIFICULDADE := 542.0
const Y_NOTA_DIFICULDADE := 580.0
const ALTURA_NOTA_DIFICULDADE := 50.0
const Y_DIVISOR := 646.0
const Y_RODAPE := 668.0
const ALTURA_RODAPE := 44.0
const Y_DICA := 722.0
const LARGURA_MAPA := 176.0
const PASSO_MAPA := 184.0
const LARGURA_COMECAR := 146.0
const LARGURA_VOLTAR := 100.0
const X_VOLTAR := 590.0
const X_COMECAR := 700.0

# Ordem dos mapas: do menor para o maior, com o normal no meio. O normal é o padrão da tela.
const MAPAS := ["pequeno", "normal", "grande"]
# Seis é o teto de donos que a partida sabe montar (o jogador e cinco adversárias), então a
# coluna de jogadores tem seis slots, um por vaga.
const SLOTS := 6
const SEMENTE_MAX := 999999
const NOMES_DOS_EIXOS := {
	"comercio": "comércio",
	"militar": "militar",
	"ecologia": "ecologia",
	"expansao": "expansão",
	"ciencia": "ciência",
	"fe": "fé",
	"industria": "indústria",
	"cultura": "cultura",
}

var _cartao: Panel
var _campo: LineEdit
var _lbl_resumo: Label
var _lbl_conta_nacoes: Label
var _lbl_conta_lideres: Label
var _lbl_conta_adversarias: Label
var _lbl_lider_nota: Label
var _lbl_adversarias_nota: Label
var _btn_sorteio: Button
var _btn_comecar: Button
var _btn_voltar: Button
var _btn_construcao: Button
var _lbl_regras_nota: Label
var _grupo_nacoes: Control
var _grupo_lideres: Control
var _grupo_adversarias: Control
var _botoes_mapa: Array[Button] = []
var _botoes_nacao: Array[Button] = []
var _botoes_lider: Array[Button] = []
var _botoes_adversaria: Array[Button] = []
# O nível do rival desta partida. Vale só para esta partida: vai em `opcoes()` e não em
# configuração global, porque a mesma instalação joga nas três dificuldades.
var _dificuldade := IA_RIVAL.DIFICULDADE_PADRAO
var _botoes_dificuldade: Array[Button] = []
var _lbl_dificuldade: Label
var _lbl_dificuldade_nota: Label
var _lbl_dica: Label
var _divisor_rodape: Panel
# O cartão que mostra o líder sorteado enquanto nenhuma nação foi escolhida. Não é botão:
# fica fora de `_botoes_lider` porque não é uma escolha, e sim o retrato do que a semente
# vai entregar quando a partida começar.
var _cartao_previa: Panel

var _povos: Array = []
var _tamanho := "normal"
var _povo := ""
var _lider := ""
# Os seis slots de jogador: o zero é o seu e os outros cinco são as vagas de adversária cinco sao as vagas de adversaria. O
# valor e o id da nacao que ocupa o slot, e vazio quer dizer vaga fechada. A lista que a
# partida recebe sai daqui a cada mudanca, entao o que esta na tela e o que a partida monta.
var _slots: Array[String] = []
# Slot que a coluna de nações está preenchendo: sem isso o clique numa nação cairia sempre
# no jogador e não haveria como escolher a adversaria de cada vaga.
var _slot_ativo: int = 0
# Motivo curto de uma recusa de slot, mostrado na nota até a próxima escolha.
var _motivo_do_slot: String = ""
var _oponentes: Array[String] = []
var _semente := 0
# Regra da partida, não do jogo: nasce ligada, porque a corrida de obras é a vitória por
# ciência do jogo, e desligada volta à meta de tecnologias. O reset em `mostrar` garante que
# cada partida nova comece na regra de fábrica, e não na última escolha do jogador.
var _vitoria_construcao := true
# Trava do campo: enquanto a tela reescreve o texto, o text_changed não volta a chamar.
var _semeando := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_montar()
	visible = false


# O Esc fecha a tela mesmo com o cursor no campo da semente. Fica em _input, e não em
# _unhandled_input, porque o LineEdit consome o cancelamento antes de o sinal chegar.
func _input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento.is_action_pressed("ui_cancel"):
		voltar.emit()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ montagem

func _montar() -> void:
	_cartao = Panel.new()
	_cartao.name = "Cartao"
	_cartao.anchor_left = 0.5
	_cartao.anchor_top = 0.5
	_cartao.anchor_right = 0.5
	_cartao.anchor_bottom = 0.5
	_cartao.offset_left = -LARGURA_CARTAO * 0.5
	_cartao.offset_top = -ALTURA_CARTAO * 0.5
	_cartao.offset_right = LARGURA_CARTAO * 0.5
	_cartao.offset_bottom = ALTURA_CARTAO * 0.5
	_cartao.mouse_filter = Control.MOUSE_FILTER_STOP
	_cartao.add_theme_stylebox_override("panel", _estilo(T.CARTAO, T.BORDA, 1, T.RAIO_TELA))
	add_child(_cartao)

	var titulo := _rotulo("Partida nova", T.TEXTO_6, T.TEXTO)
	titulo.position = Vector2(MARGEM, 10.0)
	titulo.size = Vector2(520.0, 44.0)
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cartao.add_child(titulo)

	# O resumo é a linha de apoio: ele diz o mapa, a semente, a nação, o líder e as
	# adversárias em uma frase só, e muda a cada escolha. Uma linha só, sem quebra, para a
	# prova de largura continuar valendo.
	_lbl_resumo = _rotulo("", T.TEXTO_1, T.FRACO)
	# y 64, e não 60: o anel de foco do Sortear cresce 3 px abaixo do botão (y 28 a 60)
	# e encostava na primeira linha do resumo.
	_lbl_resumo.position = Vector2(MARGEM, 64.0)
	_lbl_resumo.size = Vector2(LARGURA_CARTAO - 2.0 * MARGEM, 22.0)
	_lbl_resumo.clip_text = true
	_lbl_resumo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cartao.add_child(_lbl_resumo)

	var rot_semente := _rotulo("SEMENTE", T.TEXTO_1, T.FRACO)
	rot_semente.position = Vector2(664.0, 8.0)
	rot_semente.size = Vector2(104.0, 18.0)
	_cartao.add_child(rot_semente)

	_campo = LineEdit.new()
	_campo.name = "Semente"
	_campo.position = Vector2(664.0, 28.0)
	_campo.size = Vector2(100.0, 32.0)
	_campo.max_length = 6
	_campo.placeholder_text = "0 a 999999"
	_campo.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_campo.add_theme_font_size_override("font_size", T.TEXTO_2)
	_campo.add_theme_color_override("font_color", T.TEXTO)
	_campo.add_theme_color_override("font_placeholder_color", T.TEXTO_SECUNDARIO)
	# O texto selecionado é tinta escura: o realce âmbar é claro no papel, e a cor padrão
	# do tema (clara) sumiria sobre ele.
	_campo.add_theme_color_override("font_selected_color", T.TEXTO)
	_campo.add_theme_color_override("caret_color", T.TEXTO)
	_campo.add_theme_color_override("selection_color", Color(T.AMBAR.r, T.AMBAR.g, T.AMBAR.b, 0.28))
	_campo.add_theme_stylebox_override("normal", _estilo(T.CARTAO_ALTO, T.BORDA, 1, T.RAIO_CONTROLE, 8))
	_campo.add_theme_stylebox_override("focus", _estilo(T.CARTAO_ALTO, T.TEXTO, 2, T.RAIO_CONTROLE, 7))
	_campo.add_theme_stylebox_override("read_only", _estilo(T.CARTAO_ALTO, T.BORDA, 1, T.RAIO_CONTROLE, 8))
	_campo.text_changed.connect(_mudar_semente)
	_campo.text_submitted.connect(_entregar_semente)
	_cartao.add_child(_campo)

	_btn_sorteio = _botao_de_acao("Sortear", false)
	_btn_sorteio.name = "Sortear"
	# 76 de largura, e não 72: com 24 de recheio sobravam 48 para um rótulo de 46, e
	# qualquer arredondamento de fonte encostava na borda. O campo termina em 764 e o
	# botão começa em 772: os 8 px deixam o anel de foco crescer sem encostar no campo.
	_btn_sorteio.position = Vector2(772.0, 28.0)
	_btn_sorteio.size = Vector2(76.0, 32.0)
	_btn_sorteio.add_theme_font_size_override("font_size", T.TEXTO_1)
	_btn_sorteio.pressed.connect(_sortear_semente)
	_cartao.add_child(_btn_sorteio)

	_cartao.add_child(_divisor(MARGEM, 92.0, LARGURA_CARTAO - 2.0 * MARGEM))

	_criar_cabecalho("SUA NAÇÃO", X_NAO, COLUNA_NAO, true)
	_criar_cabecalho("SEU LÍDER", X_LIDER, COLUNA_LIDER, false)
	_criar_cabecalho("JOGADORES", X_ADVERSARIA, COLUNA_ADVERSARIA, false)
	_lbl_conta_nacoes = _rotulo("", T.TEXTO_1, T.FRACO)
	_lbl_conta_nacoes.position = Vector2(X_NAO, Y_CABECALHO)
	_lbl_conta_nacoes.size = Vector2(COLUNA_NAO, 18.0)
	_lbl_conta_nacoes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cartao.add_child(_lbl_conta_nacoes)
	_lbl_conta_lideres = _rotulo("", T.TEXTO_1, T.FRACO)
	_lbl_conta_lideres.position = Vector2(X_LIDER, Y_CABECALHO)
	_lbl_conta_lideres.size = Vector2(COLUNA_LIDER, 18.0)
	_lbl_conta_lideres.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cartao.add_child(_lbl_conta_lideres)
	_lbl_conta_adversarias = _rotulo("", T.TEXTO_1, T.FRACO)
	_lbl_conta_adversarias.position = Vector2(X_ADVERSARIA, Y_CABECALHO)
	_lbl_conta_adversarias.size = Vector2(COLUNA_ADVERSARIA, 18.0)
	_lbl_conta_adversarias.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cartao.add_child(_lbl_conta_adversarias)

	_grupo_nacoes = _grupo()
	_grupo_lideres = _grupo()
	_grupo_adversarias = _grupo()

	_lbl_lider_nota = _rotulo("", T.TEXTO_1, T.FRACO)
	_lbl_lider_nota.position = Vector2(X_LIDER, 142.0)
	_lbl_lider_nota.size = Vector2(COLUNA_LIDER, 74.0)
	_lbl_lider_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_lider_nota.visible = false
	_cartao.add_child(_lbl_lider_nota)

	_lbl_adversarias_nota = _rotulo("", T.TEXTO_1, T.FRACO)
	# Duas linhas de 13 px medem 42 com a fonte do tema (21 cada) e não 32: com 34 px de
	# caixa a segunda linha era desenhada em cima do divisor do rodapé, cortada ao meio.
	# 466 + 42 = 508, abaixo da última linha de adversária (459) e acima do divisor em 646.
	_lbl_adversarias_nota.position = Vector2(X_ADVERSARIA, 466.0)
	_lbl_adversarias_nota.size = Vector2(COLUNA_ADVERSARIA, 42.0)
	_lbl_adversarias_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cartao.add_child(_lbl_adversarias_nota)

	# A regra da partida mora na coluna do líder, embaixo dos dois cartões: eles terminam em
	# 390, o divisor está em 646, e essa faixa é o vão livre da coluna; o bloco de dificuldade
	# ocupa a coluna da nação. Botão com marca `[x]`, como as linhas de nação e de adversária,
	# e não CheckButton, porque o tema do projeto desenha o botão comum e o controle do motor
	# traria o desenho padrão.
	_btn_construcao = _botao_base()
	_btn_construcao.name = "VitoriaConstrucao"
	_btn_construcao.position = Vector2(X_LIDER, 400.0)
	_btn_construcao.size = Vector2(COLUNA_LIDER, 36.0)
	_btn_construcao.add_theme_stylebox_override("focus", _anel(T.RAIO_CARTAO))
	var rotulo_regra := _rotulo("", T.TEXTO_2, T.TEXTO)
	rotulo_regra.name = "Rotulo"
	rotulo_regra.position = Vector2(10.0, 7.0)
	rotulo_regra.size = Vector2(COLUNA_LIDER - 20.0, 22.0)
	rotulo_regra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_btn_construcao.add_child(rotulo_regra)
	_btn_construcao.pressed.connect(_alternar_construcao)
	_cartao.add_child(_btn_construcao)

	# A nota diz o que a chave muda nas duas posições. Sem ela, "Vitória por obras" não conta
	# ao jogador que desligar volta a meta de tecnologias, e a tela esconderia uma regra.
	_lbl_regras_nota = _rotulo("", T.TEXTO_1, T.FRACO)
	_lbl_regras_nota.position = Vector2(X_LIDER, 442.0)
	_lbl_regras_nota.size = Vector2(COLUNA_LIDER, 62.0)
	_lbl_regras_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cartao.add_child(_lbl_regras_nota)

	# O seletor de dificuldade do rival (ressalva 6 do dono) mora na coluna da nação, abaixo da
	# nona linha (que termina em 500) e acima do divisor do rodapé (646). Três botões de 84 num
	# passo de 92 ocupam 268, que é a coluna inteira. A nota embaixo tem duas linhas e termina
	# em 630, com 16 px de folga até o divisor.
	# "Rival" é palavra da simulação, não da tela: o rótulo diz oponente, como o resto da
	# interface diz jogador.
	_lbl_dificuldade = _rotulo("DIFICULDADE DO OPONENTE", T.TEXTO_1, T.FRACO)
	_lbl_dificuldade.position = Vector2(X_NAO, Y_DIFICULDADE)
	_lbl_dificuldade.size = Vector2(COLUNA_NAO, ALTURA_ROTULO_DIFICULDADE)
	_lbl_dificuldade.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cartao.add_child(_lbl_dificuldade)

	for i in IA_RIVAL.DIFICULDADES.size():
		var nivel := String(IA_RIVAL.DIFICULDADES[i])
		var b := _botao_base()
		b.name = "Dificuldade" + nivel.capitalize()
		b.position = Vector2(X_NAO + float(i) * 92.0, Y_BOTOES_DIFICULDADE)
		b.size = Vector2(84.0, 32.0)
		b.set_meta("id", nivel)
		b.add_theme_stylebox_override("focus", _anel(T.RAIO_CARTAO))
		var nome := _rotulo(nivel.capitalize(), T.TEXTO_1, T.TEXTO)
		nome.name = "Rotulo"
		nome.position = Vector2(0.0, 6.0)
		nome.size = Vector2(84.0, 20.0)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(nome)
		b.pressed.connect(_escolher_dificuldade.bind(nivel))
		_cartao.add_child(b)
		_botoes_dificuldade.append(b)

	_lbl_dificuldade_nota = _rotulo("", T.TEXTO_1, T.FRACO)
	_lbl_dificuldade_nota.position = Vector2(X_NAO, Y_NOTA_DIFICULDADE)
	_lbl_dificuldade_nota.size = Vector2(COLUNA_NAO, ALTURA_NOTA_DIFICULDADE)
	_lbl_dificuldade_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cartao.add_child(_lbl_dificuldade_nota)
	_atualizar_dificuldade()

	_divisor_rodape = _divisor(MARGEM, Y_DIVISOR, LARGURA_CARTAO - 2.0 * MARGEM)
	_cartao.add_child(_divisor_rodape)

	for i in MAPAS.size():
		var mapa := _botao_base()
		mapa.name = "Mapa" + String(MAPAS[i]).capitalize()
		mapa.position = Vector2(MARGEM + float(i) * PASSO_MAPA, Y_RODAPE)
		mapa.size = Vector2(LARGURA_MAPA, ALTURA_RODAPE)
		mapa.set_meta("id", String(MAPAS[i]))
		mapa.add_theme_stylebox_override("focus", _anel(T.RAIO_CARTAO))
		var nome := _rotulo("", T.TEXTO_2, T.TEXTO)
		nome.name = "Rotulo"
		nome.position = Vector2(10.0, 4.0)
		nome.size = Vector2(LARGURA_MAPA - 20.0, 20.0)
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mapa.add_child(nome)
		var jogadores := _rotulo("", T.TEXTO_1, T.FRACO)
		jogadores.name = "Jogadores"
		jogadores.position = Vector2(10.0, 24.0)
		jogadores.size = Vector2(LARGURA_MAPA - 20.0, 16.0)
		mapa.add_child(jogadores)
		mapa.pressed.connect(_escolher_mapa.bind(String(MAPAS[i])))
		_cartao.add_child(mapa)
		_botoes_mapa.append(mapa)

	_btn_voltar = _botao_de_acao("Voltar", false)
	_btn_voltar.position = Vector2(X_VOLTAR, Y_RODAPE)
	_btn_voltar.size = Vector2(LARGURA_VOLTAR, ALTURA_RODAPE)
	_btn_voltar.pressed.connect(func() -> void: voltar.emit())
	_cartao.add_child(_btn_voltar)

	_btn_comecar = _botao_de_acao("Começar", true)
	_btn_comecar.position = Vector2(X_COMECAR, Y_RODAPE)
	_btn_comecar.size = Vector2(LARGURA_COMECAR, ALTURA_RODAPE)
	_btn_comecar.pressed.connect(_comecar)
	_cartao.add_child(_btn_comecar)

	_lbl_dica = _rotulo("Setas escolhem · Tab anda · Enter confirma · Esc volta", T.TEXTO_1, T.FRACO)
	_lbl_dica.position = Vector2(MARGEM, Y_DICA)
	_lbl_dica.size = Vector2(LARGURA_CARTAO - 2.0 * MARGEM, 18.0)
	_lbl_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cartao.add_child(_lbl_dica)

	Tema.aplicar(self)


func _criar_cabecalho(texto: String, x: float, largura: float, primeira: bool) -> void:
	var rotulo := _rotulo(texto, T.TEXTO_1, T.TEXTO_SECUNDARIO)
	rotulo.position = Vector2(x, Y_CABECALHO)
	rotulo.size = Vector2(largura, 18.0)
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# A primeira coluna é a que o jogador escolhe; as outras duas dependem dela. O peso
	# maior em "SUA NAÇÃO" não muda a cor, só a espessura que o tema já dá ao corpo.
	if primeira:
		rotulo.add_theme_color_override("font_color", T.TEXTO_SECUNDARIO)
	_cartao.add_child(rotulo)


func _grupo() -> Control:
	var g := Control.new()
	g.position = Vector2.ZERO
	g.size = Vector2(LARGURA_CARTAO, ALTURA_CARTAO)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.add_child(g)
	return g


# ------------------------------------------------------------------ conteúdo

func mostrar(povos: Array, semente: int) -> void:
	_povos.clear()
	for bruto in povos:
		if bruto is Dictionary and String(bruto.get("id", "")) != "":
			_povos.append(bruto)
	_tamanho = "normal"
	_povo = ""
	_lider = ""
	_limpar_slots()
	_slot_ativo = 0
	_motivo_do_slot = ""
	_semente = clampi(semente, 0, SEMENTE_MAX)
	_vitoria_construcao = true
	_semear_slots()
	_sincronizar()
	_semeando = true
	_campo.text = str(_semente)
	_semeando = false
	_reconstruir()
	visible = true
	focar_inicio()


func esconder() -> void:
	visible = false
	var dono := get_viewport().gui_get_focus_owner()
	if dono != null and is_ancestor_of(dono):
		dono.release_focus()


func em_exibicao() -> bool:
	return visible


func focar_inicio() -> void:
	if _botoes_mapa.size() >= 2:
		_botoes_mapa[1].grab_focus()
	elif _campo != null:
		_campo.grab_focus()


func _reconstruir() -> void:
	_construir_nacoes()
	_construir_lideres()
	_construir_adversarias()
	_atualizar_nacoes()
	_atualizar_lideres()
	_atualizar_adversarias()
	_atualizar_mapa()
	_atualizar_resumo()
	_atualizar_construcao()
	_ligar_focos()


func _construir_nacoes() -> void:
	_limpar(_grupo_nacoes)
	_botoes_nacao.clear()
	var opcoes: Array = [{
		"id": "",
		"nome": "Sortear pela semente",
		"cor": "",
		"emblema": "",
		"exclusiva": "",
		"sorteio": true,
	}]
	opcoes.append_array(_povos)
	for i in opcoes.size():
		var povo: Dictionary = opcoes[i]
		var id := String(povo.get("id", ""))
		var b := _botao_base()
		b.name = "Nacao%d" % i
		b.position = Vector2(X_NAO, Y_LINHAS + float(i) * PASSO_LINHA)
		b.size = Vector2(COLUNA_NAO, ALTURA_LINHA)
		b.set_meta("id", id)
		b.set_meta("nome", String(povo.get("nome", "")))
		b.set_meta("rotulo", "[ ] " + String(povo.get("nome", "")))
		b.add_theme_stylebox_override("focus", _anel(T.RAIO_CARTAO))
		if id == "":
			var marca := _rotulo("?", T.TEXTO_3, T.FRACO)
			marca.position = Vector2(10.0, 8.0)
			marca.size = Vector2(24.0, 24.0)
			marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			marca.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b.add_child(marca)
		else:
			var emblema := _controle_de_emblema(24.0, _cor_do_texto(povo.get("cor", "")),
				String(povo.get("emblema", "")))
			emblema.position = Vector2(10.0, 8.0)
			b.add_child(emblema)
		var nome := _rotulo("", T.TEXTO_3, T.TEXTO)
		nome.name = "Rotulo"
		nome.position = Vector2(42.0, 1.0)
		nome.size = Vector2(216.0, 21.0)
		nome.clip_text = true
		nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_child(nome)
		var unidade := _rotulo("", T.TEXTO_1, T.FRACO)
		unidade.name = "Unidade"
		unidade.position = Vector2(42.0, 22.0)
		unidade.size = Vector2(216.0, 16.0)
		unidade.clip_text = true
		unidade.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_child(unidade)
		b.pressed.connect(_escolher_povo.bind(id))
		_grupo_nacoes.add_child(b)
		_botoes_nacao.append(b)


func _construir_lideres() -> void:
	_limpar(_grupo_lideres)
	_botoes_lider.clear()
	_cartao_previa = null
	_lbl_lider_nota.visible = false
	if _povo == "":
		_construir_previa()
		return
	var lideres := _lideres_do_povo(_povo)
	if lideres.is_empty():
		# Sem cartão nenhum a nota sobe para o lugar do primeiro cartão, onde o olho a
		# encontra sem procurar embaixo do vazio.
		_nota_do_lider("Esta nação não tem líder no catálogo.", 142.0, 74.0)
		return
	for i in lideres.size():
		var lider: Dictionary = lideres[i]
		var b := _botao_base()
		b.name = "Lider%d" % i
		b.position = Vector2(X_LIDER, Y_LINHAS + float(i) * PASSO_CARTAO_LIDER)
		b.size = Vector2(COLUNA_LIDER, ALTURA_CARTAO_LIDER)
		b.set_meta("id", String(lider.get("id", "")))
		b.set_meta("rotulo", _titulo_do_lider(lider))
		b.add_theme_stylebox_override("focus", _anel(T.RAIO_CARTAO))
		var retrato := Control.new()
		retrato.position = Vector2(10.0, 29.0)
		retrato.size = Vector2(62.0, 62.0)
		retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
		retrato.draw.connect(_desenhar_retrato.bind(retrato, lider))
		b.add_child(retrato)
		# O nome cabe em duas linhas, e a altura do rótulo é medida para as duas: em 106 px de
		# cartão a segunda linha não entrava e o nome saía cortado no meio da palavra (Gamal
		# Abdel Nasser aparecia como "Gamal Abdel"). Cada linha da fonte do tema mede 27 px no
		# nome e 21 px no título, então 56 e 42 px de rótulo cabem as duas linhas com folga. O
		# título embaixo mostra só o epíteto, sem
		# repetir o nome que já está na linha de cima.
		var nome := _rotulo("", T.TEXTO_3, T.TEXTO)
		nome.name = "Nome"
		nome.position = Vector2(80.0, 2.0)
		nome.size = Vector2(180.0, 56.0)
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.max_lines_visible = 2
		nome.clip_text = true
		b.add_child(nome)
		var titulo := _rotulo("", T.TEXTO_1, T.FRACO)
		titulo.name = "Titulo"
		titulo.position = Vector2(80.0, 58.0)
		titulo.size = Vector2(180.0, 42.0)
		titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		titulo.max_lines_visible = 2
		titulo.clip_text = true
		b.add_child(titulo)
		var eixo := _rotulo("", T.TEXTO_1, T.AMBAR)
		eixo.name = "Eixo"
		eixo.position = Vector2(80.0, 102.0)
		eixo.size = Vector2(180.0, 16.0)
		b.add_child(eixo)
		b.pressed.connect(_escolher_lider.bind(String(lider.get("id", ""))))
		_grupo_lideres.add_child(b)
		_botoes_lider.append(b)


# O cartão do líder que a semente sorteia, no lugar em que o cartão de líder fica quando uma
# nação está escolhida. Antes dele a coluna ficava com uma nota e nenhum retrato, e o jogador
# só conhecia o líder depois de começar a partida, com a semente decidindo um rosto que ele
# nunca tinha visto. Painel e não botão: este cartão mostra o sorteio, não é uma escolha, e por
# isso fica fora do Tab e fora de `_botoes_lider`.
func _construir_previa() -> void:
	var previa := previa_do_sorteio()
	if previa.is_empty():
		_nota_do_lider("O catálogo está sem nações para sortear.", 142.0, 74.0)
		return
	_cartao_previa = Panel.new()
	_cartao_previa.name = "PreviaDoSorteio"
	_cartao_previa.position = Vector2(X_LIDER, Y_LINHAS)
	_cartao_previa.size = Vector2(COLUNA_LIDER, ALTURA_CARTAO_LIDER)
	# PASS e não STOP: o cartão não responde a clique, mas o ponteiro continua lendo a dica
	# que diz de onde vem aquele rosto.
	_cartao_previa.mouse_filter = Control.MOUSE_FILTER_PASS
	_cartao_previa.add_theme_stylebox_override("panel",
		_estilo(T.CARTAO, T.BORDA, 1, T.RAIO_CARTAO))
	_cartao_previa.tooltip_text = "Líder que a semente sorteia. Para jogar com a nação dele, clique nela na coluna Sua nação."
	var retrato := Control.new()
	retrato.position = Vector2(10.0, 29.0)
	retrato.size = Vector2(62.0, 62.0)
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	retrato.draw.connect(_desenhar_retrato_da_previa.bind(retrato))
	_cartao_previa.add_child(retrato)
	var nome := _rotulo(String(previa["nome_do_lider"]), T.TEXTO_3, T.TEXTO)
	nome.name = "Nome"
	nome.position = Vector2(80.0, 2.0)
	nome.size = Vector2(180.0, 56.0)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.max_lines_visible = 2
	nome.clip_text = true
	_cartao_previa.add_child(nome)
	var titulo := _rotulo(String(previa["titulo"]), T.TEXTO_1, T.FRACO)
	titulo.name = "Titulo"
	titulo.position = Vector2(80.0, 58.0)
	titulo.size = Vector2(180.0, 42.0)
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titulo.max_lines_visible = 2
	titulo.clip_text = true
	_cartao_previa.add_child(titulo)
	var eixo := _rotulo(String(previa["eixo"]), T.TEXTO_1, T.AMBAR)
	eixo.name = "Eixo"
	eixo.position = Vector2(80.0, 102.0)
	eixo.size = Vector2(180.0, 16.0)
	_cartao_previa.add_child(eixo)
	_grupo_lideres.add_child(_cartao_previa)
	# A nota desce para baixo do cartão do sorteio, e não fica na altura do cabeçalho: com o
	# cartão em 132 a 256, uma nota em 142 seria desenhada por cima do retrato.
	_nota_do_lider("Sem nação escolhida, a semente sorteia o líder. O cartão mostra quem sai.",
		266.0, 62.0)


func _nota_do_lider(texto: String, y: float, altura: float) -> void:
	_lbl_lider_nota.text = texto
	_lbl_lider_nota.position = Vector2(X_LIDER, y)
	_lbl_lider_nota.size = Vector2(COLUNA_LIDER, altura)
	_lbl_lider_nota.visible = true


func _construir_adversarias() -> void:
	_limpar(_grupo_adversarias)
	_botoes_adversaria.clear()
	for i in SLOTS:
		var b := _botao_base()
		b.name = "Slot%d" % (i + 1)
		b.position = Vector2(X_ADVERSARIA, Y_LINHAS + float(i) * PASSO_LINHA)
		b.size = Vector2(COLUNA_ADVERSARIA, ALTURA_LINHA)
		b.set_meta("slot", i)
		b.add_theme_stylebox_override("focus", _anel(T.RAIO_CARTAO))
		# O número é o slot de jogador, como a coluna de jogadores do Civ V: o 1 é você e
		# os outros são as vagas de adversária, cada uma escolhida por si.
		var numero := _rotulo(str(i + 1), T.TEXTO_2, T.FRACO)
		numero.name = "Numero"
		numero.position = Vector2(8.0, 8.0)
		numero.size = Vector2(18.0, 24.0)
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(numero)
		var nome := _rotulo("", T.TEXTO_3, T.TEXTO)
		nome.name = "Rotulo"
		nome.position = Vector2(30.0, 2.0)
		# 136 em vez de 148: o estado da vaga ganhou 8 px porque "FECHADO" mede 61 px na
		# fonte de 13 e saía cortado na captura de 10/12/2026.
		nome.size = Vector2(136.0, 36.0)
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nome.clip_text = true
		nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.add_child(nome)
		var estado := _rotulo("", T.TEXTO_1, T.FRACO)
		estado.name = "Estado"
		estado.position = Vector2(COLUNA_ADVERSARIA - 72.0, 2.0)
		estado.size = Vector2(62.0, 36.0)
		estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		estado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(estado)
		b.pressed.connect(_clicar_slot.bind(i))
		_grupo_adversarias.add_child(b)
		_botoes_adversaria.append(b)


func _atualizar_nacoes() -> void:
	var atual := _povo_do_slot(_slot_ativo)
	for b in _botoes_nacao:
		var id := String(b.get_meta("id", ""))
		var marcado := id == atual
		# Numa vaga de adversária a nação do jogador e as nações já sentadas em outra vaga
		# não entram: duas vagas com o mesmo povo fariam a partida recusar o pedido.
		var bloqueada := false
		if _slot_ativo > 0:
			if id != "" and id == _povo:
				bloqueada = true
			elif id != "" and _slot_da_nacao(id) > 0 and _slot_da_nacao(id) != _slot_ativo:
				bloqueada = true
		b.disabled = bloqueada
		var nome := b.get_node_or_null("Rotulo") as Label
		var unidade := b.get_node_or_null("Unidade") as Label
		if nome != null:
			nome.text = _marca(marcado) + String(b.get_meta("nome", ""))
			nome.add_theme_color_override("font_color",
				T.FRACO if bloqueada else (T.AMBAR if marcado else T.TEXTO))
		if unidade != null:
			if id == "":
				unidade.text = ""
			else:
				unidade.text = _texto_da_unidade(_povo_por_id(id))
			unidade.add_theme_color_override("font_color", T.FRACO)
		b.set_meta("rotulo", _marca(marcado) + String(b.get_meta("nome", "")))
		_pintar_linha(b, marcado, not bloqueada)


func _atualizar_lideres() -> void:
	for b in _botoes_lider:
		var id := String(b.get_meta("id", ""))
		var marcado := id == _lider
		var nome := b.get_node_or_null("Nome") as Label
		var titulo := b.get_node_or_null("Titulo") as Label
		var eixo := b.get_node_or_null("Eixo") as Label
		var lider := _lider_por_id(id)
		if nome != null:
			nome.text = _marca(marcado) + _nome_curto(lider)
			nome.add_theme_color_override("font_color", T.AMBAR if marcado else T.TEXTO)
		if titulo != null:
			titulo.text = _epiteto_do_lider(lider)
		if eixo != null:
			eixo.text = _eixo_do_lider(lider)
		b.set_meta("rotulo", _marca(marcado) + _titulo_do_lider(lider))
		_pintar_cartao(b, marcado)


func _atualizar_adversarias() -> void:
	var teto := _max_oponentes()
	for b in _botoes_adversaria:
		var i := int(b.get_meta("slot", 0))
		var id := String(_slots[i]) if i < _slots.size() else ""
		var propria := i == 0
		var acima := i > teto
		var vazia := id == "" and not propria
		b.disabled = acima
		var texto := ""
		var etiqueta := ""
		if propria:
			texto = _nome_do_povo(_povo) if _povo != "" else "Sortear pela semente"
			etiqueta = "VOCÊ"
		elif acima:
			texto = "Fechado pelo mapa"
			etiqueta = "FECHADO"
		elif vazia:
			# Vaga livre não é vaga fechada: "LIVRE" diz o que ela é, e cabe nos 62 px.
			texto = "Vaga livre"
			etiqueta = "LIVRE"
		else:
			texto = _nome_do_povo(id)
			etiqueta = "IA"
		var numero := b.get_node_or_null("Numero") as Label
		var nome := b.get_node_or_null("Rotulo") as Label
		var estado := b.get_node_or_null("Estado") as Label
		if nome != null:
			nome.text = texto
			nome.add_theme_color_override("font_color",
				T.FRACO if (acima or vazia) else (T.AMBAR if i == _slot_ativo else T.TEXTO))
		if numero != null:
			numero.add_theme_color_override("font_color",
				T.FRACO if (acima or vazia) else _cor_do_povo(id))
		if estado != null:
			estado.text = etiqueta
			estado.add_theme_color_override("font_color",
				T.FRACO if (acima or vazia) else (T.AMBAR if propria else T.TEXTO_SECUNDARIO))
		b.set_meta("rotulo", "%d %s %s" % [i + 1, texto, etiqueta])
		_pintar_linha(b, i == _slot_ativo, not acima)
	# A nota diz as duas coisas que o dono pediu de uma vez: quantas vagas o mapa tem e que
	# sem nenhuma adversária a partida não começa. O motivo de uma recusa vem na frente para
	# o jogador ver o que acabou de acontecer, e não uma frase genérica de capacidade.
	if _motivo_do_slot != "":
		_lbl_adversarias_nota.text = _motivo_do_slot
	elif _oponentes.is_empty():
		_lbl_adversarias_nota.text = "Nenhuma vaga com adversária: escolha ao menos uma para começar."
	else:
		_lbl_adversarias_nota.text = "%d adversária%s em %d vaga%s do mapa %s." % [
			_oponentes.size(), "" if _oponentes.size() == 1 else "s",
			teto, "" if teto == 1 else "s", _tamanho]
	_btn_comecar.disabled = _oponentes.is_empty()
	if _oponentes.is_empty():
		_btn_comecar.tooltip_text = "Escolha ao menos uma adversária para começar."
	else:
		_btn_comecar.tooltip_text = ""
	_atualizar_cabecalhos()


func _atualizar_cabecalhos() -> void:
	_lbl_conta_nacoes.text = "%d opções" % (_povos.size() + 1)
	_lbl_conta_lideres.text = "sorteio" if _povo == "" else "%d" % _botoes_lider.size()
	# A conta do cabeçalho é a que interessa na partida nova: quantas vagas estão ocupadas
	# de quantas o mapa suporta, no formato "3 de 5".
	_lbl_conta_adversarias.text = "%d de %d" % [_oponentes.size(), _max_oponentes()]


func _atualizar_mapa() -> void:
	for b in _botoes_mapa:
		var id := String(b.get_meta("id", ""))
		var marcado := id == _tamanho
		var nome := b.get_node_or_null("Rotulo") as Label
		var jogadores := b.get_node_or_null("Jogadores") as Label
		var medida := _medida(id)
		if nome != null:
			nome.text = "%s%s %dx%d" % [_marca(marcado), String(id).capitalize(),
				medida.x, medida.y]
			nome.add_theme_color_override("font_color", T.AMBAR if marcado else T.TEXTO)
		if jogadores != null:
			jogadores.text = "%d jogadores" % _jogadores_do_mapa(id)
			jogadores.add_theme_color_override("font_color", T.FRACO)
		b.set_meta("rotulo", "%s%s %dx%d" % [_marca(marcado), String(id).capitalize(),
			medida.x, medida.y])
		_pintar_mapa(b, marcado)


func _atualizar_resumo() -> void:
	_lbl_resumo.text = resumo()
	_atualizar_cabecalhos()


func _atualizar_construcao() -> void:
	var rotulo := _btn_construcao.get_node_or_null("Rotulo") as Label
	var texto := _marca(_vitoria_construcao) + "Vitória por obras"
	if rotulo != null:
		rotulo.text = texto
		rotulo.add_theme_color_override("font_color", T.AMBAR if _vitoria_construcao else T.TEXTO)
	# O texto de foco é o que a prova de teclado lê, e ele carrega a marca: o botão não tem
	# `text` próprio, então sem esta linha o foco anunciaria um botão sem nome.
	_btn_construcao.set_meta("rotulo", texto)
	_btn_construcao.set_meta("marcado", _vitoria_construcao)
	if _lbl_regras_nota == null:
		return
	# As duas metades da nota saem do módulo de vitória: a corrida padrão e a meta de
	# tecnologias, para a tela não fixar número que a partida pode mudar.
	if _vitoria_construcao:
		_lbl_regras_nota.text = "Ciência se ganha erguendo as %d obras da corrida, como no Civ V: a pesquisa abre cada uma e a produção a ergue." % VITORIA.OBRAS_DA_CORRIDA.size()
	else:
		_lbl_regras_nota.text = "Ciência se ganha completando %d tecnologias da árvore." % VITORIA.META_DE_CIENCIA


# ------------------------------------------------------------------ escolhas

func _escolher_povo(id: String) -> void:
	_motivo_do_slot = ""
	if _slot_ativo == 0:
		_definir_povo_do_jogador(id)
	else:
		_definir_povo_do_slot(_slot_ativo, id)
	_sincronizar()
	_construir_lideres()
	_atualizar_nacoes()
	_atualizar_lideres()
	_atualizar_adversarias()
	_atualizar_resumo()
	_ligar_focos()


# A nação do jogador manda na coluna dos líderes, então escolher para o próprio slot é o
# caminho de sempre. A vaga que estivesse com essa nação fica livre: o povo não se repete.
func _definir_povo_do_jogador(id: String) -> void:
	_povo = id
	if id == "":
		_lider = ""
		return
	var vaga := -1
	for i in range(1, _slots.size()):
		if _slots[i] == id:
			_slots[i] = ""
			vaga = i
	# A vaga que a sua nação deixou não fica aberta: entra nela a primeira nação que ficou de
	# fora, para escolher o seu povo não custar uma adversária que já estava sentada. Só essa
	# vaga é recomposta, porque as outras abertas podem ser escolha do jogador.
	if vaga > 0:
		_preencher_a_vaga(vaga)
	var lideres := _lideres_do_povo(id)
	_lider = String(lideres[0].get("id", "")) if not lideres.is_empty() else ""


# Recompõe uma vaga aberta com a primeira nação que ficou de fora, para a coluna não perder
# uma adversária quando duas nações trocam de lugar. A sua nação e as já sentadas não entram.
func _preencher_a_vaga(indice: int) -> void:
	if indice <= 0 or indice >= _slots.size() or indice > _max_oponentes():
		return
	if _slots[indice] != "":
		return
	for entrada in _povos:
		var id := String((entrada as Dictionary).get("id", ""))
		if id == "" or id == _povo or _slot_da_nacao(id) != -1:
			continue
		_slots[indice] = id
		return


# A vaga de adversária aceita uma nação livre, e a linha de sorteio apertada com a vaga
# ativa a fecha: é o gesto de tirar a adversária sem um botão de apagar na coluna.
func _definir_povo_do_slot(indice: int, id: String) -> void:
	if indice <= 0 or indice >= _slots.size() or indice > _max_oponentes():
		return
	if id == "":
		_slots[indice] = ""
		return
	if id == _povo:
		_motivo_do_slot = "Sua nação é a do slot 1: escolha outra para a vaga %d." % (indice + 1)
		return
	if _slots[indice] == id:
		_slots[indice] = ""
		return
	_slots[indice] = id
	_slots[0] = _povo


func _escolher_lider(id: String) -> void:
	_lider = id
	_atualizar_lideres()
	_atualizar_resumo()


func _escolher_mapa(id: String) -> void:
	_tamanho = id
	var teto := _max_oponentes()
	# Mapa menor que as vagas ocupadas: as vagas do fim fecham, para a tela nunca pedir mais
	# adversárias do que o mapa sabe montar.
	for i in _slots.size():
		if i > teto:
			_slots[i] = ""
	_motivo_do_slot = ""
	if _slot_ativo > teto:
		_slot_ativo = 0
	_sincronizar()
	_atualizar_mapa()
	_atualizar_nacoes()
	_atualizar_adversarias()
	_atualizar_resumo()
	_ligar_focos()


func _clicar_slot(indice: int) -> void:
	if indice < 0 or indice >= _slots.size() or indice > _max_oponentes():
		return
	_slot_ativo = indice
	_motivo_do_slot = ""
	_atualizar_nacoes()
	_atualizar_adversarias()
	_atualizar_resumo()

func _alternar_construcao() -> void:
	_vitoria_construcao = not _vitoria_construcao
	_atualizar_construcao()


func _mudar_semente(texto: String) -> void:
	if _semeando:
		return
	# O campo é numérico: letra digitada não pode virar semente zero em silêncio, com o
	# texto inválido continuando na tela. Só reescreve quando há lixo, para o cursor não
	# pular no meio de uma edição válida.
	var limpo := ""
	for i in texto.length():
		var c := texto[i]
		if c >= "0" and c <= "9":
			limpo += c
	if limpo != texto:
		_semeando = true
		_campo.text = limpo
		_campo.caret_column = limpo.length()
		_semeando = false
	_semente = clampi(int(limpo), 0, SEMENTE_MAX)
	_atualizar_previa()
	_atualizar_resumo()


func _entregar_semente(texto: String) -> void:
	_semente = clampi(int(texto), 0, SEMENTE_MAX)
	_semeando = true
	_campo.text = str(_semente)
	_semeando = false
	_atualizar_previa()
	_atualizar_resumo()
	_btn_comecar.grab_focus()


func _sortear_semente() -> void:
	_semente = randi() % (SEMENTE_MAX + 1)
	_semeando = true
	_campo.text = str(_semente)
	_semeando = false
	_atualizar_previa()
	_atualizar_resumo()


# A semente decide o líder sorteado, então o cartão da prévia é refeito a cada troca de número.
# Sem isso a tela continuaria mostrando o líder do número anterior ao que está no campo.
func _atualizar_previa() -> void:
	if _povo == "":
		_construir_lideres()


func _comecar() -> void:
	_sincronizar()
	if _oponentes.is_empty():
		# A partida nunca começa sem adversária: a simulação recusa a lista vazia, e a tela
		# recusa antes de chegar lá para o jogador ver o motivo na própria coluna.
		_motivo_do_slot = "Escolha ao menos uma adversária antes de começar."
		_atualizar_adversarias()
		return
	var medida := _medida(_tamanho)
	comecar.emit(_semente, medida.x, medida.y, _povo, _lider, Array(_oponentes), opcoes())


# ------------------------------------------------------------------ focos

# Primeira linha de adversária que aceita foco a partir de um índice, dando a volta na
# coluna. Devolve nulo quando não há nenhuma, para quem chama manter o próprio controle.
func _adversaria_livre(a_partir: int) -> Control:
	var n := _botoes_adversaria.size()
	if n == 0:
		return null
	for passo in n:
		var i := (a_partir + passo + n) % n
		var b := _botoes_adversaria[i]
		if not b.disabled:
			return b
	return null


func _ligar_focos() -> void:
	var ordem: Array[Control] = []
	ordem.append(_campo)
	ordem.append(_btn_sorteio)
	for b in _botoes_dificuldade:
		ordem.append(b)
	for b in _botoes_mapa:
		ordem.append(b)
	for b in _botoes_nacao:
		ordem.append(b)
	for b in _botoes_lider:
		ordem.append(b)
	if _btn_construcao != null:
		ordem.append(_btn_construcao)
	for b in _botoes_adversaria:
		# A nação do jogador, e as linhas que o teto do mapa bloqueia, ficam fora do Tab:
		# entrar nelas só daria um cartão que não responde ao Enter.
		if not b.disabled:
			ordem.append(b)
	ordem.append(_btn_voltar)
	ordem.append(_btn_comecar)
	for i in ordem.size():
		var atual := ordem[i]
		var proximo := ordem[(i + 1) % ordem.size()]
		var anterior := ordem[(i - 1 + ordem.size()) % ordem.size()]
		atual.focus_next = atual.get_path_to(proximo)
		atual.focus_previous = atual.get_path_to(anterior)

	for i in _botoes_mapa.size():
		var b := _botoes_mapa[i]
		b.focus_neighbor_left = b.get_path_to(_botoes_mapa[(i + _botoes_mapa.size() - 1)
			% _botoes_mapa.size()])
		b.focus_neighbor_right = b.get_path_to(_botoes_mapa[(i + 1) % _botoes_mapa.size()])
		b.focus_neighbor_top = b.get_path_to(_campo)
		if not _botoes_nacao.is_empty():
			b.focus_neighbor_bottom = b.get_path_to(_botoes_nacao[0])

	var n_nacao := _botoes_nacao.size()
	var n_lider := _botoes_lider.size()
	var n_adversaria := _botoes_adversaria.size()
	# A linha da nação escolhida é o destino do "esquerda" a partir do líder. Sem nação
	# escolhida, o líder nem existe, e o índice zero é o sorteio.
	var indice_da_nacao := 0
	for i in n_nacao:
		if String(_botoes_nacao[i].get_meta("id", "")) == _povo:
			indice_da_nacao = i
	for i in n_nacao:
		var b := _botoes_nacao[i]
		b.focus_neighbor_top = b.get_path_to(_botoes_nacao[(i + n_nacao - 1) % n_nacao])
		b.focus_neighbor_bottom = b.get_path_to(_botoes_nacao[(i + 1) % n_nacao])
		# A coluna das adversárias fica à direita, mas a linha 0 dela é a primeira nação,
		# não o sorteio: por isso o "esquerda" da nação i cai na adversária i - 1.
		var esquerda: Control = b
		var livre_esquerda := _adversaria_livre(i - 1)
		if livre_esquerda != null:
			esquerda = livre_esquerda
		b.focus_neighbor_left = b.get_path_to(esquerda)
		var direita: Control = b
		if n_lider > 0:
			direita = _botoes_lider[mini(i, n_lider - 1)]
		else:
			# Sem nação escolhida não há cartão de líder; a seta direita ainda precisa
			# atravessar para a terceira coluna em vez de ficar presa na nação.
			var livre_direita := _adversaria_livre(i - 1)
			if livre_direita != null:
				direita = livre_direita
		b.focus_neighbor_right = b.get_path_to(direita)

	for i in n_lider:
		var b := _botoes_lider[i]
		b.focus_neighbor_top = b.get_path_to(_botoes_lider[(i + n_lider - 1) % n_lider])
		b.focus_neighbor_bottom = b.get_path_to(_botoes_lider[(i + 1) % n_lider])
		var esquerda: Control = b
		if n_nacao > 0:
			esquerda = _botoes_nacao[clampi(indice_da_nacao, 0, n_nacao - 1)]
		b.focus_neighbor_left = b.get_path_to(esquerda)
		var direita: Control = b
		# A primeira adversária livre fica ao lado do líder. A nação do jogador não serve,
		# e por isso a busca começa no índice do cartão e anda até achar uma linha habilitada.
		var livre := _adversaria_livre(i)
		if livre != null:
			direita = livre
		b.focus_neighbor_right = b.get_path_to(direita)

	# A coluna das adversárias anda só entre as linhas habilitadas: com o teto cheio, as
	# desmarcadas ficam de fora e a seta não para num cartão apagado.
	var livres: Array[int] = []
	for i in n_adversaria:
		if not _botoes_adversaria[i].disabled:
			livres.append(i)
	for k in livres.size():
		var i := livres[k]
		var b := _botoes_adversaria[i]
		var cima := livres[(k + livres.size() - 1) % livres.size()]
		var baixo := livres[(k + 1) % livres.size()]
		b.focus_neighbor_top = b.get_path_to(_botoes_adversaria[cima])
		b.focus_neighbor_bottom = b.get_path_to(_botoes_adversaria[baixo])
		var esquerda: Control = b
		if n_lider > 0:
			esquerda = _botoes_lider[mini(i, n_lider - 1)]
		elif n_nacao > 0:
			esquerda = _botoes_nacao[mini(i + 1, n_nacao - 1)]
		b.focus_neighbor_left = b.get_path_to(esquerda)
		var direita: Control = b
		if n_nacao > 0:
			# A adversária i é a nação i + 1 porque a linha 0 da nação é o sorteio.
			direita = _botoes_nacao[(i + 1) % n_nacao]
		b.focus_neighbor_right = b.get_path_to(direita)

	if not _botoes_nacao.is_empty():
		_campo.focus_neighbor_bottom = _campo.get_path_to(_botoes_nacao[0])
		_btn_sorteio.focus_neighbor_bottom = _btn_sorteio.get_path_to(_botoes_nacao[0])
	# A regra fica logo abaixo dos cartões de líder, na mesma coluna: a seta desce do último
	# cartão para ela e volta pelo "cima", e lateralmente ela não sai de si mesma, porque não
	# há vizinho de linha naquele vão. O Tab chega por estar na ordem acima.
	if _btn_construcao != null:
		var acima: Control = _botoes_lider[n_lider - 1] if n_lider > 0 else _btn_sorteio
		var abaixo: Control = _botoes_mapa[0] if not _botoes_mapa.is_empty() else _btn_voltar
		_btn_construcao.focus_neighbor_top = _btn_construcao.get_path_to(acima)
		_btn_construcao.focus_neighbor_bottom = _btn_construcao.get_path_to(abaixo)
		_btn_construcao.focus_neighbor_left = _btn_construcao.get_path_to(_btn_construcao)
		_btn_construcao.focus_neighbor_right = _btn_construcao.get_path_to(_btn_construcao)
		if n_lider > 0:
			_botoes_lider[n_lider - 1].focus_neighbor_bottom = _botoes_lider[n_lider - 1].get_path_to(_btn_construcao)
	_btn_comecar.focus_neighbor_top = _btn_comecar.get_path_to(_botoes_mapa[1])
	_btn_voltar.focus_neighbor_top = _btn_voltar.get_path_to(_botoes_mapa[1])
	_btn_comecar.focus_neighbor_left = _btn_comecar.get_path_to(_btn_voltar)
	_btn_voltar.focus_neighbor_right = _btn_voltar.get_path_to(_btn_comecar)


# ------------------------------------------------------------------ estado público

func tamanho() -> String:
	return _tamanho


func semente() -> int:
	return _semente


func povo() -> String:
	return _povo


func lider() -> String:
	return _lider


func oponentes() -> Array:
	_sincronizar()
	return Array(_oponentes)


# Os seis slots como a tela os mostra: o índice zero é você e o resto são as vagas.
func slots() -> Array:
	_sincronizar()
	return Array(_slots)


func slot_ativo() -> int:
	return _slot_ativo


# A regra do dono: sem adversária não há partida, e a tela não deixa o jogador esquecer.
func pode_comecar() -> bool:
	_sincronizar()
	return not _oponentes.is_empty()


# As regras que a partida nova leva além das escolhas de nação. Dicionário, e não mais um
# argumento solto no sinal, porque é aqui que um ruleset de Civ V, Civ VI ou Humankind entra
# sem mexer na assinatura outra vez.
#
# O modelo da vitória por cultura vai junto porque a partida nova prende a regra que começa
# valendo: hoje o modelo vem do JSON de dados e não tem interruptor próprio na tela, e a faixa
# da regra (400 a 504) já está ocupada pela chave da vitória por obras e pela nota dela, que
# gasta as três linhas que cabem ali. Pedir o modelo do módulo aqui deixa o encaixe pronto
# para quando a tela ganhar o segundo interruptor: quem começa a partida recebe o modelo dito.
func opcoes() -> Dictionary:
	return {
		"vitoria_construcao": _vitoria_construcao,
		"modelo_vitoria": VITORIA.modelo_ativo({}),
		"dificuldade": _dificuldade,
	}


# O clique de um dos três níveis. A tela não guarda string solta: o id passa pelo mesmo
# normalizador que a partida usa, então um nível desconhecido cai no normal dos dois lados.
func _escolher_dificuldade(nivel: String) -> void:
	_dificuldade = IA_RIVAL.dificuldade_de_configuracao(nivel)
	_atualizar_dificuldade()


# Pinta o botão do nível escolhido com o mesmo realce dos cartões de mapa e escreve a nota do
# nível. Os números da nota vêm do módulo da IA, para o texto não mentir se a tabela mudar.
func _atualizar_dificuldade() -> void:
	for b in _botoes_dificuldade:
		var marcado := String(b.get_meta("id", "")) == _dificuldade
		_pintar_mapa(b, marcado)
		var rotulo := b.get_node_or_null("Rotulo")
		if rotulo is Label:
			rotulo.add_theme_color_override("font_color",
				T.TEXTO if marcado else T.TEXTO_SECUNDARIO)
	if _lbl_dificuldade_nota == null:
		return
	var a := IA_RIVAL.ajustes(_dificuldade)
	var vida := int(a.get("limiar_de_ataque", 0))
	var paz := int(a.get("limiar_de_paz", 0))
	var texto := ""
	if _dificuldade == IA_RIVAL.DIFICULDADE_BRANDA:
		texto = "Começa em paz até o turno %d. Assina paz com opinião %d." % [
			int(a.get("janela_de_tranquilidade", 0)), paz]
	elif _dificuldade == IA_RIVAL.DIFICULDADE_DURA:
		texto = "Ataca com vida %d, vê ameaça a %d passos. Paz só com opinião %d." % [
			vida, int(a.get("raio_de_ameaca", 0)), paz]
	else:
		texto = "Ataca no primeiro contato, com vida %d. Assina paz com opinião %d." % [vida, paz]
	_lbl_dificuldade_nota.text = texto


func dificuldade() -> String:
	return _dificuldade


func botao_da_dificuldade(id: String) -> Button:
	for b in _botoes_dificuldade:
		if String(b.get_meta("id", "")) == id:
			return b
	return null


func nota_da_dificuldade() -> String:
	return _lbl_dificuldade_nota.text if _lbl_dificuldade_nota != null else ""


func vitoria_por_construcao() -> bool:
	return _vitoria_construcao


func botao_da_construcao() -> Button:
	return _btn_construcao


func nota_das_regras() -> String:
	return _lbl_regras_nota.text if _lbl_regras_nota != null else ""


func resumo() -> String:
	var texto := "Mapa %s, semente %d" % [_tamanho, _semente]
	if _povo == "":
		# Sem nação escolhida, a nação e o líder saem da semente, mas as adversárias não:
		# elas são as que o jogador sentou nos slots, e dizer que foram sorteadas seria
		# negar a escolha que a coluna dos jogadores mostra.
		texto += ", nação e líder sorteados"
	else:
		if _lider != "":
			texto += ", líder " + _nome_curto(_lider_por_id(_lider))
		texto += ", você com " + _nome_do_povo(_povo)
	if _oponentes.is_empty():
		texto += ", sem adversária escolhida"
	else:
		texto += ", contra %d" % _oponentes.size()
	return texto


func nota_das_adversarias() -> String:
	if _lbl_adversarias_nota == null:
		return ""
	return _lbl_adversarias_nota.text


# A nota é a única linha da coluna que pode ocupar duas linhas, e ocupa quando o teto está
# cheio. A conta é de largura porque o Label só conta linha quando desenha: se o texto medir
# menos que duas vezes a caixa, ele cabe nas duas linhas, e a caixa termina acima do divisor.
func nota_cabe_na_caixa() -> bool:
	if _lbl_adversarias_nota == null:
		return false
	var fonte := _lbl_adversarias_nota.get_theme_font("font")
	var tamanho_da_fonte := _lbl_adversarias_nota.get_theme_font_size("font_size")
	var largura: float = fonte.get_string_size(_lbl_adversarias_nota.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_da_fonte).x
	var cabe_na_largura := largura <= 2.0 * _lbl_adversarias_nota.size.x + 1.0
	var cabe_na_altura := _lbl_adversarias_nota.position.y + _lbl_adversarias_nota.size.y <= Y_DIVISOR
	return cabe_na_largura and cabe_na_altura


# A nota da coluna do líder pode descer para baixo do cartão do sorteio. Ela não pode encostar
# na chave da regra, que começa em 400, e não pode passar de duas linhas: a caixa de 62 px
# comporta 42 (duas linhas de 21) e a terceira ficaria desenhada por cima do botão.
func nota_do_lider_cabe() -> bool:
	if _lbl_lider_nota == null or not _lbl_lider_nota.visible:
		return true
	var fonte := _lbl_lider_nota.get_theme_font("font")
	var tamanho_da_fonte := _lbl_lider_nota.get_theme_font_size("font_size")
	var largura: float = fonte.get_string_size(_lbl_lider_nota.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_da_fonte).x
	var cabe_na_largura := largura <= 2.0 * _lbl_lider_nota.size.x + 1.0
	var fim := _lbl_lider_nota.position.y + _lbl_lider_nota.size.y
	var limite := 400.0 if _btn_construcao != null else 442.0
	return cabe_na_largura and fim <= limite


func resumo_cabe_na_linha() -> bool:
	if _lbl_resumo == null:
		return false
	var fonte := _lbl_resumo.get_theme_font("font")
	var tamanho_da_fonte := _lbl_resumo.get_theme_font_size("font_size")
	var largura: float = fonte.get_string_size(
		_lbl_resumo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_da_fonte).x
	return largura <= _lbl_resumo.size.x + 1.0


# O líder que a semente sorteia enquanto nenhuma nação está escolhida. A regra é do motor
# (`Jogo.povo_do_sorteio`) e a tela não guarda uma segunda cópia dela: se as duas divergissem,
# o cartão mostraria um líder e a partida começaria com outro. O dicionário devolve também as
# quatro peças do retrato, para a prova conferir que o rosto desenhado é o do líder sorteado.
#
# Sem líder no catálogo da nação sorteada, o rosto sai da própria semente, por
# `Retrato.por_semente`: é a reserva do gancho, a mesma face a cada redesenho da tela.
func previa_do_sorteio() -> Dictionary:
	var ids: Array[String] = []
	for p in _povos:
		ids.append(String(p.get("id", "")))
	var id := SIM.povo_do_sorteio(ids, _semente)
	if id == "":
		return {}
	var povo := _povo_por_id(id)
	var nome_do_povo := String(povo.get("nome", id))
	var lideres := _lideres_do_povo(id)
	if lideres.is_empty():
		var face := RETRATO.por_semente(_semente)
		return {
			"povo": id,
			"nome_do_povo": nome_do_povo,
			"lider": "",
			"nome_do_lider": "Líder da semente",
			"titulo": nome_do_povo,
			"eixo": "sorteio",
			"face": "semente",
			"cor": face["cor"],
			"adorno": String(face["adorno"]),
			"emblema": String(face["emblema"]),
			"silhueta": String(face["silhueta"]),
		}
	var lider: Dictionary = lideres[0]
	var epiteto := _epiteto(String(lider.get("titulo", "")))
	return {
		"povo": id,
		"nome_do_povo": nome_do_povo,
		"lider": String(lider.get("id", "")),
		"nome_do_lider": _nome_curto(lider),
		"titulo": (nome_do_povo + ", " + epiteto) if epiteto != "" else nome_do_povo,
		"eixo": _eixo_do_lider(lider),
		"face": "catalogo",
		# A cor e o emblema caem para os da nação sorteada, e não para os da nação escolhida:
		# aqui `_povo` está vazio, e `_cor_do_lider` iria buscar a cor de ninguém.
		"cor": _cor_do_texto(lider.get("cor", povo.get("cor", ""))),
		"adorno": String(lider.get("adorno", "diadema")),
		"emblema": String(lider.get("emblema", povo.get("emblema", ""))),
		"silhueta": String(lider.get("silhueta", "ereto")),
	}


func campo() -> LineEdit:
	return _campo


func botao_do_mapa(id: String) -> Button:
	for b in _botoes_mapa:
		if String(b.get_meta("id", "")) == id:
			return b
	return null


func botao_da_nacao(indice: int) -> Button:
	if indice < 0 or indice >= _botoes_nacao.size():
		return null
	return _botoes_nacao[indice]


func botao_do_lider(indice: int) -> Button:
	if indice < 0 or indice >= _botoes_lider.size():
		return null
	return _botoes_lider[indice]


func botao_da_adversaria(indice: int) -> Button:
	if indice < 0 or indice >= _botoes_adversaria.size():
		return null
	return _botoes_adversaria[indice]


func botao_do_sorteio() -> Button:
	return _btn_sorteio


func cartao_da_previa() -> Panel:
	return _cartao_previa


func cartao() -> Panel:
	return _cartao


func rotulo_da_dificuldade() -> Label:
	return _lbl_dificuldade


func caixa_da_nota_da_dificuldade() -> Label:
	return _lbl_dificuldade_nota


func dica_de_teclado() -> Label:
	return _lbl_dica


func divisor_do_rodape() -> Panel:
	return _divisor_rodape


func nota_do_lider() -> String:
	return _lbl_lider_nota.text if _lbl_lider_nota != null else ""


func botao_do_comecar() -> Button:
	return _btn_comecar


func botao_do_voltar() -> Button:
	return _btn_voltar


func texto_do_foco() -> String:
	var dono := get_viewport().gui_get_focus_owner()
	if dono == null:
		return ""
	if dono == _campo:
		return "campo"
	if dono is Button:
		var botao := dono as Button
		var rotulo := String(botao.get_meta("rotulo", ""))
		if rotulo != "":
			return rotulo
		return botao.text
	return ""


# ------------------------------------------------------------------ dados

func _povo_por_id(id: String) -> Dictionary:
	for p in _povos:
		if String(p.get("id", "")) == id:
			return p
	return {}


func _lideres_do_povo(id: String) -> Array:
	var p := _povo_por_id(id)
	var lista = p.get("lideres", [])
	if lista is Array:
		return lista
	return []


func _lider_por_id(id: String) -> Dictionary:
	for p in _povos:
		var lista = p.get("lideres", [])
		if lista is Array:
			for l in lista:
				if l is Dictionary and String(l.get("id", "")) == id:
					return l
	return {}


func _nome_do_povo(id: String) -> String:
	var p := _povo_por_id(id)
	return String(p.get("nome", id))


func _nome_curto(lider: Dictionary) -> String:
	var titulo := String(lider.get("titulo", ""))
	if titulo.contains(","):
		return titulo.split(",")[0].strip_edges()
	var nome := String(lider.get("nome", ""))
	return nome if nome != "" else "Líder"


func _titulo_do_lider(lider: Dictionary) -> String:
	var titulo := String(lider.get("titulo", ""))
	if titulo != "":
		return titulo
	return "Líder de " + _nome_do_povo(_povo)


# O epíteto é a segunda metade do título do catálogo ("Hatshepsut, a Rainha do Nilo" dá
# "a Rainha do Nilo"). O cartão já escreve o nome na primeira linha, então repetir o nome
# na segunda gastava a largura toda e cortava o texto.
func _epiteto_do_lider(lider: Dictionary) -> String:
	return _epiteto(_titulo_do_lider(lider))


func _epiteto(titulo: String) -> String:
	var corte := titulo.find(",")
	if corte < 0:
		return titulo
	var epiteto := titulo.substr(corte + 1).strip_edges()
	return epiteto if epiteto != "" else titulo


func _eixo_do_lider(lider: Dictionary) -> String:
	var eixos = lider.get("eixos", {})
	if not (eixos is Dictionary):
		return ""
	var melhor := ""
	var valor := -1
	for chave in eixos:
		var atual := int(eixos[chave])
		if atual > valor:
			valor = atual
			melhor = String(chave)
	if melhor == "":
		return ""
	return String(NOMES_DOS_EIXOS.get(melhor, melhor))


func _texto_da_unidade(povo: Dictionary) -> String:
	# O contrato novo chama de `unidade_exclusiva`; o catálogo antigo já entrega o id em
	# `exclusiva`. Aceitar os dois evita uma segunda tabela de nomes aqui.
	var bruto := String(povo.get("unidade_exclusiva", povo.get("exclusiva", "")))
	if bruto == "":
		return ""
	var texto := bruto.replace("_", " ")
	if texto.length() > 0:
		texto = texto.substr(0, 1).to_upper() + texto.substr(1)
	return texto


func _medida(id: String) -> Vector2i:
	return SIM.TAMANHOS_DE_MAPA.get(id, Vector2i(34, 24))


func _max_oponentes() -> int:
	return maxi(0, _jogadores_do_mapa(_tamanho) - 1)


func _limpar_slots() -> void:
	while _slots.size() < SLOTS:
		_slots.append("")
	for i in SLOTS:
		_slots[i] = ""


# A partida abre com as vagas do mapa preenchidas, como o Civ V abre a configuração
# avançada: chegar ao mapa sem oponente exigiria apagar todas, e não é um descuido possível.
func _semear_slots() -> void:
	while _slots.size() < SLOTS:
		_slots.append("")
	var teto := _max_oponentes()
	var proxima := 0
	for i in range(1, teto + 1):
		if _slots[i] != "":
			continue
		while proxima < _povos.size():
			var id := String((_povos[proxima] as Dictionary).get("id", ""))
			proxima += 1
			if id != "" and id != _povo:
				_slots[i] = id
				break


# A lista que a partida recebe é derivada dos slots, e não guardada em paralelo: duas
# listas poderiam divergir e a tela mostraria uma coisa enquanto a partida monta outra.
func _sincronizar() -> void:
	while _slots.size() < SLOTS:
		_slots.append("")
	_slots[0] = _povo
	_oponentes.clear()
	for i in range(1, SLOTS):
		if _slots[i] != "":
			_oponentes.append(_slots[i])


func _povo_do_slot(indice: int) -> String:
	if indice == 0:
		return _povo
	if indice < 0 or indice >= _slots.size():
		return ""
	return _slots[indice]


func _slot_da_nacao(id: String) -> int:
	if id == "":
		return -1
	for i in _slots.size():
		if _slots[i] == id:
			return i
	return -1


func _cor_do_povo(id: String) -> Color:
	if id == "":
		return T.FRACO
	return _cor_do_texto(_povo_por_id(id).get("cor", ""))


# O teto vem da simulação, que é quem recusa a partida: a tela não guarda uma segunda
# tabela de 4 e 6 que pudesse divergir da conta por área de Jogo.maximo_de_donos().
func _jogadores_do_mapa(id: String) -> int:
	var medida := _medida(id)
	return SIM.maximo_de_donos(medida.x, medida.y)


func _cor_do_texto(texto: Variant) -> Color:
	var bruto := String(texto)
	if bruto == "":
		return T.CONTROLE
	return Color.from_string(bruto, T.CONTROLE)


func _cor_do_lider(lider: Dictionary) -> Color:
	# O líder pode trazer cor própria quando o contrato expuser; hoje ele herda a nação.
	return _cor_do_texto(lider.get("cor", _povo_por_id(_povo).get("cor", "")))


func _emblema_do_lider(lider: Dictionary) -> String:
	var proprio := String(lider.get("emblema", ""))
	if proprio != "":
		return proprio
	return String(_povo_por_id(_povo).get("emblema", ""))


# ------------------------------------------------------------------ desenho

func _controle_de_emblema(lado: float, cor: Color, nome: String) -> Control:
	var c := Control.new()
	c.size = Vector2(lado, lado)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_desenhar_emblema.bind(c, nome, cor, lado))
	return c


func _desenhar_emblema(controle: Control, nome: String, cor: Color, lado: float) -> void:
	var centro := Vector2(lado, lado) * 0.5
	controle.draw_circle(centro, lado * 0.5, Color(cor.r, cor.g, cor.b, 0.12))
	# A forma é tinta escura, não a cor da nação: Amarelo e areia claros somem no papel.
	EMBLEMA.desenhar(controle, nome, centro, lado * 0.36, T.TEXTO, 1.6)


func _desenhar_retrato(controle: Control, lider: Dictionary) -> void:
	var adorno := String(lider.get("adorno", "diadema"))
	var silhueta := String(lider.get("silhueta", "ereto"))
	RETRATO.desenhar(controle, Vector2.ZERO, 62.0, _cor_do_lider(lider), adorno,
		_emblema_do_lider(lider), silhueta, String(lider.get("id", "")))


# O retrato do cartão do sorteio desenha exatamente as peças que `previa_do_sorteio` devolveu:
# as do líder do catálogo quando existe um, e as da semente quando a nação sorteada não tem
# líder. As duas rotas passam pela mesma chamada, então o rosto do cartão e a prova do teste
# olham o mesmo dicionário.
func _desenhar_retrato_da_previa(controle: Control) -> void:
	var previa := previa_do_sorteio()
	if previa.is_empty():
		return
	RETRATO.desenhar(controle, Vector2.ZERO, 62.0, previa["cor"], String(previa["adorno"]),
		String(previa["emblema"]), String(previa["silhueta"]), String(previa["lider"]))


# ------------------------------------------------------------------ peças

func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _botao_base() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.add_theme_color_override("font_color", T.TEXTO)
	b.add_theme_color_override("font_hover_color", T.TEXTO)
	b.add_theme_color_override("font_pressed_color", T.TEXTO)
	b.add_theme_color_override("font_focus_color", T.TEXTO)
	b.add_theme_color_override("font_disabled_color", T.FRACO)
	b.add_theme_stylebox_override("focus", _anel(T.RAIO_CARTAO))
	return b


func _botao_de_acao(texto: String, primario: bool) -> Button:
	var b := _botao_base()
	b.text = texto
	b.add_theme_font_size_override("font_size", T.TEXTO_2)
	if primario:
		b.add_theme_color_override("font_color", T.TINTA_SOBRE_COR)
		b.add_theme_color_override("font_hover_color", T.TINTA_SOBRE_COR)
		b.add_theme_color_override("font_pressed_color", T.TINTA_SOBRE_COR)
		b.add_theme_color_override("font_focus_color", T.TINTA_SOBRE_COR)
		b.add_theme_stylebox_override("normal",
			_estilo(T.AMBAR, T.AMBAR, 1, T.RAIO_CARTAO, 12, 4))
		b.add_theme_stylebox_override("hover",
			_estilo(T.AMBAR.lightened(0.05), T.AMBAR, 1, T.RAIO_CARTAO, 12, 4))
		b.add_theme_stylebox_override("pressed",
			_estilo(T.AMBAR.darkened(0.12), T.AMBAR, 1, T.RAIO_CARTAO, 12, 4))
		b.add_theme_stylebox_override("disabled",
			_estilo(T.CARTAO_ALTO, T.BORDA, 1, T.RAIO_CARTAO, 12, 4))
	else:
		b.add_theme_color_override("font_color", T.TEXTO)
		b.add_theme_color_override("font_hover_color", T.TEXTO)
		b.add_theme_color_override("font_pressed_color", T.TEXTO)
		b.add_theme_color_override("font_focus_color", T.TEXTO)
		b.add_theme_stylebox_override("normal",
			_estilo(T.CONTROLE, T.TEXTO_SECUNDARIO, 1, T.RAIO_CARTAO, 12, 4))
		b.add_theme_stylebox_override("hover",
			_estilo(T.CONTROLE_ALTO, T.TEXTO, 1, T.RAIO_CARTAO, 12, 4))
		# O tan escurecido derrubava a tinta para 4,01:1; o botão pressionado usa o tan
		# de repouso e muda só a borda, que é o que o olho lê como afundar.
		b.add_theme_stylebox_override("pressed",
			_estilo(T.CONTROLE, T.TEXTO, 1, T.RAIO_CARTAO, 12, 4))
		b.add_theme_stylebox_override("disabled",
			_estilo(T.CARTAO_ALTO, T.BORDA, 1, T.RAIO_CARTAO, 12, 4))
	return b


func _pintar_linha(b: Button, marcado: bool, ativa: bool) -> void:
	var fundo := T.CARTAO_ALTO if marcado else T.CARTAO
	var borda := T.AMBAR if marcado else T.BORDA
	var espessura := 2 if marcado else 1
	var parado := _estilo(fundo, borda, espessura, T.RAIO_CARTAO)
	var sobre := _estilo(T.CARTAO_ALTO, T.AMBAR if marcado else T.BORDA_FORTE, espessura,
		T.RAIO_CARTAO)
	var pressionado := _estilo(T.CARTAO_ALTO.darkened(0.03), borda, espessura, T.RAIO_CARTAO)
	var apagado := _estilo(T.CARTAO, T.BORDA, 1, T.RAIO_CARTAO)
	b.add_theme_stylebox_override("normal", parado)
	b.add_theme_stylebox_override("hover", sobre if ativa else apagado)
	b.add_theme_stylebox_override("pressed", pressionado if ativa else apagado)
	b.add_theme_stylebox_override("disabled", apagado)


func _pintar_cartao(b: Button, marcado: bool) -> void:
	var borda := T.AMBAR if marcado else T.BORDA
	var espessura := 2 if marcado else 1
	var parado := _estilo(T.CARTAO_ALTO, borda, espessura, T.RAIO_CARTAO)
	var sobre := _estilo(T.CARTAO_ALTO, T.AMBAR if marcado else T.BORDA_FORTE, espessura,
		T.RAIO_CARTAO)
	var pressionado := _estilo(T.CARTAO_ALTO.darkened(0.03), borda, espessura, T.RAIO_CARTAO)
	b.add_theme_stylebox_override("normal", parado)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)


func _pintar_mapa(b: Button, marcado: bool) -> void:
	var parado := _estilo(T.CARTAO_ALTO if marcado else T.CARTAO,
		T.AMBAR if marcado else T.BORDA, 2 if marcado else 1, T.RAIO_CONTROLE)
	var sobre := _estilo(T.CARTAO_ALTO, T.AMBAR if marcado else T.BORDA_FORTE,
		2 if marcado else 1, T.RAIO_CONTROLE)
	var pressionado := _estilo(T.CARTAO_ALTO.darkened(0.03), T.AMBAR if marcado else T.BORDA,
		2 if marcado else 1, T.RAIO_CONTROLE)
	b.add_theme_stylebox_override("normal", parado)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)


func _estilo(fundo: Color, borda: Color, espessura: int, raio: int,
		margem_lateral: float = 0.0, margem_vertical: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(espessura)
	s.set_corner_radius_all(raio)
	s.content_margin_left = margem_lateral
	s.content_margin_right = margem_lateral
	s.content_margin_top = margem_vertical
	s.content_margin_bottom = margem_vertical
	return s


func _anel(raio: int) -> StyleBoxFlat:
	var a := StyleBoxFlat.new()
	a.bg_color = T.SEM_FUNDO
	a.border_color = Color(T.TEXTO.r, T.TEXTO.g, T.TEXTO.b, T.TINTA_DO_ANEL)
	a.set_border_width_all(int(T.ANEL_DE_FOCO))
	a.set_corner_radius_all(raio)
	# O anel cresce para fora para não roubar 3 px do conteúdo e para cair no papel, onde
	# a tinta a 50% ainda mede 3,28:1; sobre o controle tan ela ficaria abaixo de 3,0.
	a.set_expand_margin_all(T.ANEL_DE_FOCO)
	return a


func _divisor(x: float, y: float, largura: float) -> Panel:
	var p := Panel.new()
	p.position = Vector2(x, y)
	p.size = Vector2(largura, 1.0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _estilo(T.BORDA, T.SEM_BORDA, 0, 0))
	return p


func _limpar(grupo: Control) -> void:
	for filho in grupo.get_children():
		grupo.remove_child(filho)
		filho.queue_free()


func _marca(marcado: bool) -> String:
	return "[x] " if marcado else "[ ] "


func _caixa(marcado: bool) -> String:
	return "[x]" if marcado else "[ ]"
