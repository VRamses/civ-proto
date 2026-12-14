extends "res://scripts/hud/atalhos.gd"
# Interface do jogo (fachada): a HUD mora em quatro camadas, uma por área, cada uma herdando
# da anterior: faixa (base, medidas e ferramentas), cartao (cartões e painéis), telas (telas,
# listas e menus) e atalhos (o cartão do F1). Este arquivo é a porta de fora: monta a HUD e,
# nas duas sobreposições que fecham uma tela de outra camada, faz o fechamento antes de
# entregar para o cartão. Só desenha o que a simulação informa; nenhuma regra mora aqui.

func montar() -> void:
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_barra_superior(raiz)
	_cartao_pesquisa(raiz)
	_area_avisos(raiz)
	_cartao_da_unidade(raiz)
	_cartao_da_previa(raiz)
	# A lista de promoção fica acima da prévia na ordem de desenho: aberta, ela cobre o mapa e
	# não some atrás de outro cartão.
	_painel_das_promocoes(raiz)
	_botao_turno(raiz)
	_painel_do_minimapa(raiz)
	# A placa da vez entra depois do botão do turno e do minimapa, mas antes dos painéis: ela
	# mora no centro de baixo, onde nada mais encosta, e não deve cobrir sobreposição nenhuma.
	_placa_da_vez(raiz)
	_painel_da_cidade(raiz)
	_painel_da_casa(raiz)
	_painel_do_progresso(raiz)
	_painel_do_fim(raiz)
	# A tela de tecnologia é a última da árvore: fica por cima de tudo e a abertura
	# dela fecha o painel da cidade, para nunca haver duas sobreposições abertas.
	_tela_da_tecnologia(raiz)
	# A diplomacia entra depois, e por isso cobre até a tela de tecnologia: quem abre
	# uma fecha a outra, mas a ordem de desenho tem que bater com essa promessa.
	_tela_da_diplomacia(raiz)
	# A escolha em lista entra por último entre as sobreposições, então fica por cima da
	# tecnologia e da diplomacia. Quem fecha as outras é o main, no mesmo gesto que abre esta.
	_tela_das_escolhas(raiz)
	# Os atalhos do F1 entram por cima de tudo que é do jogo, e por baixo só do menu e da tela
	# de partida nova: aberto, ele cobre até a tecnologia e a diplomacia, porque quem aperta F1
	# quer ler a lista, não conviver com dois cartões.
	_painel_de_atalhos(raiz)
	# O menu sai numa camada própria, acima de tudo: aberto, ele apaga o HUD inteiro em vez de
	# deixar a barra do turno, os avisos e o cartão da unidade aparecendo atrás da cortina.
	var camada_do_menu := Control.new()
	camada_do_menu.name = "CamadaDoMenu"
	camada_do_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada_do_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(camada_do_menu)
	_raiz_do_hud = raiz
	# Duas peças do HUD dependem do tamanho do quadro lógico: a coluna de avisos, que encosta na
	# borda direita, e o cartão de tecnologia, que encolhe em tela mais larga que 16:9. Ancorar
	# resolve a largura da coluna; o cartão precisa de conta, e a conta é refeita aqui.
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_ao_mudar_a_tela):
		vp.size_changed.connect(_ao_mudar_a_tela)
	_painel_do_menu(camada_do_menu)
	# A partida nova é montada por último e em CanvasLayer próprio: ela é a primeira coisa
	# que o jogador vê antes de existir partida, e nada do HUD pode aparecer atrás dela.
	_tela_da_partida_nova()


# ------------------------------------------------------------------ atualização

func atualizar(jogo, selecionada: Dictionary) -> void:
	if _lbl_turno == null:
		return
	# Guarda o estado da simulação: a tela de tecnologia lê daqui o catálogo de
	# pré-requisitos, em vez de uma cópia própria que divergiria do jogo.
	_jogo = jogo
	var j: Dictionary = jogo.jogador(0)
	var r: Dictionary = jogo.rendimento(0)
	_lbl_turno.text = str(int(jogo.turno))
	# O teto vem da simulação, não de uma cópia na tela: mudar TURNO_LIMITE muda a placa junto.
	# O x anda com a largura do número para o sufixo não encostar nele em turno de dois dígitos.
	_lbl_turno_limite.text = "/%d" % int(jogo.TURNO_LIMITE)
	_lbl_turno_limite.position.x = T.MARGEM_CARTAO + _largura_do_texto(_lbl_turno) + 3.0
	# O ouro da barra é o que sobra depois da manutenção, não o rendimento bruto: é esse
	# número que o jogador gasta. Em dívida o valor fica vermelho e o extra mostra o saldo
	# negativo, que antes vinha dentro de um parêntese do tamanho do número.
	var manutencao: int = int(jogo.manutencao_do_dono(0))
	var liquido: int = int(r.ouro) - manutencao
	var sinal := "+" if liquido >= 0 else ""
	_texto_do_grupo(0, str(int(j.get("ouro", 0))), sinal + str(liquido))
	_texto_do_grupo(1, str(int(r.ciencia)), "/turno")
	# A barra mostra o progresso da corrida cultural, que muda de modelo. No de 900 é o placar
	# acumulado contra a meta, porque é ele que fecha a vitória; no de influência é quantos
	# rivais o dono domina contra quantos precisa dominar, e o resto (o percentual de cada
	# rival e a Utopia) mora na dica, porque não cabe em 13 px. O saldo do jogador não aparece
	# em nenhum dos dois porque a expansão de território o gasta e ele não serve de progresso.
	var placar_cultura := int(j.get("cultura_total", j.get("cultura", 0)))
	var estado_de_vitoria: Dictionary = jogo.estado_para_vitoria()
	var conta_da_cultura := _linha_da_cultura(estado_de_vitoria, placar_cultura, int(r.cultura))
	_texto_do_grupo(2, String(conta_da_cultura["valor"]), String(conta_da_cultura["extra"]))
	var dica_da_cultura := _dica_da_cultura(jogo, String(conta_da_cultura["dica"]))
	_lbl_cultura.tooltip_text = dica_da_cultura
	_grupos[2]["extra"].tooltip_text = dica_da_cultura
	# A era entra na faixa em caixa alta, sem glifo e sem número: ela é o nome do período em que
	# a partida está. Antes disso o jogador só via a era na tela de tecnologia, e a faixa
	# responde "em que época eu estou" sem clique.
	var era := String(jogo.era_do_dono(0))
	var nome_da_era := Tecnologias.nome_da_era(era)
	_lbl_era.text = nome_da_era.to_upper()
	_lbl_era.tooltip_text = "Era %s. Ela avança quando você fecha a última tecnologia dela." % nome_da_era
	# Felicidade: o modelo conta por cidade, então a faixa soma o império e diz, no extra, quantas
	# cidades estão infelizes, que é a parte que dói. O número de cada cidade mora no painel dela.
	var felicidade := _linha_da_felicidade(jogo)
	_texto_do_grupo(3, String(felicidade["valor"]), String(felicidade["extra"]))
	_pintar_texto(_grupos[3]["valor"],
		VERMELHO if int(felicidade["infelizes"]) > 0 else T.FELICIDADE_DO_TOPO)
	_grupos[3]["valor"].tooltip_text = String(felicidade["dica"])
	_grupos[3]["extra"].tooltip_text = String(felicidade["dica"])
	_pintar_texto(_grupos[3]["extra"],
		VERMELHO if int(felicidade["infelizes"]) > 0 else T.TINTA_FRACA_DO_TOPO)
	# A manutenção só aparece na barra quando ela morde: o extra do ouro vira a conta inteira
	# e o número fica vermelho, porque um ouro que não sobe é a informação que importa.
	var ouro_em_divida := liquido < 0
	_pintar_texto(_lbl_ouro, VERMELHO if ouro_em_divida else T.OURO_DO_TOPO)
	var extra_do_ouro: Label = _grupos[0]["extra"]
	_pintar_texto(extra_do_ouro, VERMELHO if ouro_em_divida else T.TINTA_FRACA_DO_TOPO)
	if ouro_em_divida:
		extra_do_ouro.text = "%s%d  man. %d" % [sinal, liquido, manutencao]
		# A frase inteira não cabe em 13 px ao lado do número, então a conta por extenso mora
		# na dica do grupo: "man. 20" sozinho é abreviação, e abreviação sem explicação é o
		# mesmo que esconder. Antes de 05/12/2026 a barra era só texto e a frase cabia nela.
		var explicacao := "Manutenção de %d por turno: sobram %d de ouro." % [manutencao, liquido]
		_lbl_ouro.tooltip_text = explicacao
		extra_do_ouro.tooltip_text = explicacao
	else:
		# Em dia, a dica volta a ser a frase do grupo: o numero sozinho nao diz que o
		# segundo valor e o saldo por turno. Antes o else zerava as duas e o ouro, o
		# unico grupo que todo turno se confere, ficava sem dica nenhuma.
		_lbl_ouro.tooltip_text = DICA_DO_OURO
		extra_do_ouro.tooltip_text = DICA_DO_OURO
	# Antes do encontro o outro povo não tem ficha: o nome dele é o que o mapa entrega. A
	# ficha entra sozinha, sem texto de canto, quando o mapa entrega o primeiro contato.
	_atualizar_fichas(jogo)

	var p: Dictionary = jogo.estado_pesquisa(0)
	var atual := String(p.get("atual", ""))
	_atualizar_dica(jogo)
	if atual == "":
		# Sem pesquisa escolhida a decisão é do jogador: o cartão diz o estado, diz o preço
		# de não decidir e oferece a tela de escolha. O medidor some, porque um trilho de
		# 328 px em 0% não mede nada.
		_lbl_pesq_rotulo.text = "PESQUISA"
		_por_texto(_lbl_pesq_nome, "Nenhuma pesquisa escolhida")
		_pintar_texto(_lbl_pesq_nome, TEXTO)
		_lbl_pesq_valor.text = "Sem pesquisa, a ciência não se acumula."
		_pintar_texto(_lbl_pesq_valor, SECUNDARIO)
		_barra_pesquisa.size.x = 0.0
		_trilho_pesquisa.visible = false
		_barra_pesquisa.visible = false
		# A faixa não repete a pesquisa: o cartão dela mostra nome, fração e trilho, e o
		# percentual na faixa era o mesmo número em dois níveis da HUD.
		if _btn_pesquisa != null:
			_btn_pesquisa.text = "Escolher pesquisa  T"
			_ajustar_largura_do_botao(_btn_pesquisa)
	else:
		var tec: Dictionary = jogo.tecnologias.get(atual, {})
		var custo: int = jogo.custo_pesquisa(atual)
		var acumulado: int = int(p.get("acumulado", 0))
		_lbl_pesq_rotulo.text = "PESQUISANDO"
		_por_texto(_lbl_pesq_nome, String(tec.get("nome", atual)))
		_pintar_texto(_lbl_pesq_nome, TEXTO)
		_lbl_pesq_valor.text = "%d / %d   ·   %d %s" % [acumulado, custo, p.get("concluidas", []).size(),
			"pronta" if p.get("concluidas", []).size() == 1 else "prontas"]
		_pintar_texto(_lbl_pesq_valor, SECUNDARIO)
		_trilho_pesquisa.visible = true
		_barra_pesquisa.visible = true
		if _btn_pesquisa != null:
			_btn_pesquisa.text = "Trocar pesquisa  T"
			_ajustar_largura_do_botao(_btn_pesquisa)
		var pct := 0.0 if custo <= 0 else clampf(float(acumulado) / float(custo), 0.0, 1.0)
		_barra_pesquisa.size.x = roundf(328.0 * pct)
	# A barra se reposiciona depois de todos os textos do turno estarem escritos, inclusive o
	# percentual da pesquisa: com o reflow antes, o grupo novo entrava com a largura do turno
	# anterior e a régua do vizinho mudava de lugar um turno depois.
	_reflow_da_barra()

	if selecionada.is_empty():
		esconder_unidade()
	else:
		# O cartão sai daqui numa chamada só: a cena não repete mostrar_unidade depois, então a
		# linha de ações não depende de quem chegou por último. Os vereditos de atacar e de
		# fundar vêm do modelo agora, e não de um disabled pintado pela cena depois.
		mostrar_unidade(_dados_da_unidade(jogo, selecionada))


# ------------------------------------------------------------------ fachada

# As duas sobreposições que fecham uma tela de outra camada. A cidade e a casa moram no
# cartão (hud/cartao.gd); a diplomacia e a tecnologia moram nas telas (hud/telas.gd). O
# cartão é a camada de baixo e não pode chamar a de cima; a fachada fecha o que está acima do
# cartão e entrega o resto para ele, na mesma ordem de antes da divisão. Duas sobreposições
# nunca ficam abertas juntas: abrir a cidade fecha a diplomacia, a tecnologia, o painel da
# casa e o cartão do momento (unidade ou prévia); abrir a casa fecha a cidade, a diplomacia, a
# tecnologia e o cartão do momento.
func mostrar_cidade(detalhe: Dictionary) -> void:
	if _painel_cidade == null:
		return
	esconder_diplomacia()
	esconder_tecnologia()
	super.mostrar_cidade(detalhe)


func mostrar_casa(dados: Dictionary) -> void:
	if _painel_casa == null:
		return
	esconder_cidade()
	esconder_diplomacia()
	esconder_tecnologia()
	super.mostrar_casa(dados)
