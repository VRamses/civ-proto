extends RefCounted

# Ações que cada tipo de unidade tem, em uma tabela só.
#
# O cartão da unidade mostrava sempre a mesma fileira de três botões e a única diferença
# entre um batedor e um arqueiro era o botão sumir. Aqui a lista é por classe e por tipo:
# quem lê esta tabela sabe o que a unidade pode fazer sem abrir o cartão, e o painel e a
# prova automática leem a mesma fonte, então não existe a versão do texto e a versão do
# clique.
#
# A ordem da lista é a ordem da fileira no cartão: primeiro o que muda o mapa (atacar,
# fundar, melhorar, explorar), depois a postura (fortificar, dormir), depois o que desfaz
# ordem (parar) e por último o que tira a peça do jogo (desbandar).
#
# A disponibilidade é julgada com o contexto que a cena entrega. Ação que a classe tem e o
# momento recusa continua na fileira, apagada e com o motivo escrito na ajuda: é isso que
# ensina a regra. Ação que a classe não tem não nasce.

const ATACAR := "atacar"
const FUNDAR := "fundar"
const MELHORAR := "melhorar"
const EXPLORAR := "explorar"
const FORTIFICAR := "fortificar"
const PROMOVER := "promover"
const DORMIR := "dormir"
const PARAR := "parar"
const DESBANDAR := "desbandar"

# Rótulo curto com a tecla, no mesmo padrão dos outros botões do jogo.
const ROTULOS := {
	ATACAR: "Atacar  A",
	FUNDAR: "Fundar  B",
	MELHORAR: "Construir  M",
	EXPLORAR: "Explorar  E",
	FORTIFICAR: "Fortificar  F",
	PROMOVER: "Promover  V",
	DORMIR: "Dormir  Z",
	PARAR: "Parar  P",
	DESBANDAR: "Remover  X",
}

const TECLAS := {
	ATACAR: "A",
	FUNDAR: "B",
	MELHORAR: "M",
	EXPLORAR: "E",
	FORTIFICAR: "F",
	PROMOVER: "V",
	DORMIR: "Z",
	PARAR: "P",
	DESBANDAR: "X",
}

# O que o tipo ainda não tem, dito na linha de ajuda quando nenhuma ação está apagada. Vazio é
# tipo sem nota. O trabalhador saiu daqui quando ganhou o botão de construir: a frase dizia que
# a melhoria não existia no jogo, e agora ela existe, então o motivo de qualquer recusa vem de
# melhorias.pode_construir e a nota só serve para o que ainda não tem ação nenhuma.
const NOTAS := {}


# Lista de ações da unidade, na ordem da fileira. Cada item é
# {"id", "rotulo", "tecla", "disponivel", "motivo"}.
static func da_unidade(contexto: Dictionary) -> Array:
	var classe := String(contexto.get("classe", ""))
	var tipo := String(contexto.get("tipo", ""))
	var forca := int(contexto.get("forca", 0))
	var movimentos := int(contexto.get("movimentos", 0))
	var lista := []

	# Civil não ataca e não fortifica: o que ela tem é o trabalho dela.
	var tem_forca := forca > 0
	var militar := classe == "militar"
	var naval := classe == "naval"
	var civil := classe == "civil"

	if militar or naval:
		if tem_forca:
			lista.append(_item(ATACAR, bool(contexto.get("pode_atacar", false)),
				String(contexto.get("motivo_do_ataque", ""))))

	if tipo == "colono":
		lista.append(_item(FUNDAR, bool(contexto.get("pode_fundar", false)),
			String(contexto.get("motivo_do_fundar", ""))))

	# Construir é o ofício do trabalhador, como Fundar é o do colono: o botão nasce sempre para
	# ele e o momento (terreno, tecnologia, obra em andamento) decide se vem aceso. A regra de
	# onde cabe é de melhorias.pode_construir, e o veredito chega pronto no contexto.
	if tipo == "trabalhador":
		var item := _item(MELHORAR, bool(contexto.get("pode_melhorar", false)),
			String(contexto.get("motivo_da_melhoria", "")))
		# Ressalva 8 do dono: o botão diz o que vai ser erguido, como o "Construct a Farm" do
		# Civ V, em vez de só "Construir". Sem sugestão (nada cabe na casa agora) ele volta ao
		# rótulo genérico e a frase de motivo explica a recusa. O nome da obra não cabe na
		# coluna de uma ação, então o item pede duas colunas da grade.
		var sugestao: Dictionary = contexto.get("melhoria_sugerida", {})
		var nome := String(sugestao.get("nome", ""))
		if not nome.is_empty():
			item["rotulo"] = "Construir %s  %s" % [nome, String(TECLAS[MELHORAR])]
			item["colunas"] = 2
		lista.append(item)

	# Explorar é do batedor e dos navios: é o que eles fazem além de brigar. O batedor é o
	# único militar que enxerga longe e é o que o jogador manda para o escuro.
	if tipo == "batedor" or naval:
		var motivo := ""
		if movimentos <= 0:
			motivo = "Sem movimento neste turno"
		elif not bool(contexto.get("tem_escuro", false)):
			motivo = "Nada a revelar por perto"
		lista.append(_item(EXPLORAR, motivo == "", motivo))

	if militar:
		var motivo_fortificar := ""
		if bool(contexto.get("fortificado", false)):
			motivo_fortificar = "Já fortificado aqui"
		lista.append(_item(FORTIFICAR, motivo_fortificar == "", motivo_fortificar))

	# Promover é de quem briga: só militar e naval acumulam XP de combate. O botão nasce para a
	# classe inteira e o momento decide, porque a unidade crua com XP zero não é erro do
	# jogador: é uma unidade que ainda não lutou, e a ajuda diz quanto falta.
	if (militar or naval) and tem_forca:
		var motivo_promover := String(contexto.get("motivo_da_promocao", ""))
		lista.append(_item(PROMOVER, bool(contexto.get("pode_promover", false)),
			motivo_promover))

	# Dormir vale para todo mundo: é a única ação que serve para as três classes.
	var motivo_dormir := ""
	if bool(contexto.get("dormindo", false)):
		motivo_dormir = "Já dormindo"
	lista.append(_item(DORMIR, motivo_dormir == "", motivo_dormir))

	if bool(contexto.get("tem_rota", false)):
		lista.append(_item(PARAR, true, ""))

	lista.append(_item(DESBANDAR, true, ""))
	return lista


static func _item(id: String, disponivel: bool, motivo: String) -> Dictionary:
	return {
		"id": id,
		"rotulo": String(ROTULOS.get(id, id)),
		"tecla": String(TECLAS.get(id, "")),
		"disponivel": disponivel,
		"motivo": motivo,
	}


# Ids que a classe tem, sem julgar o momento. É o que a prova usa para comparar tipos.
static func ids_da_unidade(contexto: Dictionary) -> Array:
	var ids := []
	for acao in da_unidade(contexto):
		ids.append(String(acao.get("id", "")))
	return ids


# Nota do tipo, para a ajuda quando todas as ações estão acesas. Vazio é tipo sem nota.
static func nota(tipo: String) -> String:
	return String(NOTAS.get(tipo, ""))
