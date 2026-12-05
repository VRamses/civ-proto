extends RefCounted

# Configurações do jogo: os ajustes que existem, o valor de cada um, o que fica salvo e o texto
# que a tela mostra. Aqui não há nó de cena nem desenho: este arquivo é o estado, e quem aplica
# no AudioServer, na janela e no viewport é o main.gd. A separação existe para a prova headless
# poder carregar, mudar, salvar e reler sem abrir uma tela.
#
# O padrão de cada ajuste é o valor que o jogo já usava antes de existir tela de configuração:
# nada muda para quem nunca abriu o menu, e a primeira gravação só acontece quando alguém mexe.
#
# A tabela AJUSTES é a única lista: a tela desenha o que está aqui e a prova cobra o que está
# aqui. Ajuste novo é uma linha nesta tabela, não um bloco novo na tela.

const CAMINHO := "user://config.cfg"

# Tipos de controle que a tela sabe desenhar:
#   "passo"  número que anda de tantos em tantos entre mínimo e máximo (volume, escala)
#   "escolha" uma opção de uma lista fechada (modo da tela, resolução, ligado/desligado)
const TIPO_PASSO := "passo"
const TIPO_ESCOLHA := "escolha"

# Grupos na ordem em que aparecem na tela, com o título de cada um.
const GRUPOS := ["Som", "Tela", "Gráficos"]

const LIGADO := "ligado"
const DESLIGADO := "desligado"

const AJUSTES := [
	{
		"chave": "som_volume", "grupo": "Som", "rotulo": "Volume geral",
		"tipo": TIPO_PASSO, "minimo": 0, "maximo": 100, "passo": 10, "sufixo": "%",
		"padrao": 80,
	},
	{
		"chave": "som_mudo", "grupo": "Som", "rotulo": "Silêncio",
		"tipo": TIPO_ESCOLHA, "padrao": DESLIGADO,
		"opcoes": [["desligado", "Desligado"], ["ligado", "Ligado"]],
	},
	{
		"chave": "som_interface", "grupo": "Som", "rotulo": "Som da interface",
		"tipo": TIPO_ESCOLHA, "padrao": LIGADO,
		"opcoes": [[LIGADO, "Ligado"], [DESLIGADO, "Desligado"]],
	},
	{
		"chave": "som_jogo", "grupo": "Som", "rotulo": "Som do jogo",
		"tipo": TIPO_ESCOLHA, "padrao": LIGADO,
		"opcoes": [[LIGADO, "Ligado"], [DESLIGADO, "Desligado"]],
	},
	{
		"chave": "tela_modo", "grupo": "Tela", "rotulo": "Modo da janela",
		"tipo": TIPO_ESCOLHA, "padrao": "janela",
		"opcoes": [["janela", "Janela"], ["cheia", "Tela cheia"], ["sem_borda", "Sem borda"]],
	},
	{
		"chave": "tela_resolucao", "grupo": "Tela", "rotulo": "Resolução",
		"tipo": TIPO_ESCOLHA, "padrao": "1600x900",
		"opcoes": [
			["1280x720", "1280 × 720"],
			["1600x900", "1600 × 900"],
			["1920x1080", "1920 × 1080"],
			["2560x1440", "2560 × 1440"],
		],
	},
	{
		"chave": "tela_vsync", "grupo": "Tela", "rotulo": "Sincronia vertical",
		"tipo": TIPO_ESCOLHA, "padrao": LIGADO,
		"opcoes": [[LIGADO, "Ligada"], [DESLIGADO, "Desligada"]],
	},
	{
		"chave": "graficos_sombras", "grupo": "Gráficos", "rotulo": "Sombras",
		"tipo": TIPO_ESCOLHA, "padrao": LIGADO,
		"opcoes": [[LIGADO, "Ligadas"], [DESLIGADO, "Desligadas"]],
	},
	{
		"chave": "graficos_msaa", "grupo": "Gráficos", "rotulo": "Antisserrilhado",
		"tipo": TIPO_ESCOLHA, "padrao": "2x",
		"opcoes": [["desligado", "Desligado"], ["2x", "2×"], ["4x", "4×"]],
	},
	{
		"chave": "graficos_escala", "grupo": "Gráficos", "rotulo": "Escala da interface",
		"tipo": TIPO_ESCOLHA, "padrao": "100",
		"opcoes": [["100", "100%"], ["125", "125%"], ["150", "150%"]],
	},
]

var _valores := {}
var _arquivo_lido := false


func _init() -> void:
	restaurar()


# A tabela de ajustes, para quem precisa desenhar ou provar. Devolve cópia rasa: a tela não
# deve reescrever a tabela por acidente.
static func ajustes() -> Array:
	return AJUSTES.duplicate(true)


static func ajuste(chave: String) -> Dictionary:
	for item in AJUSTES:
		if str(item["chave"]) == chave:
			return item
	return {}


static func chaves() -> Array[String]:
	var lista: Array[String] = []
	for item in AJUSTES:
		lista.append(str(item["chave"]))
	return lista


static func chaves_do_grupo(grupo: String) -> Array[String]:
	var lista: Array[String] = []
	for item in AJUSTES:
		if str(item["grupo"]) == grupo:
			lista.append(str(item["chave"]))
	return lista


func restaurar() -> void:
	_valores.clear()
	for item in AJUSTES:
		_valores[str(item["chave"])] = item["padrao"]


func obter(chave: String) -> Variant:
	return _valores.get(chave, null)


func obter_texto(chave: String) -> String:
	return texto_do_valor(chave, obter(chave))


func obter_booleano(chave: String) -> bool:
	return str(obter(chave)) == LIGADO


func obter_numero(chave: String) -> int:
	return int(str(obter(chave)))


func obter_tamanho() -> Vector2i:
	var bruto := str(obter("tela_resolucao"))
	var partes := bruto.split("x")
	if partes.size() != 2:
		return Vector2i(1600, 900)
	return Vector2i(int(partes[0]), int(partes[1]))


# Aplica um valor já validado. Devolve true quando o valor mudou de fato, que é o que a tela
# usa para não tocar som nem gravar arquivo à toa.
#
# Nas linhas de liga e desliga o valor guardado é texto ("ligado"/"desligado"), mas quem chama de
# fora pensa em booleano: `definir("som_jogo", false)` era recusado em silêncio pela validação e
# o ajuste ficava como estava. O booleano vira a palavra da opção antes de validar, e a regra de
# recusar valor fora da lista continua valendo para todo o resto.
func definir(chave: String, valor: Variant) -> bool:
	var item := ajuste(chave)
	if item.is_empty():
		return false
	if valor is bool and str(item["tipo"]) == TIPO_ESCOLHA:
		for par in item["opcoes"]:
			if str(par[0]) == LIGADO or str(par[0]) == DESLIGADO:
				valor = LIGADO if bool(valor) else DESLIGADO
				break
	if not _valor_valido(item, valor):
		return false
	if str(obter(chave)) == str(valor) or obter(chave) == valor:
		return false
	_valores[chave] = valor
	return true


# Anda um passo na lista do ajuste: +1 para a direita, -1 para a esquerda. Nos ajustes de passo
# numérico o valor anda de tanto em tanto e dá a volta nas pontas, porque voltar do 0 para o 100
# é o que o jogador espera de um botão de volume, e parar no 0 obrigaria dez cliques para subir.
func passo(chave: String, direcao: int) -> bool:
	var item := ajuste(chave)
	if item.is_empty() or direcao == 0:
		return false
	if str(item["tipo"]) == TIPO_PASSO:
		var minimo := int(item["minimo"])
		var maximo := int(item["maximo"])
		var pulo := int(item["passo"])
		var quantos := int(roundf(float(maximo - minimo) / float(pulo))) + 1
		var atual := obter_numero(chave)
		var indice := int(roundf(float(atual - minimo) / float(pulo)))
		indice = (indice + direcao + quantos) % quantos
		return definir(chave, minimo + indice * pulo)
	var opcoes: Array = item["opcoes"]
	var atual_texto := str(obter(chave))
	var indice_opcao := 0
	for i in range(opcoes.size()):
		if str(opcoes[i][0]) == atual_texto:
			indice_opcao = i
	indice_opcao = (indice_opcao + direcao + opcoes.size()) % opcoes.size()
	return definir(chave, str(opcoes[indice_opcao][0]))


func texto_do_valor(chave: String, valor: Variant) -> String:
	var item := ajuste(chave)
	if item.is_empty():
		return str(valor)
	if str(item["tipo"]) == TIPO_PASSO:
		return "%d%s" % [int(valor), str(item.get("sufixo", ""))]
	var procurado := str(valor)
	for par in item["opcoes"]:
		if str(par[0]) == procurado:
			return str(par[1])
	return procurado


func _valor_valido(item: Dictionary, valor: Variant) -> bool:
	if str(item["tipo"]) == TIPO_PASSO:
		if not (valor is int or valor is float):
			return false
		var numero := int(valor)
		return numero >= int(item["minimo"]) and numero <= int(item["maximo"])
	for par in item["opcoes"]:
		if str(par[0]) == str(valor):
			return true
	return false


# ------------------------------------------------------------------ disco


func carregar() -> bool:
	var arquivo := ConfigFile.new()
	var erro := arquivo.load(CAMINHO)
	restaurar()
	if erro != OK:
		_arquivo_lido = false
		return false
	_arquivo_lido = true
	for item in AJUSTES:
		var chave := str(item["chave"])
		var bruto: Variant = arquivo.get_value(str(item["grupo"]).to_lower(), chave, null)
		if bruto == null:
			continue
		# O arquivo é texto na máquina do jogador e pode ter sido editado à mão: valor fora da
		# lista é ignorado e o padrão continua, em vez de o jogo abrir com uma opção que não existe.
		if str(item["tipo"]) == TIPO_PASSO:
			if bruto is int or bruto is float or (bruto is String and str(bruto).is_valid_int()):
				definir(chave, int(bruto))
			continue
		definir(chave, str(bruto).strip_edges().to_lower())
	return true


func salvar() -> bool:
	var arquivo := ConfigFile.new()
	for item in AJUSTES:
		var chave := str(item["chave"])
		arquivo.set_value(str(item["grupo"]).to_lower(), chave, obter(chave))
	return arquivo.save(CAMINHO) == OK


func arquivo_existe() -> bool:
	return FileAccess.file_exists(CAMINHO)


func foi_lido() -> bool:
	return _arquivo_lido


# Texto de apoio da tela: quantos ajustes mudaram em relação ao padrão. A tela escreve isso no
# rodapé, para o jogador saber se saiu do padrão sem abrir cada linha.
func quantos_fora_do_padrao() -> int:
	var total := 0
	for item in AJUSTES:
		var chave := str(item["chave"])
		if str(obter(chave)) != str(item["padrao"]):
			total += 1
	return total
