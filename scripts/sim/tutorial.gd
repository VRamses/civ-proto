# Maquina de passos do tutorial, em estado puro.
#
# O tutorial nao guarda nada aqui: o chamador guarda o Dictionary devolvido por `inicial()`
# e passa ele de volta a cada `avancar`. Sem sorteio, sem relogio e sem estado global,
# porque a cena precisa poder salvar, recarregar e provar o mesmo passo.
extends RefCounted
class_name Tutorial

const SELECIONAR_COLONO := "selecionar_colono"
const FUNDAR := "fundar"
const ABRIR_CIDADE := "abrir_cidade"
const ESCOLHER_PRODUCAO := "escolher_producao"
const VIRAR_TURNO := "virar_turno"

const TEXTO_FINAL := "Tutorial concluído. O mapa é seu: funde mais cidades, pesquise e não deixe o rival crescer."


# Os cinco passos, na ordem em que o jogador precisa deles. Cada texto diz o que fazer com
# o mouse ou com a tecla, porque o tutorial ensina na tela e nao em documento.
static func passos() -> Array:
	return [
		{
			"indice": 0,
			"chave": SELECIONAR_COLONO,
			"titulo": "Seu colono",
			"texto": "Clique na unidade parada no mapa. É o seu colono, e ele funda a primeira cidade.",
		},
		{
			"indice": 1,
			"chave": FUNDAR,
			"titulo": "Fundar a cidade",
			"texto": "Com o colono selecionado, aperte B ou clique em Fundar. A cidade nasce nas casas em volta.",
		},
		{
			"indice": 2,
			"chave": ABRIR_CIDADE,
			"titulo": "Abrir a cidade",
			"texto": "Clique na cidade ou aperte C. O painel mostra o que ela rende e o que ela está produzindo.",
		},
		{
			"indice": 3,
			"chave": ESCOLHER_PRODUCAO,
			"titulo": "Escolher a produção",
			"texto": "Clique em um item da fila. A cidade gasta produção a cada turno até o item ficar pronto.",
		},
		{
			"indice": 4,
			"chave": VIRAR_TURNO,
			"titulo": "Passar o turno",
			"texto": "Aperte N ou clique em Turno. O rival joga, e as suas cidades trabalham o mapa.",
		},
	]


static func inicial() -> Dictionary:
	return {"indice": 0, "concluido": false}


# Avanca so quando o evento e o do passo atual. Devolve sempre um Dictionary novo: o
# estado recebido nunca e alterado.
static func avancar(estado_tutorial: Dictionary, evento: String) -> Dictionary:
	var estado: Dictionary = _normalizar(estado_tutorial)
	if bool(estado["concluido"]):
		return estado
	var lista: Array = passos()
	var indice: int = int(estado["indice"])
	var passo: Dictionary = lista[indice]
	if String(passo["chave"]) != evento:
		return estado
	var proximo := indice + 1
	return {"indice": proximo, "concluido": proximo >= lista.size()}


static func concluido(estado_tutorial: Dictionary) -> bool:
	return bool(_normalizar(estado_tutorial)["concluido"])


static func texto(estado_tutorial: Dictionary) -> String:
	var estado: Dictionary = _normalizar(estado_tutorial)
	if bool(estado["concluido"]):
		return TEXTO_FINAL
	var passo: Dictionary = passos()[int(estado["indice"])]
	return String(passo["texto"])


static func titulo(estado_tutorial: Dictionary) -> String:
	var estado: Dictionary = _normalizar(estado_tutorial)
	if bool(estado["concluido"]):
		return "Tutorial concluído"
	var passo: Dictionary = passos()[int(estado["indice"])]
	return String(passo["titulo"])


# "2 de 5" para o rodape da tela. Depois do fim mostra "5 de 5", e nao "6 de 5".
static func progresso(estado_tutorial: Dictionary) -> String:
	var estado: Dictionary = _normalizar(estado_tutorial)
	var total: int = passos().size()
	var feito: int = mini(int(estado["indice"]), total)
	return "%d de %d" % [feito, total]


# Chave do passo atual, ou vazio depois do fim. Serve para a cena decidir que evento
# aceitar sem repetir a tabela.
static func chave_atual(estado_tutorial: Dictionary) -> String:
	var estado: Dictionary = _normalizar(estado_tutorial)
	if bool(estado["concluido"]):
		return ""
	return String(passos()[int(estado["indice"])]["chave"])


# Estado malformado, vindo de arquivo ou de cena antiga, cai no passo zero em vez de
# estourar indice fora da lista.
static func _normalizar(estado_tutorial: Dictionary) -> Dictionary:
	var lista: Array = passos()
	var bruto = estado_tutorial.get("indice", 0)
	var indice: int = int(bruto) if bruto is int or bruto is float else 0
	indice = clampi(indice, 0, lista.size())
	var fim: bool = bool(estado_tutorial.get("concluido", false)) or indice >= lista.size()
	if fim:
		indice = lista.size()
	return {"indice": indice, "concluido": fim}
