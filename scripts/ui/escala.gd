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

const LARGURA_BASE := 1600
const ALTURA_BASE := 900


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		return
	var janela := get_window()
	if janela == null:
		return
	if janela.size.x == LARGURA_BASE and janela.size.y == ALTURA_BASE:
		return
	janela.size = Vector2i(LARGURA_BASE, ALTURA_BASE)
