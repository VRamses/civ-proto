extends RefCounted

# Glifos de tinta do HUD.
#
# O HUD nao tinha um unico icone: a barra do topo era texto solto, o cartao de pesquisa era
# um titulo e um nome, e o aviso era uma frase. Tela sem marca se le como formulario, e
# formulario e o que faz um jogo parecer aplicativo. Estes glifos sao desenhados em codigo,
# do mesmo jeito que emblema.gd, marca.gd e retrato.gd ja desenham os seus: nada entra como
# textura, nada vem de pacote de terceiro, nada precisa de import.
#
# A grade e 16 x 16 e todo ponto se multiplica por lado / 16, entao o mesmo desenho serve a
# 14 px na barra e a 20 px num cartao sem perder a proporcao. O traco tem uma espessura so
# (1,5 na grade, nunca menos de 1 px na tela) porque e a espessura constante que faz sete
# desenhos diferentes parecerem um conjunto.
#
# O glifo e um Control: nao tem texto, nao tem foco e nao recebe clique. Quem carrega a acao
# continua sendo o botao de verdade, e o glifo so acompanha o rotulo dele.

# Nomes aceitos. Quem pedir um nome fora da lista nao desenha nada, e a barra fica sem icone
# em vez de estourar na montagem.
const NOMES := ["moeda", "ciencia", "cultura", "cidade", "povo", "avancar", "aviso"]


static func novo(nome: String, lado: float, tinta: Color) -> Control:
	return Glifo.new(nome, lado, tinta)


class Glifo extends Control:
	const GRADE := 16.0
	const TRACO := 1.5

	var nome := ""
	var lado := 16.0
	var tinta := Color.WHITE

	func _init(p_nome: String, p_lado: float, p_tinta: Color) -> void:
		nome = p_nome
		lado = maxf(p_lado, 8.0)
		tinta = p_tinta
		size = Vector2(lado, lado)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := lado / GRADE
		var w := maxf(1.0, TRACO * s)
		var centro := Vector2(8.0, 8.0) * s

		# Traco aberto ou fechado, sempre na mesma espessura e com antialias: sem antialias
		# uma diagonal de 1 px vira escada, e escada em icone de 14 px e o que denuncia o
		# desenho feito as pressas.
		var traco := func(pontos: Array, fechado: bool) -> void:
			var pa := PackedVector2Array()
			for p in pontos:
				pa.append((p as Vector2) * s)
			if fechado and pa.size() > 1:
				pa.append(pa[0])
			draw_polyline(pa, tinta, w, true)

		match nome:
			"moeda":
				# Moeda: dois circulos concentricos. Uma moeda cheia viraria borrao em 14 px;
				# o anel de dentro e o que diz "isto e uma peca" e nao "isto e um ponto".
				draw_arc(centro, 5.4 * s, 0.0, TAU, 32, tinta, w, true)
				draw_arc(centro, 2.3 * s, 0.0, TAU, 24, tinta, w, true)
			"ciencia":
				# Frasco: gargalo reto e estreito, bojo que abre, e o nivel do liquido dentro.
				# O gargalo precisa ser bem mais estreito que a base: com o pescoco quase da
				# largura do bojo o desenho lia como balde, e balde nao quer dizer ciencia.
				traco.call([Vector2(6.4, 2.4), Vector2(9.6, 2.4), Vector2(9.6, 5.2),
					Vector2(12.6, 12.8), Vector2(3.4, 12.8), Vector2(6.4, 5.2)], true)
				traco.call([Vector2(4.6, 9.8), Vector2(11.4, 9.8)], false)
			"cultura":
				# Nota: cabeca em anel, haste e bandeirola. E o unico glifo do conjunto com
				# uma curva solta, e e por isso que ele se distingue do frasco a primeira vista.
				draw_arc(Vector2(6.0, 11.2) * s, 2.1 * s, 0.0, TAU, 24, tinta, w, true)
				traco.call([Vector2(8.1, 11.2), Vector2(8.1, 3.2)], false)
				traco.call([Vector2(8.1, 3.2), Vector2(11.8, 4.2), Vector2(13.0, 6.4)], false)
			"cidade":
				# Silhueta de tres corpos com uma torre alta no meio: le como aglomerado, nao
				# como um predio so.
				traco.call([Vector2(2.6, 13.4), Vector2(2.6, 6.6), Vector2(5.6, 6.6),
					Vector2(5.6, 9.0), Vector2(8.0, 9.0), Vector2(8.0, 3.4),
					Vector2(11.0, 3.4), Vector2(11.0, 9.0), Vector2(13.4, 9.0),
					Vector2(13.4, 13.4)], false)
			"povo":
				# Bandeira: mastro e galhardete. Marca de "outro povo", nao de "voce".
				traco.call([Vector2(4.2, 2.6), Vector2(4.2, 13.4)], false)
				traco.call([Vector2(4.2, 3.2), Vector2(12.4, 5.2), Vector2(4.2, 7.2)], true)
			"avancar":
				# Chevron: avancar. A tecla N continua escrita no rotulo do botao; o glifo
				# nao substitui a promessa de teclado, ele so da direcao ao olho.
				draw_polyline(PackedVector2Array([Vector2(6.4, 3.8) * s, Vector2(11.4, 8.0) * s,
					Vector2(6.4, 12.2) * s]), tinta, maxf(1.0, 1.8 * s), true)
			"aviso":
				# Exclamacao: haste grossa e ponto cheio. O ponto cheio e o que faz o aviso
				# chamar atencao sem precisar de cor.
				traco.call([Vector2(8.0, 3.2), Vector2(8.0, 10.2)], false)
				draw_circle(Vector2(8.0, 12.6) * s, 1.05 * s, tinta)
			"felicidade":
				# Rosto: anel, dois olhos cheios e o arco da boca. E o unico glifo com cara, e
				# e por isso que ele nao se confunde com a moeda, que tambem e um anel: a moeda
				# tem um segundo anel dentro, o rosto tem olhos e boca. O arco vai de 0,35 a
				# PI - 0,35 radiano, que no Godot (y para baixo) e a metade de baixo do circulo.
				draw_arc(centro, 5.6 * s, 0.0, TAU, 32, tinta, w, true)
				draw_circle(Vector2(6.2, 6.2) * s, 0.85 * s, tinta)
				draw_circle(Vector2(9.8, 6.2) * s, 0.85 * s, tinta)
				draw_arc(Vector2(8.0, 8.6) * s, 2.5 * s, 0.35, PI - 0.35, 16, tinta, w, true)
