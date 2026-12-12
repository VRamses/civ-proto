extends RefCounted
# Classificação de uma casa do mapa: o que a casa é, em palavras, para o cartão que aparece
# no hover.
#
# Este arquivo não desenha, não guarda estado, não lê arquivo e não sorteia. Recebe o
# dicionário da casa, que é o que scripts/hex_grid.gd monta em _make_tile (linha 66), mais um
# contexto opcional, e devolve o mesmo em texto. Tudo o que o jogador lê no cartão nasce
# aqui, e tools/teste_inspecao.gd confere casa por casa contra o grid.
#
# De onde vem cada campo:
#   chave, casa        pos, do dicionário da casa
#   bioma              type, do dicionário da casa
#   camada             level, do dicionário da casa
#   margem             water, do dicionário da casa
#   relevo             type, que decide a geometria (_relevo_da_casa em hex_grid.gd)
#   rendimento         scripts/sim/territorio.gd, a mesma tabela que a cidade usa
#   passagem           contexto["passavel"], que o main tira de grid.is_passable
#   dono, unidade,     contexto["dono"], contexto["unidade"] e contexto["melhoria"], já em
#   melhoria           texto: o main tira de jogo.dono_do_tile, jogo.unidade_no_tile e
#                      jogo.melhoria_da_casa
#   recurso            contexto["recurso"] (o nome) mais contexto["recurso_renda"] (o que ele
#                      soma na casa), que o main tira de mapa.nome_do_recurso e
#                      mapa.rendimento_do_recurso. O recurso mora na camada do mapa, não na
#                      casa: por isso ele não entra em rendimento_do_tipo, que é a tabela pura
#                      de territorio.gd.
#
# A passagem não é recalculada aqui de propósito: a regra é do modelo (passavel em sim/mapa.gd)
# e cópia de regra em arquivo de desenho vira mentira no dia em que o mapa mudar.
#
# O projeto tem camada de recurso desde a fatia A1 (docs/estudio/85-a1-recursos-do-mundo.md):
# a casa pode guardar um recurso do mapa, e o cartão diz qual é e quanto ele soma. A regra de
# qual recurso nasce onde é de scripts/sim/recursos.gd, e não há cópia dela aqui.
#
# O contexto é opcional porque é a parte que depende do estado da partida. Sem ele o cartão
# mostra só o que o terreno diz, em vez de inventar "Sem dono" para uma casa que tem dono.

const TERRITORIO := preload("res://scripts/sim/territorio.gd")

# Teto de itens de qualquer lista que este arquivo monta. É o mesmo limite do cartão, e é
# contrato: a prova reprova lista maior que isto.
const MAXIMO_POR_LISTA := 3

const NOME_DO_BIOMA := {
	"água": "Água",
	"planície": "Planície",
	"campo": "Campo",
	"floresta": "Floresta",
	"colina": "Colina",
	"montanha": "Montanha",
}
const BIOMA_DESCONHECIDO := "Terreno sem tipo"

# Relevo é a geometria que a casa faz acima do próprio tampo (_relevo_da_casa, hex_grid.gd): água
# tem tampo liso, planície, campo e floresta só têm o bisel da borda, colina tem domo e
# montanha tem serra. Quem diz é o tipo, e não o número de height: o relevo da montanha só
# existe depois que os picos do mapa inteiro são levantados, e o da colina encosta no do
# ombro da serra (0,19 contra 0,177), então o número não separa os dois.
const NOME_DO_RELEVO := {
	"água": "Plano",
	"colina": "Domo",
	"montanha": "Serra",
}
const RELEVO_CHAPADO := "Chapado"

const MARGEM_AGUA := "Água"
const MARGEM_TERRA := "Terra firme"
const PASSAGEM_LIVRE := "Passável"
const PASSAGEM_BLOQUEADA := "Intransponível"

const NOME_DO_RENDIMENTO := {
	"comida": "Comida",
	"producao": "Produção",
	"ouro": "Ouro",
	"ciencia": "Ciência",
	"cultura": "Cultura",
	"felicidade": "Felicidade",
}
# Ordem em que o ganho do recurso é escrito. É a mesma de territorio.gd com a felicidade no fim,
# que só recurso de luxo tem: a tabela do terreno não conhece felicidade porque ela é da cidade.
const CHAVES_DO_RECURSO := ["comida", "producao", "ouro", "ciencia", "cultura", "felicidade"]
const SEM_RENDIMENTO := "Sem rendimento"
const SEM_DONO := "Sem dono"
const SEM_UNIDADE := "Sem unidade"
const SEM_MELHORIA := "Sem melhoria"
const SEM_RECURSO := "Sem recurso"

# Rótulo de cada campo na lista do cartão. Campo sem rótulo aqui é desenhado sem prefixo,
# porque o cabeçalho da seção já diz o que ele é.
const ROTULOS := {
	"margem": "Margem",
	"relevo": "Relevo",
	"passagem": "Passagem",
	"dono": "Dono",
	"unidade": "Unidade",
	"melhoria": "Melhoria",
	"recurso": "Recurso",
}

# Toda chave que a classificação pode trazer. A prova percorre esta lista para garantir que
# nenhum texto sai vazio.
const CHAVES := [
	"chave", "casa", "bioma", "camada", "classe", "margem", "relevo", "rendimento",
	"passagem", "dono", "unidade", "melhoria", "recurso",
]


# Identidade estável da casa: a mesma casa devolve a mesma chave em qualquer mapa, e é por
# ela que o cartão sabe que continua na mesma casa sem reescrever o texto a cada quadro.
static func chave(tile: Dictionary) -> String:
	var pos: Vector2i = tile.get("pos", Vector2i.ZERO)
	return "casa:%d:%d" % [pos.x, pos.y]


# O dicionário que o cartão desenha. Só os campos que o terreno sustenta saem sempre; os de
# contexto saem quando o contexto traz a chave, mesmo que ela venha vazia (vazio vira a frase
# que diz que não há, porque o cartão nunca desenha campo sem texto).
static func classificar(tile: Dictionary, contexto: Dictionary = {}) -> Dictionary:
	var pos: Vector2i = tile.get("pos", Vector2i.ZERO)
	var tipo := String(tile.get("type", ""))
	var agua := bool(tile.get("water", false))
	var nivel := int(tile.get("level", 0))
	var bioma := String(NOME_DO_BIOMA.get(tipo, BIOMA_DESCONHECIDO))
	var camada := "Nível %d" % nivel
	var dados := {
		"chave": chave(tile),
		"casa": "%d, %d" % [pos.x, pos.y],
		"bioma": bioma,
		"camada": camada,
		# A classificação formal da casa em uma linha: o bioma e a camada do terreno. É a
		# primeira frase do cartão, e a que o jogador lê sem procurar.
		"classe": "%s, %s" % [bioma, camada.to_lower()],
		"margem": MARGEM_AGUA if agua else MARGEM_TERRA,
		"relevo": relevo_do_tipo(tipo),
		"rendimento": rendimento_do_tipo(tipo),
	}
	if contexto.has("passavel"):
		dados["passagem"] = PASSAGEM_LIVRE if bool(contexto["passavel"]) else PASSAGEM_BLOQUEADA
	if contexto.has("dono"):
		dados["dono"] = _texto_ou(String(contexto["dono"]), SEM_DONO)
	if contexto.has("unidade"):
		dados["unidade"] = _texto_ou(String(contexto["unidade"]), SEM_UNIDADE)
	if contexto.has("melhoria"):
		dados["melhoria"] = _texto_ou(String(contexto["melhoria"]), SEM_MELHORIA)
	if contexto.has("recurso"):
		var renda_do_recurso: Dictionary = contexto.get("recurso_renda", {})
		dados["recurso"] = texto_do_recurso(String(contexto["recurso"]), renda_do_recurso)
	return dados


static func relevo_do_tipo(tipo: String) -> String:
	if NOME_DO_RELEVO.has(tipo):
		return String(NOME_DO_RELEVO[tipo])
	return RELEVO_CHAPADO


# O que a casa rende por turno, na ordem de territorio.gd, com no máximo três itens. Tipo sem
# rendimento nenhum, que hoje é a montanha, sai com a frase inteira em vez de lista vazia.
static func rendimento_do_tipo(tipo: String) -> String:
	var renda: Dictionary = TERRITORIO.rendimento_do_tile(tipo)
	var partes := []
	for chave_renda in TERRITORIO.CHAVES:
		var valor := int(renda.get(chave_renda, 0))
		if valor <= 0:
			continue
		if partes.size() >= MAXIMO_POR_LISTA:
			break
		partes.append("%s %d" % [String(NOME_DO_RENDIMENTO.get(chave_renda, chave_renda)), valor])
	if partes.is_empty():
		return SEM_RENDIMENTO
	return ", ".join(partes)


# Nome de dono, de unidade e de melhoria chega de fora como texto vazio quando não há. O
# cartão nunca desenha campo vazio, então o vazio vira a frase que diz que não há.
static func _texto_ou(texto: String, padrao: String) -> String:
	var limpo := texto.strip_edges()
	return padrao if limpo.is_empty() else limpo


# O recurso com o que ele soma na casa: "Trigo (Comida +1)". A renda vem do mapa, já somada
# pelo módulo de recursos; aqui só se escolhe a ordem e as palavras, do mesmo jeito que
# rendimento_do_tipo faz com a tabela do terreno.
static func texto_do_recurso(nome: String, renda: Dictionary = {}) -> String:
	var limpo := nome.strip_edges()
	if limpo.is_empty():
		return SEM_RECURSO
	var partes := []
	for chave_renda in CHAVES_DO_RECURSO:
		var valor := int(renda.get(chave_renda, 0))
		if valor <= 0:
			continue
		partes.append("%s +%d" % [String(NOME_DO_RENDIMENTO.get(chave_renda, chave_renda)), valor])
	if partes.is_empty():
		return limpo
	return "%s (%s)" % [limpo, ", ".join(partes)]
