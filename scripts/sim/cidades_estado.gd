extends RefCounted
## Cidades-estado: amizade e aliança por influência, bônus por tipo e por era, presentes e
## missões. O módulo é puro: quem controla a cidade-estado informa a era e o nível e recebe o
## bônus numérico. Os números saem da nota 84, seção 6.

const QUANTIDADE := 8
const AMIZADE := 10
const ALIANCA := 25
const DECAIMENTO := 1
const REDUCAO_POR_POLITICA := 0.25
const PRESENTE_OURO_CUSTO := 15
const PRESENTE_OURO_TETO := 20
const PRESENTE_UNIDADE := 2
const PRIMEIRO_CONTATO_OURO := 15
const MISSAO := 8
const INFLUENCIA_MINIMA := 0
const TERRITORIO := 7
const DISTANCIA_DA_CAPITAL := 6
const DISTANCIA_ENTRE := 4
const COSTEIRAS := 3
const INTERIORES := 5

const TIPOS: Array[String] = ["cultural", "mercantil", "militarista"]
const DISTRIBUICAO := {"cultural": 3, "mercantil": 3, "militarista": 2}

const TIPO_CULTURAL := "cultural"
const TIPO_MERCANTIL := "mercantil"
const TIPO_MILITARISTA := "militarista"

## Faixas de era do bônus cultural, na nossa escala de 8 eras.
const FAIXA_ANTIGA := "antiga_classica"
const FAIXA_MEDIEVAL := "medieval_renascentista"
const FAIXA_INDUSTRIAL := "industrial_futuro"

## Bônus de cultura do tipo cultural por faixa, na ordem [amigo, aliado].
const BONUS_CULTURAL := {
	FAIXA_ANTIGA: [2, 4],
	FAIXA_MEDIEVAL: [3, 6],
	FAIXA_INDUSTRIAL: [4, 8],
}

const FELICIDADE_AMIGO := 1
const FELICIDADE_ALIADO := 2
const RITMO_AMIGO := 20
const RITMO_ALIADO := 15


static func existe_tipo(tipo: String) -> bool:
	return TIPOS.has(tipo)


static func nome_do_tipo(tipo: String) -> String:
	match tipo:
		TIPO_CULTURAL:
			return "Cultural"
		TIPO_MERCANTIL:
			return "Mercantil"
		TIPO_MILITARISTA:
			return "Militarista"
	return ""


static func quantidade_do_tipo(tipo: String) -> int:
	return int(DISTRIBUICAO.get(tipo, 0))


static func faixa_da_era(era: String) -> String:
	match era:
		"antiga", "classica":
			return FAIXA_ANTIGA
		"medieval", "renascentista":
			return FAIXA_MEDIEVAL
		"industrial", "moderna", "contemporanea", "futuro":
			return FAIXA_INDUSTRIAL
	return ""


## Bônus de cultura do tipo cultural, na era e no nível pedidos. Era desconhecida devolve zero.
static func bonus_cultural(era: String, aliado: bool) -> int:
	var faixa := faixa_da_era(era)
	if faixa == "":
		return 0
	var par: Array = BONUS_CULTURAL.get(faixa, [0, 0])
	return int(par[1] if aliado else par[0])


## Bônus do tipo mercantil: amigo dá felicidade, aliado dá mais felicidade e um luxo.
static func bonus_mercantil(aliado: bool) -> Dictionary:
	if aliado:
		return {"felicidade": FELICIDADE_ALIADO, "luxo": 1}
	return {"felicidade": FELICIDADE_AMIGO}


## Ritmo de unidade grátis do tipo militarista, em turnos.
static func ritmo_militarista(aliado: bool) -> int:
	return RITMO_ALIADO if aliado else RITMO_AMIGO


## Influência ganha por presente de ouro: 1 por 15 de ouro, teto de 20 por presente.
static func influencia_por_presente_de_ouro(ouro: int) -> int:
	return mini(int(ouro / PRESENTE_OURO_CUSTO), PRESENTE_OURO_TETO)


## Decaimento de influência por turno, com a redução da política quando ela vale.
static func decaimento_por_turno(tem_politica: bool) -> float:
	if tem_politica:
		return float(DECAIMENTO) * (1.0 - REDUCAO_POR_POLITICA)
	return float(DECAIMENTO)
