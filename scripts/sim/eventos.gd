extends RefCounted
## Filtro de notificação: a regra do dono, escrita uma vez, sem tela e sem estado.
##
## O dono pediu, em 05/12/2026, que o aviso fale do império dele ou do mundo, e cale o
## boletim do adversário: "não quero saber se uma cidade de outro jogador cresceu ou se o
## clique foi fora da área. Elas devem ser apenas notificações sobre coisas no meu império ou
## se outros jogares declararem guerra entre si, fizerem as pazes, capitais forem dominadas ou
## jogadores forem eliminados."
##
## Cada evento carrega `dono` (quem age) e `alvo` (quem sofre). Um evento sem dono nenhum é
## evento de ninguém: fica de fora, porque é exatamente o que o dono mandou calar. As funções
## aqui são puras de propósito: a prova de `tools/teste_eventos.gd` chama esta tabela direto,
## sem abrir o jogo, e a mesma tabela é a que roda na tela.

## Tipos que são notícia do mundo: passam mesmo quando nenhum dos lados é o jogador. O `fim`
## não entra: quando a partida acaba, a tela de fim já diz o motivo em letra grande, e um
## cartão repetindo a mesma frase é ruído no único momento em que a tela inteira fala.
const DO_MUNDO := ["guerra", "paz", "eliminacao"]

## Tipos que só passam quando o império do jogador está envolvido de algum jeito. O boletim do
## rival ("O rival agiu: fundar 1, mover 2") não está aqui e não passa: ele é o retrato do
## turno do outro, que é o que o dono mandou calar.
const DO_IMPERIO := [
	"tecnologia", "era", "cidade", "edificio", "fronteira", "rota", "combate",
	"conquista", "diplomacia", "ouro",
]


static func interessa(evento: Dictionary, dono: int) -> bool:
	var tipo := String(evento.get("tipo", ""))
	if tipo == "":
		return false
	# Capital dominada é a exceção do mundo que o dono listou pelo nome: cidade comum tomada
	# entre dois outros povos não é notícia, capital é.
	if tipo == "conquista":
		if bool(evento.get("capital", false)):
			return true
		return envolve(evento, dono)
	if DO_MUNDO.has(tipo):
		return true
	return envolve(evento, dono)


# O jogador está de algum lado do evento? Quem age é `dono`, quem sofre é `alvo`, e um evento
# que não marca nenhum dos dois não é do império dele.
static func envolve(evento: Dictionary, dono: int) -> bool:
	if int(evento.get("dono", -1)) == int(dono):
		return true
	return int(evento.get("alvo", -1)) == int(dono)
