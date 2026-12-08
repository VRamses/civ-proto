extends Control
## Retrato de lider: busto de perfil em chapas, desenhado em codigo.
##
## Sem sprite, sem textura e sem fonte de icone: tudo sai de draw_colored_polygon,
## draw_polygon, draw_circle, draw_arc, draw_line e draw_rect.
##
## O rosto nao tem olhos nem boca: a leitura vem da silhueta (testa, nariz, queixo,
## nuca, ombro), do adorno de cabeca e da massa de cabelo e barba. Sao tres valores
## dentro do busto: luz no rosto, meio na sombra do maxilar e no pescoco, sombra
## escura sob o queixo e na gola. A cor do povo fica na placa (12 por cento) e na
## roupa, nunca no rosto, para a medida de contraste nao depender do desenho.
##
## Oito silhuetas fechadas em SILHUETAS mudam a forma do povo, nao so o adorno:
## largura do maxilar, projecao do queixo e do nariz, grossura e altura do pescoco,
## largura e inclinacao do ombro, massa de cabelo e de barba.
##
## Proporcoes fixas, em fracao do lado, medidas no preset `ereto` (valem para 96, 128 e
## 192 px, e a escala de cada silhueta multiplica em torno de CENTRO):
##   cranio .............. y 0,196 a 0,502, nuca em x 0,312
##   centro do cranio .... (0,470; 0,400)
##   testa ............... (0,578; 0,250)
##   ponta do nariz ...... (nariz, 0,388), nariz de 0,572 a 0,676 entre os oito
##   queixo .............. (queixo, 0,466), queixo de 0,552 a 0,650 entre os oito
##   labio ............... 0,042 atras da ponta do nariz
##   nuca ................ (0,312; 0,398)
##   pescoco ............. y 0,400 a 0,700, largura 0,170 x pescoco, de 0,150 a 0,211
##   gola da roupa ....... y 0,664 a 0,724
##   ombro ............... y 0,792 a 0,840, frente em x de 0,776 a 0,936
##   medalhao ............ centro (0,795; 0,795), raio 0,155, emblema 0,105
## A cabeca ocupa 0,306 do lado em altura e de 0,328 a 0,364 em largura, entao o rosto
## fica com 59 px de altura num lado de 192 px.

const EMBLEMA := preload("res://scripts/ui/emblema.gd")

## Vocabulario fechado de silhuetas. Cada povo usa uma: a forma do busto e da
## cabeca, nao so o adorno, muda de povo para povo.
const SILHUETAS := {
	"esguio": {
				"escala": 1.02, "mandibula": 0.352, "queixo": 0.618, "nariz": 0.640,
		"pescoco": 0.88, "gola_y": 0.712, "ombro": 0.824, "ombro_y": 0.826,
		"ombro_atras_y": 0.770, "cabelo": 0.22, "barba": 0.0,
	},
	"marcial": {
				"escala": 1.16, "mandibula": 0.462, "queixo": 0.650, "nariz": 0.676,
		"pescoco": 1.12, "gola_y": 0.664, "ombro": 0.936, "ombro_y": 0.792,
		"ombro_atras_y": 0.742, "cabelo": 0.44, "barba": 0.0,
	},
	"compacto": {
				"escala": 1.11, "mandibula": 0.418, "queixo": 0.590, "nariz": 0.612,
		"pescoco": 1.18, "gola_y": 0.696, "ombro": 0.896, "ombro_y": 0.792,
		"ombro_atras_y": 0.752, "cabelo": 0.90, "barba": 0.0,
	},
	"ereto": {
				"escala": 1.06, "mandibula": 0.372, "queixo": 0.566, "nariz": 0.588,
		"pescoco": 0.96, "gola_y": 0.680, "ombro": 0.876, "ombro_y": 0.800,
		"ombro_atras_y": 0.736, "cabelo": 0.56, "barba": 0.0,
	},
	"curvado": {
				"escala": 1.03, "mandibula": 0.348, "queixo": 0.628, "nariz": 0.656,
		"pescoco": 0.92, "gola_y": 0.724, "ombro": 0.776, "ombro_y": 0.840,
		"ombro_atras_y": 0.792, "cabelo": 0.34, "barba": 0.0,
	},
	"sereno": {
				"escala": 1.13, "mandibula": 0.430, "queixo": 0.552, "nariz": 0.572,
		"pescoco": 1.04, "gola_y": 0.672, "ombro": 0.824, "ombro_y": 0.804,
		"ombro_atras_y": 0.750, "cabelo": 0.26, "barba": 0.0,
	},
	"robusto": {
				"escala": 1.08, "mandibula": 0.440, "queixo": 0.646, "nariz": 0.668,
		"pescoco": 1.24, "gola_y": 0.708, "ombro": 0.916, "ombro_y": 0.820,
		"ombro_atras_y": 0.762, "cabelo": 0.62, "barba": 0.0,
	},
	"barbado": {
				"escala": 1.04, "mandibula": 0.396, "queixo": 0.578, "nariz": 0.600,
		"pescoco": 1.00, "gola_y": 0.690, "ombro": 0.804, "ombro_y": 0.832,
		"ombro_atras_y": 0.772, "cabelo": 0.50, "barba": 1.0,
	},
}

const ADORNOS := ["veu", "coroa", "coroa_de_louros", "diadema", "turbante", "gorro",
	"chapeu_de_aba", "penacho"]

## As oito cores dos povos, copiadas de data/sim/povos.json na mesma ordem do arquivo. E a
## paleta de onde `por_semente` sorteia, para um retrato por semente so usar cor que existe
## no jogo. `tools/teste_retrato.gd` confere a lista contra o JSON: cor nova no dado sem esta
## lista quebra a prova em vez de aparecer um retrato cinza na tela.
const PALETA_DOS_POVOS := [
	"#45c4c0", "#cf5f5a", "#4cb97c", "#6e9fe4", "#a68ce6", "#de8f49", "#b96ba6", "#d8c468",
]

# ------------------------------------------------ proporcoes (fracao do lado)

const CENTRO := Vector2(0.470, 0.400)
const PLACA_RAIO := 0.12
const PLACA_ALFA := 0.12
const PLACA_BORDA_ALFA := 0.45
const MEDALHAO_X := 0.795
const MEDALHAO_Y := 0.795
const MEDALHAO_RAIO := 0.155
const MEDALHAO_ALFA := 0.92
const EMBLEMA_RAIO := 0.105
const PESCOCO_TOPO := 0.400
const PESCOCO_ATRAS := 0.370
const PESCOCO_LARGURA := 0.170

# ------------------------------------------------------------- os tres valores

const TOM_LUZ := Color(0.945, 0.906, 0.839)
const TOM_MEIO := Color(0.796, 0.733, 0.635)
const TOM_SOMBRA := Color(0.533, 0.478, 0.407)
const TOM_CABELO := Color(0.239, 0.255, 0.286)
const TOM_CONTORNO := Color(0.169, 0.173, 0.188)
const COR_MEDALHAO := Color(0.086, 0.102, 0.122)

var cor: Color = Color(0.647, 0.647, 0.647)
var emblema: String = "losango_vazado"
var adorno: String = "coroa"
var silhueta: String = "ereto"


func _draw() -> void:
	var lado := minf(size.x, size.y)
	if lado <= 0.0:
		return
	desenhar(self, (size - Vector2(lado, lado)) * 0.5, lado, cor, adorno, emblema, silhueta)


static func validar_adorno(nome: String) -> bool:
	return ADORNOS.has(nome)


static func validar_silhueta(nome: String) -> bool:
	return SILHUETAS.has(nome)


static func perfil(nome: String) -> Dictionary:
	return SILHUETAS.get(nome, SILHUETAS["ereto"])


## Desenha o retrato inteiro: placa tingida, busto e medalhao com emblema.
##
## `retrato_id` liga o PNG renderizado no GPU (assets/retratos/<id>.png). O desenho em
## vetor continua valendo como reserva: sem PNG, ou com o PNG faltando no pacote, o cartao
## mostra o busto vetorial de antes em vez de um buraco.
##
## `humor` troca a chapa: `raiva`, `desconfiado` ou `amigo` leem <id>_<humor>.png, e qualquer
## outro valor cai na chapa de rosto parado. Como a troca e so de arquivo, um humor que ainda
## nao foi gerado nao deixa buraco: aparece a chapa neutra.
static func desenhar(alvo: CanvasItem, canto: Vector2, lado: float, cor: Color, adorno: String,
		emblema: String, silhueta: String = "ereto", retrato_id: String = "",
		humor: String = "") -> void:
	var p := perfil(silhueta)
	var traco := clampf(lado * 0.011, 1.0, 2.5)
	_placa(alvo, canto, lado, cor, traco)
	var foto := textura(retrato_id, humor)
	if foto != null:
		# Recuo de 2 % para a borda da placa continuar aparecendo em volta do busto.
		var recuo := lado * 0.02
		alvo.draw_texture_rect(foto, Rect2(canto + Vector2(recuo, recuo),
			Vector2(lado - recuo * 2.0, lado - recuo * 2.0)), false)
	else:
		_corpo(alvo, canto, lado, cor, p, adorno, traco, false)
	_medalhao(alvo, canto, lado, cor, emblema, traco)


static var _texturas := {}

## Os humores de rosto que podem ter chapa propria. Vocabulario fechado: um humor fora desta
## lista nao tem arquivo, e `humor_da_faixa` nunca devolve um nome que nao esteja aqui.
const HUMORES: Array[String] = ["raiva", "desconfiado", "amigo"]

## A faixa de opiniao da diplomacia vira humor de rosto. `hostil` e raiva, `cauteloso` e
## desconfianca, `cordial` e `aliado` dividem o rosto aberto porque a 168 px nao cabe um passo
## a mais de sorriso, e `neutro` fica sem sufixo, na chapa de rosto parado.
const HUMOR_POR_FAIXA := {
	"hostil": "raiva",
	"cauteloso": "desconfiado",
	"neutro": "",
	"cordial": "amigo",
	"aliado": "amigo",
}


## O humor que a faixa de opiniao pede. Faixa desconhecida devolve vazio, que e a chapa parada:
## a placa prefere um rosto neutro a um buraco.
static func humor_da_faixa(faixa: String) -> String:
	return String(HUMOR_POR_FAIXA.get(faixa, ""))


## O humor do rosto na placa da diplomacia: guerra declarada manda mais que a faixa, porque
## quem esta em guerra com voce nao pode aparecer de rosto cordial por estar com opiniao 20.
static func humor_da_relacao(faixa: String, guerra: bool) -> String:
	if guerra:
		return "raiva"
	return humor_da_faixa(faixa)


## Textura do retrato renderizado, ou null quando o lider nao tem PNG. Com `humor`, procura
## primeiro a chapa daquele humor e cai na chapa de rosto parado quando ela nao existe.
static func textura(retrato_id: String, humor: String = "") -> Texture2D:
	if retrato_id.is_empty():
		return null
	var chave := retrato_id + "|" + humor
	if _texturas.has(chave):
		return _texturas[chave]
	var achada: Texture2D = null
	if not humor.is_empty():
		var com_humor := "res://assets/retratos/%s_%s.png" % [retrato_id, humor]
		if ResourceLoader.exists(com_humor):
			achada = load(com_humor) as Texture2D
	if achada == null:
		var caminho := "res://assets/retratos/%s.png" % retrato_id
		if ResourceLoader.exists(caminho):
			achada = load(caminho) as Texture2D
	_texturas[chave] = achada
	return achada


## Prova de silhueta: o mesmo desenho numa cor so, para a forma ser conferida sem
## cor, sem placa e sem emblema. Serve para provar que o povo e reconhecivel pela
## silhueta, do mesmo jeito que o lider de um jogo de estrategia.
static func so_silhueta(alvo: CanvasItem, canto: Vector2, lado: float, tinta: Color,
		adorno: String, silhueta: String) -> void:
	var p := perfil(silhueta)
	var traco := clampf(lado * 0.011, 1.0, 2.5)
	_corpo(alvo, canto, lado, tinta, p, adorno, traco, true)


# ------------------------------------------------- retrato por semente e medida

## Gravador de desenho: recebe as mesmas chamadas que um CanvasItem receberia, anota a caixa
## de tudo que seria pintado e repassa para o alvo quando existe. Existe para medir a
## geometria do adorno sem abrir janela: em `--headless` o desenho nao produz pixel, mas as
## coordenadas que o codigo pede ao CanvasItem continuam sendo numeros que se pode conferir.
class Pincel:
	var alvo: CanvasItem = null
	var caixa := Rect2()
	var _tem := false

	func vazia() -> bool:
		return not _tem

	func _anotar(ponto: Vector2) -> void:
		if _tem:
			caixa = caixa.expand(ponto)
		else:
			caixa = Rect2(ponto, Vector2.ZERO)
			_tem = true

	# Traco tem espessura: o ponto vale meia largura para cada lado, senao a caixa da borda
	# do chapeu sai menor do que a tinta que aparece na tela.
	func _anotar_traco(ponto: Vector2, largura: float) -> void:
		var m := maxf(largura, 0.0) * 0.5
		_anotar(ponto - Vector2(m, m))
		_anotar(ponto + Vector2(m, m))

	func draw_colored_polygon(poligono: PackedVector2Array, cor: Color) -> void:
		for ponto in poligono:
			_anotar(ponto)
		if alvo != null:
			alvo.draw_colored_polygon(poligono, cor)

	func draw_polyline(pontos: PackedVector2Array, cor: Color, largura: float = -1.0,
			antialiased: bool = false) -> void:
		for ponto in pontos:
			_anotar_traco(ponto, maxf(largura, 1.0))
		if alvo != null:
			alvo.draw_polyline(pontos, cor, largura, antialiased)

	func draw_line(de: Vector2, ate: Vector2, cor: Color, largura: float = -1.0,
			antialiased: bool = false) -> void:
		_anotar_traco(de, maxf(largura, 1.0))
		_anotar_traco(ate, maxf(largura, 1.0))
		if alvo != null:
			alvo.draw_line(de, ate, cor, largura, antialiased)

	func draw_arc(centro: Vector2, raio: float, inicio: float, fim: float, pontos: int,
			cor: Color, largura: float = -1.0, antialiased: bool = false) -> void:
		var passos := maxi(pontos, 2)
		for k in passos:
			var ang := lerpf(inicio, fim, float(k) / float(passos - 1))
			_anotar_traco(centro + Vector2(cos(ang), sin(ang)) * raio, maxf(largura, 1.0))
		if alvo != null:
			alvo.draw_arc(centro, raio, inicio, fim, pontos, cor, largura, antialiased)

	func draw_circle(centro: Vector2, raio: float, cor: Color) -> void:
		_anotar(centro - Vector2(raio, raio))
		_anotar(centro + Vector2(raio, raio))
		if alvo != null:
			alvo.draw_circle(centro, raio, cor)


## Mistura da semente em inteiro nao negativo. Aritmetica inteira propria, de proposito: o
## `hash()` do motor muda com a versao, e o retrato sorteado por semente precisa ser o mesmo
## em qualquer maquina e em qualquer versao do Godot. A mistura e a lowbias32: sem ela, com
## sementes pequenas o resto da divisao andava de um em um e so davam oito combinacoes.
static func _misturar(valor: int) -> int:
	var x := (valor + 0x9E37) & 0x7FFFFFFF
	x = (x ^ (x >> 15)) & 0x7FFFFFFF
	x = (x * 0x2C1B3C6D) & 0x7FFFFFFF
	x = (x ^ (x >> 12)) & 0x7FFFFFFF
	x = (x * 0x297A2D39) & 0x7FFFFFFF
	return (x ^ (x >> 15)) & 0x7FFFFFFF


## O gancho do retrato por semente: a mesma semente devolve sempre a mesma combinacao de cor,
## adorno, emblema e silhueta, tudo tirado do vocabulario fechado do arquivo. Serve para a
## tela de partida nova, que sorteia lider pela semente: sem isso o rosto mudava de povo a
## cada redesenho.
static func por_semente(semente: int) -> Dictionary:
	var s := _misturar(semente)
	var cor := Color.from_string(String(PALETA_DOS_POVOS[s % PALETA_DOS_POVOS.size()]),
		Color(0.647, 0.647, 0.647))
	s = _misturar(s + 1)
	var adorno := String(ADORNOS[s % ADORNOS.size()])
	s = _misturar(s + 1)
	var emblema := String(EMBLEMA.FORMAS[s % EMBLEMA.FORMAS.size()])
	s = _misturar(s + 1)
	var nomes: Array = SILHUETAS.keys()
	var silhueta := String(nomes[s % nomes.size()])
	return {"cor": cor, "adorno": adorno, "emblema": emblema, "silhueta": silhueta}


## A caixa do adorno em pixels, medida no desenho de verdade: o `Pincel` recebe as mesmas
## chamadas que o CanvasItem receberia. Antes desta funcao a caixa do adorno so existia na
## leitura do codigo, e um chapeu de aba larga podia sair da placa sem ninguem medir.
static func caixa_do_adorno(canto: Vector2, lado: float, adorno: String,
		silhueta: String = "ereto") -> Rect2:
	var p := perfil(silhueta)
	var tons := _tons(Color(0.647, 0.647, 0.647))
	var traco := clampf(lado * 0.011, 1.0, 2.5)
	var pincel := Pincel.new()
	_adorno(pincel, canto, lado, p, adorno, tons, traco, float(p["escala"]))
	return pincel.caixa


static func _corpo(alvo: CanvasItem, canto: Vector2, lado: float, cor: Color, p: Dictionary,
		adorno: String, traco: float, monocromatico: bool) -> void:
	var tons := _tons_unico(cor) if monocromatico else _tons(cor)
	var esc := float(p["escala"])
	# Pescoco antes da roupa: assim a gola, desenhada depois, cobre o fundo do pescoco e a
	# emenda some. Na ordem antiga o pescoco atravessava a gola e o fundo reto dele cortava a
	# faixa escura em duas, que era o degrau que fazia o busto parecer um pino de xadrez.
	_pescoco(alvo, canto, lado, p, tons, traco, esc)
	_roupa(alvo, canto, lado, p, tons, traco)
	_cabeca(alvo, canto, lado, p, tons, traco, esc)
	# O plano lateral do rosto e desenhado antes do cabelo: ele vai ate a nuca e o cabelo
	# cobre o pedaco de tras. Na ordem antiga ele precisava parar no meio da face para nao
	# apagar a massa de cabelo, e parando ali virava uma faixa clara de cada lado, ou seja,
	# uma atadura atravessada na cara.
	_sombra_do_rosto(alvo, canto, lado, p, tons, esc)
	_cabelo(alvo, canto, lado, p, tons, esc)
	if float(p["barba"]) > 0.0:
		_barba(alvo, canto, lado, p, tons, traco, esc)
	_adorno(alvo, canto, lado, p, adorno, tons, traco, esc)


static func _tons(cor: Color) -> Dictionary:
	return {
		"luz": TOM_LUZ,
		"meio": TOM_MEIO,
		"sombra": TOM_SOMBRA,
		"cabelo": TOM_CABELO,
		"contorno": TOM_CONTORNO,
		"roupa": cor,
		"roupa_sombra": cor.darkened(0.40),
		"roupa_escura": cor.darkened(0.56),
		"roupa_luz": cor.lightened(0.30),
	}


static func _tons_unico(tinta: Color) -> Dictionary:
	var tons := {}
	for chave in ["luz", "meio", "sombra", "cabelo", "contorno", "roupa", "roupa_sombra",
			"roupa_escura", "roupa_luz"]:
		tons[chave] = tinta
	return tons


# ------------------------------------------------------------------- as chapas

# Placa: retangulo arredondado na cor do povo a 12 por cento, com borda de 1 px.
static func _placa(alvo: CanvasItem, canto: Vector2, lado: float, cor: Color, traco: float) -> void:
	var placa := _retangulo_arredondado(canto, Vector2(lado, lado), lado * PLACA_RAIO, 14)
	alvo.draw_colored_polygon(placa, Color(cor.r, cor.g, cor.b, PLACA_ALFA))
	alvo.draw_polyline(_fechar(placa), Color(cor.r, cor.g, cor.b, PLACA_BORDA_ALFA), 1.0, true)
	# Borda superior mais clara: a placa precisa de um plano de luz proprio, senao a
	# placa e o ombro se confundem quando a cor do povo e escura.
	alvo.draw_line(_pt(canto, lado, 0.16, 0.012), _pt(canto, lado, 0.84, 0.012),
		Color(cor.r, cor.g, cor.b, 0.22), 1.0, true)
	if traco <= 0.0:
		return


# Roupa: o busto visto de perfil, peito para a frente e costas para tras. A massa e
# a cor do povo, a sombra interna e a cor escurecida e a gola leva o valor escuro.
static func _roupa(alvo: CanvasItem, canto: Vector2, lado: float, p: Dictionary,
		tons: Dictionary, traco: float) -> void:
	var gy := float(p["gola_y"])
	var ox := float(p["ombro"])
	var oy := float(p["ombro_y"])
	var ay := float(p["ombro_atras_y"])
	var ombro := PackedVector2Array([
		_pt(canto, lado, 0.004, 0.884),
		_pt(canto, lado, 0.044, 0.800),
		_pt(canto, lado, 0.108, ay),
		_pt(canto, lado, 0.302, gy - 0.014),
		_pt(canto, lado, 0.600, gy - 0.014),
		_pt(canto, lado, 0.700, gy + 0.032),
		_pt(canto, lado, ox - 0.070, oy - 0.028),
		_pt(canto, lado, ox, oy),
		_pt(canto, lado, ox + 0.026, oy + 0.058),
		_pt(canto, lado, 0.952, 0.880),
		_pt(canto, lado, 0.910, 0.996),
		_pt(canto, lado, 0.090, 0.996),
	])
	_chapa(alvo, ombro, tons["roupa"], traco)
	# Sombra das costas: a luz vem da frente, entao a borda de tras do ombro fica no valor
	# escuro. Faixa estreita colada na borda, senao o busto vira uma chapa de duas cores.
	var costas := PackedVector2Array([
		_pt(canto, lado, 0.004, 0.884),
		_pt(canto, lado, 0.044, 0.800),
		_pt(canto, lado, 0.108, ay),
		_pt(canto, lado, 0.250, gy + 0.006),
		_pt(canto, lado, 0.290, 0.996),
		_pt(canto, lado, 0.120, 0.996),
	])
	_chapa(alvo, costas, tons["roupa_sombra"], traco)
	# Gola: faixa escura no alto, que separa o ombro do pescoco e da o valor escuro.
	var gola := PackedVector2Array([
		_pt(canto, lado, 0.302, gy - 0.016),
		_pt(canto, lado, 0.600, gy - 0.016),
		_pt(canto, lado, 0.680, gy + 0.030),
		_pt(canto, lado, 0.430, gy + 0.030),
	])
	_chapa(alvo, gola, tons["roupa_escura"], traco)
	# Fio de luz no ombro: separa o busto da placa quando a cor e escura.
	alvo.draw_line(_pt(canto, lado, 0.108, ay), _pt(canto, lado, 0.302, gy - 0.014),
		tons["roupa_luz"], maxf(1.0, traco * 0.9), true)
	alvo.draw_line(_pt(canto, lado, 0.700, gy + 0.032), _pt(canto, lado, ox, oy),
		tons["roupa_luz"], maxf(1.0, traco * 0.9), true)
	alvo.draw_polyline(_fechar(ombro), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)


# Pescoco: trapézio que nasce sob o maxilar e alarga sobre a gola. Recebe o valor
# meio na frente e o valor escuro na sombra sob o queixo.
static func _pescoco(alvo: CanvasItem, canto: Vector2, lado: float, p: Dictionary,
		tons: Dictionary, traco: float, esc: float) -> void:
	var gy := float(p["gola_y"])
	var largura := PESCOCO_LARGURA * float(p["pescoco"])
	var atras := PESCOCO_ATRAS
	var pescoco := PackedVector2Array([
		_pt(canto, lado, atras, PESCOCO_TOPO),
		_pt(canto, lado, atras + largura, PESCOCO_TOPO),
		_pt(canto, lado, atras + largura + 0.022, gy + 0.018),
		_pt(canto, lado, atras - 0.026, gy + 0.018),
	])
	_chapa(alvo, pescoco, tons["meio"], traco)
	# Sombra do queixo: a luz vem de cima, entao o alto do pescoco fica escuro. A faixa
	# acompanha a mandibula inclinada em vez de ser um retangulo deitado, senao le como
	# coleira; e desce ate abaixo do maxilar, para o pescoco nao ficar chapado.
	var sombra := PackedVector2Array([
		_pt(canto, lado, atras - 0.002, 0.500),
		_pt(canto, lado, atras + largura + 0.002, 0.472),
		_pt(canto, lado, atras + largura + 0.002, 0.524),
		_pt(canto, lado, atras - 0.002, 0.556),
	])
	_chapa(alvo, sombra, tons["sombra"], traco)
	alvo.draw_polyline(_fechar(pescoco), tons["contorno"], maxf(1.0, traco * 0.8), true)


static func _cabeca(alvo: CanvasItem, canto: Vector2, lado: float, p: Dictionary,
		tons: Dictionary, traco: float, esc: float) -> void:
	var contorno := contorno_da_cabeca(canto, lado, p)
	alvo.draw_colored_polygon(contorno, tons["luz"])
	alvo.draw_polyline(_fechar(contorno), tons["contorno"], maxf(1.0, traco * 0.9), true)


## Contorno do cranio e do rosto de perfil, em pixels, na ordem: topo, testa, nariz,
## labio, queixo, mandibula, nuca. Publico porque a prova de silhueta e o validador
## conferem a mesma forma que o desenho usa.
##
## O perfil e montado a partir da ponta do nariz: o labio fica 0,042 atras dela e o queixo
## 0,022 atras. Sem essa ordem o queixo sai na frente do nariz e o rosto vira bico de pato.
## Os pontos de controle passam por Catmull-Rom: com aresta viva, quinze pontos em 60 px
## viram uma serra de 1 px e o rosto parece recortado com tesoura de picotar.
static func contorno_da_cabeca(canto: Vector2, lado: float, p: Dictionary) -> PackedVector2Array:
	var esc := float(p["escala"])
	var n := float(p["nariz"])
	var q := float(p["queixo"])
	var base := [
		Vector2(0.440, 0.196),
		Vector2(0.524, 0.206),
		Vector2(0.578, 0.250),
		Vector2(0.604, 0.314),
		# Sobrancelha presa ao nariz: com x fixo, em povo de nariz pequeno a sobrancelha
		# ficava na frente da ponta do nariz e o perfil ganhava um degrau no olho.
		Vector2(minf(0.594, n - 0.010), 0.346),
		Vector2(minf(0.612, n - 0.002), 0.366),
		Vector2(n, 0.388),
		# Labio e queixo em quatro pontos, com um unico vinco: os seis pontos alternados de
		# antes davam tres degraus em 11 px e o queixo saia serrilhado.
		Vector2(n - 0.026, 0.402),
		Vector2(n - 0.034, 0.414),
		Vector2(n - 0.028, 0.428),
		Vector2(q, 0.466),
		Vector2(0.586, 0.486),
		Vector2(0.542, 0.502),
		Vector2(float(p["mandibula"]), 0.494),
		Vector2(0.336, 0.468),
		Vector2(0.312, 0.398),
		Vector2(0.320, 0.306),
		Vector2(0.376, 0.226),
	]
	var pontos := []
	for pto in base:
		pontos.append(_escala_pt(canto, lado, esc, pto))
	return _catmull(pontos, 5)


# Catmull-Rom fechado: curva que passa por todos os pontos de controle. Serve para o
# contorno do rosto, onde a diferenca entre nariz, labio e queixo tem de ser curva e nao
# degrau, senao o perfil de 192 px fica serrilhado.
static func _catmull(pontos: Array, amostras: int) -> PackedVector2Array:
	var saida := PackedVector2Array()
	var total := pontos.size()
	if total < 3:
		for pto in pontos:
			saida.append(pto)
		return saida
	for i in total:
		var p0: Vector2 = pontos[(i - 1 + total) % total]
		var p1: Vector2 = pontos[i]
		var p2: Vector2 = pontos[(i + 1) % total]
		var p3: Vector2 = pontos[(i + 2) % total]
		for k in amostras:
			var t := float(k) / float(amostras)
			var t2 := t * t
			var t3 := t2 * t
			saida.append(0.5 * (2.0 * p1 + (p2 - p0) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3))
	return saida


# Cabelo: massa cheia sobre o alto e a nuca do cranio, com a linha da testa no meio.
# Nao e um anel em volta do cranio: anel deixa o topo da cabeca claro no meio e o busto
# vira careca com faixa de tenis. O contorno de fora passa por cima do cranio, a linha de
# dentro e o cabelo que termina na testa, na orelha e na nuca.
static func _cabelo(alvo: CanvasItem, canto: Vector2, lado: float, p: Dictionary,
		tons: Dictionary, esc: float) -> void:
	var centro := _escala_pt(canto, lado, esc, CENTRO)
	var massa := float(p["cabelo"])
	var fora := 1.0 + (0.030 + 0.050 * massa)
	var dentro := 1.0 - (0.060 + 0.080 * massa)
	var borda := [
		Vector2(0.336, 0.468), Vector2(0.312, 0.398), Vector2(0.320, 0.306),
		Vector2(0.376, 0.226), Vector2(0.440, 0.196), Vector2(0.524, 0.206),
		Vector2(0.572, 0.248),
	]
	var testa := [
		Vector2(0.540, 0.272), Vector2(0.474, 0.288), Vector2(0.404, 0.314),
		Vector2(0.354, 0.358), Vector2(0.340, 0.410), Vector2(0.336, 0.458),
	]
	var capa := PackedVector2Array()
	for pto in borda:
		var esc_pt: Vector2 = _escala_pt(canto, lado, esc, pto)
		capa.append(centro + (esc_pt - centro) * fora)
	for pto in testa:
		var esc_pt: Vector2 = _escala_pt(canto, lado, esc, pto)
		capa.append(centro + (esc_pt - centro) * dentro)
	alvo.draw_colored_polygon(capa, tons["cabelo"])
	alvo.draw_polyline(_fechar(capa), Color(tons["contorno"], 0.35), 1.0, true)
	if massa > 0.55:
		var mecha := PackedVector2Array([
			_escala_pt(canto, lado, esc, Vector2(0.302, 0.386)),
			_escala_pt(canto, lado, esc, Vector2(0.262, 0.436)),
			_escala_pt(canto, lado, esc, Vector2(0.256, 0.536)),
			_escala_pt(canto, lado, esc, Vector2(0.300, 0.578)),
			_escala_pt(canto, lado, esc, Vector2(0.322, 0.470)),
		])
		alvo.draw_colored_polygon(mecha, tons["cabelo"])


# Plano lateral do rosto: a parte de tras da face, do templo ao angulo da mandibula, fica no
# valor meio, e a frente (testa, nariz, labio, queixo) fica no claro. A divisa entre os dois
# corre para tras, do templo ao maxilar, e nao no meio da cara: faixa vertical no meio deixava
# uma tira clara de cada lado do meio tom, e o rosto lia como atadura atravessada. O poligono
# vai ate a nuca porque o cabelo, desenhado depois, cobre a sobra.
static func _sombra_do_rosto(alvo: CanvasItem, canto: Vector2, lado: float, p: Dictionary,
		tons: Dictionary, esc: float) -> void:
	var forma := PackedVector2Array([
		_escala_pt(canto, lado, esc, Vector2(0.486, 0.296)),
		_escala_pt(canto, lado, esc, Vector2(0.428, 0.284)),
		_escala_pt(canto, lado, esc, Vector2(0.372, 0.312)),
		_escala_pt(canto, lado, esc, Vector2(0.338, 0.374)),
		_escala_pt(canto, lado, esc, Vector2(0.346, 0.442)),
		_escala_pt(canto, lado, esc, Vector2(0.398, 0.480)),
		_escala_pt(canto, lado, esc, Vector2(0.478, 0.488)),
		_escala_pt(canto, lado, esc, Vector2(0.542, 0.474)),
		_escala_pt(canto, lado, esc, Vector2(0.560, 0.428)),
		_escala_pt(canto, lado, esc, Vector2(0.532, 0.382)),
		_escala_pt(canto, lado, esc, Vector2(0.512, 0.336)),
	])
	_chapa(alvo, forma, tons["meio"], 1.4)


# Barba: massa escura colada no maxilar, do costeleta ao queixo, com o bigode junto
# ao labio. E o que separa o Brasil dos outros sete na silhueta.
static func _barba(alvo: CanvasItem, canto: Vector2, lado: float, p: Dictionary,
		tons: Dictionary, traco: float, esc: float) -> void:
	var queixo := float(p["queixo"])
	var barba := PackedVector2Array([
		_escala_pt(canto, lado, esc, Vector2(0.428, 0.398)),
		_escala_pt(canto, lado, esc, Vector2(0.452, 0.470)),
		_escala_pt(canto, lado, esc, Vector2(0.512, 0.512)),
		_escala_pt(canto, lado, esc, Vector2(0.596, 0.520)),
		_escala_pt(canto, lado, esc, Vector2(queixo + 0.010, 0.492)),
		_escala_pt(canto, lado, esc, Vector2(queixo + 0.014, 0.462)),
		_escala_pt(canto, lado, esc, Vector2(0.640, 0.440)),
		_escala_pt(canto, lado, esc, Vector2(0.628, 0.432)),
		_escala_pt(canto, lado, esc, Vector2(0.606, 0.452)),
		_escala_pt(canto, lado, esc, Vector2(0.548, 0.462)),
		_escala_pt(canto, lado, esc, Vector2(0.474, 0.442)),
	])
	alvo.draw_colored_polygon(barba, tons["cabelo"])
	alvo.draw_polyline(_fechar(barba), Color(tons["contorno"], 0.75), maxf(1.0, traco * 0.7), true)


# ------------------------------------------------------------------- adornos

## O mesmo desenho do adorno, mas num alvo qualquer que responda as chamadas de desenho: com
## o `Pincel` daqui ele so mede a caixa, e com um CanvasItem de verdade ele pinta.
static func _adorno(alvo, canto: Vector2, lado: float, p: Dictionary,
		adorno: String, tons: Dictionary, traco: float, esc: float) -> void:
	match adorno:
		"veu":
			_veu(alvo, canto, lado, tons, traco, esc)
		"coroa":
			_coroa(alvo, canto, lado, tons, traco, esc)
		"coroa_de_louros":
			_coroa_de_louros(alvo, canto, lado, tons, traco, esc)
		"diadema":
			_diadema(alvo, canto, lado, tons, traco, esc)
		"turbante":
			_turbante(alvo, canto, lado, tons, traco, esc)
		"gorro":
			_gorro(alvo, canto, lado, tons, traco, esc)
		"chapeu_de_aba":
			_chapeu_de_aba(alvo, canto, lado, tons, traco, esc)
		"penacho":
			_penacho(alvo, canto, lado, tons, traco, esc)


# Nemes do Egito: faixa listrada que cobre o cranio, com a aba larga caindo atras,
# sobre as costas. De perfil a leitura vem do pano que desce da nuca, nao do rosto.
static func _veu(alvo, canto: Vector2, lado: float, tons: Dictionary,
		traco: float, esc: float) -> void:
	var centro := _escala_pt(canto, lado, esc, CENTRO)
	var banda := PackedVector2Array()
	var dentro := PackedVector2Array()
	for k in 13:
		var ang := deg_to_rad(lerpf(184.0, 346.0, float(k) / 12.0))
		banda.append(centro + Vector2(cos(ang), sin(ang)) * lado * 0.236 * esc)
	for k in 13:
		var ang := deg_to_rad(lerpf(346.0, 184.0, float(k) / 12.0))
		dentro.append(centro + Vector2(cos(ang), sin(ang)) * lado * 0.196 * esc)
	var pano := banda + dentro
	alvo.draw_colored_polygon(pano, tons["roupa"])
	alvo.draw_polyline(_fechar(pano), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)
	for k in 2:
		var r := (0.206 + 0.010 * float(k)) * lado * esc
		alvo.draw_arc(centro, r, deg_to_rad(188.0), deg_to_rad(342.0), 32,
			tons["roupa_escura"], maxf(1.0, traco * 0.7), true)
	# Aba de tras: pano que cai da nuca sobre as costas.
	var aba := PackedVector2Array([
		_escala_pt(canto, lado, esc, Vector2(0.288, 0.356)),
		_escala_pt(canto, lado, esc, Vector2(0.246, 0.386)),
		_escala_pt(canto, lado, esc, Vector2(0.232, 0.560)),
		_escala_pt(canto, lado, esc, Vector2(0.286, 0.660)),
		_escala_pt(canto, lado, esc, Vector2(0.330, 0.600)),
		_escala_pt(canto, lado, esc, Vector2(0.318, 0.470)),
	])
	alvo.draw_colored_polygon(aba, tons["roupa_sombra"])
	alvo.draw_polyline(_fechar(aba), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)
	for k in 2:
		var y := 0.440 + 0.060 * float(k)
		alvo.draw_line(_escala_pt(canto, lado, esc, Vector2(0.244, y)),
			_escala_pt(canto, lado, esc, Vector2(0.310, y + 0.016)),
			tons["roupa_luz"], maxf(1.0, traco * 0.7), true)


# Coroa fechada do Brasil: faixa com pontas, dois arcos de frente para tras, globo e
# cruz no alto. De perfil os arcos aparecem como um arco so, visto de lado.
static func _coroa(alvo, canto: Vector2, lado: float, tons: Dictionary,
		traco: float, esc: float) -> void:
	var faixa := PackedVector2Array([
		_escala_pt(canto, lado, esc, Vector2(0.298, 0.238)),
		_escala_pt(canto, lado, esc, Vector2(0.400, 0.216)),
		_escala_pt(canto, lado, esc, Vector2(0.512, 0.212)),
		_escala_pt(canto, lado, esc, Vector2(0.612, 0.236)),
		_escala_pt(canto, lado, esc, Vector2(0.616, 0.286)),
		_escala_pt(canto, lado, esc, Vector2(0.512, 0.258)),
		_escala_pt(canto, lado, esc, Vector2(0.400, 0.262)),
		_escala_pt(canto, lado, esc, Vector2(0.302, 0.286)),
	])
	alvo.draw_colored_polygon(faixa, tons["roupa"])
	for k in 3:
		var x: float = 0.330 + 0.140 * float(k)
		var topo := _escala_pt(canto, lado, esc, Vector2(x, 0.170 if k > 0 else 0.182))
		var base_esq := _escala_pt(canto, lado, esc, Vector2(x - 0.036, 0.246))
		var base_dir := _escala_pt(canto, lado, esc, Vector2(x + 0.036, 0.246))
		alvo.draw_colored_polygon(PackedVector2Array([topo, base_dir, base_esq]), tons["roupa"])
		alvo.draw_circle(topo, lado * 0.016 * esc, tons["roupa_luz"])
	alvo.draw_arc(_escala_pt(canto, lado, esc, Vector2(0.460, 0.330)), 0.166 * lado * esc,
		deg_to_rad(-142.0), deg_to_rad(-38.0), 24, tons["roupa_luz"], maxf(1.0, traco * 1.3), true)
	alvo.draw_arc(_escala_pt(canto, lado, esc, Vector2(0.460, 0.330)), 0.148 * lado * esc,
		deg_to_rad(-138.0), deg_to_rad(-42.0), 24, tons["roupa"], maxf(1.0, traco * 1.3), true)
	var globo := _escala_pt(canto, lado, esc, Vector2(0.460, 0.156))
	alvo.draw_circle(globo, lado * 0.022 * esc, tons["roupa"])
	alvo.draw_polyline(_fechar(_elipse(globo, Vector2(lado * 0.022 * esc, lado * 0.022 * esc), 12)),
		tons["roupa_escura"], maxf(1.0, traco * 0.8), true)
	alvo.draw_line(globo + Vector2(0.0, -lado * 0.030 * esc), globo + Vector2(0.0, lado * 0.004 * esc),
		tons["roupa"], maxf(1.0, traco * 0.9), true)
	alvo.draw_line(globo + Vector2(-lado * 0.012 * esc, -lado * 0.020 * esc),
		globo + Vector2(lado * 0.012 * esc, -lado * 0.020 * esc), tons["roupa"],
		maxf(1.0, traco * 0.9), true)
	alvo.draw_polyline(_fechar(faixa), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)


# Coroa de louros de Roma: arco de folhas deitadas ao longo do arco, do alto da
# testa ate a nuca. Folha curta e perpendicular ao aro virava espinho de cerca.
static func _coroa_de_louros(alvo, canto: Vector2, lado: float, tons: Dictionary,
		traco: float, esc: float) -> void:
	var centro := _escala_pt(canto, lado, esc, CENTRO)
	alvo.draw_arc(centro, 0.232 * lado * esc, deg_to_rad(186.0), deg_to_rad(342.0), 20,
		tons["roupa_escura"], maxf(1.0, traco * 1.3), true)
	for k in 9:
		var ang := deg_to_rad(lerpf(190.0, 338.0, float(k) / 8.0))
		var fora := Vector2(cos(ang), sin(ang))
		var tang := Vector2(-fora.y, fora.x) * -1.0
		var centro_folha := centro + fora * 0.232 * lado * esc
		var comp := lado * 0.030 * esc
		var larg := lado * 0.013 * esc
		var folha := PackedVector2Array([
			centro_folha + tang * comp,
			centro_folha + fora * larg + tang * comp * 0.20,
			centro_folha - tang * comp * 0.80,
			centro_folha - fora * larg + tang * comp * 0.20,
		])
		alvo.draw_colored_polygon(folha, tons["roupa"])
		alvo.draw_polyline(_fechar(folha), tons["roupa_escura"], maxf(1.0, traco * 0.7), true)


# Diadema da Inglaterra: aro baixo atravessado na testa, com tres contas na frente.
static func _diadema(alvo, canto: Vector2, lado: float, tons: Dictionary,
		traco: float, esc: float) -> void:
	var centro := _escala_pt(canto, lado, esc, CENTRO)
	alvo.draw_arc(centro, 0.228 * lado * esc, deg_to_rad(200.0), deg_to_rad(334.0), 18,
		tons["roupa"], maxf(2.0, traco * 1.6), true)
	for k in 3:
		var ang := deg_to_rad(322.0 - 20.0 * float(k))
		alvo.draw_circle(centro + Vector2(cos(ang), sin(ang)) * 0.228 * lado * esc,
			lado * 0.015 * esc, tons["roupa_luz"])
		alvo.draw_polyline(_fechar(_elipse(centro + Vector2(cos(ang), sin(ang)) * 0.228 * lado * esc,
			Vector2(lado * 0.015 * esc, lado * 0.015 * esc), 10)), tons["roupa_escura"],
			maxf(1.0, traco * 0.6), true)


# Turbante da India: pano enrolado no alto do cranio, com duas dobras curvas, no atras
# e ponta caindo na nuca.
static func _turbante(alvo, canto: Vector2, lado: float, tons: Dictionary,
		traco: float, esc: float) -> void:
	var centro := _escala_pt(canto, lado, esc, CENTRO)
	alvo.draw_arc(centro, 0.238 * lado * esc, deg_to_rad(184.0), deg_to_rad(346.0), 24,
		tons["roupa"], 0.104 * lado * esc, true)
	for k in 2:
		var r := (0.214 + 0.026 * float(k)) * lado * esc
		alvo.draw_arc(centro, r, deg_to_rad(192.0), deg_to_rad(338.0), 18,
			tons["roupa_sombra"], maxf(1.0, traco * 1.1), true)
	var no := _escala_pt(canto, lado, esc, Vector2(0.262, 0.320))
	alvo.draw_circle(no, lado * 0.036 * esc, tons["roupa"])
	alvo.draw_polyline(_fechar(_elipse(no, Vector2(lado * 0.036 * esc, lado * 0.036 * esc), 14)),
		tons["roupa_escura"], maxf(1.0, traco * 0.8), true)
	var ponta := PackedVector2Array([
		_escala_pt(canto, lado, esc, Vector2(0.244, 0.340)),
		_escala_pt(canto, lado, esc, Vector2(0.216, 0.372)),
		_escala_pt(canto, lado, esc, Vector2(0.222, 0.520)),
		_escala_pt(canto, lado, esc, Vector2(0.262, 0.498)),
		_escala_pt(canto, lado, esc, Vector2(0.268, 0.372)),
	])
	alvo.draw_colored_polygon(ponta, tons["roupa_sombra"])
	alvo.draw_polyline(_fechar(ponta), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)


# Gorro frígio dos Estados Unidos: gorro mole que sobe do alto da testa e cai para
# tras, com a ponta dobrada. E o barrete da liberdade, nao um chapeu de aba.
static func _gorro(alvo, canto: Vector2, lado: float, tons: Dictionary,
		traco: float, esc: float) -> void:
	var gorro := PackedVector2Array([
		_escala_pt(canto, lado, esc, Vector2(0.606, 0.298)),
		_escala_pt(canto, lado, esc, Vector2(0.592, 0.244)),
		_escala_pt(canto, lado, esc, Vector2(0.536, 0.198)),
		_escala_pt(canto, lado, esc, Vector2(0.452, 0.180)),
		_escala_pt(canto, lado, esc, Vector2(0.358, 0.190)),
		_escala_pt(canto, lado, esc, Vector2(0.272, 0.224)),
		_escala_pt(canto, lado, esc, Vector2(0.214, 0.268)),
		_escala_pt(canto, lado, esc, Vector2(0.238, 0.296)),
		_escala_pt(canto, lado, esc, Vector2(0.312, 0.288)),
		_escala_pt(canto, lado, esc, Vector2(0.404, 0.300)),
		_escala_pt(canto, lado, esc, Vector2(0.508, 0.302)),
	])
	alvo.draw_colored_polygon(gorro, tons["roupa"])
	alvo.draw_polyline(_fechar(gorro), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)
	var faixa := PackedVector2Array([
		_escala_pt(canto, lado, esc, Vector2(0.606, 0.286)),
		_escala_pt(canto, lado, esc, Vector2(0.606, 0.310)),
		_escala_pt(canto, lado, esc, Vector2(0.418, 0.322)),
		_escala_pt(canto, lado, esc, Vector2(0.286, 0.304)),
		_escala_pt(canto, lado, esc, Vector2(0.290, 0.282)),
		_escala_pt(canto, lado, esc, Vector2(0.420, 0.300)),
	])
	alvo.draw_colored_polygon(faixa, tons["roupa_sombra"])
	alvo.draw_polyline(_fechar(faixa), tons["roupa_escura"], maxf(1.0, traco * 0.7), true)


# Chapeu de aba de Portugal: aba eliptica mais larga que o cranio e copa mais alta
# que larga, o chapeu de caçador dos retratos de Sagres.
static func _chapeu_de_aba(alvo, canto: Vector2, lado: float, tons: Dictionary,
		traco: float, esc: float) -> void:
	var centro_aba := _escala_pt(canto, lado, esc, Vector2(0.446, 0.290))
	var aba := _elipse(centro_aba, Vector2(lado * 0.248 * esc, lado * 0.042 * esc), 26)
	alvo.draw_colored_polygon(aba, tons["roupa_sombra"])
	alvo.draw_polyline(_fechar(aba), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)
	var copa := PackedVector2Array([
		_escala_pt(canto, lado, esc, Vector2(0.330, 0.292)),
		_escala_pt(canto, lado, esc, Vector2(0.346, 0.212)),
		_escala_pt(canto, lado, esc, Vector2(0.392, 0.186)),
		_escala_pt(canto, lado, esc, Vector2(0.470, 0.180)),
		_escala_pt(canto, lado, esc, Vector2(0.534, 0.190)),
		_escala_pt(canto, lado, esc, Vector2(0.560, 0.214)),
		_escala_pt(canto, lado, esc, Vector2(0.566, 0.292)),
	])
	alvo.draw_colored_polygon(copa, tons["roupa"])
	alvo.draw_polyline(_fechar(copa), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)
	alvo.draw_line(_escala_pt(canto, lado, esc, Vector2(0.334, 0.272)),
		_escala_pt(canto, lado, esc, Vector2(0.562, 0.272)), tons["roupa_escura"],
		maxf(1.0, traco * 0.9), true)
	alvo.draw_line(_escala_pt(canto, lado, esc, Vector2(0.360, 0.232)),
		_escala_pt(canto, lado, esc, Vector2(0.548, 0.232)), tons["roupa_luz"],
		maxf(1.0, traco * 0.8), true)


# Penacho dos Maias: cinco penas em leque atras do alto do cranio, presas por uma
# faixa. Pena fina demais virava folha de planta, entao cada pena e larga e rombuda.
static func _penacho(alvo, canto: Vector2, lado: float, tons: Dictionary,
		traco: float, esc: float) -> void:
	var base := _escala_pt(canto, lado, esc, Vector2(0.430, 0.216))
	# Silhueta alta sobe a base (a escala e em torno do cranio) e cresce a pluma junto, e o
	# leque passava do topo da placa em quatro das oito silhuetas. O leque inteiro encolhe pelo
	# espaco que sobra acima da base, entao as cinco penas continuam em leque, so mais curtas.
	var teto := canto.y + lado * 0.012
	var sobra := maxf(base.y - teto - lado * 0.050 * esc - maxf(1.0, traco * 0.8) * 0.5,
		lado * 0.040)
	var fator := clampf(sobra / maxf(lado * 0.170 * esc, 0.001), 0.35, 1.0)
	for k in 5:
		var ang := deg_to_rad(-158.0 + 30.0 * float(k))
		var dir := Vector2(cos(ang), sin(ang))
		var comp: float = (0.170 if k == 2 else 0.150) * fator
		var ponta := base + dir * lado * comp * esc
		var perp := Vector2(-dir.y, dir.x) * lado * 0.036 * esc
		var pena := PackedVector2Array([
			base + perp * 0.55, ponta + perp, ponta + dir * lado * 0.018 * esc,
			ponta - perp, base - perp * 0.55,
		])
		alvo.draw_colored_polygon(pena, tons["roupa"])
		alvo.draw_polyline(_fechar(pena), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)
	var faixa := PackedVector2Array([
		_escala_pt(canto, lado, esc, Vector2(0.352, 0.212)),
		_escala_pt(canto, lado, esc, Vector2(0.352, 0.256)),
		_escala_pt(canto, lado, esc, Vector2(0.512, 0.268)),
		_escala_pt(canto, lado, esc, Vector2(0.516, 0.224)),
	])
	alvo.draw_colored_polygon(faixa, tons["roupa_sombra"])
	alvo.draw_polyline(_fechar(faixa), tons["roupa_escura"], maxf(1.0, traco * 0.8), true)


# --------------------------------------------------------------- medalhao

# Medalhao do canto: disco mais escuro que a placa, borda de 1 px na cor do povo e o
# emblema dentro. O disco existe para a medida de contraste da marca nao depender da
# placa tingida nem da roupa do busto.
static func _medalhao(alvo: CanvasItem, canto: Vector2, lado: float, cor: Color,
		emblema: String, traco: float) -> void:
	var centro := _pt(canto, lado, MEDALHAO_X, MEDALHAO_Y)
	var raio := lado * MEDALHAO_RAIO
	alvo.draw_circle(centro, raio, Color(COR_MEDALHAO.r, COR_MEDALHAO.g, COR_MEDALHAO.b, MEDALHAO_ALFA))
	alvo.draw_arc(centro, raio, 0.0, TAU, 48, Color(cor.r, cor.g, cor.b, 0.55), 1.0, true)
	if EMBLEMA.validar(emblema):
		EMBLEMA.desenhar(alvo, emblema, centro, raio * (EMBLEMA_RAIO / MEDALHAO_RAIO), cor, traco)


# ------------------------------------------------------------------- auxiliares

static func _pt(canto: Vector2, lado: float, x: float, y: float) -> Vector2:
	return canto + Vector2(x * lado, y * lado)


# Ponto do cranio: aplica a escala da silhueta em torno do centro do cranio.
static func _escala_pt(canto: Vector2, lado: float, esc: float, v: Vector2) -> Vector2:
	return canto + Vector2(
		(CENTRO.x + (v.x - CENTRO.x) * esc) * lado,
		(CENTRO.y + (v.y - CENTRO.y) * esc) * lado)


static func _fechar(pontos: PackedVector2Array) -> PackedVector2Array:
	var saida := PackedVector2Array(pontos)
	if saida.size() > 1 and saida[0] != saida[saida.size() - 1]:
		saida.append(saida[0])
	return saida


## Chapa: preenche o poligono e passa um fio antialiasado da mesma cor sobre a borda.
## `draw_colored_polygon` nao aceita antialias, entao toda diagonal (ombro, gola, plano do
## rosto, pescoco) sai em degrau de 1 px, e o busto fica com cara de recorte de papel. O fio
## na mesma cor dissolve o degrau sem acrescentar contorno visivel.
static func _chapa(alvo: CanvasItem, poligono: PackedVector2Array, cor: Color,
		traco: float) -> void:
	alvo.draw_colored_polygon(poligono, cor)
	alvo.draw_polyline(_fechar(poligono), cor, maxf(1.0, traco * 0.5), true)


static func _elipse(centro: Vector2, raios: Vector2, lados: int) -> PackedVector2Array:
	var saida := PackedVector2Array()
	for i in lados:
		var ang := TAU * float(i) / float(lados)
		saida.append(centro + Vector2(cos(ang) * raios.x, sin(ang) * raios.y))
	return saida


static func _retangulo_arredondado(topo: Vector2, tamanho: Vector2, raio: float,
		lados: int) -> PackedVector2Array:
	var r := minf(raio, minf(tamanho.x, tamanho.y) * 0.5)
	var cantos := [
		[Vector2(topo.x + r, topo.y + r), -PI],
		[Vector2(topo.x + tamanho.x - r, topo.y + r), -PI * 0.5],
		[Vector2(topo.x + tamanho.x - r, topo.y + tamanho.y - r), 0.0],
		[Vector2(topo.x + r, topo.y + tamanho.y - r), PI * 0.5],
	]
	var saida := PackedVector2Array()
	for canto in cantos:
		var centro: Vector2 = canto[0]
		var inicio: float = canto[1]
		for i in lados + 1:
			var ang := inicio + PI * 0.5 * float(i) / float(lados)
			saida.append(centro + Vector2(cos(ang), sin(ang)) * r)
	return saida
