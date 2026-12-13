extends RefCounted
## Bárbaros: um tipo por era, acampamentos que nascem na névoa e unidades que saem deles. O
## módulo é puro: quem controla o mapa informa a era e recebe a ficha, quem conta os tiles de
## névoa recebe o teto de acampamentos. Os números saem da nota 84, seção 7.

const ERAS: Array[String] = [
	"antiga",
	"classica",
	"medieval",
	"renascentista",
	"industrial",
	"moderna",
	"contemporanea",
	"futuro",
]

## Ficha de cada era: id, nome de tela, força, movimento, alcance e papel. O papel em ASCII é o
## mesmo vocabulário das classes: corpo a corpo, naval ou à distância. O nome é texto de tela.
const FICHAS := {
	"antiga": {"id": "saqueador", "nome": "Saqueador", "forca": 6, "movimento": 2, "alcance": 1, "papel": "corpo_a_corpo"},
	"classica": {"id": "pirata", "nome": "Pirata", "forca": 8, "movimento": 3, "alcance": 1, "papel": "naval"},
	"medieval": {"id": "mercenario", "nome": "Mercenário", "forca": 13, "movimento": 2, "alcance": 1, "papel": "corpo_a_corpo"},
	"renascentista": {"id": "corsario", "nome": "Corsário", "forca": 14, "movimento": 3, "alcance": 1, "papel": "naval"},
	"industrial": {"id": "insurgente", "nome": "Insurgente", "forca": 24, "movimento": 2, "alcance": 1, "papel": "corpo_a_corpo"},
	"moderna": {"id": "guerrilheiro", "nome": "Guerrilheiro", "forca": 26, "movimento": 2, "alcance": 1, "papel": "corpo_a_corpo"},
	"contemporanea": {"id": "miliciano", "nome": "Miliciano", "forca": 30, "movimento": 2, "alcance": 2, "papel": "a_distancia"},
	"futuro": {"id": "saqueador_sintetico", "nome": "Saqueador Sintético", "forca": 34, "movimento": 3, "alcance": 2, "papel": "a_distancia"},
}

const RECOMPENSA_ACAMPAMENTO := 25
const TETO_XP := 20
const TETO_ACAMPAMENTOS := 6
const NEVOA_POR_ACAMPAMENTO := 12
const CHANCE_POR_TILE := 2
const CHANCE_FURIOSA := 4
const RAIO_UNIDADES := 4
## Raio de caca: o barbaro so enxerga presa ate 8 tiles dele. Fora disso fica na nevoa, e isso
## tambem limita a busca de caminho dele ao bairro do acampamento em vez do mapa inteiro.
const ALCANCE_DE_CACA := 8
const MAX_UNIDADES_POR_ACAMPAMENTO := 2
const RITMO_UNIDADE := 8
const RITMO_FURIOSO := 4
const DEFASAGEM_DE_FORCA := 4


static func existe_era(era: String) -> bool:
	return FICHAS.has(era)


## Ficha da era, ou dicionário vazio para era desconhecida: quem chama não precisa conferir.
static func tipo_da_era(era: String) -> Dictionary:
	return FICHAS.get(era, {})


static func forca_da_era(era: String) -> int:
	return int(FICHAS.get(era, {}).get("forca", 0))


static func movimento_da_era(era: String) -> int:
	return int(FICHAS.get(era, {}).get("movimento", 0))


static func alcance_da_era(era: String) -> int:
	return int(FICHAS.get(era, {}).get("alcance", 0))


static func papel_da_era(era: String) -> String:
	return String(FICHAS.get(era, {}).get("papel", ""))


static func nome_do_tipo(era: String) -> String:
	return String(FICHAS.get(era, {}).get("nome", ""))


## O id é um bárbaro do módulo, e não uma unidade do catálogo de produção. A simulação usa esta
## checagem para separar família de combate e classe naval sem consultar o catálogo.
static func eh_barbaro(tipo: String) -> bool:
	for era in ERAS:
		if String(FICHAS[era].get("id", "")) == tipo:
			return true
	return false


## Papel do bárbaro pelo id do tipo, para a simulação achar a classe naval sem saber a era.
static func papel_do_tipo(tipo: String) -> String:
	for era in ERAS:
		if String(FICHAS[era].get("id", "")) == tipo:
			return String(FICHAS[era].get("papel", ""))
	return ""


## Teto de acampamentos: 1 para cada 12 tiles de névoa, com teto de 6 no mapa.
static func teto_de_acampamentos(tiles_de_nevoa: int) -> int:
	if tiles_de_nevoa <= 0:
		return 0
	return mini(int(tiles_de_nevoa / NEVOA_POR_ACAMPAMENTO), TETO_ACAMPAMENTOS)


## Chance de nascer acampamento novo por tile, em pontos percentuais. Furioso dobra.
static func chance_de_acampamento(furioso: bool) -> int:
	return CHANCE_FURIOSA if furioso else CHANCE_POR_TILE


## Ritmo de unidade por acampamento, em turnos. Furioso reduz para a metade.
static func ritmo_de_unidade(furioso: bool) -> int:
	return RITMO_FURIOSO if furioso else RITMO_UNIDADE


## Força do bárbaro limitada: nunca passa de 4 abaixo da unidade militar mais forte desbloqueada.
## Sem referência (mais_forte zero ou negativo), devolve a força crua da tabela da era.
static func forca_limitada(era: String, mais_forte: int) -> int:
	var base := forca_da_era(era)
	if mais_forte <= 0:
		return base
	return mini(base, maxi(mais_forte - DEFASAGEM_DE_FORCA, 1))
