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
| `senhora_das_estradas` | Estados Unidos | Thomas Jefferson, o Explorador | Industrial, 1801 a 1809 | Expansão 9, Comércio 6 | A compra da Luisiana dobrou o território sem batalha e a expedição de Lewis e Clark abriu a trilha para o oeste, que é a estrada do id; o exército foi reduzido, o que casa com militar 3. |
| `mestre_dos_astros` | Portugal | Infante Dom Henrique, o Navegador | Renascentista, século XV | Ciência 9, Indústria 6 | Navegar sem costa conhecida é astronomia e cartografia aplicadas: o infante financiou observação, carta e estaleiro, e o segredo das rotas é a mesma espionagem de tecnologia que o id esconde. |
| `arauto_do_templo` | Índia | Ashoka, o Rei Justo | Antiga, século III a.C. | Fé 9, Cultura 6 | Depois de Kalinga, o imperador trocou a conquista pela lei e pelas colunas de pedra: fé alta, guerra baixa (militar 2) e cultura inscrita em monumento, que é o que o id pede. |
| `forjador_do_vale` | Inglaterra | Vitória, a Rainha do Império | Industrial, 1837 a 1901 | Indústria 9, Militar 6 | A Inglaterra vitoriana é a própria Revolução Industrial, com forja, ferrovia e carvão, e o `id` é o único com indústria 9; a marinha de guerra escolta o império comercial que paga a conta. |
| `patrono_das_artes` | Brasil | Dom Pedro II, o Pacificador | Industrial, 1840 a 1889 | Cultura 9, Comércio 6 | O imperador que sustentou a Academia de Belas Artes, o Instituto Histórico e a ópera, e que governou com o epíteto de Pacificador, é o mecenas que troca conquista por tratado. |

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
estrada desse povo. O epíteto ficou só "o Explorador" e não "o Presidente Explorador" porque a coluna
de rival na T17 tem 400 px: medido com `ThemeDB.fallback_font` em 14 px, o rótulo com o prefixo de
marca ocupa 340 px e cabe, enquanto "Estados Unidos, Thomas Jefferson, o Presidente Explorador" ocupa
416 px e sairia cortado com reticências. O cargo presidencial fica registrado aqui, não na tela.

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
instituto histórico, observatório e ópera. O epíteto "o Pacificador" fecha com militar 1 e com a
promessa de tratado, que é o tipo de promessa que o eixo de cultura gera.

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
| Maias | `guardia_do_bosque` | Pakal, o Senhor de Palenque | ecologia 9, fé 7 | `voz_das_aldeias` | Rigoberta Menchú, a Voz dos Maias | cultura 9, ecologia 7 |
| Estados Unidos | `senhora_das_estradas` | Thomas Jefferson, o Explorador | expansão 9, comércio 6 | `presidente_da_lua` | John F. Kennedy, o Presidente da Lua | ciência 9, indústria 7 |
| Portugal | `mestre_dos_astros` | Infante Dom Henrique, o Navegador | ciência 9, indústria 6 | `reformador_do_reino` | Marquês de Pombal, o Reformador | comércio 9, indústria 8 |
| Índia | `arauto_do_templo` | Ashoka, o Rei Justo | fé 9, cultura 6 | `peregrino_do_sal` | Mahatma Gandhi, o Peregrino do Sal | ecologia 9, cultura 8 |
| Inglaterra | `forjador_do_vale` | Vitória, a Rainha do Império | indústria 9, militar 6 | `defensor_da_ilha` | Winston Churchill, o Defensor da Ilha | militar 9, indústria 7 |
| Brasil | `patrono_das_artes` | Dom Pedro II, o Pacificador | cultura 9, comércio 6 | `pai_dos_pobres` | Getúlio Vargas, o Pai dos Pobres | indústria 9, comércio 7 |

Três ressalvas de honestidade sobre a coluna "contemporâneo": Constantino é do século IV, então Roma
não tem um líder do século XX na lista, e o segundo romano ficou sendo o que trocou a capital e a
religião do império, que é a figura que ainda se reconhece sem explicação. Menchú e Gandhi são do
século XX, e Pombal é do século XVIII: o segundo português é o mais antigo dos segundos, escolhido
porque é o rosto da reconstrução de Lisboa e da reforma do Estado, não porque seja recente.

O que a tela faz com isso está medido em `tools/teste_escolha.gd` (180 provas, zero falha em
04/12/2026): a coluna da esquerda tem as 8 nações mais a linha do sorteio, a coluna do meio mostra os
2 líderes da nação escolhida com nome, título e eixo, e a coluna da direita tem as 8 nações
adversárias com o nome escrito e medido contra a largura do rótulo. A partida aceita de 2 a 6 donos:
`SIM.maximo_de_donos` devolve 5 adversárias no mapa normal e no grande, e 3 no pequeno. O líder da
adversária não é escolhido: a coluna das adversárias é por nação, e o líder dela sai do dado.
