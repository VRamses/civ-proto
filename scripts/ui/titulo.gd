extends Control
# Tela de título e menu de pausa do Civ Proto.
#
# A tela de título abre sem partida nenhuma atrás: quem monta o mundo de abertura é o
# scripts/main.gd, com semente fixa, e a partida só nasce quando o jogador escolhe "Nova
# partida" ou "Continuar". Este nó desenha a cortina de gradiente, a vinheta, a marca, a régua
# e a coluna de cinco itens, e não conhece a simulação: ele só emite pedido.
#
# O gradiente e a vinheta são desenhados em código, no _draw deste Control, sem textura e sem
# arquivo de imagem: são 72 faixas horizontais para o gradiente e 48 x 27 células para a
# vinheta, com alfa calculado por função pura (alfa_do_gradiente e alfa_da_vinheta), o que
# deixa o teste medir a curva sem depender de pixel.
#
# O mesmo script serve o menu de pausa, que é outra tela, com outro conteúdo e outro
# empilhamento (o main cria uma instância com modo = MODO_PAUSA numa CanvasLayer acima do HUD).
#
# Uso:
#   var tela := TITULO.new()
#   tela.modo = TITULO.MODO_TITULO
#   tela.montar()
#   tela.mostrar(false, "user://partida.json")
#   tela.pedido_nova.connect(...)
#
# A transição para a partida é medida em código: TRANSICAO_S = 0,24 s, com a cortina indo de
# alfa 0 a 1 na primeira metade e de 1 a 0 na segunda. O meio (alfa 1) é o ponto em que a
# partida é montada, então o corte de cena acontece escondido pela cortina cheia.

signal pedido_nova
signal pedido_continuar
signal pedido_sair
signal pedido_tela_cheia
signal pedido_voltar_ao_jogo

const MARCA := preload("res://scripts/ui/marca.gd")
const T := preload("res://scripts/ui/tokens.gd")

const MODO_TITULO := "titulo"
const MODO_PAUSA := "pausa"

# Os cinco itens da tela de título, na ordem em que aparecem. "Continuar" é o único que pode
# ficar desabilitado, e o motivo fica escrito ao lado dele.
const ITENS_DO_MENU := ["Nova partida", "Continuar", "Opções", "Créditos", "Sair"]
# O menu de pausa é curto de propósito: ele não é a tela de título, é a saída rápida do jogo.
const ITENS_DA_PAUSA := ["Continuar", "Sair do jogo"]

# Caminho padrão do save, usado só quando a tela é montada fora do main.gd (teste e captura).
# O main passa o CAMINHO_SALVO dele em mostrar().
const CAMINHO_PADRAO := "user://partida.json"

# Duração da transição para a partida, em segundos. 240 ms é o número do pedido: 14 quadros de
# 1/60 s dão 233 ms (ainda não acabou) e 15 dão 250 ms (acabou). O teste mede os dois lados.
const TRANSICAO_S := 0.24

# Medidas do desenho. As bandas do gradiente e as células da vinheta são a resolução do
# desenho: 72 faixas de 12,5 px e células de 33,3 x 33,3 px em 1600x900.
const BANDAS_DO_GRADIENTE := 72
const CELULAS_DA_VINHETA := Vector2i(48, 27)
const EXPOENTE_DA_VINHETA := 2.2
const ALFA_DA_VINHETA := 0.86
const COR_DO_FUNDO := Color(0.043, 0.055, 0.071)
# O gradiente tem três paradas: escuro no alto, quase limpo na altura do horizonte e escuro de
# novo no pé, para a coluna de menu ficar legível sobre o mundo 3D.
const PARADA_DO_MEIO := 0.56
const ALFA_DO_TOPO := 0.92
const ALFA_DO_MEIO := 0.30
const ALFA_DO_PE := 0.96
# Os três tamanhos de projeto da marca, em pixels: o do alto da tela, o marca d'água e o dos
# créditos. São os mesmos de marca.TAMANHOS.
const MARCA_DO_ALTO := 128.0
const MARCA_GRANDE := 256.0
const MARCA_PEQUENA := 64.0

# Texto dos créditos: a mesma lista de CREDITOS.md, escrita aqui dentro para a tela não
# depender de ler arquivo em tempo de execução. Se o CREDITOS.md mudar, este texto muda no
# mesmo commit.
const CREDITOS_TEXTO := """[b]Créditos e licenças de terceiros[/b]

O jogo é proprietário, mas usa componentes de terceiros que mantêm a licença original. A lista completa, com o texto de cada licença, fica no repositório do jogo.

[b]Motor[/b]
Godot Engine 4.7.2, licença MIT, usado como biblioteca.

[b]Assets[/b]
Nenhum modelo de terceiro entra no jogo. As construções da cidade são modeladas no estúdio e exportadas como geometria própria, e as unidades e o cenário saem do modelador por código descrito abaixo.

[b]Ferramentas de desenvolvimento[/b]
forma 0.4.1 (pacote forma-3d), licença MIT, Copyright (c) 2026 wrong-nebula. Modelagem por código das peças de unidade e de cenário.
Blender 5.3.0, licença GPL-3.0-or-later, Blender Foundation. Modelagem das construções da cidade, rodando sem interface. O jogo não distribui nem chama o Blender: ele lê só a geometria exportada.

[b]Fonte tipográfica[/b]
Inter 4.001, The Inter Project Authors, copyright 2016, SIL OFL 1.1. Origem: github.com/google/fonts/tree/main/ofl/inter
Source Serif 4 4.004, Adobe (Source Serif), copyright 2014 a 2021 Adobe Systems Incorporated, SIL OFL 1.1. Origem: github.com/google/fonts/tree/main/ofl/sourceserif4
As duas estão no repositório, com o texto da licença ao lado, e ainda não são aplicadas pelo tema do projeto: a interface desenha com a fonte padrão do motor.

[b]Registro de mudança[/b]
29/11/2026   Godot 4.7.2
02/12/2026   forma 0.4.1
03/12/2026   Inter 4.001 e Source Serif 4 4.004
04/12/2026   Blender 5.3.0, construções da cidade
"""

const TEXTO_DAS_OPCOES := "Tela cheia alterna entre janela e tela cheia, e é a única opção desta tela. Ficaram de fora, por enquanto: som e música, idioma, remapeamento de teclas, escala de texto e qualidade gráfica. Cada uma delas mexe em sistema que esta entrega não toca, e opção que não faz nada é pior do que opção que não existe."

var modo := MODO_TITULO
var tem_salvo := false
var caminho_do_salvo := CAMINHO_PADRAO
var cor_da_marca := T.AMBAR

var _motivo := ""
var _tela := Vector2.ZERO
var _conteudo: Control
var _regua: Control
var _marca_grande: Control
var _marca_pequena: Control
var _botoes: Array = []
var _motivo_label: Label
var _rodape: Label
var _dica: Label
var _creditos: Dictionary = {}
var _opcoes: Dictionary = {}
var _pausa: Dictionary = {}
var _cortina: ColorRect
var _pintar_fundo := true
var _transicao: Dictionary = {}

# ------------------------------------------------------------------ montagem


func montar() -> void:
	if _conteudo != null:
		return
	name = "Titulo" if modo == MODO_TITULO else "Pausa"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	_conteudo = Control.new()
	_conteudo.name = "Conteudo"
	_conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_conteudo)
	if modo == MODO_PAUSA:
		_montar_pausa()
	else:
		_montar_titulo()
	_reposicionar()
	set_process(true)


func _montar_titulo() -> void:
	_marca_grande = MARCA.new()
	_marca_grande.name = "MarcaGrande"
	_marca_grande.modo = "marca"
	_marca_grande.cor = Color(cor_da_marca.r, cor_da_marca.g, cor_da_marca.b, 0.12)
	_marca_grande.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conteudo.add_child(_marca_grande)

	_regua = MARCA.new()
	_regua.name = "Regua"
	_regua.modo = "regua"
	_regua.cor = Color(cor_da_marca.r, cor_da_marca.g, cor_da_marca.b, 0.95)
	_regua.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conteudo.add_child(_regua)

	for item in ITENS_DO_MENU:
		var botao := _criar_botao(String(item), String(item))
		botao.name = String(item)
		_conteudo.add_child(botao)
		_botoes.append(botao)

	_motivo_label = _rotulo("", T.TEXTO_1, T.FRACO)
	_motivo_label.name = "MotivoDoContinuar"
	_motivo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_motivo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_conteudo.add_child(_motivo_label)

	_rodape = _rotulo(texto_da_versao(), T.TEXTO_1, T.FRACO)
	_rodape.name = "Rodape"
	_conteudo.add_child(_rodape)

	_dica = _rotulo("Setas escolhem   ·   Enter confirma   ·   Esc volta", T.TEXTO_1, T.FRACO)
	_dica.name = "Dica"
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_conteudo.add_child(_dica)

	_montar_creditos()
	_montar_opcoes()

	# A cortina fica fora do _conteudo: ela precisa continuar desenhando quando o conteúdo já
	# saiu, na segunda metade da transição, com a partida atrás.
	_cortina = ColorRect.new()
	_cortina.name = "Cortina"
	_cortina.color = Color(COR_DO_FUNDO.r, COR_DO_FUNDO.g, COR_DO_FUNDO.b, 0.0)
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cortina.visible = false
	add_child(_cortina)


func _montar_creditos() -> void:
	var painel := Panel.new()
	painel.name = "Creditos"
	painel.add_theme_stylebox_override("panel", _estilo_cartao())
	_conteudo.add_child(painel)

	var titulo := _rotulo("Créditos", T.TEXTO_5, T.TEXTO)
	painel.add_child(titulo)

	_marca_pequena = MARCA.new()
	_marca_pequena.name = "MarcaDosCreditos"
	_marca_pequena.modo = "marca"
	_marca_pequena.cor = Color(cor_da_marca.r, cor_da_marca.g, cor_da_marca.b, 0.9)
	_marca_pequena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(_marca_pequena)

	var rolagem := ScrollContainer.new()
	rolagem.name = "Rolagem"
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	painel.add_child(rolagem)

	var texto := RichTextLabel.new()
	texto.name = "Texto"
	texto.bbcode_enabled = true
	texto.fit_content = true
	texto.scroll_active = false
	texto.selection_enabled = true
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.add_theme_font_size_override("normal_font_size", T.TEXTO_3)
	texto.add_theme_font_size_override("bold_font_size", T.TEXTO_3)
	texto.add_theme_color_override("default_color", T.TEXTO_SECUNDARIO)
	texto.text = CREDITOS_TEXTO
	rolagem.add_child(texto)

	var voltar := _criar_botao("Voltar", "Voltar")
	voltar.name = "Voltar"
	painel.add_child(voltar)

	_creditos = {
		"painel": painel,
		"titulo": titulo,
		"marca": _marca_pequena,
		"rolagem": rolagem,
		"texto": texto,
		"voltar": voltar,
	}
	painel.visible = false


func _montar_opcoes() -> void:
	var painel := Panel.new()
	painel.name = "Opcoes"
	painel.add_theme_stylebox_override("panel", _estilo_cartao())
	_conteudo.add_child(painel)

	var titulo := _rotulo("Opções", T.TEXTO_5, T.TEXTO)
	painel.add_child(titulo)

	var corpo := _rotulo(TEXTO_DAS_OPCOES, T.TEXTO_3, T.TEXTO_SECUNDARIO)
	corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	painel.add_child(corpo)

	var situacao := _rotulo("Agora: janela", T.TEXTO_2, T.FRACO)
	painel.add_child(situacao)

	var alternar := _criar_botao("Alternar tela cheia", "Alternar tela cheia")
	alternar.name = "Alternar"
	painel.add_child(alternar)

	var voltar := _criar_botao("Voltar", "Voltar")
	voltar.name = "Voltar"
	painel.add_child(voltar)

	_opcoes = {
		"painel": painel,
		"titulo": titulo,
		"corpo": corpo,
		"situacao": situacao,
		"alternar": alternar,
		"voltar": voltar,
	}
	painel.visible = false


func _montar_pausa() -> void:
	var cartao := Panel.new()
	cartao.name = "CartaoDaPausa"
	cartao.add_theme_stylebox_override("panel", _estilo_cartao())
	_conteudo.add_child(cartao)

	var titulo := _rotulo("Pausa", T.TEXTO_6, T.TEXTO)
	cartao.add_child(titulo)

	for item in ITENS_DA_PAUSA:
		var botao := _criar_botao(String(item), String(item))
		botao.name = String(item)
		cartao.add_child(botao)
		_botoes.append(botao)

	var dica := _rotulo("Esc volta ao jogo", T.TEXTO_2, T.FRACO)
	cartao.add_child(dica)

	_pausa["cartao"] = cartao
	_pausa["titulo"] = titulo
	_pausa["dica"] = dica
	# A pausa nasce fechada: quem abre é o abrir(), e sem isto ela piscaria no quadro em que
	# o main cria a instância.
	visible = false
	_religar_foco()


# ------------------------------------------------------------------ peças


func _estilo(fundo: Color, borda: Color, largura := 1, raio := -1) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = borda
	caixa.set_border_width_all(largura)
	caixa.set_corner_radius_all(T.RAIO_ACAO if raio < 0 else raio)
	caixa.content_margin_left = T.PADDING_ACAO + T.ESPACO_2
	caixa.content_margin_right = T.PADDING_ACAO
	caixa.content_margin_top = T.ESPACO_2
	caixa.content_margin_bottom = T.ESPACO_2
	return caixa


func _estilo_cartao() -> StyleBoxFlat:
	var caixa := _estilo(T.CARTAO_ALTO, T.BORDA_FORTE, 1, T.RAIO_DIALOGO)
	return caixa


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _criar_botao(texto: String, item: String) -> Button:
	# Botão de menu: fundo de controle, borda fina, rótulo à esquerda e altura de ação grande.
	# O foco é o anel de 3 px da paleta, desenhado fora da borda para não encostar no rótulo.
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", T.TEXTO_DESTAQUE)
	b.add_theme_color_override("font_color", T.TEXTO)
	b.add_theme_color_override("font_hover_color", T.TEXTO)
	b.add_theme_color_override("font_pressed_color", T.TEXTO)
	b.add_theme_color_override("font_focus_color", T.TEXTO)
	b.add_theme_color_override("font_disabled_color", T.FRACO)

	var parado := _estilo(T.CONTROLE, T.BORDA)
	var sobre := _estilo(T.CONTROLE_ALTO, T.BORDA_DE_FOCO)
	var pressionado := _estilo(T.CONTROLE, T.AMBAR)
	var apagado := _estilo(T.CARTAO_ALTO, T.SEM_BORDA, 0)
	var foco := StyleBoxFlat.new()
	foco.bg_color = T.SEM_FUNDO
	foco.border_color = Color(T.TEXTO.r, T.TEXTO.g, T.TEXTO.b, T.TINTA_DO_ANEL)
	foco.set_border_width_all(int(T.ANEL_DE_FOCO))
	foco.set_corner_radius_all(T.RAIO_ACAO)
	foco.set_expand_margin_all(T.ESPACO_1)

	b.add_theme_stylebox_override("normal", parado)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", pressionado)
	b.add_theme_stylebox_override("disabled", apagado)
	b.add_theme_stylebox_override("focus", foco)
	b.pressed.connect(_ao_pressionar.bind(item))
	return b


# ------------------------------------------------------------------ estado público


# Abre a tela de título com o estado do save. O motivo do "Continuar" desabilitado sai escrito
# ao lado do botão, sem caminho: "user://partida.json" é endereço interno de arquivo e não texto
# de jogo. O caminho continua no campo caminho_do_salvo, que é quem carrega o save de verdade.
func mostrar(tem_salvo_: bool, caminho := CAMINHO_PADRAO) -> void:
	tem_salvo = tem_salvo_
	caminho_do_salvo = caminho
	_motivo = "" if tem_salvo else "sem partida salva"
	var botao := botao_por_texto("Continuar")
	if botao != null:
		botao.disabled = not tem_salvo
		botao.tooltip_text = "" if tem_salvo else _motivo
	if _motivo_label != null:
		_motivo_label.text = _motivo
		_motivo_label.visible = not tem_salvo
	_religar_foco()
	focar_primeiro()


# Atalho da captura: a mesma tela, com o motivo do save escrito, sem depender de haver save
# na máquina que gera o PNG.
func mostrar_sem_salvamento(caminho := CAMINHO_PADRAO) -> void:
	mostrar(false, caminho)


func motivo_do_continuar() -> String:
	return _motivo


func em_exibicao() -> bool:
	return visible and _conteudo != null and _conteudo.visible


func abrir() -> void:
	visible = true
	if _conteudo != null:
		_conteudo.visible = true
	_pintar_fundo = true
	queue_redraw()
	_religar_foco()
	focar_primeiro()


func fechar() -> void:
	fechar_paineis()
	visible = false


func texto_do_rodape() -> String:
	return "" if _rodape == null else _rodape.text


func texto_da_versao() -> String:
	# Mesmo texto do HUD: a versão vem do ProjectSettings, que o export preenche, e a data de
	# build cai para a data do sistema quando o campo está vazio.
	var versao := String(ProjectSettings.get_setting("application/config/version", "0"))
	var build := String(ProjectSettings.get_setting("application/config/build", ""))
	if build == "":
		build = Time.get_date_string_from_system()
	return "v%s  ·  build %s" % [versao, build]


func botoes_do_menu() -> int:
	return _botoes.size()


func lista_do_menu() -> Array:
	return _botoes


func botao_por_texto(texto: String) -> Button:
	for b in _botoes:
		if b is Button and String(b.text) == texto:
			return b
	return null


func botao_do_menu_com_foco() -> String:
	var dono := get_viewport().gui_get_focus_owner()
	if dono == null or not em_exibicao():
		return ""
	return String(dono.get("text")) if dono is Button else ""


func mostrar_creditos() -> void:
	fechar_paineis()
	if not _creditos.is_empty():
		_creditos["painel"].visible = true
		(_creditos["voltar"] as Button).grab_focus()


func mostrar_opcoes() -> void:
	fechar_paineis()
	if not _opcoes.is_empty():
		_opcoes["painel"].visible = true
		(_opcoes["alternar"] as Button).grab_focus()


func fechar_paineis() -> void:
	if not _creditos.is_empty():
		_creditos["painel"].visible = false
	if not _opcoes.is_empty():
		_opcoes["painel"].visible = false


func creditos_em_exibicao() -> bool:
	return not _creditos.is_empty() and bool(_creditos["painel"].visible)


func opcoes_em_exibicao() -> bool:
	return not _opcoes.is_empty() and bool(_opcoes["painel"].visible)


func texto_dos_creditos() -> String:
	return CREDITOS_TEXTO


func texto_das_opcoes() -> String:
	return TEXTO_DAS_OPCOES


func atualizar_tela_cheia(cheia: bool) -> void:
	if not _opcoes.is_empty():
		(_opcoes["situacao"] as Label).text = "Agora: tela cheia" if cheia else "Agora: janela"


func _religar_foco() -> void:
	# Só os botões habilitados entram na roda do teclado, e a roda fecha em si mesma. Sem
	# vizinho explícito o Godot adivinha pela geometria e a seta pula errado quando o
	# "Continuar" está desabilitado.
	if not is_inside_tree():
		return
	var ativos: Array = []
	for b in _botoes:
		if b is Button and not (b as Button).disabled:
			ativos.append(b)
	if ativos.is_empty():
		return
	for i in ativos.size():
		var atual: Button = ativos[i]
		var acima: Button = ativos[(i - 1 + ativos.size()) % ativos.size()]
		var abaixo: Button = ativos[(i + 1) % ativos.size()]
		atual.focus_neighbor_top = atual.get_path_to(acima)
		atual.focus_neighbor_bottom = atual.get_path_to(abaixo)
		atual.focus_next = atual.get_path_to(abaixo)
		atual.focus_previous = atual.get_path_to(acima)


func focar_primeiro() -> void:
	if not is_inside_tree():
		return
	var alvo := botao_por_texto("Continuar")
	if alvo == null or alvo.disabled:
		alvo = botao_por_texto("Nova partida")
	if alvo == null:
		return
	alvo.grab_focus()


func _ao_pressionar(item: String) -> void:
	match item:
		"Nova partida":
			pedido_nova.emit()
		"Continuar":
			if modo == MODO_PAUSA:
				pedido_voltar_ao_jogo.emit()
			else:
				pedido_continuar.emit()
		"Opções":
			mostrar_opcoes()
		"Créditos":
			mostrar_creditos()
		"Alternar tela cheia":
			pedido_tela_cheia.emit()
		"Voltar":
			fechar_paineis()
			focar_primeiro()
		"Sair", "Sair do jogo":
			pedido_sair.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if not em_exibicao():
		return
	if not (evento is InputEventKey):
		return
	var tecla := evento as InputEventKey
	if not tecla.pressed or tecla.echo:
		return
	if tecla.keycode != KEY_ESCAPE:
		return
	if creditos_em_exibicao() or opcoes_em_exibicao():
		fechar_paineis()
		focar_primeiro()
	elif modo == MODO_PAUSA:
		pedido_voltar_ao_jogo.emit()
	else:
		# No título Esc não tem o que fechar: quem fecha o jogo é o item "Sair".
		return
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ transição


func iniciar_transicao(ao_meio: Callable, ao_fim: Callable) -> void:
	if _cortina == null or not _transicao.is_empty():
		return
	_transicao = {
		"tempo": 0.0,
		"meio": ao_meio,
		"fim": ao_fim,
		"meio_feito": false,
	}
	_conteudo.visible = true
	_pintar_fundo = true
	queue_redraw()
	_cortina.visible = true
	_cortina.color = Color(COR_DO_FUNDO.r, COR_DO_FUNDO.g, COR_DO_FUNDO.b, 0.0)
	set_process(true)


func avancar_transicao(delta: float) -> void:
	if _transicao.is_empty():
		return
	_transicao["tempo"] = float(_transicao["tempo"]) + delta
	var progresso := clampf(float(_transicao["tempo"]) / TRANSICAO_S, 0.0, 1.0)
	_cortina.color = Color(_cortina.color.r, _cortina.color.g, _cortina.color.b,
			alfa_da_transicao(progresso))
	if progresso >= 0.5 and not bool(_transicao["meio_feito"]):
		# Alfa 1: a cena está invisível atrás da cortina, então é aqui que a partida nasce.
		_transicao["meio_feito"] = true
		_conteudo.visible = false
		_pintar_fundo = false
		queue_redraw()
		var ao_meio: Callable = _transicao["meio"]
		if ao_meio.is_valid():
			ao_meio.call()
	if progresso >= 1.0:
		var dados := _transicao
		_transicao = {}
		_cortina.visible = false
		var ao_fim: Callable = dados["fim"]
		if ao_fim.is_valid():
			ao_fim.call()


func transicao_em_curso() -> bool:
	return not _transicao.is_empty()


func progresso_da_transicao() -> float:
	if _transicao.is_empty():
		return 0.0
	return clampf(float(_transicao["tempo"]) / TRANSICAO_S, 0.0, 1.0)


func cortina_alfa() -> float:
	return 0.0 if _cortina == null or not _cortina.visible else _cortina.color.a


func duracao_da_transicao_ms() -> int:
	return int(round(TRANSICAO_S * 1000.0))


# Alfa da cortina em função do progresso: triângulo, 0 no começo, 1 no meio e 0 no fim. O meio
# é o instante do corte de cena.
static func alfa_da_transicao(progresso: float) -> float:
	return 1.0 - absf(clampf(progresso, 0.0, 1.0) * 2.0 - 1.0)


# ------------------------------------------------------------------ desenho


func _process(delta: float) -> void:
	if not _transicao.is_empty():
		avancar_transicao(delta)
	var tela := get_viewport_rect().size
	if not tela.is_equal_approx(_tela):
		_reposicionar()


func _reposicionar() -> void:
	var tela := get_viewport_rect().size
	if tela.x < 1.0 or tela.y < 1.0:
		return
	_tela = tela
	position = Vector2.ZERO
	size = tela
	if _conteudo == null:
		return
	_conteudo.position = Vector2.ZERO
	_conteudo.size = tela
	if _cortina != null:
		_cortina.position = Vector2.ZERO
		_cortina.size = tela
	var layout := layout_para(tela)
	if modo == MODO_PAUSA:
		_layout_da_pausa(layout)
		queue_redraw()
		return
	var regua: Rect2 = layout["regua"]
	_regua.position = regua.position
	_regua.size = regua.size
	var marca_grande: Rect2 = layout["marca_grande"]
	_marca_grande.position = marca_grande.position
	_marca_grande.size = marca_grande.size
	var botoes: Array = layout["botoes"]
	for i in _botoes.size():
		var caixa: Rect2 = botoes[i]
		(_botoes[i] as Button).position = caixa.position
		(_botoes[i] as Button).size = caixa.size
	var motivo: Rect2 = layout["motivo"]
	_motivo_label.position = motivo.position
	_motivo_label.size = motivo.size
	var rodape: Rect2 = layout["rodape"]
	_rodape.position = rodape.position
	_rodape.size = rodape.size
	var dica: Rect2 = layout["dica"]
	_dica.position = dica.position
	_dica.size = dica.size
	_posicionar_paineis(tela)
	queue_redraw()


func _layout_da_pausa(layout: Dictionary) -> void:
	var cartao: Panel = _pausa["cartao"]
	var tela: Vector2 = layout["tela"]
	var altura_botao: float = layout["altura_botao"]
	var largura := clampf(tela.x * 0.34, 320.0, 480.0)
	var pad := T.MARGEM_DIALOGO
	var altura := pad + 34.0 + T.ESPACO_3 + altura_botao * 2.0 + T.ESPACO_2 + T.ESPACO_3 + 18.0 + pad
	cartao.position = ((tela - Vector2(largura, altura)) * 0.5).round()
	cartao.size = Vector2(largura, altura)
	var x := pad
	var w := largura - pad * 2.0
	var y := pad
	(_pausa["titulo"] as Label).position = Vector2(x, y)
	(_pausa["titulo"] as Label).size = Vector2(w, 34.0)
	y += 34.0 + T.ESPACO_3
	for b in _botoes:
		(b as Button).position = Vector2(x, y)
		(b as Button).size = Vector2(w, altura_botao)
		y += altura_botao + T.ESPACO_2
	(_pausa["dica"] as Label).position = Vector2(x, y + T.ESPACO_1)
	(_pausa["dica"] as Label).size = Vector2(w, 18.0)


func _posicionar_paineis(tela: Vector2) -> void:
	var partes := _layout_do_painel(tela)
	for chave in [_creditos, _opcoes]:
		if chave.is_empty():
			continue
		(chave["painel"] as Panel).position = partes["painel"].position
		(chave["painel"] as Panel).size = partes["painel"].size
		(chave["titulo"] as Label).position = partes["titulo"].position
		(chave["titulo"] as Label).size = partes["titulo"].size
		(chave["voltar"] as Button).position = partes["voltar"].position
		(chave["voltar"] as Button).size = partes["voltar"].size
	if not _creditos.is_empty():
		(_creditos["marca"] as Control).position = partes["marca"].position
		(_creditos["marca"] as Control).size = partes["marca"].size
		(_creditos["rolagem"] as ScrollContainer).position = partes["corpo"].position
		(_creditos["rolagem"] as ScrollContainer).size = partes["corpo"].size
	if not _opcoes.is_empty():
		var corpo: Rect2 = partes["corpo"]
		(_opcoes["corpo"] as Label).position = corpo.position
		(_opcoes["corpo"] as Label).size = Vector2(corpo.size.x, minf(corpo.size.y - 100.0, 140.0))
		(_opcoes["situacao"] as Label).position = corpo.position + Vector2(0.0, 150.0)
		(_opcoes["situacao"] as Label).size = Vector2(corpo.size.x, 20.0)
		(_opcoes["alternar"] as Button).position = Vector2(corpo.position.x, corpo.position.y + 180.0)
		(_opcoes["alternar"] as Button).size = Vector2(minf(corpo.size.x, 260.0), T.ALTURA_ACAO_GRANDE)


# Medidas da tela em função do tamanho lógico do viewport. Nada aqui usa 1600 fixo: a largura e
# a altura vêm do get_viewport_rect(), então a tela cresce junto com a janela, como o HUD.
func layout_para(tela: Vector2) -> Dictionary:
	var w := maxf(tela.x, 320.0)
	var h := maxf(tela.y, 240.0)
	var margem := w * 0.055
	var coluna := clampf(w * 0.26, 300.0, 480.0)
	var altura_botao := clampf(h * 0.052, 40.0, 60.0)
	var passo := altura_botao + h * 0.014
	var topo := h * 0.47
	var botoes: Array = []
	for i in ITENS_DO_MENU.size():
		botoes.append(Rect2(margem, topo + passo * float(i), coluna, altura_botao))
	var regua_largura := w * 0.36
	var regua_y := h * 0.175
	return {
		"tela": Vector2(w, h),
		"margem": margem,
		"coluna": coluna,
		"altura_botao": altura_botao,
		"passo": passo,
		"topo": topo,
		"botoes": botoes,
		"motivo": Rect2(margem + coluna + w * 0.02, topo + passo, w * 0.30, altura_botao),
		"regua": Rect2(w * 0.5 - regua_largura * 0.5, regua_y - MARCA_DO_ALTO * 0.5,
				regua_largura, MARCA_DO_ALTO),
		"marca_grande": Rect2(w * 0.74 - MARCA_GRANDE * 0.5, h * 0.55 - MARCA_GRANDE * 0.5,
				MARCA_GRANDE, MARCA_GRANDE),
		"rodape": Rect2(margem, h - h * 0.062, w * 0.5 - margem, 18.0),
		"dica": Rect2(w * 0.5, h - h * 0.062, w * 0.5 - margem, 18.0),
	}


func _layout_do_painel(tela: Vector2) -> Dictionary:
	var largura := minf(tela.x * 0.72, 960.0)
	var altura := minf(tela.y * 0.78, 660.0)
	var painel := Rect2(((tela.x - largura) * 0.5), ((tela.y - altura) * 0.5), largura, altura)
	var pad := T.MARGEM_DIALOGO
	var titulo := Rect2(painel.position + Vector2(pad, pad), Vector2(largura - pad * 2.0 - 80.0, 34.0))
	var marca := Rect2(painel.end.x - pad - MARCA_PEQUENA, painel.position.y + pad - 8.0,
			MARCA_PEQUENA, MARCA_PEQUENA)
	var voltar := Rect2(painel.end.x - pad - 160.0, painel.end.y - pad - T.ALTURA_ACAO_GRANDE,
			160.0, T.ALTURA_ACAO_GRANDE)
	var corpo := Rect2(painel.position + Vector2(pad, pad + 34.0 + T.ESPACO_3),
			Vector2(largura - pad * 2.0, altura - pad * 2.0 - 34.0 - T.ESPACO_3
					- T.ALTURA_ACAO_GRANDE - T.ESPACO_3))
	return {"painel": painel, "titulo": titulo, "marca": marca, "voltar": voltar, "corpo": corpo}


func _draw() -> void:
	if not _pintar_fundo:
		return
	var tela := size
	if tela.x < 1.0 or tela.y < 1.0:
		return
	if modo == MODO_PAUSA:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(COR_DO_FUNDO.r, COR_DO_FUNDO.g,
				COR_DO_FUNDO.b, 0.72), true)
		_desenhar_vinheta(tela, 0.55)
		return
	_desenhar_gradiente(tela)
	_desenhar_vinheta(tela, ALFA_DA_VINHETA)


func _desenhar_gradiente(tela: Vector2) -> void:
	var altura := tela.y / float(BANDAS_DO_GRADIENTE)
	for i in BANDAS_DO_GRADIENTE:
		var t0 := float(i) / float(BANDAS_DO_GRADIENTE)
		var t1 := float(i + 1) / float(BANDAS_DO_GRADIENTE)
		var y0 := altura * float(i)
		var y1 := altura * float(i + 1)
		var c0 := Color(COR_DO_FUNDO.r, COR_DO_FUNDO.g, COR_DO_FUNDO.b, alfa_do_gradiente(t0))
		var c1 := Color(COR_DO_FUNDO.r, COR_DO_FUNDO.g, COR_DO_FUNDO.b, alfa_do_gradiente(t1))
		draw_polygon(
			PackedVector2Array([Vector2(0.0, y0), Vector2(tela.x, y0), Vector2(tela.x, y1),
					Vector2(0.0, y1)]),
			PackedColorArray([c0, c0, c1, c1]))


func _desenhar_vinheta(tela: Vector2, forca: float) -> void:
	var passo := Vector2(tela.x / float(CELULAS_DA_VINHETA.x), tela.y / float(CELULAS_DA_VINHETA.y))
	for iy in CELULAS_DA_VINHETA.y:
		for ix in CELULAS_DA_VINHETA.x:
			var p0 := Vector2(float(ix) * passo.x, float(iy) * passo.y)
			var p1 := Vector2(p0.x + passo.x, p0.y)
			var p2 := Vector2(p0.x + passo.x, p0.y + passo.y)
			var p3 := Vector2(p0.x, p0.y + passo.y)
			var a0 := alfa_da_vinheta(p0, tela) * forca
			var a1 := alfa_da_vinheta(p1, tela) * forca
			var a2 := alfa_da_vinheta(p2, tela) * forca
			var a3 := alfa_da_vinheta(p3, tela) * forca
			if maxf(maxf(a0, a1), maxf(a2, a3)) <= 0.004:
				continue
			draw_polygon(PackedVector2Array([p0, p1, p2, p3]), PackedColorArray([
				Color(COR_DO_FUNDO.r, COR_DO_FUNDO.g, COR_DO_FUNDO.b, a0),
				Color(COR_DO_FUNDO.r, COR_DO_FUNDO.g, COR_DO_FUNDO.b, a1),
				Color(COR_DO_FUNDO.r, COR_DO_FUNDO.g, COR_DO_FUNDO.b, a2),
				Color(COR_DO_FUNDO.r, COR_DO_FUNDO.g, COR_DO_FUNDO.b, a3)]))


# Alfa da cortina de gradiente em função da altura relativa: 0,92 no topo, 0,30 na parada do
# meio e 0,96 no pé. A curva tem duas retas que se encontram em PARADA_DO_MEIO.
static func alfa_do_gradiente(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	if u <= PARADA_DO_MEIO:
		return lerpf(ALFA_DO_TOPO, ALFA_DO_MEIO, u / PARADA_DO_MEIO)
	return lerpf(ALFA_DO_MEIO, ALFA_DO_PE, (u - PARADA_DO_MEIO) / (1.0 - PARADA_DO_MEIO))


# Alfa da vinheta num ponto da tela: zero no centro, 1 no canto, com a elipse normalizada pelo
# canto. Os quatro cantos medem o mesmo, e a borda do meio fica em 0,46 do valor do canto.
static func alfa_da_vinheta(ponto: Vector2, tela: Vector2) -> float:
	if tela.x < 1.0 or tela.y < 1.0:
		return 0.0
	var d := Vector2((ponto.x - tela.x * 0.5) / (tela.x * 0.5),
			(ponto.y - tela.y * 0.5) / (tela.y * 0.5))
	return clampf(pow(d.length() / sqrt(2.0), EXPOENTE_DA_VINHETA), 0.0, 1.0)
