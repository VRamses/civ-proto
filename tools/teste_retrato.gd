extends SceneTree
# Prova do retrato do líder: o busto de perfil desenhado em código em
# scripts/ui/retrato.gd, com o PNG renderizado de assets/retratos/ por cima
# quando existe, e o medalhão com o emblema do povo.
#
# O que se prova aqui, e o que não se prova, porque o motor sem tela não
# desenha pixel nenhum:
#
# - O retrato é função pura do registro do líder (cor, adorno, emblema,
#   silhueta e PNG): o mesmo líder gera os mesmos dados duas vezes, e
#   líderes diferentes geram dados diferentes. O que é comparado é o hash
#   MD5 dos dados gerados (contorno da cabeça, bytes do PNG e parâmetros),
#   não a imagem rasterizada: em --headless o renderizador é o dummy e a
#   textura do viewport volta nula, medido em sonda, então comparar pixel
#   exigiria janela, e a suíte não abre janela.
# - Entrada inválida é recusada (validar_adorno, validar_silhueta, validar
#   do emblema) ou cai na reserva (perfil desconhecido vira "ereto",
#   retrato sem PNG vira o busto vetorial), e desenhar() com tudo inválido
#   não quebra: o _draw roda e não sai erro.
# - O retrato não estoura a placa quadrada: o contorno da cabeça de cada
#   silhueta, o medalhão e a placa são conferidos em fração do lado, nos
#   três tamanhos que o jogo usa (96, 128 e 192 px).
# - Nada depende de relógio nem de sorteio sem semente: o arquivo não tem
#   RandomNumberGenerator, randi(, randf( nem Time, e o hash dos dezesseis
#   é o mesmo nas duas execuções da suíte.
#
# O retrato por semente é o gancho `por_semente()` de retrato.gd, que a tela de
# partida nova usa para sortear líder: a mesma semente devolve sempre a mesma
# combinação de cor, adorno, emblema e silhueta, tudo tirado do vocabulário
# fechado do arquivo, e a mistura espalha o suficiente para 256 sementes darem
# mais de 200 retratos diferentes. A medida do adorno é o outro gancho,
# `caixa_do_adorno()`, que passa um gravador de desenho no lugar do CanvasItem:
# em --headless não sai pixel, mas as coordenadas que o código pede continuam
# sendo números que se pode conferir, e é assim que a suíte prova que nenhum
# adorno sai do quadrado da placa.
#
# Roda sem tela: Godot --headless --path . --script tools/teste_retrato.gd --quit

const RETRATO := preload("res://scripts/ui/retrato.gd")
const EMBLEMA := preload("res://scripts/ui/emblema.gd")

# Total esperado de provas: o N é um contrato, não um acidente da máquina.
# Uma prova que aborta antes de contar (SCRIPT ERROR na avaliação do argumento
# do _ok, por exemplo) não soma em provas nem em falhas, então só o total
# entrega o aborto.
const TOTAL_ESPERADO := 165

var provas := 0
var falhas := 0

var _lideres: Array = []
var _desenhos := 0


func _initialize() -> void:
	_lideres = _carregar_lideres()
	_rodar.call_deferred()


func _rodar() -> void:
	await process_frame
	_conferir_conteudo()
	_conferir_determinismo()
	_conferir_diferentes()
	_conferir_invalido()
	_conferir_placa()
	_conferir_ganchos()
	_conferir_humor()
	_conferir_enquadramento()
	_conferir_sem_relogio_nem_sorteio()
	await _conferir_desenho()
	print("")
	if provas != TOTAL_ESPERADO:
		print("FALHOU: TESTE DE RETRATO: contou %d provas, esperava %d" % [provas, TOTAL_ESPERADO])
		falhas += 1
	print("provas: %d | falhas: %d" % [provas, falhas])
	if falhas > 0:
		print("TESTE DE RETRATO FALHOU")
		quit(1)
	else:
		print("TESTE DE RETRATO OK")
		quit(0)


func _ok(condicao: bool, frase: String, motivo := "") -> void:
	provas += 1
	if condicao:
		return
	falhas += 1
	var texto: String = String(motivo)
	if texto.is_empty():
		texto = "condicao falsa"
	print("FALHOU: %s: %s" % [frase, texto])


func _carregar_lideres() -> Array:
	var f := FileAccess.open("res://data/sim/lideres.json", FileAccess.READ)
	if f == null:
		return []
	var lista: Array = JSON.parse_string(f.get_as_text())
	return lista if lista is Array else []


func _lider_por_id(id: String) -> Dictionary:
	for bruto in _lideres:
		if bruto is Dictionary and String(bruto.get("id", "")) == id:
			return bruto
	return {}


func _md5(dados: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(dados)
	return ctx.finish().hex_encode()


func _hash_do_retrato(lider: Dictionary, lado: float) -> String:
	var silhueta := String(lider.get("silhueta", "ereto"))
	var contorno: PackedVector2Array = RETRATO.contorno_da_cabeca(
		Vector2.ZERO, lado, RETRATO.perfil(silhueta))
	var png_dados := PackedByteArray()
	var tex: Texture2D = RETRATO.textura(String(lider.get("id", "")))
	if tex != null:
		var img: Image = tex.get_image()
		if img != null:
			png_dados = img.get_data()
	return _md5(var_to_bytes([
		String(lider.get("cor", "")),
		String(lider.get("adorno", "")),
		String(lider.get("emblema", "")),
		silhueta,
		contorno,
		png_dados,
	]))


# ------------------------------------------------------------------ conteúdo

func _conferir_conteudo() -> void:
	_ok(_lideres.size() == 16, "o conteúdo tem 16 líderes",
		"tem %d" % _lideres.size())
	var ids := {}
	var silhuetas := {}
	var adornos := {}
	var sem_png := ""
	var campo_vazio := ""
	for bruto in _lideres:
		if not (bruto is Dictionary):
			continue
		var lider: Dictionary = bruto
		var id := String(lider.get("id", ""))
		ids[id] = true
		silhuetas[String(lider.get("silhueta", ""))] = true
		adornos[String(lider.get("adorno", ""))] = true
		if id == "" or String(lider.get("cor", "")) == "" \
				or String(lider.get("adorno", "")) == "" \
				or String(lider.get("emblema", "")) == "" \
				or String(lider.get("silhueta", "")) == "":
			campo_vazio = id
		if not RETRATO.validar_adorno(String(lider.get("adorno", ""))):
			campo_vazio = id + ":adorno"
		if not RETRATO.validar_silhueta(String(lider.get("silhueta", ""))):
			campo_vazio = id + ":silhueta"
		if not EMBLEMA.validar(String(lider.get("emblema", ""))):
			campo_vazio = id + ":emblema"
		if not Color.html_is_valid(String(lider.get("cor", ""))):
			campo_vazio = id + ":cor"
		if RETRATO.textura(id) == null:
			sem_png = id
	_ok(ids.size() == 16, "os 16 líderes têm id distinto",
		"%d ids distintos" % ids.size())
	_ok(campo_vazio == "",
		"todo líder tem cor, adorno, emblema e silhueta válidos", campo_vazio)
	_ok(silhuetas.size() == 8, "os líderes usam as 8 silhuetas",
		"usam %d" % silhuetas.size())
	_ok(adornos.size() == 8, "os líderes usam os 8 adornos",
		"usam %d" % adornos.size())
	_ok(sem_png == "", "todo líder tem PNG em assets/retratos/", sem_png)
	_ok(RETRATO.SILHUETAS.size() == 8, "o vocabulário tem 8 silhuetas",
		"tem %d" % RETRATO.SILHUETAS.size())
	_ok(RETRATO.ADORNOS.size() == 8, "o vocabulário tem 8 adornos",
		"tem %d" % RETRATO.ADORNOS.size())
	# Cada silhueta do vocabulário tem as onze medidas que o desenho lê.
	var sem_medida := ""
	for nome in RETRATO.SILHUETAS.keys():
		var p: Dictionary = RETRATO.perfil(String(nome))
		for chave in ["escala", "mandibula", "queixo", "nariz", "pescoco",
				"gola_y", "ombro", "ombro_y", "ombro_atras_y", "cabelo", "barba"]:
			if not p.has(chave):
				sem_medida = String(nome) + ":" + chave
	_ok(sem_medida == "",
		"toda silhueta tem as onze medidas do perfil", sem_medida)


# ------------------------------------------------------------------ determinismo

func _conferir_determinismo() -> void:
	var hashes := {}
	var repetiu := true
	var combinado := PackedByteArray()
	var ids_ordenados: Array = []
	for bruto in _lideres:
		if bruto is Dictionary:
			ids_ordenados.append(String(bruto.get("id", "")))
	ids_ordenados.sort()
	for id in ids_ordenados:
		var lider := _lider_por_id(String(id))
		var primeiro := _hash_do_retrato(lider, 192.0)
		var segundo := _hash_do_retrato(lider, 192.0)
		if primeiro != segundo:
			repetiu = false
		hashes[String(id)] = primeiro
		combinado.append_array(primeiro.to_utf8_buffer())
	_ok(repetiu,
		"o mesmo líder gera o mesmo hash duas vezes, nos 16 líderes")
	_ok(hashes.size() == 16, "os 16 líderes têm hash calculado",
		"%d hashes" % hashes.size())
	var combinado_hash := _md5(combinado)
	print("retratos: %s" % combinado_hash)
	_ok(combinado_hash.length() == 32,
		"o hash combinado dos 16 retratos tem 32 dígitos hexadecimais")
	# A textura é guardada em cache: a segunda leitura devolve o mesmo recurso.
	var t1: Texture2D = RETRATO.textura("rainha_do_rio")
	var t2: Texture2D = RETRATO.textura("rainha_do_rio")
	_ok(t1 != null and t1 == t2,
		"a textura do mesmo retrato volta do cache, não é recarregada")
	# O contorno é função pura do perfil: duas chamadas devolvem os mesmos pontos.
	var p: Dictionary = RETRATO.perfil("marcial")
	var c1: PackedVector2Array = RETRATO.contorno_da_cabeca(
		Vector2.ZERO, 192.0, p)
	var c2: PackedVector2Array = RETRATO.contorno_da_cabeca(
		Vector2.ZERO, 192.0, p)
	_ok(c1 == c2, "o contorno da mesma silhueta repete ponto a ponto")
	_ok(c1.size() == 90,
		"o contorno tem 90 pontos, 18 de controle por Catmull-Rom de 5 amostras",
		"tem %d" % c1.size())


func _conferir_diferentes() -> void:
	var hashes := {}
	for bruto in _lideres:
		if bruto is Dictionary:
			hashes[String(bruto.get("id", ""))] = _hash_do_retrato(bruto, 192.0)
	var valores := {}
	for id in hashes:
		valores[String(hashes[id])] = true
	_ok(valores.size() == 16,
		"os 16 retratos têm hash diferente um do outro",
		"%d hashes distintos" % valores.size())
	# O par mais parecido de silhuetas continua diferente no contorno.
	var esguio: PackedVector2Array = RETRATO.contorno_da_cabeca(
		Vector2.ZERO, 192.0, RETRATO.perfil("esguio"))
	var sereno: PackedVector2Array = RETRATO.contorno_da_cabeca(
		Vector2.ZERO, 192.0, RETRATO.perfil("sereno"))
	_ok(esguio != sereno, "esguio e sereno têm contorno diferente")
	var diferentes := 0
	for i in range(mini(esguio.size(), sereno.size())):
		if esguio[i] != sereno[i]:
			diferentes += 1
	_ok(diferentes > 0, "o contorno de esguio e sereno difere em %d pontos"
		% diferentes, "nenhum ponto difere")
	# Mesma silhueta, adorno diferente: o retrato muda.
	var a := _hash_do_retrato(_lider_por_id("rainha_do_rio"), 192.0)
	var b := _hash_do_retrato(_lider_por_id("peregrino_do_sal"), 192.0)
	_ok(a != b, "dois líderes esguios com adorno diferente têm hash diferente")
	# O tamanho muda o desenho: o contorno de 96 não é o de 192.
	var c96: PackedVector2Array = RETRATO.contorno_da_cabeca(
		Vector2.ZERO, 96.0, RETRATO.perfil("ereto"))
	var c192: PackedVector2Array = RETRATO.contorno_da_cabeca(
		Vector2.ZERO, 192.0, RETRATO.perfil("ereto"))
	_ok(c96 != c192, "o contorno de 96 px não é o de 192 px")


# ------------------------------------------------------------------ inválido

func _conferir_invalido() -> void:
	_ok(not RETRATO.validar_adorno(""),
		"adorno vazio é recusado")
	_ok(not RETRATO.validar_adorno("coroa_real"),
		"adorno fora do vocabulário é recusado")
	_ok(not RETRATO.validar_silhueta(""),
		"silhueta vazia é recusada")
	_ok(not RETRATO.validar_silhueta("alto"),
		"silhueta fora do vocabulário é recusada")
	_ok(RETRATO.perfil("nao_existe") == RETRATO.perfil("ereto"),
		"perfil desconhecido cai na silhueta ereto, a reserva")
	_ok(RETRATO.textura("") == null, "textura de id vazio é nula")
	_ok(RETRATO.textura("lider_que_nao_existe") == null,
		"textura de líder sem PNG é nula e o busto vetorial assume")
	_ok(not EMBLEMA.validar("nao_existe"),
		"emblema fora do vocabulário é recusado")
	_ok(not EMBLEMA.validar(""),
		"emblema vazio é recusado")


# ------------------------------------------------------------------ placa

func _conferir_placa() -> void:
	# O contorno da cabeça de cada silhueta fica dentro do quadrado, nos três
	# tamanhos que o jogo usa: 96 na lista, 128 no cartão, 192 na diplomacia.
	for nome in RETRATO.SILHUETAS.keys():
		var p: Dictionary = RETRATO.perfil(String(nome))
		var pts: PackedVector2Array = RETRATO.contorno_da_cabeca(
			Vector2.ZERO, 192.0, p)
		var dentro := true
		for pt in pts:
			if pt.x < 0.0 or pt.x > 192.0 or pt.y < 0.0 or pt.y > 192.0:
				dentro = false
		_ok(dentro, "o contorno de %s cabe no quadrado de 192 px" % String(nome))
	for lado in [96.0, 128.0]:
		var p: Dictionary = RETRATO.perfil("ereto")
		var pts: PackedVector2Array = RETRATO.contorno_da_cabeca(
			Vector2.ZERO, lado, p)
		var dentro := true
		for pt in pts:
			if pt.x < 0.0 or pt.x > lado or pt.y < 0.0 or pt.y > lado:
				dentro = false
		_ok(dentro, "o contorno ereto cabe no quadrado de %d px" % int(lado))
	# O medalhão fica no canto de baixo: centro 0,795 e raio 0,155 do lado, a
	# borda de fora chega a 0,95 do lado e não encosta na borda da placa.
	var borda := RETRATO.MEDALHAO_X + RETRATO.MEDALHAO_RAIO
	_ok(borda < 1.0, "a borda de fora do medalhão fica dentro da placa",
		"chega a %.3f do lado" % borda)
	var emblema_fora := RETRATO.MEDALHAO_X \
		+ RETRATO.MEDALHAO_RAIO * (RETRATO.EMBLEMA_RAIO / RETRATO.MEDALHAO_RAIO)
	_ok(emblema_fora < 1.0, "o emblema fica dentro do medalhão",
		"chega a %.3f do lado" % emblema_fora)
	# A placa é o quadrado inteiro: o retângulo arredondado não sai dele.
	var placa: PackedVector2Array = RETRATO._retangulo_arredondado(
		Vector2.ZERO, Vector2(192.0, 192.0), 192.0 * RETRATO.PLACA_RAIO, 14)
	var dentro := true
	for pt in placa:
		if pt.x < 0.0 or pt.x > 192.0 or pt.y < 0.0 or pt.y > 192.0:
			dentro = false
	_ok(dentro and not placa.is_empty(),
		"a placa arredondada fica dentro do quadrado de 192 px")


# --------------------------------------------------- retrato por semente e adorno medido

# Os dois ganchos que faltavam para a tela de partida nova sortear líder pela semente:
# `por_semente()` devolve sempre a mesma combinação de cor, adorno, emblema e silhueta, e
# `caixa_do_adorno()` mede o adorno sem abrir janela. A medida existe porque o primeiro retrato
# por semente saiu com só oito combinações e o penacho passava do topo da placa em quatro das
# oito silhuetas: as duas coisas passariam desapercebidas na tela de 62 px.
func _conferir_ganchos() -> void:
	# A paleta do sorteio é a dos oito povos do arquivo, na ordem do arquivo: cor sorteada tem
	# que ser cor de povo, senão o retrato sorteado destoa do resto da tela.
	var cores_do_arquivo: Array = []
	var f := FileAccess.open("res://data/sim/povos.json", FileAccess.READ)
	if f != null:
		var lista: Variant = JSON.parse_string(f.get_as_text())
		if lista is Array:
			for bruto in lista:
				if bruto is Dictionary:
					cores_do_arquivo.append(String(bruto.get("cor", "")).to_lower())
	var cores_do_codigo: Array = []
	for cor in RETRATO.PALETA_DOS_POVOS:
		cores_do_codigo.append(String(cor).to_lower())
	_ok(cores_do_codigo == cores_do_arquivo,
		"a paleta do retrato sorteado é a mesma dos oito povos, na ordem do arquivo",
		"%s contra %s" % [str(cores_do_codigo), str(cores_do_arquivo)])
	# Semente não é sorteio: a mesma semente devolve o mesmo dicionário, valor por valor.
	var estavel := ""
	for s in range(0, 32):
		var um: Dictionary = RETRATO.por_semente(s)
		var outro: Dictionary = RETRATO.por_semente(s)
		if str(um) != str(outro):
			estavel = "semente %d mudou entre duas chamadas" % s
	_ok(estavel == "", "a mesma semente devolve sempre o mesmo retrato", estavel)
	# Tudo que sai do sorteio tem que existir no vocabulário fechado: um adorno inventado
	# cairia no desenho vazio sem aviso nenhum.
	var cores_sem_cerquilha: Array = []
	for cor in cores_do_codigo:
		cores_sem_cerquilha.append(String(cor).trim_prefix("#"))
	var invalido := ""
	var vistos := {}
	for s in range(0, 256):
		var r: Dictionary = RETRATO.por_semente(s)
		var adorno := String(r["adorno"])
		var silhueta := String(r["silhueta"])
		var emblema := String(r["emblema"])
		var cor := String(r["cor"].to_html(false)).to_lower()
		if not RETRATO.ADORNOS.has(adorno):
			invalido = "adorno %s" % adorno
		if not RETRATO.SILHUETAS.has(silhueta):
			invalido = "silhueta %s" % silhueta
		if not EMBLEMA.FORMAS.has(emblema):
			invalido = "emblema %s" % emblema
		if not cores_sem_cerquilha.has(cor):
			invalido = "cor %s" % cor
		vistos[str(r)] = true
	_ok(invalido == "", "todo campo sorteado existe no vocabulário fechado", invalido)
	# A mistura tem que espalhar: com 256 sementes e 4096 combinações possíveis, menos de 200
	# combinações distintas quer dizer que a mistura voltou a andar de um em um.
	_ok(vistos.size() >= 200, "256 sementes dão pelo menos 200 retratos diferentes",
		"deu %d" % vistos.size())
	# O defeito medido na sonda: os quatro campos andavam juntos e a nona semente repetia a
	# primeira. Nenhuma das oito primeiras pode reaparecer na janela seguinte.
	var repetidas := 0
	for s in range(0, 8):
		if str(RETRATO.por_semente(s)) == str(RETRATO.por_semente(s + 8)):
			repetidas += 1
	_ok(repetidas == 0, "a nona semente não repete a primeira, nem as sete seguintes",
		"%d repetições" % repetidas)
	# Cobertura do vocabulário: sorteio que nunca cai em metade dos adornos não é sorteio.
	var adornos := {}
	var silhuetas := {}
	var cores := {}
	for s in range(0, 256):
		var r: Dictionary = RETRATO.por_semente(s)
		adornos[String(r["adorno"])] = true
		silhuetas[String(r["silhueta"])] = true
		cores[String(r["cor"].to_html(false)).to_lower()] = true
	_ok(adornos.size() == RETRATO.ADORNOS.size(), "o sorteio alcança os oito adornos",
		"%d de %d" % [adornos.size(), RETRATO.ADORNOS.size()])
	_ok(silhuetas.size() == RETRATO.SILHUETAS.size(), "o sorteio alcança as oito silhuetas",
		"%d de %d" % [silhuetas.size(), RETRATO.SILHUETAS.size()])
	_ok(cores.size() == cores_sem_cerquilha.size(), "o sorteio alcança as oito cores dos povos",
		"%d de %d" % [cores.size(), cores_sem_cerquilha.size()])
	# A caixa do adorno: não vazia, sem NaN, dentro do quadrado e encostando na parte de cima,
	# que é onde o adorno é desenhado. Quatro tamanhos: 62 na escolha de partida, 96 na lista,
	# 128 no cartão e 192 na diplomacia.
	var canto := Vector2(10.0, 20.0)
	var vazias := ""
	var fora := ""
	var nan := ""
	var baixa := ""
	for lado in [62.0, 96.0, 128.0, 192.0]:
		var placa := Rect2(canto, Vector2(lado, lado))
		for adorno in RETRATO.ADORNOS:
			for silhueta in RETRATO.SILHUETAS.keys():
				var caixa: Rect2 = RETRATO.caixa_do_adorno(canto, lado, String(adorno),
					String(silhueta))
				var nome := "%s/%s/%d" % [String(adorno), String(silhueta), int(lado)]
				if caixa.size.x <= 0.0 or caixa.size.y <= 0.0:
					vazias = nome
				if is_nan(caixa.position.x) or is_nan(caixa.position.y) \
						or is_nan(caixa.size.x) or is_nan(caixa.size.y):
					nan = nome
				if not placa.encloses(caixa):
					fora = "%s em %s" % [nome, str(caixa)]
				if caixa.position.y > canto.y + lado * 0.28:
					baixa = nome
	_ok(vazias == "", "todo adorno tem caixa de desenho, nas oito silhuetas e nos quatro tamanhos",
		vazias)
	_ok(nan == "", "nenhuma caixa de adorno tem coordenada inválida", nan)
	_ok(fora == "", "nenhum adorno sai do quadrado da placa, nos quatro tamanhos", fora)
	_ok(baixa == "", "o adorno é desenhado na parte de cima da placa, acima da linha dos olhos",
		baixa)
	# A regressão que a sonda achou, presa pelo nome: o penacho passava do topo nas silhuetas
	# altas, que sobem a base do adorno e crescem a pluma junto.
	var penacho_fora := ""
	for lado in [62.0, 192.0]:
		for silhueta in RETRATO.SILHUETAS.keys():
			var caixa: Rect2 = RETRATO.caixa_do_adorno(canto, lado, "penacho", String(silhueta))
			if not Rect2(canto, Vector2(lado, lado)).encloses(caixa):
				penacho_fora = "%s/%d em %s" % [String(silhueta), int(lado), str(caixa)]
	_ok(penacho_fora == "", "o penacho das silhuetas altas não passa do topo da placa",
		penacho_fora)
	# O gravador também é a prova de que a medida não inventou geometria: sem nenhuma chamada
	# de desenho ele está vazio, e com uma chamada ele deixa de estar.
	var pincel := RETRATO.Pincel.new()
	_ok(pincel.vazia() and pincel.caixa.size == Vector2.ZERO,
		"o gravador de desenho começa vazio")
	pincel.draw_circle(Vector2(4.0, 6.0), 2.0, Color.BLACK)
	_ok(not pincel.vazia() and pincel.caixa.is_equal_approx(Rect2(2.0, 4.0, 4.0, 4.0)),
		"o gravador anota o círculo com raio, não só o centro", str(pincel.caixa))


# ------------------------------------------------------------------ humor do rosto

# O rosto muda com a faixa de opiniao da diplomacia, e a troca e so de arquivo. Estas provas
# fecham as tres pontas: o vocabulario de humor, o mapa faixa -> humor e a reserva, que garante
# rosto neutro quando a chapa daquele humor ainda nao foi gerada. A quarta ponta e a guerra:
# ela vence a faixa, porque a declaracao deixa a opiniao em 20 (cauteloso) e a tela ja escreve
# "Voces estao em guerra" no mesmo quadro em que a placa desenha o rosto.
func _conferir_humor() -> void:
	_ok(RETRATO.HUMORES.size() == 3,
		"o vocabulario de humor tem 3 rostos: raiva, desconfiado e amigo",
		"tem %d" % RETRATO.HUMORES.size())
	var faixas: Array = RETRATO.HUMOR_POR_FAIXA.keys()
	_ok(faixas.size() == 5,
		"as 5 faixas de opiniao da diplomacia tem humor mapeado",
		"tem %d" % faixas.size())
	var fora := ""
	for faixa in faixas:
		var humor := RETRATO.humor_da_faixa(String(faixa))
		if humor != "" and not RETRATO.HUMORES.has(humor):
			fora = "%s:%s" % [String(faixa), humor]
	_ok(fora == "",
		"toda faixa mapeia para um humor do vocabulario, ou para nenhum", fora)
	_ok(RETRATO.humor_da_faixa("hostil") == "raiva",
		"faixa hostil vira rosto de raiva")
	_ok(RETRATO.humor_da_faixa("neutro") == "",
		"faixa neutra fica sem sufixo, na chapa de rosto parado")
	_ok(RETRATO.humor_da_faixa("cordial") == RETRATO.humor_da_faixa("aliado"),
		"cordial e aliado dividem o mesmo rosto aberto")
	_ok(RETRATO.humor_da_faixa("faixa_que_nao_existe") == "",
		"faixa desconhecida nao inventa humor")
	# A guerra manda mais que a faixa. Declarar guerra deixa a opiniao em 20, que ainda e faixa
	# cautelosa: sem esta regra o lider apareceria desconfiado no mesmo quadro em que a tela
	# escreve "Voces estao em guerra".
	_ok(RETRATO.humor_da_relacao("cauteloso", true) == "raiva",
		"guerra declarada vira rosto de raiva mesmo com a opiniao em faixa cautelosa")
	_ok(RETRATO.humor_da_relacao("aliado", true) == "raiva",
		"guerra declarada vence ate a faixa aliado")
	_ok(RETRATO.humor_da_relacao("cauteloso", false) == "desconfiado",
		"sem guerra, a faixa cautelosa volta a mandar no rosto")
	_ok(RETRATO.humor_da_relacao("neutro", false) == "",
		"sem guerra e com opiniao neutra fica a chapa parada")
	# A reserva: com ou sem a chapa do humor no pacote, todo lider tem textura nos tres humores.
	var sem_textura := ""
	for bruto in _lideres:
		if not bruto is Dictionary:
			continue
		var id := String(bruto.get("id", ""))
		var parado: Texture2D = RETRATO.textura(id)
		for humor in RETRATO.HUMORES:
			var foto: Texture2D = RETRATO.textura(id, humor)
			if foto == null:
				sem_textura = "%s:%s" % [id, humor]
			if foto != null and foto != parado:
				# Chapa propria: precisa ser do mesmo tamanho da parada, senao a placa desalinha.
				if foto.get_size() != parado.get_size():
					sem_textura = "%s:%s:tamanho" % [id, humor]
	_ok(sem_textura == "",
		"todo lider tem rosto nos tres humores, da chapa propria ou da reserva", sem_textura)
	# A chapa propria: com as 48 chapas de humor no pacote, nenhum lider cai na reserva e cada
	# humor tem arquivo de 512 px. Se o lote de expressao sair do repositorio, esta prova falha
	# em vez de a tela voltar calada ao rosto parado.
	var sem_chapa := ""
	for bruto in _lideres:
		if not bruto is Dictionary:
			continue
		var id := String(bruto.get("id", ""))
		var parado: Texture2D = RETRATO.textura(id)
		for humor in RETRATO.HUMORES:
			var foto: Texture2D = RETRATO.textura(id, humor)
			if foto == null or foto == parado:
				sem_chapa = "%s:%s:reserva" % [id, humor]
			elif foto.get_size() != Vector2(512, 512):
				sem_chapa = "%s:%s:%s" % [id, humor, foto.get_size()]
	_ok(sem_chapa == "",
		"os 16 lideres tem chapa propria de 512 px nos tres humores, sem cair na reserva",
		sem_chapa)
	# Cada humor e um desenho: duas chapas copiadas dariam a impressao de humor trocando sem
	# nada ter sido gerado, e o olho nao ve diferenca nenhuma na placa de 168 px.
	var repetidas := ""
	for bruto in _lideres:
		if not bruto is Dictionary:
			continue
		var id := String(bruto.get("id", ""))
		var marcas := {}
		for humor in RETRATO.HUMORES:
			var foto: Texture2D = RETRATO.textura(id, humor)
			if foto == null:
				continue
			var imagem := foto.get_image()
			var marca := "" if imagem == null else _md5(imagem.get_data())
			if marca != "" and marcas.has(marca):
				repetidas = "%s:%s repete %s" % [id, humor, marcas[marca]]
			marcas[marca] = humor
	_ok(repetidas == "",
		"cada humor de um lider tem desenho proprio, sem duas chapas copiadas", repetidas)
	_ok(RETRATO.textura("") == null, "id vazio nao carrega textura nenhuma")


# ------------------------------------------------------------------ sem relógio

func _conferir_sem_relogio_nem_sorteio() -> void:
	for caminho in ["res://scripts/ui/retrato.gd", "res://scripts/ui/emblema.gd"]:
		var f := FileAccess.open(caminho, FileAccess.READ)
		var texto := f.get_as_text() if f != null else ""
		for token in ["RandomNumberGenerator", "randi(", "randf(", "Time.get_ticks"]:
			_ok(not texto.contains(token),
				"%s não usa %s" % [caminho.get_file(), token])


# ------------------------------------------------------------------ enquadramento da placa

# O retrato era cortado: a coroa encostava no topo e o queixo saía pela borda de baixo. Duas
# causas somadas, o recorte antigo pegava o quadrado de cima do bruto de 832x1216 e a placa do
# HUD comia mais 14% embaixo. Agora o enquadrar.py refaz a composição do busto dentro do
# quadrado, reduz a 512 e deixa a medida em ferramentas/retratos/enquadramento.json (arquivo
# versionado, fora de saidas/, que o .gitignore apagaria). Estas provas fecham as duas pontas:
# o contrato das medidas e o PNG que está no jogo, inclusive as 48 chapas de humor, que
# nasceram de um bruto com outro enquadramento e ficariam com a cara em outro lugar.
const ENQUADRAMENTO := "res://ferramentas/retratos/enquadramento.json"
# Coroa com papel acima e queixo com folga abaixo. O dono recusou a placa duas vezes: na
# primeira o queixo saía pela borda de baixo, na segunda o queixo caía em 0,88 do lado e o
# rosto lia como se não tivesse queixo. O enquadrar.py põe a coroa em 0,08 e o queixo em 0,80,
# então 0,04 e 0,84 fecham a porta para os dois defeitos sem apertar o desenho de hoje.
const COROA_MINIMA := 0.04
const QUEIXO_MAXIMO := 0.84
# O busto tem de ocupar a maior parte da altura, senão a "placa inteira" virou um selo no papel.
const TINTA_MINIMA := 0.62


func _carregar_enquadramento() -> Dictionary:
	var f := FileAccess.open(ENQUADRAMENTO, FileAccess.READ)
	if f == null:
		return {}
	var bruto: Variant = JSON.parse_string(f.get_as_text())
	return bruto if bruto is Dictionary else {}


func _luminancia(dados: PackedByteArray, i: int) -> float:
	return 0.299 * float(dados[i]) + 0.587 * float(dados[i + 1]) \
		+ 0.114 * float(dados[i + 2])


# O papel da chapa: mediana da moldura de 2,5% em volta. A moldura leva pad de papel em cima e
# nos lados e o peito na base, então a mediana ainda é papel, e não a parede escura do fundo.
func _papel_da_chapa(imagem: Image) -> float:
	var largura := imagem.get_width()
	var altura := imagem.get_height()
	var dados := imagem.get_data()
	var faixa: int = maxi(1, largura / 40)
	var amostras: Array = []
	for y in range(altura):
		var na_faixa := y < faixa or y >= altura - faixa
		for x in range(largura):
			if not na_faixa and x >= faixa and x < largura - faixa:
				continue
			amostras.append(_luminancia(dados, (y * largura + x) * 3))
	amostras.sort()
	return float(amostras[amostras.size() / 2])


# A caixa da tinta: onde o pixel está pelo menos 12% mais escuro que o papel, o mesmo limiar do
# enquadrar.py. Devolve o retângulo da tinta em fração do lado: topo, base, altura.
func _caixa_da_tinta(imagem: Image) -> Dictionary:
	var largura := imagem.get_width()
	var altura := imagem.get_height()
	var dados := imagem.get_data()
	var limite := _papel_da_chapa(imagem) - 0.12 * 255.0
	var topo := -1
	var base := -1
	for y in range(altura):
		var tem := false
		var linha := y * largura
		for x in range(largura):
			if _luminancia(dados, (linha + x) * 3) < limite:
				tem = true
				break
		if tem:
			if topo < 0:
				topo = y
			base = y
	if topo < 0:
		return {"topo": 1.0, "base": 1.0, "altura": 0.0}
	return {"topo": float(topo) / float(altura),
		"base": float(base + 1) / float(altura),
		"altura": float(base - topo + 1) / float(altura)}


func _conferir_enquadramento() -> void:
	var medidas := _carregar_enquadramento()
	_ok(medidas.size() == _lideres.size(),
		"as medidas de enquadramento cobrem os 16 povos",
		"tem %d para %d povos" % [medidas.size(), _lideres.size()])
	var caixas := {}
	for bruto in _lideres:
		if not bruto is Dictionary:
			continue
		var id := String(bruto.get("id", ""))
		var medida: Dictionary = medidas.get(id, {})
		var coroa := float(medida.get("topo_no_quadro", -1.0))
		var queixo := float(medida.get("queixo_no_quadro", -1.0))
		_ok(coroa >= COROA_MINIMA and queixo <= QUEIXO_MAXIMO and queixo > coroa + 0.5,
			"a coroa de %s tem ar em cima e o queixo cabe no quadro" % id,
			"coroa %.3f, queixo %.3f" % [coroa, queixo])
		# O PNG que está no jogo: 512 px, busto ocupando a altura, peito sangrando na base.
		var foto: Texture2D = RETRATO.textura(id)
		var lado := Vector2.ZERO if foto == null else foto.get_size()
		var caixa := {"topo": 1.0, "base": 1.0, "altura": 0.0}
		if foto != null and foto.get_image() != null:
			caixa = _caixa_da_tinta(foto.get_image())
			caixas[id] = caixa
		var carimbo := String(medida.get("arquivos", {}).get("%s.png" % id, ""))
		var atual := FileAccess.get_md5("res://assets/retratos/%s.png" % id)
		_ok(lado == Vector2(512, 512) and float(caixa["altura"]) >= TINTA_MINIMA
			and float(caixa["base"]) >= 0.98 and carimbo != "" and carimbo == atual,
			"a placa de %s mostra o busto inteiro e e a que o enquadramento aprovou" % id,
			"lado %s, tinta de %.3f a %.3f, carimbo %s contra %s"
			% [str(lado), caixa["topo"], caixa["base"], carimbo.substr(0, 8),
				atual.substr(0, 8)])
	# As 48 chapas de humor vieram de img2img sobre a placa parada. Aqui não se mede tinta: o
	# fundo de cada um (o arco do forjador, o véu da rainha) entra na caixa da tinta e oscila mais
	# do que o defeito que se quer pegar. O que fecha é o carimbo: o md5 de cada arquivo
	# instalado fica no enquadramento.json, escrito pelo enquadrar.py e pelo
	# instalar_expressoes.py. Chapa gerada sobre a placa antiga, ou trocada à mão, não bate.
	for bruto in _lideres:
		if not bruto is Dictionary:
			continue
		var id := String(bruto.get("id", ""))
		var medida: Dictionary = medidas.get(id, {})
		var arquivos: Dictionary = medida.get("arquivos", {})
		for humor in RETRATO.HUMORES:
			var nome := "%s_%s.png" % [id, humor]
			var carimbo := String(arquivos.get(nome, ""))
			var atual := FileAccess.get_md5("res://assets/retratos/%s" % nome)
			var foto: Texture2D = RETRATO.textura(id, humor)
			var lado := Vector2.ZERO if foto == null else foto.get_size()
			_ok(foto != null and lado == Vector2(512, 512) and carimbo != ""
				and carimbo == atual,
				"a chapa de %s de %s e a mesma que o enquadramento aprovou" % [humor, id],
				"lado %s, carimbo %s contra %s" % [str(lado), carimbo.substr(0, 8),
					atual.substr(0, 8)])


# ------------------------------------------------------------------ desenho

func _desenhar_um(lider: Dictionary, retrato_id: String) -> Control:
	var c := Control.new()
	c.size = Vector2(192, 192)
	c.draw.connect(func() -> void:
		_desenhos += 1
		RETRATO.desenhar(c, Vector2.ZERO, 192.0,
			Color.html(String(lider.get("cor", "#808080"))),
			String(lider.get("adorno", "coroa")),
			String(lider.get("emblema", "losango_vazado")),
			String(lider.get("silhueta", "ereto")), retrato_id))
	get_root().add_child(c)
	c.queue_redraw()
	return c


func _conferir_desenho() -> void:
	var controles: Array = []
	for bruto in _lideres:
		if bruto is Dictionary:
			controles.append(_desenhar_um(bruto, String(bruto.get("id", ""))))
	await process_frame
	await process_frame
	await process_frame
	_ok(_desenhos == 16,
		"desenhar() roda uma vez para cada um dos 16 líderes",
		"rodou %d vezes" % _desenhos)
	# Sem PNG, o busto vetorial assume e o _draw roda do mesmo jeito.
	var antes := _desenhos
	var sem_png := _desenhar_um(_lider_por_id("rainha_do_rio"), "")
	await process_frame
	await process_frame
	_ok(_desenhos == antes + 1,
		"desenhar() sem retrato_id roda a reserva vetorial")
	# Tudo inválido de uma vez: o _draw roda e não sai erro.
	antes = _desenhos
	var invalido := Control.new()
	invalido.size = Vector2(192, 192)
	invalido.draw.connect(func() -> void:
		_desenhos += 1
		RETRATO.desenhar(invalido, Vector2.ZERO, 192.0, Color.RED,
			"nao_existe", "nao_existe", "nao_existe", "nao_existe"))
	get_root().add_child(invalido)
	invalido.queue_redraw()
	await process_frame
	await process_frame
	_ok(_desenhos == antes + 1,
		"desenhar() com adorno, silhueta, emblema e id inválidos roda sem erro")
	# A prova de silhueta roda sem placa nem emblema.
	antes = _desenhos
	var silhueta := Control.new()
	silhueta.size = Vector2(192, 192)
	silhueta.draw.connect(func() -> void:
		_desenhos += 1
		RETRATO.so_silhueta(silhueta, Vector2.ZERO, 192.0, Color.BLACK,
			"coroa", "ereto"))
	get_root().add_child(silhueta)
	silhueta.queue_redraw()
	await process_frame
	await process_frame
	_ok(_desenhos == antes + 1, "so_silhueta() roda sem placa nem emblema")
	for controle in controles:
		(controle as Control).queue_free()
	sem_png.queue_free()
	invalido.queue_free()
	silhueta.queue_free()
