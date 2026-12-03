extends RefCounted
# Névoa de guerra no estilo do Civ V, pintada na superfície do terreno.
#
# Três estados de casa, como em docs/estudio/28-contrato-fase-15.md, seção 4: casa em visão não leva
# tinta, casa explorada fora de visão fica escurecida por multiplicação e casa desconhecida fica
# coberta. A cobertura e a memória são pintadas no fragmento do próprio terreno, em
# shaders/terreno.gdshader: a casa coberta pinta a superfície dela, parede do degrau e cume
# incluídos, então nada da casa atravessa a tinta e nada flutua acima do terreno.
#
# A chapa plana que fazia esse papel foi reprovada em 03/12/2026. Ela pousava acima do pior relevo
# para não ser cortada, e com isso a parede do degrau entre duas casas de alturas diferentes sobrava
# acima da tinta: o campo de névoa lia como mosaico com rejunte brilhante, de 0,7% a 6,97% dos pixels
# do recorte medido. Não existe mais plano, MultiMesh, vértice nem deslocamento de câmera aqui.
#
# O que este arquivo guarda é o estado, numa imagem de duas bandas do tamanho do mapa:
# - canal R: estado da casa, DESCONHECIDA (0), EXPLORADA (128) ou EM_VISAO (255);
# - canal G: o tom próprio da casa, sorteado pela coordenada e gravado aqui para o shader não repetir
#   a conta de hash. É o que separa uma casa coberta da vizinha sem desenhar aresta.
# O shader amostra essa imagem pela casa que chega no UV do vértice, e por isso as cores e os raios
# moram neste arquivo e viajam para o material como parâmetro: a prova lê o parâmetro do material
# para saber que o shader recebeu o mesmo número que está aqui, do mesmo jeito que hex_grid.gd
# espelha as constantes do terreno.
#
# A parte pura (estado_da_casa, cor_da_casa, jitter_da_casa, tom_da_casa, contar_por_tinta) não toca
# em nó de cena e roda no headless.

const TERRENO := preload("res://scripts/hex_grid.gd")

const R := TERRENO.R
# Raio inscrito do hexágono de topo pontudo, que é o divisor da métrica no shader: a aresta fica em
# 1,0 e a conta da tinta não precisa saber de ângulo.
const INRAIO := TERRENO.SQRT3 * 0.5 * R
# Onde o corpo chapado termina e o anel de contorno começa. O anel é a única coisa que separa uma
# casa coberta da vizinha, então ele mora na borda: 1,5% do raio, uns 1,3 pixel no zoom de perto.
const RAIO_DO_MIOLO := R * 0.985

# Os três estados, gravados no canal R da imagem de névoa. Os valores são 0, 128 e 255 para caberem
# num byte e caírem longe das fronteiras de comparação do shader (0,25 e 0,75 em 0 a 1).
const DESCONHECIDA := 0
const EXPLORADA := 128
const EM_VISAO := 255

# Corpo da casa coberta, em espaço linear. É o tom mais escuro da tela e ele não recebe luz: o shader
# zera o albedo e escreve a tinta na emissão, então relevo, cume, árvore e mar da casa somem.
const COR_DESCONHECIDA := Color(0.015, 0.0165, 0.0195)
# O anel de contorno é o corpo vezes este fator: continua escuro o bastante para ler como névoa e
# claro o bastante para o olho achar a aresta de cada casa do mosaico.
const FATOR_DO_ANEL := 2.6
const COR_DO_ANEL := Color(0.039, 0.0429, 0.0507)
# Memória: multiplica a cor do terreno que já era conhecido, sem esconder o relevo.
const COR_EXPLORADA := Color(0.62, 0.64, 0.68)
# Metade da faixa de tom de cada casa coberta, em fração do tom do corpo.
const JITTER_MAXIMO := 0.02

var _largura := 0
var _altura := 0
# Estado de cada casa em byte, na mesma ordem da imagem: é o que a comparação do atualizar lê sem
# passar pelo Image a cada casa.
var _estado := PackedByteArray()
var _imagem: Image
var _textura: ImageTexture
var _material: ShaderMaterial
var _contagem := {"desconhecida": 0, "explorada": 0, "visivel": 0}


func construir(grade) -> void:
	# Monta a imagem do tamanho do mapa, toda desconhecida, e a textura que vai para o shader.
	# Chamar de novo refaz a imagem do zero, sem duplicar nada: não existe nó de cena aqui.
	_largura = int(grade.width)
	_altura = int(grade.height)
	_estado = PackedByteArray()
	_estado.resize(_largura * _altura)
	_imagem = Image.create(_largura, _altura, false, Image.FORMAT_RG8)
	for linha in range(_altura):
		for coluna in range(_largura):
			_pintar(Vector2i(coluna, linha), DESCONHECIDA)
	_textura = ImageTexture.create_from_image(_imagem)
	var casas := 0
	for tile in grade.tiles.values():
		if bool(grade.has_tile(tile.pos)):
			casas += 1
	_contagem = {"desconhecida": casas, "explorada": 0, "visivel": 0}


func atualizar(grade, visivel: Dictionary, explorado: Dictionary) -> void:
	# Reescreve só a casa que mudou de estado, e só manda a imagem para a placa de vídeo quando alguma
	# mudou: a digital de main.gd já segura a chamada, e esta comparação segura o upload.
	if grade == null or _imagem == null:
		return
	var mudou := false
	var contagem := {"desconhecida": 0, "explorada": 0, "visivel": 0}
	for linha in range(_altura):
		for coluna in range(_largura):
			var p := Vector2i(coluna, linha)
			if not bool(grade.has_tile(p)):
				continue
			var novo := DESCONHECIDA
			if visivel.has(p):
				novo = EM_VISAO
				contagem["visivel"] += 1
			elif explorado.has(p):
				novo = EXPLORADA
				contagem["explorada"] += 1
			else:
				contagem["desconhecida"] += 1
			if _estado[p.y * _largura + p.x] != novo:
				_pintar(p, novo)
				mudou = true
	_contagem = contagem
	if mudou:
		_textura.update(_imagem)


func ligar(material: Material) -> void:
	# Entrega o estado e as tintas ao material do terreno e liga a pintura. Sem material não há o que
	# ligar: a névoa é o próprio terreno, então quem não tem o shader do terreno não tem névoa.
	_empurrar(material, 1.0)


func desligar(material: Material) -> void:
	# Devolve o terreno intacto: com zero o shader não entra na pintura e o quadro fica igual ao de
	# antes da névoa existir, byte por byte. O estado continua na imagem para religar sem refazer.
	_empurrar(material, 0.0)


func _empurrar(material: Material, ligada: float) -> void:
	var m := material as ShaderMaterial
	if m == null or _textura == null:
		return
	_material = m
	m.set_shader_parameter("nevoa_estado", _textura)
	m.set_shader_parameter("nevoa_tamanho", Vector2(float(_largura), float(_altura)))
	m.set_shader_parameter("nevoa_cor_desconhecida", vetor_de(COR_DESCONHECIDA))
	m.set_shader_parameter("nevoa_cor_anel", vetor_de(COR_DO_ANEL))
	m.set_shader_parameter("nevoa_cor_explorada", vetor_de(COR_EXPLORADA))
	m.set_shader_parameter("nevoa_raio_da_casa", R)
	m.set_shader_parameter("nevoa_raio_do_miolo", RAIO_DO_MIOLO)
	m.set_shader_parameter("nevoa_jitter_maximo", JITTER_MAXIMO)
	m.set_shader_parameter("nevoa_ligada", ligada)


static func vetor_de(cor: Color) -> Vector3:
	# As tintas viajam como vec3 linear, sem o hint source_color do shader: se fossem Color com
	# source_color, o motor converteria de sRGB para linear e a cor chegaria escura duas vezes.
	return Vector3(cor.r, cor.g, cor.b)


# --- estado, sem cena -------------------------------------------------------

func estado_da_casa(p: Vector2i) -> int:
	if p.x < 0 or p.y < 0 or p.x >= _largura or p.y >= _altura:
		return DESCONHECIDA
	return int(_estado[p.y * _largura + p.x])


static func cor_do_estado(estado: int) -> Color:
	# Tinta que o shader usa para o estado: branco é o neutro da memória, porque a casa em visão não
	# leva tinta nenhuma. Função pura de propósito, para a prova medir a tinta sem cena.
	if estado == EM_VISAO:
		return Color(1, 1, 1)
	if estado == EXPLORADA:
		return COR_EXPLORADA
	return COR_DESCONHECIDA


func cor_da_casa(p: Vector2i) -> Color:
	return cor_do_estado(estado_da_casa(p))


static func jitter_da_casa(p: Vector2i) -> float:
	# Tom da casa coberta, em fração do tom do corpo: sai de uma conta com as coordenadas, sem estado
	# e sem sorteio, então a mesma casa devolve sempre o mesmo tom em qualquer execução. O valor vai
	# para o canal G da imagem, e é o shader que o aplica.
	var n := (p.x * 73856093) ^ (p.y * 19349663)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	var fracao := float(n & 0xffff) / 65535.0
	return (fracao * 2.0 - 1.0) * JITTER_MAXIMO


func tom_da_casa(p: Vector2i) -> Color:
	# O multiplicador de tom que o shader aplica à tinta da casa: um cinza em volta do branco, que não
	# muda a matiz nem o alfa.
	var j := 1.0 + jitter_da_casa(p)
	return Color(j, j, j, 1.0)


func contar_por_tinta() -> Dictionary:
	# Sai da última varredura do atualizar, então nunca discorda do que está na imagem.
	return _contagem.duplicate()


# --- acessores da imagem ----------------------------------------------------

func imagem() -> Image:
	return _imagem


func textura() -> ImageTexture:
	return _textura


func tamanho() -> Vector2i:
	return Vector2i(_largura, _altura)


func material() -> ShaderMaterial:
	return _material


func _pintar(p: Vector2i, estado: int) -> void:
	# Grava o estado no canal R e o tom no canal G. O tom é quantizado em oito bits de propósito: o
	# shader o lê de volta e não existe nada entre um valor e o seguinte.
	_estado[p.y * _largura + p.x] = estado
	_imagem.set_pixel(p.x, p.y, Color8(estado, _canal_do_tom(p), 0))


func _canal_do_tom(p: Vector2i) -> int:
	# O canal G guarda o tom em 0 a 255 com o zero no meio da faixa, então o shader devolve o mesmo
	# desvio com uma conta só: (G / 255) * 2 - 1, vezes JITTER_MAXIMO.
	var fracao := (jitter_da_casa(p) / JITTER_MAXIMO + 1.0) * 0.5
	return int(round(clampf(fracao, 0.0, 1.0) * 255.0))
