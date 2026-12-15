extends CanvasLayer

# Números dos turnos da rota: um selo redondo no fim de cada trecho que a unidade anda até o
# fim de um turno. O número 1 é onde ela para hoje, o 2 onde para amanhã, e o último é o destino.
# O selo mora em pixels de tela, como a placa da cidade, para o número sair nítido em qualquer
# zoom e ficar preso à casa quando a câmera anda. Quem decide quais paradas existem é a simulação
# (jogo.paradas_da_rota); esta camada só posiciona e desenha.
#
# A camada é atravessável: o selo é leitura, não botão. O clique continua sendo do mapa, e o
# número não disputa o espaço do HUD nem fica por cima da placa de cidade, que nasce depois.

const T := preload("res://scripts/ui/tokens.gd")
const TemaScript := preload("res://scripts/ui/tema.gd")

const DIAMETRO := 28.0
const BORDA := 2.0
const TEXTO_DO_NUMERO := T.TEXTO_2
# O mesmo fundo escuro da placa de cidade, um pouco mais fechado: o número precisa vencer areia,
# grama e água sem sumir. A borda é o âmbar claro da linha do turno, e o número é a tinta clara
# do HUD. A cor do selo não depende do dono da unidade: rota é do jogador, e o número é sempre
# o mesmo.
const FUNDO := Color(0.1098, 0.0902, 0.0667, 0.92)
const BORDA_DO_SELO := Color(0.9412, 0.7882, 0.4824, 1.0)
const TINTA := Color(0.9529, 0.9333, 0.902, 1.0)
# O selo encosta no centro da casa: sobe 12 px, o bastante para o número ficar centrado no
# tile e o traço contínuo passar por baixo. O antigo afastamento de 30 px deixava o selo
# visivelmente alto em relação à casa.
const DESLOCAMENTO_Y := 12.0
# Casa com peça (unidade ou cidade) ganha uma folga para o selo não tapar a peça. Só a casa
# ocupada sobe; as paradas em casa vazia continuam encostadas no centro do tile.
const DESLOCAMENTO_COM_PECA := 34.0
# Abaixo do topo do HUD o selo some: ele não deve nascer atrás da barra de turno.
const TOPO_RESERVADO := 48.0

var raiz: Control = null
var _selos := {}
var _fonte: Font = null
var _estilo: StyleBoxFlat = null


func montar() -> void:
	raiz = Control.new()
	raiz.name = "RotulosDaRota"
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_fonte = TemaScript.fonte_para(TEXTO_DO_NUMERO)
	_estilo = StyleBoxFlat.new()
	_estilo.bg_color = FUNDO
	_estilo.border_color = BORDA_DO_SELO
	_estilo.set_border_width_all(int(BORDA))
	_estilo.set_corner_radius_all(int(DIAMETRO * 0.5))
	TemaScript.aplicar(raiz)


func apagar() -> void:
	for chave in _selos.keys():
		var no: Control = _selos[chave].no
		if no != null and is_instance_valid(no):
			no.queue_free()
	_selos.clear()
	if raiz != null and is_instance_valid(raiz):
		raiz.queue_free()
	raiz = null


func limpar() -> void:
	# Some com todos os selos na hora: é o que o cancelamento da rota e a troca de unidade leem
	# no mesmo quadro, sem esperar o próximo _process.
	for chave in _selos.keys():
		var no: Control = _selos[chave].no
		if no != null and is_instance_valid(no):
			no.queue_free()
	_selos.clear()


func atualizar(itens: Array, cam: Camera3D, tela: Vector2) -> void:
	# Cada item: numero, indice, mundo. O índice é a posição na rota e serve de chave para o selo
	# reaproveitado quando só a câmera mudou; o número é o turno em que a unidade para ali.
	if raiz == null:
		return
	if _fonte == null:
		_fonte = TemaScript.fonte_para(TEXTO_DO_NUMERO)
	var vistos := {}
	for item in itens:
		var indice := int(item.get("indice", -1))
		if indice < 0:
			continue
		var numero := int(item.get("numero", 0))
		vistos[indice] = true
		var selo: Dictionary = _selos.get(indice, {})
		if selo.is_empty():
			selo = _criar()
			_selos[indice] = selo
		selo.numero = numero
		var lbl: Label = selo.lbl
		var texto := str(numero)
		if String(lbl.text) != texto:
			lbl.text = texto
		var no: Control = selo.no
		if cam == null:
			no.visible = false
			continue
		var mundo: Vector3 = item.get("mundo", Vector3.ZERO)
		# Casa atrás da câmera não tem ponto na tela: unproject devolveria uma coordenada
		# espelhada e o número apareceria do lado errado do mapa.
		if cam.is_position_behind(mundo):
			no.visible = false
			continue
		var p := cam.unproject_position(mundo)
		p.y -= float(item.get("deslocamento", DESLOCAMENTO_Y))
		var pos := Vector2(round(p.x - DIAMETRO * 0.5), round(p.y - DIAMETRO * 0.5))
		# Fora da tela ou atrás da barra do topo o selo não existe para o jogador: fica
		# escondido em vez de encostar na borda e mentir sobre a casa.
		if pos.x < -DIAMETRO or pos.x > tela.x or pos.y < TOPO_RESERVADO \
				or pos.y > tela.y or (pos.y + DIAMETRO) < TOPO_RESERVADO:
			no.visible = false
			continue
		no.visible = true
		no.position = pos
	for chave in _selos.keys():
		if not vistos.has(chave):
			var velho: Control = _selos[chave].no
			if velho != null and is_instance_valid(velho):
				velho.queue_free()
			_selos.erase(chave)


func ficha() -> Array:
	# O que a suíte lê para provar o número: turno, índice na rota e retângulo na tela.
	var saida := []
	for chave in _selos.keys():
		var selo: Dictionary = _selos[chave]
		var no: Control = selo.no
		if no == null or not is_instance_valid(no):
			continue
		saida.append({"turno": int(selo.numero), "indice": int(chave),
			"texto": String(selo.lbl.text), "visivel": no.visible,
			"retangulo": Rect2(no.position, Vector2(DIAMETRO, DIAMETRO))})
	return saida


func _criar() -> Dictionary:
	var no := Control.new()
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.size = Vector2(DIAMETRO, DIAMETRO)
	raiz.add_child(no)

	var fundo := Panel.new()
	fundo.name = "Fundo"
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.add_theme_stylebox_override("panel", _estilo)
	no.add_child(fundo)

	var lbl := Label.new()
	lbl.name = "Numero"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", TEXTO_DO_NUMERO)
	lbl.add_theme_color_override("font_color", TINTA)
	if _fonte != null:
		lbl.add_theme_font_override("font", _fonte)
	no.add_child(lbl)
	return {"no": no, "lbl": lbl, "numero": 0}
