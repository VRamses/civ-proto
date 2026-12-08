# Povos reais no lugar dos arquétipos

Em 03/12/2026 o autor olhou a tela de partida nova (T17) e perguntou: "O que são esses rivais?
Escolha povos reais, por favor. Brasil tem que estar incluído." Os oito rivais eram arquétipos
fictícios, de "A Rainha do Rio" a "O Patrono das Artes". Este documento registra a troca: oito
povos reais com líderes históricos, o Brasil entre eles, e o que ficou de fora. Em 04/12/2026 cada
povo ganhou um segundo líder, e a seção 10 registra os 16 `id` que existem hoje; as seções 1 a 9
continuam valendo para o primeiro líder de cada povo, que é o dono do `id` gravado no save.

## 1. A regra que não mudou

O `id` de cada rival é a chave que vai para o save. Trocar o `id` quebraria partida gravada, então
ele continua exatamente como estava (`rainha_do_rio`, `general_de_ferro`, `guardia_do_bosque`,
`senhora_das_estradas`, `mestre_dos_astros`, `arauto_do_templo`, `forjador_do_vale`,
`patrono_das_artes`) e não aparece em tela nenhuma. O que mudou foi o texto:

- `nome` passou a ser o povo, como "Brasil";
- `titulo` passou a ser o líder com epíteto, como "Dom Pedro II, o Pacificador";
- a tela monta o rótulo com `nome` e `titulo` separados por vírgula, então o que o jogador lê é
  "Brasil, Dom Pedro II, o Pacificador".

`eixos` e `prazo_promessa` de cada `id` ficaram intactos, e a seção 5 explica por quê. `promessa` e
`segredo` foram reescritos na voz do líder escolhido, com o gênero dos pronomes concordando: hoje
"Hatshepsut" e "Vitória" falam no feminino, os outros seis no masculino.

## 2. A lista final

| `id` | Povo | Líder | Época | Eixo dominante | Por que o povo combina com o id |
|---|---|---|---|---|---|
| `rainha_do_rio` | Egito | Hatshepsut, a Rainha do Nilo | Antiga, século XV a.C. | Comércio 9, Cultura 7 | A rainha que mandou a expedição a Punt trouxe incenso, ébano e ouro de uma terra que ninguém mapeava; o templo de Deir el-Bahari é a mesma mão que financia a cultura, e o Nilo é a rota e a cheia que o perfil chama de ecologia. |
| `general_de_ferro` | Roma | Júlio César, o Conquistador | Antiga, século I a.C. | Militar 9, Indústria 6 | A legião é o exército que conquista e a estrada é a engenharia que o mantém abastecido: guerra e indústria no mesmo povo, com cultura baixa porque a agenda do rival é a conquista. |
| `guardia_do_bosque` | Maias | Pakal, o Senhor de Palenque | Medieval, século VII | Ecologia 9, Fé 7 | Palenque é cidade de floresta: o templo de pedra nasce dentro da selva, e a mata que cerca o reino é o que o perfil protege e o que a fé justifica. |
| `senhora_das_estradas` | Estados Unidos | Thomas Jefferson, o Fundador | Industrial, 1801 a 1809 | Expansão 9, Comércio 6 | A compra da Luisiana dobrou o território sem batalha e a expedição de Lewis e Clark abriu a trilha para o oeste, que é a estrada do id; o exército foi reduzido, o que casa com militar 3. |
| `mestre_dos_astros` | Portugal | Infante Dom Henrique, o Navegador | Renascentista, século XV | Ciência 9, Indústria 6 | Navegar sem costa conhecida é astronomia e cartografia aplicadas: o infante financiou observação, carta e estaleiro, e o segredo das rotas é a mesma espionagem de tecnologia que o id esconde. |
| `arauto_do_templo` | Índia | Ashoka, o Rei Justo | Antiga, século III a.C. | Fé 9, Cultura 6 | Depois de Kalinga, o imperador trocou a conquista pela lei e pelas colunas de pedra: fé alta, guerra baixa (militar 2) e cultura inscrita em monumento, que é o que o id pede. |
| `forjador_do_vale` | Inglaterra | Vitória, a Rainha do Império | Industrial, 1837 a 1901 | Indústria 9, Militar 6 | A Inglaterra vitoriana é a própria Revolução Industrial, com forja, ferrovia e carvão, e o `id` é o único com indústria 9; a marinha de guerra escolta o império comercial que paga a conta. |
| `patrono_das_artes` | Brasil | Dom Pedro II, o Magnânimo | Industrial, 1840 a 1889 | Cultura 9, Comércio 6 | O imperador que sustentou a Academia de Belas Artes, o Instituto Histórico e a ópera, e que ficou conhecido como o Magnânimo, é o mecenas que troca conquista por tratado. |

## 3. A escolha, `id` por `id`

**Egito, Hatshepsut (`rainha_do_rio`, comércio 9).** Comércio 9 pede povo mercantil. O Egito de
Hatshepsut tem a expedição a Punt como política de Estado, o que é comércio de longa distância
financiado pelo palácio, e o mesmo reinado levanta templo, o que sustenta cultura 7. O Nilo explica
ecologia 6 e dá ao povo o rio que o id antigo já sugeria. É uma mulher, então o segredo fala no
feminino.

**Roma, Júlio César (`general_de_ferro`, militar 9).** Militar 9 pede povo conquistador. Roma é a
resposta mais direta: legião profissional, estrada pavimentada e engenharia de cerco ligam guerra e
indústria 6 no mesmo pacote, e a expansão 4 lembra que o perfil não é o de colonização, é o de
conquista militar. A promessa cita as legiões porque o dado do rival é o exército dele.

**Maias, Pakal (`guardia_do_bosque`, ecologia 9).** Ecologia 9 e fé 7 pedem povo que trate a floresta
como sagrada. Palenque, no século VII, é a cidade maia que cresce dentro da selva e cobre o alto do
templo com relevo de deus: o bosque é território e é culto, e nunca foi derrubado para fábrica
(indústria 1) nem para mercado (comércio 2).

**Estados Unidos, Thomas Jefferson (`senhora_das_estradas`, expansão 9).** Expansão 9 com militar 3
descreve alguém que cresce sem guerra declarada. Jefferson comprou a Luisiana e mandou Lewis e Clark
cartografarem o oeste; ao mesmo tempo cortou o exército e preferiu o embargo comercial à guerra, o
que casa com comércio 6, ciência 4 e militar 3. O `id` fala de estradas, e a trilha para o oeste é a
estrada desse povo. O epíteto era "o Explorador", por causa de Lewis e Clark, e virou "o Fundador" em
08/12/2026 por decisão do dono: fundador descreve o que ele fez, a declaração que assinou e a Luisiana
que comprou, e explorador descrevia só a expedição. A conta de largura da coluna de rival na T17
continua valendo e agora sobra folga: com 400 px disponíveis e `ThemeDB.fallback_font` em 14 px, o
rótulo antigo com o prefixo de marca ocupava 340 px, e "o Fundador" é mais curto que "o Explorador".

**Portugal, Infante Dom Henrique (`mestre_dos_astros`, ciência 9).** Ciência 9 pede povo que invista
em conhecimento. O infante montou cartografia, instrumento e estaleiro para transformar estrela em
rota, o que é ciência aplicada com indústria 6 e comércio 4. O segredo do jogo, espiar a tecnologia
do vizinho, é a versão de tabuleiro da política de sigilo das rotas que Portugal praticou.

**Índia, Ashoka (`arauto_do_templo`, fé 9).** Fé 9 pede povo cuja marca seja religiosa. Ashoka fez da
lei e das colunas de pedra a política do império depois de Kalinga, e o perfil combina: fé 9, cultura
6 inscrita em monumento, militar 2 porque a conquista foi abandonada.

**Inglaterra, Vitória (`forjador_do_vale`, indústria 9).** Indústria 9 com militar 6 e comércio 5 é o
perfil de uma potência que fabrica, vende e escolta. A Inglaterra vitoriana tem a forja, a ferrovia e
o carvão do id, e o império comercial que paga a conta. É também a segunda mulher da lista.

**Brasil, Dom Pedro II (`patrono_das_artes`, cultura 9).** Cultura 9 pede mecenas, e o Brasil entra
nesse eixo porque o segundo reinado foi o período em que o Estado brasileiro financiou academia,
instituto histórico, observatório e ópera. O epíteto era "o Pacificador", que fechava com militar 1 e
com a promessa de tratado, e virou "o Magnânimo" em 08/12/2026 por decisão do dono: a Guerra do
Paraguai foi no reinado dele, então Pacificador pegava mal, e Magnânimo é o apelido que a história
registra. O eixo de cultura não muda, porque o povo continua sendo o mecenas que troca conquista por
tratado.

## 4. O eixo secundário não é a fama do povo

Os oito eixos medem a agenda do rival na mesa, não a produção histórica do povo. É por isso que Roma
tem cultura 1 mesmo com tudo o que construiu, e Portugal tem expansão 4 mesmo sendo o povo das
navegações: quando o perfil pede outra prioridade, o eixo secundário fica baixo e o dado continua
legível. A escolha do povo seguiu o eixo dominante, que é o único que precisa bater.

## 5. Os eixos e os prazos ficaram intactos

`eixos` e `prazo_promessa` de cada `id` não foram tocados. São balanceamento medido, não texto de
sabor: os eixos foram fixados na fase 11 e remedidos na fase 17, e o prazo entra na conta que a IA usa
para decidir tratado, tributo e guerra. Trocar um 9 por um 8, ou 14 turnos por 12, mudaria partida
medida em `21-relatorio-balance.md` sem que nenhuma prova acusasse. O texto novo só precisou respeitar
a mecânica que já existia: a promessa de cada `id` continua do tipo que o eixo dominante gera
(comércio e cultura pedem tratado, militar e fé pedem não declarar guerra, ciência e indústria pedem
fronteira sem tropa, expansão e ecologia pedem fronteira sem cidade), e o segredo conserva o mesmo
efeito de jogo, agora descrito na voz do povo.

## 6. O que foi descartado e por quê

- **Florença, Lorenzo de Médici, o Magnífico (cultura 9).** Era o mecenas óbvio, mas o Brasil precisa
  ocupar um eixo nesta lista e cultura 9 é o que o perfil de Dom Pedro II abraça, com o epíteto de
  Pacificador fechando militar 1. Lorenzo fica como reserva natural se o Brasil mudar de eixo.
- **Alemanha, Otto von Bismarck, o Chanceler de Ferro (indústria 9).** Casava com "forjador" e com
  militar 6, mas o `id` pede comércio 5 e expansão 4, que descrevem melhor o império comercial
  britânico do que a Alemanha continental de 1871, e a Inglaterra de Vitória é a própria Revolução
  Industrial.
- **Castela, Afonso X, o Sábio (ciência 9).** O elo astronômico era o mais literal, por causa das
  Tábuas Afonsinas, mas "Castela" é um reino que o jogador brasileiro não reconhece de imediato.
  Portugal entrega o mesmo eixo (astronomia da navegação, cartografia, sigilo das rotas) com um nome
  familiar.
- **Rússia, Catarina, a Grande (expansão 9).** Expansão e mecenato casavam, mas o `id` pede militar 3
  e ciência 4; Catarina governou com exército grande e a expansão dela foi conquista, não compra.
  Jefferson encaixa melhor: território dobrado sem guerra e exploradores cientistas.
- **Veneza, Enrico Dandolo (comércio 9).** O comércio marítimo casava, mas o saque de Constantinopla
  na Quarta Cruzada briga com o cultura 7 do mesmo `id`, que pede um povo que também construa.
- **Mongólia, Gengis Khan (militar 9).** O militar 9 casava, mas o `id` pede indústria 6 e comércio 2,
  e a Mongólia não é sociedade de oficina nem de mercado; além disso expansão 4 ficaria estranho no
  povo mais expansionista da lista. Roma fecha legião, estrada e cerco no mesmo perfil.
- **Brasil, Dom Pedro I (cultura 9).** O primeiro imperador é mais militar do que mecenas, e o
  epíteto que o `id` sustenta é o do segundo reinado. Dom Pedro II ganhou a vaga.
- **Egito, Ramsés II (militar 9).** Seria o Egito da guerra, mas o Egito já estava no eixo de comércio
  com Hatshepsut, e um povo não pode ocupar dois `id`: o rival sorteado tem um povo só.

## 7. O que mudou nos arquivos

| Arquivo | Mudança |
|---|---|
| `data/sim/lideres.json` | oito `nome` e `titulo` novos, oito `promessa` e oito `segredo` reescritos; `id`, `eixos` e `prazo_promessa` intactos |
| `docs/estudio/04-sistemas.md` | a tabela de exemplo de três rivais passou a mostrar Egito, Roma e Maias, e o parágrafo de estado registra os povos reais |
| `docs/estudio/34-povos-reais.md` | este documento |

Não foi acrescentado campo novo: `nome` já é o povo e `titulo` já é o líder, então `data/schema/v2.json`
e `tools/validar.gd` ficaram como estavam, e o save não muda de formato. Conferido no código que
`scripts/sim/jogo.gd` lê do arquivo só `id`, `nome`, `titulo`, `eixos`, `promessa`, `prazo_promessa` e
`segredo` (função `_carregar_lideres`), e que `scripts/hud.gd` monta o rótulo da T17 e do painel de
diplomacia a partir de `nome` e `titulo`. Nenhum dos dois foi editado.

As provas não citavam nome de arquétipo: `tools/teste_diplomacia.gd` usa o `id` (`rainha_do_rio`) e
`tools/teste_conteudo.gd` varre os JSON de `data/sim` sem olhar texto de líder. O arquivo
`data/sim/propostas/conteudo-v1.json` não cita nome de líder. Todos ficaram como estavam, e a contagem
de provas não mudou.

## 8. Verificação

- `cmd /c rodar_testes.cmd`: as 19 suítes headless fecharam com `suites com falha: 0`, 3.389 provas e
  nenhuma falha. A contagem não mudou em relação à linha de base, porque nenhuma prova nova entrou.
- `Godot --headless --path . --script res://tools/validar.gd --quit`: `lider: 8 itens`,
  `RESULTADO: ok, 0 aviso(s)`.
- `Godot --path . --autotest` (sem `--headless`): 503 provas de cena, `falhas=0`, `AUTOTEST OK`.
- As suítes que tocam mais perto deste dado, rodadas de novo já com o texto final: `teste_diplomacia`
  643 provas, `teste_sim` 593, `teste_conteudo` 45 e `teste_salvar` 253, todas com zero falha.
- Numa primeira rodada do autoteste, três provas do painel de fim falharam ("Nova partida no painel de
  fim abre a T17", "e o painel de fim se fecha", "Voltar da T17 devolve o menu com a partida encerrada
  de pé") e passaram nas duas rodadas seguintes, sem mudança de código no meio. Fica registrado como
  instabilidade da prova de cena, não do dado de líder: as três provas anteriores e as três seguintes
  do mesmo bloco passaram, e a T17 abre e devolve o rival sorteado normalmente.

## 9. O que fica frágil

- **A mistura de épocas é de elenco, não de cronologia.** Egito antigo, Roma republicana e Inglaterra
  industrial dividem a mesma tela, como em qualquer jogo de civilizações. Não há ordenação por era na
  T17 e não é preciso haver.
- **"Maias" e "Índia" são povos, não Estados modernos.** O `nome` usa o rótulo mais reconhecível, e o
  líder histórico ancora o período no `titulo`.
- **Alguns eixos secundários são aproximados.** Roma com cultura 1, Portugal com expansão 4 e Dom
  Pedro II com militar 1 apesar da Guerra do Paraguai são leituras de agenda, não biografia. A seção 4
  registra a diferença.
- **O comentário de `scripts/hud.gd` que usava "A Rainha do Rio" como exemplo do formato da linha
  de resumo já foi trocado por um povo da lista em 05/12/2026**, junto com a purga de "rival" nos
  comentários. O mesmo exemplo continua em `docs/estudio/29-contrato-fase-16.md:57`, documento
  histórico da fase 16 que fica como está.

## 10. O segundo líder de cada povo, em 04/12/2026

As seções 1 a 9 descrevem o primeiro líder de cada povo, que continua sendo o dono do `id` do povo
(`rainha_do_rio` é o Egito, `patrono_das_artes` é o Brasil) e por isso não muda: é esse `id` que está
gravado nas partidas salvas. Em 04/12/2026 o autor pediu pelo menos duas personalidades por
civilização, "uma figura notável clássica e uma mais contemporânea sempre que possível", e o direito
de escolher com qual civilização e líder jogar. Cada povo ganhou um segundo `id`, e o catálogo
`data/sim/lideres.json` passou de 8 para **16 entradas**, duas por povo.

O critério de "contemporâneo" é o século XX ou depois; o clássico é o líder que já estava no povo.
A tabela abaixo é a leitura do arquivo, na ordem em que ele está:

| Povo | `id` clássico | Líder clássico | Eixo | `id` contemporâneo | Líder contemporâneo | Eixo |
|---|---|---|---|---|---|---|
| Egito | `rainha_do_rio` | Hatshepsut, a Rainha do Nilo | comércio 9, cultura 7 | `senhor_do_canal` | Gamal Abdel Nasser, o Senhor do Canal | expansão 9, indústria 7 |
| Roma | `general_de_ferro` | Júlio César, o Conquistador | militar 9, indústria 6 | `imperador_do_estandarte` | Constantino, o Imperador Cristão | fé 9, militar 6 |
| Maias | `guardia_do_bosque` | Pakal, o Senhor de Palenque | ecologia 9, fé 7 | `voz_das_aldeias` | Yohl Ik'nal, a Voz dos Maias | cultura 9, ecologia 7 |
| Estados Unidos | `senhora_das_estradas` | Thomas Jefferson, o Fundador | expansão 9, comércio 6 | `presidente_da_lua` | John F. Kennedy, o Presidente da Lua | ciência 9, indústria 7 |
| Portugal | `mestre_dos_astros` | Infante Dom Henrique, o Navegador | ciência 9, indústria 6 | `reformador_do_reino` | Marquês de Pombal, o Reformador | comércio 9, indústria 8 |
| Índia | `arauto_do_templo` | Ashoka, o Rei Justo | fé 9, cultura 6 | `peregrino_do_sal` | Mahatma Gandhi, o Peregrino do Sal | ecologia 9, cultura 8 |
| Inglaterra | `forjador_do_vale` | Vitória, a Rainha do Império | indústria 9, militar 6 | `defensor_da_ilha` | Winston Churchill, o Defensor da Ilha | militar 9, indústria 7 |
| Brasil | `patrono_das_artes` | Dom Pedro II, o Magnânimo | cultura 9, comércio 6 | `pai_dos_pobres` | Getúlio Vargas, o Pai dos Pobres | indústria 9, comércio 7 |

Três ressalvas de honestidade sobre a coluna "contemporâneo": Constantino é do século IV, então Roma
não tem um líder do século XX na lista, e o segundo romano ficou sendo o que trocou a capital e a
religião do império, que é a figura que ainda se reconhece sem explicação. Gandhi é do século XX, e
Pombal é do século XVIII: o segundo português é o mais antigo dos segundos, escolhido porque é o
rosto da reconstrução de Lisboa e da reforma do Estado, não porque seja recente. A segunda maia
também não é contemporânea: Yohl Ik'nal, rainha de Palenque no século VII, entrou no lugar de
Rigoberta Menchú porque Menchú está viva e o retrato de uma pessoa viva precisaria da autorização
dela, que este projeto não tem.

O que a tela faz com isso está medido em `tools/teste_escolha.gd` (180 provas, zero falha em
04/12/2026): a coluna da esquerda tem as 8 nações mais a linha do sorteio, a coluna do meio mostra os
2 líderes da nação escolhida com nome, título e eixo, e a coluna da direita tem as 8 nações
adversárias com o nome escrito e medido contra a largura do rótulo. A partida aceita de 2 a 6 donos:
`SIM.maximo_de_donos` devolve 5 adversárias no mapa normal e no grande, e 3 no pequeno. O líder da
adversária não é escolhido: a coluna das adversárias é por nação, e o líder dela sai do dado.

## 11. O nome de cada cidade é do povo, em 06/12/2026

Em 06/12/2026 o autor abriu o painel de cidade numa partida de Brasil e leu "Roma" no título: "Os
nomes das cidades devem ser por nação. Não faz sentido o Brasil ter Roma como capital." A queixa
estava certa e a causa era uma só lista: `scripts/sim/jogo.gd` tinha doze nomes da Antiguidade
(`Roma`, `Ur`, `Atenas`, `Tebas`, `Cartago`, `Mênfis`, `Babilônia`, `Nínive`, `Esparta`, `Corinto`,
`Tiro`, `Susa`) e `_proximo_nome(dono)` só perguntava se o nome já estava em uso no mundo. O `dono`
entrava na assinatura e não era lido. Quem fundava primeiro ficava com Roma, e como o Egito tinha
Mênfis e Tebas na mesma lista, o Brasil também fundava cidade egípcia.

Cada povo do `data/sim/povos.json` passou a ter o campo `cidades`: doze nomes na ordem em que
nascem, e o **primeiro é o da capital**, porque a primeira cidade fundada é a capital (é a regra que
já existia em `_comando_fundar`). Nenhum nome aparece em duas nações, então a partida de Brasil
sorteia só da lista do Brasil.

| Povo | Capital | Os outros onze nomes |
|---|---|---|
| Egito | Mênfis | Tebas, Alexandria, Gizé, Abidos, Sais, Elefantina, Amarna, Heliópolis, Edfu, Bubástis, Assuã |
| Roma | Roma | Óstia, Ravena, Neápolis, Mediolano, Aquileia, Lugduno, Trier, Verona, Brundísio, Siracusa, Pompeia |
| Maias | Tikal | Calakmul, Palenque, Copán, Chichén Itzá, Uxmal, Yaxchilán, Toniná, Bonampak, Piedras Negras, Cobá, Dos Pilas |
| Estados Unidos | Washington | Nova York, Filadélfia, Boston, Chicago, São Francisco, Nova Orleans, Detroit, Seattle, Denver, Atlanta, Santa Fé |
| Portugal | Lisboa | Porto, Coimbra, Évora, Braga, Guimarães, Santarém, Setúbal, Funchal, Angra, Aveiro, Viseu |
| Índia | Pataliputra | Varanasi, Ujjain, Taxila, Kanauj, Madurai, Tanjore, Delhi, Agra, Calcutá, Bombaim, Mysore |
| Inglaterra | Londres | Cantuária, Winchester, Coventry, Bristol, Norwich, Lincoln, Newcastle, York, Oxford, Cambridge, Dover |
| Brasil | Rio de Janeiro | São Paulo, Salvador, Recife, Ouro Preto, São Luís, Belém, Porto Alegre, Cuiabá, Fortaleza, Curitiba, Manaus |

As regras que ficaram no código e nas provas:

- **A lista é da nação, não do líder.** Trocar de líder não troca o nome das cidades, do mesmo jeito
  que não troca a unidade exclusiva. `nomes_do_povo(id_da_nacao)` é a única porta de leitura.
- **O primeiro nome é a capital**, e a capital do Brasil é Rio de Janeiro, a de Roma é Roma, a do
  Egito é Mênfis, a dos Estados Unidos é Washington, a de Portugal é Lisboa, a da Índia é
  Pataliputra, a da Inglaterra é Londres e a dos Maias é Tikal.
- **Nome já usado no mundo é pulado**, mesma regra de antes, aplicada agora dentro da lista do povo:
  duas cidades da mesma partida nunca repetem nome.
- **Lista esgotada vira `Cidade N`**, nome neutro. Antes, com a lista única, a décima terceira
  cidade caía em `Cidade N` também; a diferença é que agora não há como emprestar nome de outra
  cultura no caminho.
- **Arquivo ausente não quebra partida antiga.** Sem `povos.json` o jogo monta um povo por líder,
  sem lista, e aí `nomes_do_povo` devolve a reserva antiga. É o único caminho em que os doze nomes
  da Antiguidade ainda aparecem.

| Arquivo | Mudança |
|---|---|
| `data/sim/povos.json` | campo `cidades` nas 8 nações, 12 nomes cada, capital primeiro |
| `data/schema/v2.json` | `entidades.povo.campos.cidades` como `lista_texto`, `max_itens` 16 |
| `scripts/sim/jogo.gd` | `_carregar_povos` lê a lista, `nomes_do_povo` responde por nação e `_proximo_nome(dono)` usa a do dono, com `Cidade N` no fim |
| `scripts/main.gd` | `--povo=<id>` nas capturas, para a imagem do painel sair com a nação pedida em vez da que a semente sorteia |
| `tools/teste_cidade.gd` | `_conferir_nomes_por_povo`, 280 provas novas |
| `tools/teste_diplomacia.gd` | `cidades` entra na lista de campos exatos da nação |
| `docs/estudio/34-povos-reais.md` | esta seção |

Verificação em 06/12/2026:

- `cmd /c rodar_testes.cmd`: as 27 suítes headless fecharam com `suites com falha: 0`, **6.146
  provas** e nenhuma falha (eram 5.866 antes desta mudança, com `teste_cidade` em 279 provas).
- `teste_cidade`: 559 provas (eram 279), entre elas a partida de Brasil contra Roma e Egito fundando
  Rio de Janeiro, São Paulo, Roma e Mênfis nessa ordem, a varredura das 8 listas (tamanho, nome
  vazio, repetido dentro do povo e dividido entre povos) e a lista esgotada caindo em `Cidade N`.
- `Godot --path . --autotest` (sem `--headless`): 665 provas de cena, `falhas=0`, `AUTOTEST OK`.
- A imagem da prova é `capturas/cidade-brasil.png`, 1600x900, tirada do `build\CivProto.exe` com
  `--shot --cidade --povo=brasil`: o título do painel diz "Rio de Janeiro" e o canto diz "Brasil".

O que fica frágil:

- **Doze nomes por povo é o que o mapa pede hoje.** Uma partida normal funda entre 3 e 8 cidades por
  dono, então sobra folga; mas uma partida longa com expansão alta pode esgotar a lista e cair no
  `Cidade N`. A solução é acrescentar nomes ao arquivo, que já aceita até 16.
- **A última cidade de Roma mudou em 08/12/2026.** Era Cartago, com o argumento de que foi refundada
  como colônia romana, e o dono trocou por Pompeia: Cartago é a rival que Roma destruiu, e Pompeia o
  jogador reconhece na hora. É uma linha do arquivo se ele quiser outra.
- **A escolha da ordem é editorial.** A lista do Egito vai de Mênfis a Assuã e a do Brasil começa no
  Rio, que foi capital do país antes de Brasília; nenhuma delas é uma cronologia rigorosa.
- **Nome de cidade continua livre para renomear**, inclusive para o nome de outra nação: a regra
  vale para o batismo automático, não para o que o jogador digita em `Renomear`.

## 12. O cartão do sorteio, em 08/12/2026

A tela de partida nova sorteia nação, líder e adversária pela semente, mas não dizia nada antes de o
jogador escolher: no modo sorteio a coluna "Seu líder" ficava vazia, com a nota dizendo que nenhuma
nação estava escolhida. O cartão do sorteio preenche esse vazio com a resposta que interessa antes do
clique: quem a semente sorteia.

O cartão mostra o retrato de 62 px, o nome do líder, o título e o eixo. O título leva a nação na frente,
"Egito, a Rainha do Nilo", e isso é de propósito: é ele que liga o rosto à linha que o jogador precisa
clicar na coluna "Sua nação". No cartão de líder de verdade, com a nação já escolhida, o título é só o
epíteto, porque a nação está escolhida ali mesmo.

Três decisões que a prova sustenta:

- **Uma regra de sorteio só.** `Jogo.povo_do_sorteio(ids, semente)` é a função que o motor usa em
  `_escolher_lider` e é a mesma que a tela chama. A tela não guarda cópia da regra: se guardasse, o
  cartão podia mostrar um líder e a partida começar com outro. A prova chama as duas pontas com a
  mesma semente e compara nação e líder.
- **O cartão não é uma escolha.** É um `Panel` que não entra em `_botoes_lider`, não pega foco de Tab e
  usa `MOUSE_FILTER_PASS`, para a dica continuar aparecendo. Clicar nele não escolhe nada: quem escolhe
  é a linha da nação. Com a nação escolhida ele sai de cena e dão lugar a ele os dois cartões de líder.
- **A placa é a do catálogo, não a da semente.** São 16 líderes para 8 nações, duas por nação, então a
  nação sorteada sempre tem líder e ele sempre tem placa gravada. `Retrato.por_semente` fica como
  reserva documentada para nação sem líder no catálogo, que hoje não existe; a prova cobre esse caminho
  com um catálogo sintético, e é ali que a face sai da semente e bate campo a campo com a função.

Geometria, em pixel de projeto: o cartão ocupa `(318, 132)`, mede 268 por 124, o retrato fica em
`(10, 29)`, e nome, título e eixo usam os mesmos 180 px de largura do cartão de líder. A placa sai na
cor da nação, porque o líder do catálogo não tem cor própria. A nota do sorteio desce para `y=266`,
abaixo do cartão: na altura de 142, onde ela mora quando não há cartão, seria desenhada por cima do
retrato, e a chave "Vitória por obras" em `y=400` fica livre.

Verificação em 08/12/2026:

- `teste_escolha`: `provas: 330 | falhas: 0` (eram 294), com as 36 provas do cartão do sorteio.
- `cmd /c rodar_testes.cmd`: 30 suítes, 7.218 provas, `suites com falha: 0`.
- `--autotest`: 673 provas de cena, `falhas=0`, `AUTOTEST OK`.
- `validar.cmd`: `RESULTADO: ok, 0 aviso(s)`.
- A imagem é `capturas/partida-nova-sorteio.png`, 3440 por 1440, tirada com Vulkan na máquina do autor:
  com a semente 722136 o cartão lê "Hatshepsut", "Egito, a Rainha do Nilo" e "comércio", com a nota do
  sorteio embaixo e a chave "Vitória por obras" logo abaixo. A escolhida, com os dois cartões de líder
  no lugar do cartão do sorteio, é `capturas/partida-escolhida.png`.

O que fica frágil: o cartão mostra o líder clássico porque `povo_do_sorteio` sorteia só a nação e
`_lider_padrao` devolve o primeiro líder dela; se um dia a semente sortear também o líder dentro da
nação, o cartão passa a precisar da segunda ponta. E o cartão não desenha humor, porque a tela de
partida nova não tem relação diplomática de onde tirar faixa.
