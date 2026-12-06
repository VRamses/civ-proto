extends Control
# Tela de título do Civ Proto.
#
# A tela de título abre sem partida nenhuma atrás: quem monta o mundo de abertura é o
# scripts/main.gd, com semente fixa, e a partida só nasce quando o jogador escolhe "Nova
# partida" ou "Continuar". Este nó desenha a cortina de gradiente, a vinheta, a marca, o nome
# do jogo e a coluna de cinco itens, e não conhece a simulação: ele só emite pedido.
#
# O gradiente e a vinheta são desenhados em código, no _draw deste Control, sem textura e sem
# arquivo de imagem: são 72 faixas horizontais para o gradiente e 48 x 27 células para a
# vinheta, com alfa calculado por função pura (alfa_do_gradiente e alfa_da_vinheta), o que
# deixa o teste medir a curva sem depender de pixel.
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
# A tela de Opções é a mesma tela de Configurações da partida, então ela fala as duas línguas
# do HUD: a chave que mudou (o main aplica e grava) e o som do clique.
signal pedido_configuracao(chave: String, valor: Variant)
signal pedido_som(evento: String)

const MARCA := preload("res://scripts/ui/marca.gd")
const T := preload("res://scripts/ui/tokens.gd")
const CONFIGURACOES := preload("res://scripts/ui/configuracoes.gd")
const CONFIG := preload("res://scripts/ui/config.gd")

const MODO_TITULO := "titulo"

# Os cinco itens da tela de título, na ordem em que aparecem. "Continuar" é o único que pode
# ficar desabilitado, e o motivo fica escrito ao lado dele.
const ITENS_DO_MENU := ["Nova partida", "Continuar", "Opções", "Créditos", "Sair"]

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
# O fundo do título é o FUNDO do jogo, não um literal: na direção B ele vale #1C1711.
const COR_DO_FUNDO := T.FUNDO
# O gradiente tem três paradas: escuro no alto, mais claro na altura do horizonte e escuro de
# novo no pé. A parada do meio não pode ser fraca: com 0,30 de alfa o mapa de trás atravessava a
# coluna do menu e as linhas de sobreposição do mapa apareciam por baixo do texto.
const PARADA_DO_MEIO := 0.56
const ALFA_DO_TOPO := 0.92
const ALFA_DO_MEIO := 0.74
const ALFA_DO_PE := 0.96
# Tamanhos de projeto da marca, em pixels: o do alto da tela e o dos créditos. São os mesmos de
# marca.TAMANHOS.
const MARCA_DO_TOPO := 96.0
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

# Até 06/12/2026 "Opções" era um cartão com um botão de tela cheia e um parágrafo listando o que
# não existia: som, idioma, teclas, escala de texto, qualidade gráfica. O texto confessava o
# buraco em vez de tapá-lo, e quem abria a tela do título não achava volume nem gráfico em lugar
# nenhum, porque os ajustes de verdade só moravam dentro da partida. Agora o item abre a mesma
# tela de Configurações da partida (scripts/ui/configuracoes.gd), com a mesma tabela de ajustes,
# o mesmo arquivo em user://config.cfg e as mesmas dez linhas: som, tela e gráficos.

var modo := MODO_TITULO
var tem_salvo := false
var caminho_do_salvo := CAMINHO_PADRAO
# A marca do alto fica sobre o degradê escuro do título: usa a tinta clara de topo. A dos
# créditos fica sobre papel e continua na tinta escura (ver _montar_creditos).
var cor_da_marca := T.TINTA_DO_TOPO

var _motivo := ""
var _tela := Vector2.ZERO
var _conteudo: Control
var _marca: Control
var _marca_pequena: Control
var _botoes: Array = []
var _creditos: Dictionary = {}
# O objeto de configurações, entregue pelo main em definir_config() antes de montar. Se ninguém
# entregar, a tela cria o dela: ConfigScript.new() já lê o arquivo, então o valor que aparece é
# o salvo de qualquer jeito, e a prova headless roda sem o main.
var config = null
var _tela_config = null
var _cortina: ColorRect
var _pintar_fundo := true
var _transicao: Dictionary = {}

# ------------------------------------------------------------------ montagem


func montar() -> void:
	if _conteudo != null:
		return
	name = "Titulo"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	_conteudo = Control.new()
	_conteudo.name = "Conteudo"
	_conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_conteudo)
	_montar_titulo()
	_reposicionar()
	set_process(true)


func _montar_titulo() -> void:
	# A tela tem duas coisas e nada mais: a marca no alto e a coluna de itens. O que saiu daqui
	# saiu por decisão do dono do projeto, em 04/12/2026: a régua atravessada no alto, o marca
	# d'água gigante atrás do menu, o rodapé com a versão, a linha de atalhos ("Setas escolhem ·
	# Enter confirma · Esc volta"), o motivo escrito ao lado do Continuar e o nome do jogo escrito
	# embaixo da marca. A abertura sem palavra escrita é a decisão que fecha o desenho: o símbolo
	# do jogo fica, e ele é o mesmo que vai ser o ícone do executável.
	_marca = MARCA.new()
	_marca.name = "Marca"
	_marca.modo = "marca"
	_marca.cor = Color(cor_da_marca.r, cor_da_marca.g, cor_da_marca.b, 0.92)
	_marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conteudo.add_child(_marca)

	for item in ITENS_DO_MENU:
		var botao := _criar_botao(String(item), String(item))
		botao.name = String(item)
		_conteudo.add_child(botao)
		_botoes.append(botao)

	_montar_creditos()
	_montar_configuracoes()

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
	# Esta marca fica sobre o papel do cartão, não sobre o degradê: tinta escura, não a do topo.
	_marca_pequena.cor = Color(T.TEXTO.r, T.TEXTO.g, T.TEXTO.b, 0.9)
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

	var voltar := _criar_botao("Voltar", "Voltar", true)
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


func _montar_configuracoes() -> void:
	# Uma superfície de ajustes só no jogo inteiro: a tela da partida e a do título são o mesmo
	# nó, montado por este mesmo script. Ela entra como filha do título, e não do _conteudo,
	# porque tem cortina própria de tela cheia e precisa continuar de pé durante a transição.
	# O nó nasce fora do _conteudo, então some no fechar() e no fechar_paineis() como os outros.
	_tela_config = CONFIGURACOES.new()
	_tela_config.name = "Configuracoes"
	_tela_config.config = config if config != null else CONFIG.new()
	_tela_config.alterado.connect(_ao_alterar_configuracao)
	_tela_config.pedido_fechar.connect(fechar_opcoes)
	add_child(_tela_config)
	# Só depois de entrar na árvore: o tema tipográfico não se aplica a nó fora dela.
	_tela_config.montar()


# O main é o dono do estado dos ajustes e entrega o objeto pronto antes de a tela nascer, para
# que a tela do título e a da partida leiam o mesmo arquivo e o mesmo valor.
func definir_config(novo) -> void:
	config = novo
	if _tela_config != null:
		_tela_config.config = novo
		_tela_config.atualizar()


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


func _criar_botao(texto: String, item: String, sobre_papel := false) -> Button:
	# Botão de menu: fundo de controle, borda fina, rótulo centrado e altura de ação grande. O
	# foco é o anel de 3 px da paleta, desenhado fora da borda para não encostar no rótulo; é o
	# único indicador de foco desde 04/12/2026, quando o sublinhado âmbar saiu da tela.
	# O anel muda de tinta com a superfície: claro sobre a cortina escura do título, escuro sobre
	# o papel dos cartões. A tinta clara do topo some sobre o papel e a escura some sobre a
	# cortina, então cada botão leva a tinta do fundo em que está.
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", T.TEXTO_DESTAQUE)
	b.add_theme_color_override("font_color", T.TEXTO)
	b.add_theme_color_override("font_hover_color", T.TEXTO)
	b.add_theme_color_override("font_pressed_color", T.TEXTO)
	b.add_theme_color_override("font_focus_color", T.TEXTO)
	# Em 04/12/2026 a paleta virou papel claro, e o cartão deixou de ser a placa mais escura da
	# tela: apagado com CARTAO virava o elemento mais claro e mais chamativo da janela, com
	# 15,41:1 contra o fundo, enquanto o ocre do item habilitado fica bem mais baixo. O item
	# desabilitado volta a ler como ausência com a placa BORDA, que mede 1,35:1 contra o fundo,
	# e com a tinta fraca do topo, que mede 7,20:1 sobre essa placa.
	b.add_theme_color_override("font_disabled_color", T.TINTA_FRACA_DO_TOPO)

	var parado := _estilo(T.CONTROLE, T.BORDA)
	var sobre := _estilo(T.CONTROLE_ALTO, T.BORDA_DE_FOCO)
	var pressionado := _estilo(T.CONTROLE, T.AMBAR)
	# O item desabilitado fica mais escuro que os habilitados e sem borda: ele precisa ler como
	# ausência, não como o item em destaque da coluna. A placa escura é a BORDA desde a virada
	# para o papel claro, e não o CARTAO, que agora é o papel.
	var apagado := _estilo(T.BORDA, T.SEM_BORDA, 0)
	var foco := StyleBoxFlat.new()
	foco.bg_color = T.SEM_FUNDO
	# A tinta do anel é opaca: o alfa de 0,5 do TINTA_DO_ANEL derrubava o contraste do anel para
	# 1,06:1 sobre o fundo do título.
	var tinta_do_anel := T.TEXTO if sobre_papel else T.TINTA_DO_TOPO
	foco.border_color = tinta_do_anel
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


# Abre a tela de título com o estado do save. O "Continuar" desabilitado não ganha texto ao
# lado: o item fica apagado e o tooltip diz o que falta, sem caminho. "user://partida.json" é
# endereço interno de arquivo e não texto de jogo; o caminho continua no campo caminho_do_salvo,
# que é quem carrega o save de verdade.
func mostrar(tem_salvo_: bool, caminho := CAMINHO_PADRAO) -> void:
	tem_salvo = tem_salvo_
	caminho_do_salvo = caminho
	_motivo = "" if tem_salvo else "sem partida salva"
	var botao := botao_por_texto("Continuar")
	if botao != null:
		botao.disabled = not tem_salvo
		botao.tooltip_text = "" if tem_salvo else _motivo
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
		_mostrar_a_coluna(false)


func mostrar_opcoes() -> void:
	# "Opções" abre a tela de Configurações de verdade: som, tela e gráficos. A coluna do menu
	# some atrás dela para não ficar dois grupos de botões vivos no mesmo Tab.
	if _tela_config == null:
		return
	fechar_paineis()
	_mostrar_a_coluna(false)
	_tela_config.abrir()


func fechar_opcoes() -> void:
	if _tela_config == null:
		return
	_tela_config.visible = false
	_mostrar_a_coluna(true)
	# O foco volta para o item que abriu a tela: quem fechou Opções e aperta Esc de novo espera
	# sair do menu, não pular para "Nova partida".
	var opcoes := botao_por_texto("Opções")
	if opcoes != null:
		opcoes.grab_focus()


func tela_de_configuracoes():
	return _tela_config


func _ao_alterar_configuracao(chave: String, valor: Variant) -> void:
	# A ordem importa: o main aplica o ajuste (e grava o arquivo) antes de o clique soar, senão
	# o jogador ouve o volume antigo justamente no clique que muda o volume.
	pedido_configuracao.emit(chave, valor)
	pedido_som.emit("clique")


# Painel aberto esconde a coluna de itens e a marca: quem manda no quadro é o diálogo. Sem isto
# os cinco itens do menu continuavam aparecendo por dentro do cartão das opções, e o dono leu
# como texto vazando na tela (04/12/2026). Voltar ou Esc devolve a coluna.
func _mostrar_a_coluna(visivel: bool) -> void:
	if modo != MODO_TITULO:
		return
	if _marca != null:
		_marca.visible = visivel
	for b in _botoes:
		if b is CanvasItem:
			(b as CanvasItem).visible = visivel


func fechar_paineis() -> void:
	if not _creditos.is_empty():
		_creditos["painel"].visible = false
	if _tela_config != null:
		_tela_config.visible = false
	_mostrar_a_coluna(true)


func creditos_em_exibicao() -> bool:
	return not _creditos.is_empty() and bool(_creditos["painel"].visible)


func opcoes_em_exibicao() -> bool:
	return _tela_config != null and _tela_config.em_exibicao()


func texto_dos_creditos() -> String:
	return CREDITOS_TEXTO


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
			pedido_continuar.emit()
		"Opções":
			mostrar_opcoes()
		"Créditos":
			mostrar_creditos()
		"Voltar":
			fechar_paineis()
			focar_primeiro()
		"Sair":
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
	if opcoes_em_exibicao():
		# A tela de Configurações trata o Esc dela e devolve o foco ao item que a abriu. Este
		# caminho é a rede de segurança para o evento que chega aqui sem passar por lá.
		fechar_opcoes()
	elif creditos_em_exibicao():
		fechar_paineis()
		focar_primeiro()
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
	var marca: Rect2 = layout["marca"]
	if _marca != null:
		_marca.position = marca.position
		_marca.size = marca.size
	var botoes: Array = layout["botoes"]
	for i in _botoes.size():
		var caixa: Rect2 = botoes[i]
		(_botoes[i] as Button).position = caixa.position
		(_botoes[i] as Button).size = caixa.size
	_posicionar_paineis(tela)
	queue_redraw()


func _posicionar_paineis(tela: Vector2) -> void:
	var partes := _layout_do_painel(tela)
	# _layout_do_painel devolve retângulo em coordenada de TELA, e todo filho do cartão (título,
	# corpo, marca, rolagem, botões) é posicionado DENTRO dele. Por isso cada posição é a da tela
	# menos a origem do painel: sem essa subtração o conteúdo andava a margem duas vezes e o
	# parágrafo das opções vazava pela direita do cartão, que é o defeito de 04/12/2026.
	var origem: Vector2 = partes["painel"].position
	if not _creditos.is_empty():
		(_creditos["painel"] as Panel).position = partes["painel"].position
		(_creditos["painel"] as Panel).size = partes["painel"].size
		(_creditos["titulo"] as Label).position = partes["titulo"].position - origem
		(_creditos["titulo"] as Label).size = partes["titulo"].size
		(_creditos["voltar"] as Button).position = partes["voltar"].position - origem
		(_creditos["voltar"] as Button).size = partes["voltar"].size
		(_creditos["marca"] as Control).position = partes["marca"].position - origem
		(_creditos["marca"] as Control).size = partes["marca"].size
		(_creditos["rolagem"] as ScrollContainer).position = partes["corpo"].position - origem
		(_creditos["rolagem"] as ScrollContainer).size = partes["corpo"].size
	# A tela de Configurações não entra aqui: ela é ancorada em tela cheia e centraliza a própria
	# carta em 1600x900 por conta própria (scripts/ui/configuracoes.gd:74-78).


# Medidas da tela em função do tamanho lógico do viewport. Nada aqui usa 1600 fixo: a largura e
# a altura vêm do get_viewport_rect(), então a tela cresce junto com a janela, como o HUD.
#
# A composição é a marca no alto e a coluna de itens no centro, e nada mais. O símbolo do jogo
# fica centrado no eixo da tela, na faixa de 10% da altura, e nenhuma palavra o acompanha: o nome
# escrito saiu em 04/12/2026. O pé da tela também ficou vazio, porque a versão e a linha de atalhos
# saíram na mesma rodada. Os itens ficam centrados nos dois eixos porque a coluna encostada na
# margem esquerda lia como barra lateral de aplicativo, não como abertura de jogo.
func layout_para(tela: Vector2) -> Dictionary:
	var w := maxf(tela.x, 320.0)
	var h := maxf(tela.y, 240.0)
	var coluna := clampf(w * 0.24, 320.0, 420.0)
	var altura_botao := clampf(h * 0.052, 40.0, 60.0)
	var passo := altura_botao + h * 0.014
	# O bloco é centrado de verdade: a altura do conjunto é a dos cinco itens menos um passo, e o
	# primeiro item começa na metade da sobra. A marca fica acima, na faixa de 10% da altura, sem
	# disputar espaço com o menu.
	var altura_do_bloco := passo * float(ITENS_DO_MENU.size() - 1) + altura_botao
	var topo := (h - altura_do_bloco) * 0.5
	var esquerda := (w - coluna) * 0.5
	var botoes: Array = []
	for i in ITENS_DO_MENU.size():
		botoes.append(Rect2(esquerda, topo + passo * float(i), coluna, altura_botao))
	var lado := minf(MARCA_DO_TOPO, w * 0.12)
	return {
		"tela": Vector2(w, h),
		"coluna": coluna,
		"altura_botao": altura_botao,
		"passo": passo,
		"topo": topo,
		"marca": Rect2(w * 0.5 - lado * 0.5, h * 0.10, lado, lado),
		"botoes": botoes,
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
