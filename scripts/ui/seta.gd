extends RefCounted

# Seta de abrir e fechar, desenhada em codigo.
#
# O cabecalho de cada bloco da lista de producao virou botao, e botao que esconde linha precisa
# dizer em que estado esta. A saida facil era um caractere no rotulo ("v", ">"), e ela custa
# caro: o caractere muda de largura entre fontes, cai no meio da linha de base e aparece na
# leitura de tela como uma letra solta antes do titulo. Aqui a seta e forma, nao texto: nao
# entra no rotulo, nao e lida como palavra e nao depende da fonte do tema.
#
# O desenho segue a mesma regra dos glifos de scripts/ui/icones.gd: grade quadrada, uma
# espessura de traco so, tudo em codigo, nada de textura e nada de pacote de terceiro. A grade
# e 12 x 12 e a seta aponta para a direita quando o bloco esta fechado e para baixo quando esta
# aberto, que e a convencao de lista de arquivos e de acordeao em toda interface.
#
# O nó e um Control: nao tem texto, nao tem foco e nao recebe clique. Quem carrega a acao e o
# botao que o contem.

const GRADE := 12.0
const TRACO := 1.6


static func nova(aberta: bool, lado: float, tinta: Color) -> Control:
	return Seta.new(aberta, lado, tinta)


class Seta extends Control:
	var aberta := false
	var lado := 12.0
	var tinta := Color.WHITE

	func _init(p_aberta: bool, p_lado: float, p_tinta: Color) -> void:
		aberta = p_aberta
		lado = maxf(p_lado, 8.0)
		tinta = p_tinta
		size = Vector2(lado, lado)
		custom_minimum_size = Vector2(lado, lado)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := lado / GRADE
		var w := maxf(1.0, TRACO * s)
		# Duas diagonais de 1 px sem antialias viram escada, e escada em 12 px e o que denuncia
		# o desenho feito as pressas. O traco e fino, suavizado e unico nos dois estados: o que
		# muda e para onde ele aponta, nao o peso.
		var pontos := PackedVector2Array()
		if aberta:
			pontos.append(Vector2(3.0, 4.5) * s)
			pontos.append(Vector2(6.0, 7.5) * s)
			pontos.append(Vector2(9.0, 4.5) * s)
		else:
			pontos.append(Vector2(4.5, 3.0) * s)
			pontos.append(Vector2(7.5, 6.0) * s)
			pontos.append(Vector2(4.5, 9.0) * s)
		draw_polyline(pontos, tinta, w, true)
