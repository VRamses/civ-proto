# Sistemas: base Civ V, escopo da versão 1 e agendas profundas

A base é o Civilization V. Este documento inventaria os sistemas dele, decide o que a versão 1 herda, simplifica ou corta, fecha os números alvo e detalha o único sistema em que nos afastamos de propósito: as agendas de líder.

Fonte do inventário: a categoria [Civilization V](https://civilization.fandom.com/wiki/Category:Civilization_V) da wiki oficial da série, com 45 verbetes de sistema conferidos um por um em 29/11/2026. A coluna de decisão é nossa, não da wiki.

## Inventário de sistemas

| # | Sistema | O que faz no Civ V | Decisão v1 | Nota |
|---|---|---|---|---|
| 1 | Tecnologias | Árvore que destrava tudo | Herda | 30 nós em 5 eras |
| 2 | Eras | Avanço por tecnologia e cultura | Herda | 5 eras |
| 3 | Produção | Converte martelos em edifício, unidade e maravilha | Herda, simplifica | Sem projeto e sem compra de produção na v1 |
| 4 | Comida e crescimento | População cresce com excedente | Herda | Fórmula linear, não exponencial |
| 5 | Ouro e manutenção | Rende por turno, paga exército e edifício | Herda | Manutenção por unidade e por edifício |
| 6 | Ciência | Rende por população e edifício | Herda | Sem contrato de pesquisa na v1 |
| 7 | Cultura e políticas | Acumula cultura e compra políticas sociais | Simplifica | 3 ramos com 6 políticas cada, não 9 ramos |
| 8 | Fé e religião | Panteão, fundador, crenças, missionário | Corta na v1 | Entra na 1.5 com panteão e 2 crenças |
| 9 | Felicidade | Recurso global, punia expansão | Simplifica | Felicidade local por cidade, global só como modificador |
| 10 | Era dourada | Período de bônus por felicidade alta | Simplifica | Gatilho por felicidade, 10 turnos |
| 11 | Grandes pessoas | Pontos de grande pessoa geram unidade especial | Simplifica | 3 tipos: cientista, general, artista |
| 12 | Cidades e edifícios | Centro urbano, tiles, fila de produção | Herda | 24 edifícios |
| 13 | Maravilhas | Construção única com efeito forte | Herda | 6 maravilhas |
| 14 | Território e fronteiras | Cultura expande fronteira, ouro compra tile | Herda | Compra de tile liberada desde a era antiga |
| 15 | Recursos | Luxo, estratégico e bônus | Herda | 12 recursos |
| 16 | Melhorias | Fazenda, mina, pasto, estrada, porto | Simplifica | 5 melhorias, sem remoção |
| 17 | Unidades e promoções | 87 unidades, promoções por experiência | Simplifica | 20 unidades, 2 promoções por classe |
| 18 | Combate | Força, modificador, dano em 100 de vida | Herda | Prévia de dano antes do ataque |
| 19 | Movimento e embarque | Custo por terreno, embarque por tecnologia | Herda | Embarque na era clássica |
| 20 | Cidade-estado | Cidade neutra que dá bônus por influência | Herda, simplifica | 8 cidades, 3 tipos, sem missão complexa |
| 21 | Diplomacia | Tratados, denúncia, guerra, opinião | Herda e aprofunda | Ver seção de agendas |
| 22 | Espionagem | Espião rouba tecnologia e revela segredo | Corta na v1 | Volta na 1.5 junto com o segredo de agenda |
| 23 | Rotas de comércio | Rota terrestre e marítima gera ouro e ciência | Corta na v1 | Volta na 1.5 |
| 24 | Congresso mundial | Votação global com resoluções | Corta na v1 | Volta na 2.0 |
| 25 | Ideologia | Ramo tardio que define bônus e atrito | Corta na v1 | Volta na 2.0 |
| 26 | Bárbaros | Acampamento gera unidade hostil | Herda, simplifica | Um tipo de bárbaro por era |
| 27 | Vitórias | Dominação, ciência, cultura, diplomacia | Herda 3 de 4 | Dominação, ciência e cultura. Diplomacia na 2.0 |
| 28 | Mapa e geração | Terreno por script, viés de início | Herda | Já implementado no protótipo |
| 29 | Salvar e carregar | Estado completo em arquivo | Herda | Formato próprio, versionado |
| 30 | Projetos | Conversão de produção em efeito pontual | Corta | Sem projeto na v1 |
| 31 | Arqueologia e antiguidade | Escavação gera artefato e turismo | Corta | Sem turismo na v1 |
| 32 | Aquecimento global | Evento tardio do Brave New World | Corta | Ecologia entra só como eixo de agenda |
| 33 | Visão e névoa | Raio por unidade e memória do mapa | Herda | Fase 15 |

Resumo: 16 sistemas herdados, 9 simplificados e 8 cortados da versão 1.

**O que o jogo construído já passou da decisão de v1.** Esta tabela é o registro da decisão de escopo, não o inventário de hoje: em 07/12/2026, rodada 48, o catálogo passou a 48 tecnologias em 8 eras, 34 edifícios e 26 unidades, porque o dono pediu as eras moderna, contemporânea e futuro. Os sistemas 1, 2, 12 e 17 são os que cresceram, e o detalhe está em `53-eras-moderna-contemporanea-futuro.md`.
São 33 sistemas, e é essa conta que faz uma pessoa sozinha conseguir terminar o jogo.

## Números alvo da versão 1

| Métrica | Valor |
|---|---|
| Tecnologias | 30, sendo 6 por era |
| Custo de tecnologia | Era antiga 20 a 60, clássica 70 a 140, medieval 150 a 260, renascentista 270 a 420, industrial 430 a 650 |
| Produção por cidade | 1 a 20 por turno |
| Ciência por civilização | 1 a 40 por turno |
| Ouro por turno | -5 a +30 |
| População de cidade | 1 a 18 |
| Raio de trabalho | 3 hexágonos |
| Unidades por civilização | 6 a 14 em tempo de paz |
| Turnos por partida | 250 |
| Tempo de partida | 4 a 6 horas |

## Lições dos outros dois jogos

**Humankind.** A fama como métrica única de pontuação resolve o problema de ter cinco placares paralelos, e a escolha de cultura por era gera variedade sem produzir conteúdo novo. Adaptação nossa: cada era oferece **duas doutrinas** e a escolha vale até o fim da partida, e existe uma pontuação única de **Legado** para desempate e para o ranking final. O território com uma cidade por região também reduz microgestão, e adotamos na forma de raio de trabalho fixo com fronteira visível.

**Before We Leave.** A felicidade ali é multiplicador de eficiência, não recurso punitivo: cidade feliz produz mais rápido, cidade infeliz produz devagar, e o jogo não trava por causa disso. Adotamos esse desenho, que é mais legível que a felicidade global do Civ V. A ecologia como pressão tardia, com poluição reduzindo rendimento na era industrial, vira o eixo de personalidade ecológico das agendas e um modificador simples de cidade, sem simulação de clima.

## Agendas: o sistema em que nos afastamos do Civ VI

### O que o Civ VI faz

Conferido na página [Agenda (Civ6)](https://civilization.fandom.com/wiki/Agenda_(Civ6)) e na [lista de agendas](https://civilization.fandom.com/wiki/List_of_agendas_in_Civ6): cada líder tem uma agenda histórica, revelada no primeiro contato, e uma agenda oculta, descoberta por espionagem. A agenda funciona como modificador de opinião: respeito a sua, ele gosta; ignoro, ele não gosta. A partir do Gathering Storm, alguns líderes ganham duas agendas ocultas, uma para o início e uma para o fim.

É um sistema elegante e barato, mas raso: não tem memória de longo prazo, não tem prazo, não tem promessa que se possa cobrar, e o efeito é quase sempre "opinião sobe ou desce".

### O nosso modelo

Quatro camadas, todas visíveis na tela de diplomacia:

**1. Eixos de personalidade.** Oito eixos de 0 a 10: expansão, militar, ciência, cultura, fé, comércio, indústria, ecologia. Cada líder tem um perfil. O perfil gera a leitura que ele faz de você: um líder com expansão 9 odeia vizinho que funda cidade perto; um com ecologia 8 odeia quem desmata floresta.

**2. Memória com decaimento.** Cada ato relevante cria um registro: tipo, turno, peso, origem. O líder guarda no máximo 12 registros, e cada um perde metade do peso em 20 turnos. Isso dá três coisas que o Civ VI não tem: rancor que envelhece, perdão que existe e histórico consultável.

**3. Promessas verificáveis.** O líder pede algo com prazo e o pedido entra no diário: "não ataque a cidade-estado de Ur nos próximos 15 turnos". Cumprir vira crédito diplomático e melhora a memória; quebrar aplica penalidade e trava tratado por 20 turnos. A verificação é automática e o jogador vê a contagem de turnos.

**4. Segredo e revelação.** A agenda oculta é um segredo com efeito mecânico: enquanto oculta, o líder esconde um peso; revelada por aliança ou espionagem, o jogador passa a ver a explicação completa e pode explorar a fraqueza.

### Regras de opinião

| Item | Regra |
|---|---|
| Escala | 0 a 100, em cinco faixas: hostil, cauteloso, neutro, cordial, aliado |
| Fonte | Traço (perfil) mais ato (memória) mais estado (força, tratado) |
| Teto de dano | Nenhum líder passa de -40 por atos, para sempre haver caminho de volta |
| Explicação | Toda variação gera uma frase na tela, com o motivo e o turno do motivo |
| Ação da IA | A faixa de opinião muda o que a IA aceita: tratado, tributo, denúncia, guerra, aliança |
| Conflito entre IA | Dois líderes podem se odiar por perfil, e isso aparece no mapa diplomático |

### Exemplo de três rivais

O `id` interno de cada rival é herança da época dos arquétipos fictícios e não aparece na tela: vai
para o save, então fica como está. A tela mostra o povo e o líder histórico que hoje ocupam o lugar
do arquétipo, e a lista completa está em [34-povos-reais.md](34-povos-reais.md).

| Povo, líder | Perfil dominante | Gatilho que agrada | Gatilho que irrita | Promessa típica | Segredo |
|---|---|---|---|---|---|
| Egito, Hatshepsut | Comércio 9, Cultura 7 | Rota comercial aberta com ela | Guerra contra parceiro comercial | Manter o tratado por 14 turnos | Paga 20% a mais por recurso de luxo |
| Roma, Júlio César | Militar 9, Indústria 6 | Exército grande e promoção de unidade | Exército pequeno e fronteira aberta | Não declarar guerra por 10 turnos | Mobiliza em 3 turnos, não em 5 |
| Maias, Pakal | Ecologia 9, Fé 7 | Floresta preservada | Desmatar e poluir | Não fundar cidade perto do bosque por 16 turnos | Ganha cultura por floresta intocada |

### Custo e risco

O sistema completo, com memória, promessa, explicação e efeito na IA, custa de 3 a 4 dias de trabalho e depende de três coisas já contratadas: o registro de eventos da simulação, o diário de diplomacia no save e a tela T07. O risco é o de sempre em sistema de opinião: virar caixa-preta. A mitigação é a regra de explicação obrigatória, que é também o que dá identidade ao jogo.

### Estado em 02/12/2026

Feito em `scripts/sim/diplomacia.gd`, com a tela em `scripts/hud.gd` e as oito personalidades em
`data/sim/lideres.json`. As quatro camadas estão de pé: eixos com traço ponderado, memória de 12 registros
com meia-vida de 20 turnos e teto de dano em -40, promessa com prazo verificada pela memória e segredo
revelado na quebra. Toda variação de opinião sai com turno e frase, e a tela escreve o número e a faixa,
nunca só a cor.

Em 03/12/2026 os oito arquétipos fictícios deram lugar a oito povos reais com líderes históricos, com o
Brasil entre eles. `nome` passou a ser o povo e `titulo` passou a ser o líder com epíteto, enquanto `id`,
`eixos` e `prazo_promessa` ficaram intactos por serem save e balanceamento medido. A lista, a justificativa
de cada escolha e o que ficou de fora estão em [34-povos-reais.md](34-povos-reais.md).

Duas diferenças em relação ao que está escrito acima, registradas em `22-contrato-fase-7.md`: existe um
rival por partida, sorteado pela semente entre as oito personalidades, então o conflito entre dois líderes
não acontece; e a agenda é o eixo dominante do líder, não uma camada separada.

Em 04/12/2026 cada povo ganhou um segundo líder, e a partida passou a ter de dois a seis donos: o jogador
escolhe a nação e o líder dele na T17 e marca até cinco nações adversárias, então o "conflito entre dois
líderes" que faltava agora acontece, e com cinco rivais ao mesmo tempo. A tabela dos dezesseis líderes,
com o eixo dominante de cada um, está em [34-povos-reais.md](34-povos-reais.md), seção 10.

### Estado do ouro e da felicidade em 02/12/2026

Os dois sistemas que faltavam da tabela entraram na fase 11, em `scripts/sim/jogo.gd`, com o contrato em
`24-contrato-fase-11.md`.

O item 5, ouro e manutenção, ficou assim: duas unidades por cidade não custam nada e o que passa disso
custa um de ouro por turno, edifício de custo acima de 100 custa mais um, o que não cabe no rendimento do
turno vira dívida, e a dívida corta a produção da cidade pela metade e impede a cura das unidades. A
isenção tem piso de uma cidade para a unidade inicial não nascer devendo. A dívida é derivada do
rendimento, não guardada no retrato, então o formato do arquivo salvo não mudou.

O item 9, felicidade, é da cidade e entra como multiplicador de produção, do jeito do `Before We Leave`:
base 2 mais o que os edifícios de felicidade dão, menos um a cada três de população. Quatro ou mais rende
25% a mais, de 1 a 3 fica neutro, zero ou menos rende 25% a menos. A barra de cima mostra o ouro líquido e
o painel da cidade escreve a faixa e a produção efetiva ao lado da base, porque número que o jogador não
consegue explicar vira caixa-preta.

A defesa da cidade também saiu do código para o dado nesta fase: muralha 3 e quartel 2 estão em
`data/sim/edificios.json`, sob o contrato `data/schema/v2.json`, junto da manutenção de edifício e de
unidade.

## Visão e névoa de guerra

Fase 15, fechada em 02/12/2026, com o contrato em `28-contrato-fase-15.md`. A tabela do inventário
não tinha linha de névoa; a linha 33 foi acrescentada nesta fase, para o sistema ficar registrado
onde os outros estão.

### A regra

Cada casa do mapa está em um de três estados, e o que separa dois deles é a memória:

| Estado | Como nasce | Como aparece |
|---|---|---|
| visível | dentro do raio de alguma origem do jogador, agora | cor cheia |
| explorada | já esteve visível nesta partida | escurecida, sem a peça que saiu |
| desconhecida | nunca esteve visível | coberta pela tinta |

A visão é a união dos raios das origens do jogador. Cada unidade vale `raio_de(tipo, nivel)` contado
do centro onde está, cada cidade vale `raio_da_cidade(nivel)`, e cada casa do território da cidade
entra com raio 0, porque território comprado não pode sumir da tela. O raio base é 2 para unidade e
para cidade, o batedor soma 1, origem em relevo de nível 3 ou mais soma 1, e o teto somado é 4. A
distância é a axial do projeto: `(abs(dq) + abs(dr) + abs(dq + dr)) / 2`.

O explorado é a união de tudo que já foi visível, e só cresce: unidade que anda para longe deixa a
casa em explorado, não em desconhecida. A visão é recalculada em nove pontos de
`scripts/sim/jogo.gd`: `iniciar`, `_criar_unidade`, `_comando_mover`, `_comando_fundar`,
`_capturar_cidade`, `_comando_comprar_tile`, `_comando_atacar`, `avancar_turno` e
`carregar_retrato`. Ficar parado não muda nada.

Quem filtra o resultado é o jogo, não o módulo: `_so_casas_do_mapa` tira casa fora da grade de
visível e de explorado. Sem ele, peça na borda revelava coordenada que não existe; no pior caso
medido, guerreiro em (7,0) dava 43 casas visíveis, 7 delas fora do mapa, e hoje dá 36. Peça nova é
origem de visão na hora, porque `_criar_unidade` recalcula no fim.

Fundar e capturar não abrem casa nova, e isso é regra: colono e cidade têm o mesmo raio na mesma
casa, então o que entra em visão ao fundar é o território de sete casas, e quem captura fica em cima
do centro, com o disco deslocando. O ganho é a permanência: a cidade continua revelando depois que a
unidade sai.

### Atacar depende de ver

`_comando_atacar` recusa alvo que o atacante não vê, com o motivo exato `alvo fora de vista`. A
checagem vem depois de `_motivo_do_ataque`, então os motivos antigos mantêm a prioridade. Casa
explorada mas fora da visão de agora guarda memória, não alvo: bater no que se lembra seria bater no
vazio. O rival não sofre a regra, porque `visivel_para` responde sempre verdadeiro para ele.

### Modelo e vista

O modelo é `scripts/sim/visao.gd`: funções estáticas, sem estado, que recebem origens e devolvem
conjuntos de casas, sem conhecer tela, câmera nem arquivo. O estado da névoa mora em
`scripts/sim/jogo.gd`, em `visivel_do_jogador` e `explorado_do_jogador`, e sai pelas consultas
`visivel_para`, `explorado_por`, `tiles_visiveis`, `tiles_explorados`, `casas_visiveis` e
`casas_exploradas`. Todas filtram pelo dono: para dono diferente do jogador humano respondem sempre
"visível" e "explorado", porque o rival decide com o retrato inteiro.

A vista é `scripts/nevoa3d.gd`, controlador do mesmo tipo de `fronteira3d.gd`: um
`MultiMeshInstance3D` chamado `Nevoa`, com um hexágono por casa coberta, material multiplicativo sem
sombra e cor por instância, `Color(0.10, 0.11, 0.13)` para desconhecida e `Color(0.62, 0.64, 0.68)`
para explorada. A cena, em `scripts/main.gd`, chama `atualizar` só quando a digital da visão muda,
esconde peça de outro dono fora de visão e monta cenário apenas em casa explorada, porque peça em
casa desconhecida apareceria por cima da tinta. A mesma digital alimenta a fronteira: `atualizar` de
`scripts/fronteira3d.gd` recebe o conjunto de casas já vistas e deixa casa fora dele sem faixa,
então o contorno do território rival não atravessa a névoa.

### O rival enxerga tudo, de propósito

`scripts/sim/ia_rival.gd` recebe o retrato inteiro e decide com ele, então a névoa é só do jogador
humano. A decisão tem preço: o rival enxerga unidade que o jogador não enxerga. A troca está medida
no relatório de balanceamento, 20 partidas com 11 vitórias por cultura, 4 por domínio e 5 por
legado, e dar névoa ao rival mudaria essa conta sem contrato que a justifique. Fica registrado como
divergência consciente, não como esquecimento.

### O que ficou de fora

- **Névoa para o rival**, pelo motivo acima.
- **Custo de manutenção da névoa**: não existe unidade de reconhecimento paga nem custo para
  revelar. O que existe é raio diferente por tipo de unidade.
- **Memória por jogador**: só o jogador humano tem explorado guardado; o rival não tem memória de
  mapa para preservar.
- **Desenho da borda**: a passagem de explorada para desconhecida é corte seco entre duas cores, sem
  transição nem gradiente.
- **Prévia de movimento**: o caminho destacado e o custo ainda são calculados com o mapa
  inteiro conhecido, então a prévia mostra por onde passa em casa desconhecida. Clicar em casa
  desconhecida e a tecla `I` já avisam em vez de abrir painel do rival.

As provas da regra pura estão em `tools/teste_visao.gd`, com 150 provas; as da regra em jogo
estão em `tools/teste_sim.gd`, com 141 provas da névoa; as de retrato, migração e arquivo
antigo estão em `tools/teste_salvar.gd`, e as de cena ficam no `--autotest` de
`scripts/main.gd`. O arquivo salvo subiu para a versão 3 com a chave `explorado`, descrita em
`10-salvar-carregar.md`, e a fase inteira está no backlog.
