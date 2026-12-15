class_name Salvar
extends RefCounted
# Gravação e leitura da partida em JSON versionado, sem conhecer jogo.gd.
# v2: a cidade guarda o território em "tiles", "raio" e "cultura_gasta". Arquivo v1 continua
# aceito: a migração completa o que falta e o carregamento refaz o raio 1 a partir do centro.
# v3: o estado carrega "explorado", a lista de casas já vistas pelo jogador, que é a memória da
# névoa de guerra. Arquivo v1 e v2 continua aceito: sem a chave, a névoa nasce do que a visão do
# momento cobre, porque o arquivo antigo não guardava o mapa já visto.
# v4: a unidade guarda "rota", as casas que faltam andar da ordem de movimento agendada. Arquivo
# v1, v2 e v3 continua aceito: sem a chave a unidade volta parada, que é o que a partida antiga
# sabia fazer, e a caminhada que o jogador não agendou não é inventada.
# v5: melhoria de terreno. O estado guarda "melhorias" (lista de "x,y:id") e a unidade guarda
# "obra_id", "obra_turnos" e "obra_casa", a obra em curso do trabalhador. Arquivo v1 a v4
# continua aceito: sem as chaves a partida volta sem melhoria nenhuma, que é exatamente o que
# aquelas partidas tinham, e obra nenhuma em curso é o que a unidade delas estava fazendo.
# v6: a pesquisa de cada dono guarda "progresso", o mapa de tecnologia para ciência já acumulada
# no nó que ele largou (troca de pesquisa ou cancelamento). Arquivo v1 a v5 continua aceito: sem a
# chave o mapa volta vazio, que é o que aqueles arquivos sabiam, porque a sobra não era guardada.
# v7: a cidade guarda "motivo_travada" ("teto" ou "espaco") junto de "travada", e a missão de
# recurso guarda "conectados", o conjunto de recursos da revelação. Os dois já viajavam no retrato
# da v6 por cópia, mas o carregamento os descartava e o aviso se repetia no turno seguinte. Arquivo
# v1 a v6 continua aceito: cidade travada sem o motivo o refaz pelo teto e pela casa livre, e missão
# sem o conjunto usa como base o que está conectado na carga, para não concluir sozinha.
# A lista de salvamentos ("listar") lê a pasta sem abrir partida e classifica cada arquivo com a
# mesma leitura do carregamento, para a tela não oferecer o que o jogo recusaria; "apagar" some
# com um arquivo e responde ok e motivo.
# Formato do envelope e limites: docs/estudio/10-salvar-carregar.md
# Carregado por preload: const SALVAR := preload("res://scripts/sim/salvar.gd")

const VERSAO := 7
# Versão mais antiga que a leitura ainda aceita. Abaixo disto não existe de onde migrar.
const VERSAO_MINIMA := 1
# Catálogo de líderes, lido só para a lista de salvamentos mostrar o povo de cada partida.
const ARQUIVO_LIDERES := "res://data/sim/lideres.json"
# Sufixos da gravação atômica: o texto nasce na provisória e o save anterior vira a cópia.
const SUFIXO_PROVISORIO := ".tmp"
const SUFIXO_ANTERIOR := ".bak"
static var _catalogo_de_povos: Dictionary = {}


# Versão do formato. Sobe quando um campo do estado muda de significado.
static func versao() -> int:
	return VERSAO


# Embrulha o estado num envelope novo. O estado recebido fica intocado.
static func montar(estado: Dictionary) -> Dictionary:
	return {
		"versao": versao(),
		"gravado_em": Time.get_datetime_string_from_system(true, false) + "Z",
		"estado": estado.duplicate(true),
	}


# Grava o envelope em JSON indentado, UTF-8 sem BOM. Nunca deixa erro subir.
# A gravação é atômica: o texto vai para `<caminho>.tmp` e só entra no lugar depois de fechado,
# e o arquivo anterior vira `<caminho>.bak`. Abrir o destino em WRITE trunca o save velho no
# instante da abertura, então uma falha no meio (disco cheio, antivírus, queda de energia)
# apagaria a única partida do jogador. Medido em 10/12/2026 na auditoria: era o defeito de
# risco alto, porque o caminho do save é um só e não havia cópia nenhuma.
static func gravar(caminho: String, envelope: Dictionary) -> Dictionary:
	if caminho.strip_edges().is_empty():
		return {"ok": false, "motivo": "caminho vazio"}

	var pasta: String = caminho.get_base_dir()
	if not pasta.is_empty() and not DirAccess.dir_exists_absolute(pasta):
		if _bloqueada_por_arquivo(pasta):
			return {"ok": false, "motivo": "a pasta " + pasta + " esta bloqueada por um arquivo"}
		var erro_pasta: Error = DirAccess.make_dir_recursive_absolute(pasta)
		if erro_pasta != OK and not DirAccess.dir_exists_absolute(pasta):
			return {"ok": false, "motivo": "nao consegui criar a pasta " + pasta}

	# JSON.stringify devolve vazio quando o envelope tem tipo que não vira JSON,
	# como Vector2i. A leitura de volta confirma que o texto é JSON de verdade.
	var texto: String = JSON.stringify(envelope, "\t")
	if texto.is_empty() or JSON.parse_string(texto) == null:
		return {"ok": false, "motivo": "o envelope nao vira JSON valido"}

	var temporario: String = caminho + SUFIXO_PROVISORIO
	var arquivo: FileAccess = FileAccess.open(temporario, FileAccess.WRITE)
	if arquivo == null:
		return {"ok": false, "motivo": "nao consegui abrir para escrita: " + temporario}
	arquivo.store_string(texto + "\n")
	var erro_escrita: Error = arquivo.get_error()
	arquivo.close()
	if erro_escrita != OK:
		DirAccess.remove_absolute(temporario)
		return {"ok": false, "motivo": "falha ao escrever: %d" % int(erro_escrita)}
	var troca: Dictionary = _trocar(temporario, caminho)
	if not bool(troca.get("ok", false)):
		# O save novo não entrou: o temporário não fica para trás e o antigo continua no lugar.
		DirAccess.remove_absolute(temporario)
	return troca


# Troca o arquivo novo pelo anterior. Renomear sobre arquivo que existe falha no Windows, então
# o anterior sai do lugar primeiro, guardado como cópia. Se a troca falhar, a cópia volta ao lugar
# do save: o pior caso é perder a gravação nova, nunca a partida que já estava gravada.
static func _trocar(temporario: String, caminho: String) -> Dictionary:
	var copia: String = caminho_anterior(caminho)
	if FileAccess.file_exists(copia):
		DirAccess.remove_absolute(copia)
	var tinha: bool = FileAccess.file_exists(caminho)
	if tinha:
		var erro_copia: Error = DirAccess.rename_absolute(caminho, copia)
		if erro_copia != OK:
			return {"ok": false, "motivo": "nao consegui guardar a copia do save: %d" % int(erro_copia)}
	var erro: Error = DirAccess.rename_absolute(temporario, caminho)
	if erro != OK:
		if tinha:
			DirAccess.rename_absolute(copia, caminho)
		return {"ok": false, "motivo": "nao consegui trocar o save: %d" % int(erro)}
	return {"ok": true, "motivo": ""}


# Caminho da cópia do save anterior. Quem lê a lista não confunde: a cópia não termina em .json.
static func caminho_anterior(caminho: String) -> String:
	return caminho + SUFIXO_ANTERIOR


# Lê o arquivo e devolve o estado do envelope já migrado, com o motivo da recusa quando não dá.
# "versao_origem" diz de que versão o estado veio; quem só lê ok e estado continua funcionando.
static func ler(caminho: String) -> Dictionary:
	if caminho.strip_edges().is_empty():
		return _recusa("caminho vazio")
	if not FileAccess.file_exists(caminho):
		return _recusa("arquivo nao existe: " + caminho)

	var bruto: String = FileAccess.get_file_as_string(caminho)
	if bruto.is_empty() and FileAccess.get_open_error() != OK:
		return _recusa("nao consegui ler o arquivo: " + caminho)
	if bruto.strip_edges().is_empty():
		return _recusa("arquivo vazio")

	# Instância em vez de JSON.parse_string: a falha vira código, sem erro no console.
	var json: JSON = JSON.new()
	if json.parse(bruto) != OK:
		return _recusa("texto nao e JSON")
	var dados: Variant = json.data
	if typeof(dados) != TYPE_DICTIONARY:
		return _recusa("JSON nao e um objeto")
	var envelope: Dictionary = dados

	if not envelope.has("versao"):
		return _recusa("envelope sem a chave versao")
	if not _numero(envelope.get("versao", null)):
		return _recusa("versao nao e numero")
	var encontrada: int = int(envelope.get("versao", 0))
	if encontrada < VERSAO_MINIMA or encontrada > versao():
		return _recusa("versao %d, esperada entre %d e %d" % [encontrada, VERSAO_MINIMA, versao()], encontrada)

	if not envelope.has("estado"):
		return _recusa("envelope sem a chave estado", encontrada)
	var estado: Variant = envelope.get("estado", null)
	if typeof(estado) != TYPE_DICTIONARY:
		return _recusa("estado nao e um objeto", encontrada)
	var dicionario: Dictionary = estado
	# migrar já devolve cópia profunda: o envelope lido não fica compartilhado com o chamador.
	return {
		"ok": true, "motivo": "", "estado": migrar(dicionario, encontrada),
		"versao_origem": encontrada,
	}


# Traz o estado de uma versão antiga para o formato atual, sem tocar no dicionário recebido.
# Na v1 a cidade não conhecia território: ganha raio 1 e cultura_gasta 0, que é exatamente o
# que jogo.gd reconstrói do centro, e "tiles" fica como está para quem carrega decidir.
# Na v2 não há o que completar: "explorado" ausente não é campo faltando, é a verdade do arquivo
# antigo, que nunca guardou o mapa já visto. Quem carrega deriva a névoa da visão do momento.
# Na v3 a unidade não conhecia rota: ganha rota vazia, que é unidade parada. Inventar caminhada
# que a partida antiga não tinha seria mover peça do jogador pelas costas dele.
# Na v4 não existia melhoria de terreno: ganha lista vazia e unidade sem obra, que é o mundo
# daquelas partidas. A casa da obra ausente vira (-1, -1), a marca de "sem casa".
# Na v6 não há campo novo a completar: "progresso" ausente na pesquisa já volta vazio. Na v7 as
# marcas de aviso ("motivo_travada" e "conectados") também não nascem aqui, porque refazê-las
# depende do mapa, das cidades e das unidades carregados, e quem carrega completa as que faltam.
static func migrar(estado: Dictionary, de_versao: int) -> Dictionary:
	var novo: Dictionary = estado.duplicate(true)
	var completar_cidade: bool = de_versao == 1
	var completar_rota: bool = de_versao >= 1 and de_versao <= 3
	var completar_melhoria: bool = de_versao >= 1 and de_versao <= 4
	if not completar_cidade and not completar_rota and not completar_melhoria:
		return novo
	if completar_rota or completar_melhoria:
		var unidades: Variant = novo.get("unidades", null)
		if typeof(unidades) == TYPE_ARRAY:
			for unidade_bruta in unidades:
				if typeof(unidade_bruta) != TYPE_DICTIONARY:
					continue
				var unidade: Dictionary = unidade_bruta
				if completar_rota and not unidade.has("rota"):
					unidade["rota"] = []
				if not completar_melhoria:
					continue
				if not unidade.has("obra_id"):
					unidade["obra_id"] = ""
				if not unidade.has("obra_turnos"):
					unidade["obra_turnos"] = 0
				if not unidade.has("obra_casa"):
					unidade["obra_casa"] = {"x": -1, "y": -1}
	if completar_melhoria and not novo.has("melhorias"):
		novo["melhorias"] = []
	if not completar_cidade:
		return novo
	var cidades: Variant = novo.get("cidades", null)
	if typeof(cidades) != TYPE_ARRAY:
		return novo
	for cidade_bruta in cidades:
		if typeof(cidade_bruta) != TYPE_DICTIONARY:
			continue
		var cidade: Dictionary = cidade_bruta
		if not cidade.has("raio"):
			cidade["raio"] = 1
		if not cidade.has("cultura_gasta"):
			cidade["cultura_gasta"] = 0
	return novo


# Confere o mínimo que o jogo precisa para abrir uma partida salva. Cada campo tem a sua
# mensagem, porque a lista de salvamentos mostra o motivo ao jogador em vez de prometer uma
# carga que falharia. "de_versao" é a versão do arquivo de onde o estado veio: largura e altura
# só passaram a existir quando o jogador escolheu o tamanho do mapa, então arquivo antigo sem
# elas continua aceito (34x24 era o único tamanho que ele sabia), e arquivo da versão de agora
# sem elas é recusado, senão o retrato de 44x30 voltaria como 34x24 e as peças cairiam fora.
static func conferir(estado: Dictionary, de_versao: int = VERSAO) -> Dictionary:
	if not estado.has("turno"):
		return _motivo("falta turno")
	if not _inteiro(estado.get("turno", null)):
		return _motivo("turno nao e inteiro")

	# Semente e jogadores existem desde o primeiro formato: sem a semente o mapa carregado não
	# é o mapa gravado, e sem os jogadores não há dono, ouro nem cor para ninguém.
	if not estado.has("semente"):
		return _motivo("falta semente")
	if not _inteiro(estado.get("semente", null)):
		return _motivo("semente nao e inteiro")
	if not estado.has("jogadores"):
		return _motivo("falta jogadores")
	if typeof(estado.get("jogadores", null)) != TYPE_ARRAY:
		return _motivo("jogadores nao e lista")
	var jogadores: Array = estado["jogadores"]
	if jogadores.is_empty():
		return _motivo("jogadores vazio")
	var donos_vistos := {}
	for indice_do_jogador in range(jogadores.size()):
		var posicao_do_jogador: int = indice_do_jogador + 1
		if typeof(jogadores[indice_do_jogador]) != TYPE_DICTIONARY:
			return _motivo("jogador %d nao e objeto" % posicao_do_jogador)
		var jogador: Dictionary = jogadores[indice_do_jogador]
		if not jogador.has("id"):
			return _motivo("jogador %d sem id" % posicao_do_jogador)
		if not _nao_negativo(jogador.get("id", null)):
			return _motivo("id do jogador %d nao e inteiro nao negativo" % posicao_do_jogador)
		var id_do_jogador := int(jogador.get("id", 0))
		if donos_vistos.has(id_do_jogador):
			return _motivo("jogador %d repete o id %d" % [posicao_do_jogador, id_do_jogador])
		donos_vistos[id_do_jogador] = true
		# "vivo" não está no retrato de hoje (quem caiu é "eliminados", que o jogo deriva do
		# estado da partida). Quando um arquivo trouxer o campo, ele precisa ser booleano; a
		# ausência continua sendo o arquivo antigo, que não guardava isso.
		if jogador.has("vivo") and typeof(jogador.get("vivo", null)) != TYPE_BOOL:
			return _motivo("vivo do jogador %d nao e booleano" % posicao_do_jogador)

	if de_versao >= VERSAO:
		if not estado.has("largura"):
			return _motivo("falta largura")
		if not estado.has("altura"):
			return _motivo("falta altura")
	for dimensao in ["largura", "altura"]:
		if not estado.has(dimensao):
			continue
		if not _inteiro(estado.get(dimensao, null)) or int(estado.get(dimensao, 0)) < 2:
			return _motivo("%s nao e inteiro de pelo menos 2" % String(dimensao))

	if not estado.has("unidades"):
		return _motivo("falta unidades")
	if typeof(estado.get("unidades", null)) != TYPE_ARRAY:
		return _motivo("unidades nao e lista")
	if not estado.has("cidades"):
		return _motivo("falta cidades")
	if typeof(estado.get("cidades", null)) != TYPE_ARRAY:
		return _motivo("cidades nao e lista")

	var unidades: Array = estado["unidades"]
	for indice in range(unidades.size()):
		var posicao: int = indice + 1
		if typeof(unidades[indice]) != TYPE_DICTIONARY:
			return _motivo("unidade %d nao e objeto" % posicao)
		var unidade: Dictionary = unidades[indice]
		if not unidade.has("id"):
			return _motivo("unidade %d sem id" % posicao)
		if not _numero(unidade.get("id", null)):
			return _motivo("id da unidade %d nao e numero" % posicao)
		if not unidade.has("tile"):
			return _motivo("unidade %d sem tile" % posicao)
		if not _tile(unidade.get("tile", null)):
			return _motivo("tile da unidade %d nao tem dois numeros" % posicao)
		# Arquivo v1, v2 e v3 não tem rota, e a ausência é formato antigo, não erro. Quando a
		# chave existe ela tem de ser lista de casas: rota torta moveria a unidade para o nada.
		if unidade.has("rota"):
			if typeof(unidade["rota"]) != TYPE_ARRAY:
				return _motivo("rota da unidade %d nao e lista" % posicao)
			var passos: Array = unidade["rota"]
			for passo in range(passos.size()):
				if not _tile(passos[passo]):
					return _motivo("passo %d da rota da unidade %d nao tem dois numeros" % [passo + 1, posicao])
		# Obra em curso: arquivo v4 e anterior não tem as chaves, e a ausência é formato antigo.
		# Quando existem, a casa da obra é casa como qualquer outra e o id é texto: obra com casa
		# torta faria o turno descontar em casa que não é a da unidade.
		if unidade.has("obra_casa") and not _tile(unidade["obra_casa"]):
			return _motivo("obra_casa da unidade %d nao tem dois numeros" % posicao)
		if unidade.has("obra_id") and typeof(unidade["obra_id"]) != TYPE_STRING:
			return _motivo("obra_id da unidade %d nao e texto" % posicao)
		if unidade.has("obra_turnos") and not _nao_negativo(unidade["obra_turnos"]):
			return _motivo("obra_turnos da unidade %d nao e inteiro nao negativo" % posicao)

	var cidades: Array = estado["cidades"]
	for indice in range(cidades.size()):
		var posicao: int = indice + 1
		if typeof(cidades[indice]) != TYPE_DICTIONARY:
			return _motivo("cidade %d nao e objeto" % posicao)
		var cidade: Dictionary = cidades[indice]
		# Cidade sem "tiles" é arquivo v1: o carregamento refaz o raio 1 a partir do centro,
		# então a ausência da chave é formato antigo, não erro.
		if cidade.has("tiles"):
			if typeof(cidade["tiles"]) != TYPE_ARRAY:
				return _motivo("tiles da cidade %d nao e lista" % posicao)
			var casas: Array = cidade["tiles"]
			for casa in range(casas.size()):
				if not _tile(casas[casa]):
					return _motivo("casa %d da cidade %d nao tem dois numeros" % [casa + 1, posicao])
		if cidade.has("raio") and not _nao_negativo(cidade["raio"]):
			return _motivo("raio da cidade %d nao e inteiro nao negativo" % posicao)
		if cidade.has("cultura_gasta") and not _nao_negativo(cidade["cultura_gasta"]):
			return _motivo("cultura_gasta da cidade %d nao e inteiro nao negativo" % posicao)
		# A v7 guarda o motivo da trava; arquivo antigo não tem a chave e o carregamento refaz.
		# Quando existe, só "teto" e "espaco" são motivos conhecidos: outro texto faria o painel
		# dizer uma coisa e a produção comparar com outra.
		if cidade.has("motivo_travada"):
			if typeof(cidade["motivo_travada"]) != TYPE_STRING:
				return _motivo("motivo_travada da cidade %d nao e texto" % posicao)
			var motivo_cidade: String = cidade["motivo_travada"]
			if motivo_cidade != "" and motivo_cidade != "teto" and motivo_cidade != "espaco":
				return _motivo("motivo_travada da cidade %d nao e teto nem espaco" % posicao)

	# Memória da névoa: arquivo v1 e v2 não tem a chave, e a ausência é formato antigo, não erro.
	if estado.has("explorado"):
		if typeof(estado["explorado"]) != TYPE_ARRAY:
			return _motivo("explorado nao e lista")
		var vistas: Array = estado["explorado"]
		for indice in range(vistas.size()):
			if not _tile(vistas[indice]):
				return _motivo("casa %d do explorado nao tem dois numeros" % (indice + 1))

	# Melhoria de terreno: arquivo v4 e anterior não tem a chave, e a ausência é formato antigo.
	# Quando existe, cada item tem de ser "x,y:id": casa de melhoria torta poria a casa errada
	# rendendo, e id vazio não é melhoria nenhuma.
	if estado.has("melhorias"):
		if typeof(estado["melhorias"]) != TYPE_ARRAY:
			return _motivo("melhorias nao e lista")
		var erguidas: Array = estado["melhorias"]
		for indice in range(erguidas.size()):
			if not _melhoria_em_texto(erguidas[indice]):
				return _motivo("melhoria %d nao e casa e id em texto" % (indice + 1))

	# Missão de cidade-estado: arquivo anterior à fatia não tem a chave. Quando existe, a missão de
	# recurso da v7 guarda "conectados" como objeto de recurso para booleano; chave vazia não é
	# recurso e faria a missão comparar com o nada.
	if estado.has("ce_missoes"):
		if typeof(estado["ce_missoes"]) != TYPE_DICTIONARY:
			return _motivo("ce_missoes nao e objeto")
		var missoes: Dictionary = estado["ce_missoes"]
		for chave in missoes.keys():
			var missao_bruta: Variant = missoes[chave]
			if typeof(missao_bruta) != TYPE_DICTIONARY:
				return _motivo("missao da cidade-estado %s nao e objeto" % String(chave))
			var missao: Dictionary = missao_bruta
			if not missao.has("conectados"):
				continue
			if typeof(missao["conectados"]) != TYPE_DICTIONARY:
				return _motivo("conectados da missao %s nao e objeto" % String(chave))
			var conectados: Dictionary = missao["conectados"]
			for recurso in conectados.keys():
				if typeof(recurso) != TYPE_STRING or String(recurso).is_empty():
					return _motivo("recurso da missao %s nao e texto" % String(chave))
				if typeof(conectados[recurso]) != TYPE_BOOL:
					return _motivo("valor do recurso %s da missao %s nao e booleano" % [
						String(recurso), String(chave)])

	return {"ok": true, "motivo": ""}


# "x,y:id" com dois números na casa e id não vazio. É a forma que o jogo grava e a única que
# ele sabe ler de volta.
static func _melhoria_em_texto(bruto) -> bool:
	if typeof(bruto) != TYPE_STRING:
		return false
	var texto: String = bruto
	var separado: PackedStringArray = texto.split(":", false, 1)
	if separado.size() != 2 or separado[1].strip_edges().is_empty():
		return false
	var partes: PackedStringArray = separado[0].split(",", false, 1)
	if partes.size() != 2:
		return false
	return partes[0].strip_edges().is_valid_int() and partes[1].strip_edges().is_valid_int()


# ------------------------------------------------------------------ lista de salvamentos

# Extensão que a tela mostra. O resto do que mora na pasta não é salvamento.
const EXTENSAO := ".json"

# Lê a pasta e devolve um item por arquivo de salvamento, do mais novo para o mais antigo.
# Nunca sobe erro: arquivo corrompido vira item com valido = false e motivo, arquivo de versão
# acima da atual também, e pasta que não existe devolve lista vazia. Cada item já traz o que a
# tela mostra, sem abrir o arquivo de novo: caminho, nome, gravado_em, versao, turno,
# civilizacao, tamanho, valido e motivo.
static func listar(pasta: String) -> Array:
	var itens: Array = []
	var limpa: String = pasta.strip_edges()
	if limpa.is_empty() or not DirAccess.dir_exists_absolute(limpa):
		return itens
	var dir: DirAccess = DirAccess.open(limpa)
	if dir == null:
		return itens
	var nomes: Array = []
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while not nome.is_empty():
		if not dir.current_is_dir() and nome.to_lower().ends_with(EXTENSAO):
			nomes.append(nome)
		nome = dir.get_next()
	dir.list_dir_end()
	for arquivo in nomes:
		itens.append(_item_da_lista(limpa.path_join(String(arquivo)), String(arquivo)))
	# A ordem importa para o jogador: o último gravado fica em cima, que é o que ele quer abrir.
	itens.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _mais_novo(a, b))
	return itens


# Apaga um arquivo de salvamento. Arquivo que já não existe não é defeito do programa: a tela
# recarrega a lista e o motivo diz que não havia nada para apagar.
static func apagar(caminho: String) -> Dictionary:
	if caminho.strip_edges().is_empty():
		return _motivo("caminho vazio")
	if not FileAccess.file_exists(caminho):
		return _motivo("arquivo nao existe: " + caminho)
	var erro: int = DirAccess.remove_absolute(caminho)
	if erro != OK:
		return _motivo("nao consegui apagar: %d" % erro)
	return {"ok": true, "motivo": ""}


# Classifica um arquivo para a lista. O texto é lido uma vez para o cabeçalho, e a validação
# passa pelo "ler" de propósito: o motivo que a tela mostra é o mesmo que o carregamento daria.
static func _item_da_lista(caminho: String, arquivo: String) -> Dictionary:
	var item: Dictionary = {
		"caminho": caminho,
		"nome": arquivo.get_basename(),
		"gravado_em": "",
		"versao": 0,
		"turno": 0,
		"civilizacao": "",
		"tamanho": 0,
		"valido": false,
		"motivo": "",
	}
	var aberto: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	if aberto == null:
		item["motivo"] = "nao consegui abrir o arquivo"
		return item
	item["tamanho"] = aberto.get_length()
	var bruto: String = aberto.get_as_text()
	aberto.close()

	var envelope: Dictionary = _envelope_bruto(bruto)
	if not envelope.is_empty():
		item["gravado_em"] = String(envelope.get("gravado_em", ""))
		if _numero(envelope.get("versao", null)):
			item["versao"] = int(envelope.get("versao", 0))
		var estado_bruto: Variant = envelope.get("estado", null)
		if typeof(estado_bruto) == TYPE_DICTIONARY:
			var estado: Dictionary = estado_bruto
			if _inteiro(estado.get("turno", null)):
				item["turno"] = int(estado.get("turno", 0))
			item["civilizacao"] = _civilizacao(estado)

	var lido: Dictionary = ler(caminho)
	if not bool(lido.get("ok", false)):
		item["motivo"] = String(lido.get("motivo", "arquivo invalido"))
		return item
	var estado_lido: Dictionary = lido.get("estado", {})
	var conferido: Dictionary = conferir(estado_lido, int(lido.get("versao_origem", versao())))
	if not bool(conferido.get("ok", false)):
		item["motivo"] = String(conferido.get("motivo", "estado incompleto"))
		return item
	item["valido"] = true
	return item


# Cabeçalho do envelope sem validar nada: serve para a lista mostrar data, versão e turno de
# arquivo que a validação talvez recuse. Texto que não é objeto JSON devolve dicionário vazio.
static func _envelope_bruto(texto: String) -> Dictionary:
	if texto.strip_edges().is_empty():
		return {}
	var json: JSON = JSON.new()
	if json.parse(texto) != OK:
		return {}
	if typeof(json.data) != TYPE_DICTIONARY:
		return {}
	var dados: Dictionary = json.data
	return dados


# Civilização de quem gravou. O retrato guarda a nação do jogador em `povo_jogador` desde que a
# escolha virou duas etapas (nação e líder): é esse campo que manda, porque numa partida de seis
# donos o `lider` do retrato é o do dono 1 e o nome dele mostraria a nação de um oponente. O
# arquivo antigo, sem `povo_jogador`, cai no caminho de antes: o líder escolhido vira nação pelo
# catálogo `data/sim/lideres.json`, e o que sobrar cai no nome do jogador.
static func _civilizacao(estado: Dictionary) -> String:
	var pedido := String(estado.get("povo_jogador", ""))
	if not pedido.is_empty():
		return String(_povos().get(pedido, pedido))
	var povo: String = String(_povos().get(String(estado.get("lider", "")), ""))
	if not povo.is_empty():
		return povo
	var jogadores: Variant = estado.get("jogadores", null)
	if typeof(jogadores) != TYPE_ARRAY:
		return ""
	var lista: Array = jogadores
	if lista.is_empty() or typeof(lista[0]) != TYPE_DICTIONARY:
		return ""
	var jogador: Dictionary = lista[0]
	return String(jogador.get("nome", ""))


# Nome do povo por id de líder. Lido uma vez por execução: a lista abre com vários arquivos e o
# catálogo é o mesmo para todos.
static func _povos() -> Dictionary:
	if not _catalogo_de_povos.is_empty():
		return _catalogo_de_povos
	var aberto: FileAccess = FileAccess.open(ARQUIVO_LIDERES, FileAccess.READ)
	if aberto == null:
		return {}
	var dados: Variant = JSON.parse_string(aberto.get_as_text())
	aberto.close()
	if typeof(dados) != TYPE_ARRAY:
		return {}
	for bruto in dados:
		if typeof(bruto) != TYPE_DICTIONARY:
			continue
		var lider: Dictionary = bruto
		var id: String = String(lider.get("id", ""))
		if id.is_empty():
			continue
		_catalogo_de_povos[id] = String(lider.get("nome", ""))
	return _catalogo_de_povos


# Entre dois arquivos de salvamento, o caminho do mais novo. É o que "Continuar" abre: a partida
# mais perto de onde o jogador parou, seja o save do F5, seja o automático do fim do turno.
# Arquivo que não existe e arquivo sem data declarada perdem; empate fica com o primeiro, porque
# o primeiro é o save do jogador, o que ele mandou guardar de propósito.
static func mais_novo_entre(a: String, b: String) -> String:
	if not FileAccess.file_exists(b):
		return a
	if not FileAccess.file_exists(a):
		return b
	var da: String = _data_do_arquivo(a)
	var db: String = _data_do_arquivo(b)
	if db.is_empty():
		return a
	if da.is_empty() or da < db:
		return b
	return a


# Data do envelope sem validar o resto: só ela decide qual dos dois arquivos é o mais novo.
static func _data_do_arquivo(caminho: String) -> String:
	var bruto: String = FileAccess.get_file_as_string(caminho)
	if bruto.is_empty():
		return ""
	return String(_envelope_bruto(bruto).get("gravado_em", ""))


# Data ISO 8601 em UTC ordena como texto, então a comparação direta basta. Data ausente (arquivo
# corrompido) vai para o fim, e empate desempata pelo caminho para a lista não trocar de ordem
# entre duas leituras do mesmo disco.
static func _mais_novo(a: Dictionary, b: Dictionary) -> bool:
	var da: String = String(a.get("gravado_em", ""))
	var db: String = String(b.get("gravado_em", ""))
	if da != db:
		if da.is_empty():
			return false
		if db.is_empty():
			return true
		return da > db
	return String(a.get("caminho", "")) < String(b.get("caminho", ""))


# "versao_origem" acompanha toda leitura, inclusive a recusada, para o chamador saber
# de que arquivo veio o motivo. Zero quando o envelope nem chegou a declarar versão.
static func _recusa(motivo: String, versao_origem: int = 0) -> Dictionary:
	return {"ok": false, "motivo": motivo, "estado": {}, "versao_origem": versao_origem}


# Sobe a pasta procurando um arquivo no caminho: nesse caso nem tenta criar.
static func _bloqueada_por_arquivo(pasta: String) -> bool:
	var atual: String = pasta
	while not atual.is_empty():
		if DirAccess.dir_exists_absolute(atual):
			return false
		if FileAccess.file_exists(atual):
			return true
		var acima: String = atual.get_base_dir()
		if acima == atual or acima.is_empty():
			return false
		atual = acima
	return false


static func _motivo(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo}


static func _numero(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


# JSON não guarda int: 12 volta como 12.0. Float com parte fracionária zero
# continua sendo inteiro para a leitura de arquivo.
static func _inteiro(v: Variant) -> bool:
	if typeof(v) == TYPE_INT:
		return true
	if typeof(v) != TYPE_FLOAT:
		return false
	var valor: float = float(v)
	return is_finite(valor) and valor == floor(valor)


# Inteiro que não é negativo: vale para raio e para cultura gasta da cidade.
static func _nao_negativo(v: Variant) -> bool:
	return _inteiro(v) and float(v) >= 0.0


static func _tile(v: Variant) -> bool:
	if typeof(v) == TYPE_VECTOR2I or typeof(v) == TYPE_VECTOR2:
		return true
	if typeof(v) == TYPE_ARRAY:
		var par: Array = v
		return par.size() == 2 and _numero(par[0]) and _numero(par[1])
	if typeof(v) == TYPE_DICTIONARY:
		var casa: Dictionary = v
		return casa.has("x") and casa.has("y") and _numero(casa.get("x", null)) and _numero(casa.get("y", null))
	return false
