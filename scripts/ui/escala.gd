extends Node

# Escala do projeto, em um lugar só.
#
# O jogo é desenhado em unidades de 1600x900 e o motor multiplica tudo pelo fator da janela
# ("canvas_items" com aspecto "expand", ver project.godot). Em janela de verdade não há nada a
# fazer aqui: o motor cuida da conta, e o mundo compensa a sobra de largura em camera_rig.gd.
#
# Em headless não existe janela: o servidor de vídeo de mentira fica com um quadrado de 100x100
# e, com o aspecto "expand", o quadro lógico vira 1600x1600 em vez de 1600x900. O jogador nunca
# vê isso, mas as suítes de teste medem a tela pelo quadro lógico e ficariam com um alvo
# quadrado: a suíte de acessibilidade acusou um painel de altura cheia com 1600x1600, fora de
# qualquer moldura 16:9. Por isso, e só em headless, a janela é fixada no tamanho base: as provas
# passam a medir o mesmo quadro de 1600x900 que o autor vê na tela dele.
#
# O mundo 3D, porém, é desenhado na resolução real da tela: em 3166x1323 o rig fecha o fov para
# 33,6 graus e o hexe cresce 14% em relação à base. O 2D continuaria no tamanho da base, e o
# texto e os cartões encolheriam 14% em tamanho aparente, que foi a queixa que abriu este
# trabalho ("em tela cheia a interface fica pela metade"). Por isso o mesmo número que o rig usa
# para fechar o fov volta para cá, em aplicar_fator(), e vira content_scale_factor: a interface
# cresce junto com o mundo e a relação hexe/barra fica na da base, 1,68, em qualquer resolução,
# até o limite do que o HUD comporta (o teto explicado em aplicar_fator).

const LARGURA_BASE := 1600
const ALTURA_BASE := 900
# O painel mais alto do HUD é o da cidade: começa em CIDADE_Y = 72 e mede CIDADE_ALTURA = 700,
# então termina em 772 (scripts/hud.gd). O cartão de tecnologia mede 780 na base, mas não é mais
# ele quem manda neste número: encolhe para caber no pé do quadro lógico (altura_do_cartao_tec,
# em scripts/hud.gd) e o fluxograma rola na vertical. Com a janela mais larga que 16:9 o quadro
# lógico encolhe em altura (789,8 em 3166x1323) e o fator da interface não pode passar de
# 900/780 = 1,1538, senão o painel da cidade sai pela borda de baixo. Era 840 e 900/840 = 1,0714
# antes disso: o teto segurava o fator em 3166x1323 e em 3440x1440 de tela cheia, onde o mundo
# pede 1,1395, e a relação hexe/barra saía em 1,79 em vez dos 1,68 da base. O número sai da
# coluna altura_necessaria de tools/medir_escala.gd, medida com o cartão aberto em todas as
# resoluções: 772 do painel da cidade, mais 8 px de folga.
const ALTURA_NECESSARIA := 780.0
# Piso, só segurança: janela muito estreita pediria fator abaixo disto.
const FATOR_MINIMO := 0.5
# O fator mexe no quadro lógico, que mexe na razão de aspecto, que mexe no fov e no fator de
# novo. A realimentação é segura porque o fator escala as duas dimensões (o aspecto não muda, e
# o fov não muda junto), mas o arredondamento do motor deixa uma oscilação de 0,0001: a zona
# morta corta essa oscilação e o arredondamento em 1,0 devolve o 16:9 exato, sem nenhum pixel de
# diferença na base 1600x900.
const ZONA_MORTA := 0.001
# Piso de janela, em código porque o projeto não tem chave para isso: a lista de ProjectSettings
# do 4.7.2 traz viewport_width/height, window_width_override/height_override, resizable, mode e
# afins, e não existe display/window/size/min_width nem min_height (conferida com
# ProjectSettings.get_property_list()). Sem piso o jogo aceita 640x360 e o menor texto do HUD,
# TEXTO_1 = 13 unidades lógicas (scripts/ui/tokens.gd), sai com 5,2 px físicos: 13 x 0,4, a
# escala do motor em 640x360. 1280x720 é o menor 16:9 que cabe numa tela de 1366x768 com 86x48 px
# de folga e devolve 10,4 px físicos ao mesmo texto (13 x 0,8). Abaixo dele nada compensa: em 16:9
# o fator de enquadramento é 1,0 em qualquer
# tamanho, porque ele corrige a razão entre mundo e interface e não o tamanho absoluto.
const LARGURA_MINIMA := 1280
const ALTURA_MINIMA := 720

var _fator := 1.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		var janela := get_window()
		if janela != null and (janela.size.x != LARGURA_BASE or janela.size.y != ALTURA_BASE):
			janela.size = Vector2i(LARGURA_BASE, ALTURA_BASE)
	_aplicar_piso()
	_aplicar_no_motor()


# O piso vale para o jogador. Quem pede tamanho na linha de comando é ferramenta: --res=LxA é a
# captura de tela de main.gd e precisa sair no tamanho pedido, senão a foto de 640x360 sairia
# 1280x720 e a medição mentiria. tools/medir_escala.gd também desfaz o piso por conta própria
# antes de medir, e lê o valor daqui para não repetir o número.
func _aplicar_piso() -> void:
	var janela := get_window()
	if janela == null:
		return
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--res="):
			return
	if janela.min_size == Vector2i(LARGURA_MINIMA, ALTURA_MINIMA):
		return
	janela.min_size = Vector2i(LARGURA_MINIMA, ALTURA_MINIMA)


# O fator do 2D em uso: 1,0 em 16:9, 1,1395 em 3166x1323 e em 3440x1440 de tela cheia (o teto
# deixa passar), 1,0341 em 2410x1439.
func fator() -> float:
	return _fator


# Recebe o fator do mundo medido pelo rig (camera_rig.gd:fator_de_enquadramento) e aplica o que
# o HUD comporta. Idempotente: é chamada a cada quadro e só escreve quando o valor muda.
func aplicar_fator(fator_do_mundo: float) -> void:
	var janela := get_window()
	if janela == null or not is_finite(fator_do_mundo) or fator_do_mundo <= 0.0:
		return
	var do_motor := _escala_do_motor(janela.size)
	if do_motor <= 0.0:
		return
	# O fator do rig é o quanto o mundo cresceu para caber a mesma área de chão, e é a parte
	# principal. Falta a diferença entre o 2D e o 3D: o 2D do motor cresce com a menor das duas
	# dimensões, o 3D é desenhado na resolução real e, com fov vertical, cresce com a altura. Em
	# 16:9 e em tela larga as duas contas dão no mesmo; em 2410x1439 (mais estreita que 16:9) o
	# 2D cresce 1,506 e o 3D 1,599, e sem esse termo a interface encolheria 6% em relação ao
	# mundo (relação 1,787 em vez de 1,684, medido antes desta linha existir).
	var alvo := fator_do_mundo * (_escala_do_mundo(janela.size) / do_motor)
	# Teto: a altura lógica que sobra dividida pela que o painel mais alto precisa. Não é um
	# número fixo porque a altura lógica sem fator muda com o aspecto: 900 em 16:9 e em
	# 3166x1323 (teto 1,1538), 955 em 2410x1439 (teto 1,225).
	var teto := (float(janela.size.y) / do_motor) / ALTURA_NECESSARIA
	alvo = clampf(alvo, FATOR_MINIMO, teto)
	if absf(alvo - 1.0) < ZONA_MORTA:
		alvo = 1.0
	if absf(alvo - _fator) < ZONA_MORTA:
		return
	_fator = snappedf(alvo, 0.0001)
	_aplicar_no_motor()


# Escala que o motor dá ao 2D numa janela destas, em "canvas_items" com aspecto "expand": a
# menor entre largura/1600 e altura/900. É a conta que o próprio Godot faz, não uma regra nova.
func _escala_do_motor(tamanho: Vector2i) -> float:
	return minf(float(tamanho.x) / float(LARGURA_BASE), float(tamanho.y) / float(ALTURA_BASE))


# Escala em que o 3D é desenhado: a resolução real da janela. Como o fov é vertical, o que
# importa é a altura.
func _escala_do_mundo(tamanho: Vector2i) -> float:
	return float(tamanho.y) / float(ALTURA_BASE)


func _aplicar_no_motor() -> void:
	var janela := get_window()
	if janela == null:
		return
	if is_equal_approx(janela.content_scale_factor, _fator):
		return
	janela.content_scale_factor = _fator
