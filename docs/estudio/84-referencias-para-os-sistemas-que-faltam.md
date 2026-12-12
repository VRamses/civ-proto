# 84. Referências para os sistemas que faltam

Documento de números, não de código. Os oito sistemas abaixo já têm decisão de escopo na tabela do `04-sistemas.md`, mas não têm os valores que o código precisa para existir: quanto custa, quanto rende, quantos turnos dura, qual é o teto. Aqui está cada número com a fonte, a proposta adaptada à nossa escala e o que a nossa escala obriga a jogar fora.

Nada foi implementado. Nada foi editado além deste arquivo.

## Como ler

Cada seção tem três partes:

1. **O que o jogo de referência faz**, com número e link da fonte conferida.
2. **Adaptado à nossa escala**, tabela de proposta com valores fechados para 26 unidades, 8 eras, 34 edifícios, 48 tecnologias, 6 maravilhas, 12 recursos, 3 ramos de 6 políticas, 2 doutrinas por era, 10 turnos de era dourada, 3 tipos de grande pessoa, 8 cidades-estado e 1 tipo de bárbaro por era.
3. **O que a nossa escala obriga a simplificar**, a lista do que não cabe.

Onde a pesquisa não achou número, está escrito **não encontrei**. Onde duas fontes divergem, as duas estão citadas e a divergência está apontada, porque escolher entre elas é decisão do dono, não da pesquisa.

A régua da nossa escala, para todas as propostas:

| Item | Nosso valor | Onde está |
|---|---|---|
| Unidades | 26, em 8 eras | `data/sim/unidades.json` |
| Classes de unidade | 3: `militar` (21), `civil` (2), `naval` (3) | `data/sim/unidades.json` |
| Força | 5 a 42 | `data/sim/unidades.json` |
| Alcance | 1 a 3 | `data/sim/unidades.json` |
| Movimento | 2 a 4 | `data/sim/unidades.json` |
| Edifícios | 34 | `data/sim/edificios.json` |
| Tecnologias | 48 em 8 eras | `data/sim/tecnologias.json` |
| Maravilhas | 6 | `data/sim/maravilhas.json` |
| Melhorias | 3: fazenda, mina, serraria | `data/sim/melhorias.json` |
| Ramos de política | 3 ramos de 6 políticas, 18 no total | `04-sistemas.md` |
| Doutrinas por era | 2, valendo até o fim | `04-sistemas.md` |
| Era dourada | gatilho por felicidade, 10 turnos | `04-sistemas.md` |
| Grandes pessoas | 3 tipos: cientista, general, artista | `04-sistemas.md` |
| Cidades-estado | 8, 3 tipos, sem missão complexa | `04-sistemas.md` |
| Bárbaros | 1 tipo por era | `04-sistemas.md` |
| Embarque | a partir da era clássica | `04-sistemas.md` |
| Turnos por partida | 250 | `04-sistemas.md` |
| Ciência por civilização | 1 a 40 por turno | `04-sistemas.md` |
| Produção por cidade | 1 a 20 por turno | `04-sistemas.md` |
| Ouro por turno | -5 a +30 | `04-sistemas.md` |

## 1. Promoções

### O que o Civ V faz

A unidade ganha experiência (XP) só quando causa dano. A tabela de XP por evento está na página [Experience (Civ5)](https://civilization.fandom.com/wiki/Experience_(Civ5)):

| Evento | XP |
|---|---|
| Atacar corpo a corpo e causar dano | 5 |
| Defender de ataque corpo a corpo | 4 |
| Atacar à distância e causar dano | 2 |
| Defender de ataque à distância | 2 |
| Atacar cidade com 1 de vida | 0 |

São 10 níveis, com custo crescente por nível. A mesma página dá o incremental e o acumulado:

| Nível | XP do nível | XP acumulado |
|---|---|---|
| 2 | 10 | 10 |
| 3 | 20 | 30 |
| 4 | 30 | 60 |
| 5 | 40 | 100 |
| 6 | 50 | 150 |
| 7 | 60 | 210 |
| 8 | 70 | 280 |
| 9 | 80 | 360 |
| 10 | 90 | 450 |

Três limitadores que existem no jogo e que costumam ser esquecidos:

- **Bárbaro tem teto.** Combate contra bárbaro só rende XP até 30 acumulados, que é exatamente os dois primeiros níveis. O [guia de bárbaros do Carl](https://www.carlsguides.com/strategy/civilization5/barbarians.php) confirma: "You could gain only one level from fighting Barbarians" para quem já saiu do quartel.
- **Edifício dá XP de graça.** Quartel, Arsenal e Academia Militar dão 15 cada, ou seja, 45 na unidade recém produzida, quase o nível 3 de fábrica.
- **Política mexe no XP.** A Tradição Militar (ramo Honra) dá mais XP: a página do CivFanatics diz **50% a mais** ([social policies](https://civfanatics.com/civ5/info/social-policies/)), o [well-of-souls](https://well-of-souls.com/civ/civ5_promotions.html) descreve como **o dobro**. Divergência de fonte, provavelmente por patch. O número seguro é 50%.

As promoções em si são árvore, com pré-requisito, e a lista com efeito e número está no [well-of-souls](https://well-of-souls.com/civ/civ5_promotions.html):

| Promoção | Efeito |
|---|---|
| Drill I e II | +20% de força em terreno acidentado |
| Drill III | +25% de força em terreno acidentado |
| Shock I e II | +20% de força em campo aberto |
| Shock III | +25% de força em campo aberto |
| Accuracy I e II | +20% à distância contra campo aberto |
| Accuracy III | +25% à distância contra campo aberto |
| Barrage I, II e III | +25% à distância contra terreno acidentado |
| Siege | +25% contra cidade |
| Cover I e II | -25% de dano recebido de ataque à distância |
| Formation I e II | +25% contra unidade montada |
| Charge | +25% contra unidade danificada |
| Ambush | +25% contra unidade blindada |
| Volley | +25% contra unidade fortificada |
| Range | +1 de alcance |
| Logistics | um ataque extra por turno |
| Mobility I e II | +1 de movimento |
| Medic I e II | cura extra para unidade adjacente |
| March | cura mesmo movendo e atacando |
| Amphibious | anula a penalidade de -50% ao atacar a partir da água |
| Blitz | vários ataques por turno |
| Scouting I, II e III | +1 de visão, +1 de movimento, +1 de visão |
| Sentry | +1 de visão |
| Supply | cura 2 PV por turno fora do território |
| Repair | cura a cada turno agindo |

### Adaptado à nossa escala

O nosso JSON tem só três classes, então "2 promoções por classe" dá 6 promoções. A classe `civil` não luta e o colono é consumido ao fundar cidade, então ela não acumula XP: as duas promoções da classe civil são escolhidas na produção, como um traço.

**XP por evento, proposto:**

| Evento | XP |
|---|---|
| Atacar e causar dano (corpo a corpo, alcance 1) | 4 |
| Atacar e causar dano (à distância, alcance 2 ou mais) | 2 |
| Ser atacado e sobreviver | 2 |
| Destruir a unidade atacada | +2 |
| Limpar acampamento de bárbaro | 5 |
| Atacar cidade | 2 |
| Combate contra bárbaro (acumulado) | teto de 20 |

**Custo das promoções:** 15 XP a primeira, 40 XP a segunda. Com 40 XP a unidade para de acumular, porque o escopo é 2 promoções. Para chegar na segunda são cerca de 10 ataques com dano.

**As 6 promoções:**

| Classe | Promoção | Efeito numérico | Custo | Quem pode ter |
|---|---|---|---|---|
| militar | Choque | +20% de força quando ataca em campo aberto (sem floresta, colina ou cidade) | 15 XP | 21 unidades militares |
| militar | Cobertura | -25% de dano recebido de ataque à distância | 40 XP | 21 unidades militares |
| civil | Marcha Forçada | +1 de movimento e ignora o custo extra de colina e floresta | escolha na produção | colono, trabalhador |
| civil | Pioneiro | a cidade fundada por esta unidade começa com +1 de produção e +1 de cultura por 10 turnos | escolha na produção | colono |
| naval | Navegação Costeira | +1 de movimento em água | 15 XP | trirreme, galera, caravela |
| naval | Abordagem | +25% de força contra unidade embarcada e +25% ao atacar cidade costeira | 40 XP | trirreme, galera, caravela |

**Segunda leva, fora do escopo declarado.** Se o dono quiser profundidade depois, o caminho barato é separar por papel usando os campos que já existem no JSON, sem aumentar o número de classes. São 8 promoções a mais, com os números todos:

| Papel (campo do JSON) | Promoção | Efeito |
|---|---|---|
| corpo a corpo (`alcance` 1, `movimento` 2) | Formação | +25% contra unidade com `movimento` 4 ou mais |
| corpo a corpo | Cerco | +25% contra cidade |
| à distância (`alcance` 2 ou mais) | Barragem | +25% à distância contra terreno acidentado |
| à distância | Alcance | +1 de alcance |
| montado (`movimento` 4) | Investida | +25% contra unidade danificada |
| montado | Mobilidade | +1 de movimento |
| naval | Bombardeio | +20% contra unidade terrestre |
| qualquer militar | Medicina | cura 1 PV extra por turno em unidade adjacente |

### O que a nossa escala obriga a simplificar

- Sem árvore e sem pré-requisito: cada promoção é comprada direto, sem exigir a anterior. Com 2 níveis por classe não há espaço para árvore.
- Sem os 10 níveis: são 2.
- Sem promoção de cura em cadeia (Medic I, II, III) e sem March, Logistics e Blitz, porque não existe ataque múltiplo no nosso combate.
- Sem XP de ataque a cidade com 1 de vida, porque o nosso combate não tem essa exceção: dano em 100 de vida e a cidade cai.
- Sem XP de guarnição, sem XP por mover, sem XP de reconhecimento: só combate, acampamento e melhoria.
- Sem promoção exclusiva de civilização, porque unidade exclusiva é outro sistema.

## 2. Políticas sociais

### O que o Civ V faz

O Civ V vanilla tem 10 ramos, e cada ramo tem 6 políticas: a abertura mais 5. A conferência está na [lista de políticas sociais do CivFanatics](https://civfanatics.com/civ5/info/social-policies/): os ramos Liberdade, Tradição e Honra são da era antiga; Piedade é da clássica; Patronagem e Comércio são medievais; Racionalismo e Liberdade são renascentistas; Autocracia e Ordem são industriais. Cada ramo tem um efeito de abertura e um efeito de conclusão, e alguns ramos não podem estar ativos ao mesmo tempo (Piedade e Racionalismo; Liberdade, Autocracia e Ordem).

O custo é fórmula, não tabela, e está no tópico [Cost of social policies (updated)](https://forums.civfanatics.com/threads/cost-of-social-policies-updated.446603/):

- `pb(k) = ps * pd * (25 + (3k)^2.01)`, onde `k` é o número de políticas já adotadas.
- `pc(n, k) = pb(k) * (1 + pm * (n - 1))`, onde `n` é o número de cidades.
- O resultado é arredondado para baixo em múltiplo de 5.
- `ps` é o multiplicador de velocidade: 0,67 rápida, 1 padrão, 1,5 épica, 3 maratona.
- `pd` é o multiplicador de dificuldade: 1 no padrão.
- `pm` é o multiplicador de cidade: 0,15 no mapa padrão e abaixo, 0,10 em mapa grande, 0,075 em mapa enorme.

Aplicando com 1 cidade, velocidade padrão, dificuldade padrão, o custo de cada política é:

| Política (k = adotadas antes) | Custo |
|---|---|
| 1ª (k = 0) | 25 |
| 2ª (k = 1) | 30 |
| 3ª (k = 2) | 60 |
| 4ª (k = 3) | 105 |
| 5ª (k = 4) | 170 |
| 6ª (k = 5) | 255 |
| 7ª (k = 6) | 355 |
| 8ª (k = 7) | 475 |
| 9ª (k = 8) | 620 |
| 10ª (k = 9) | 775 |
| 11ª (k = 10) | 955 |
| 12ª (k = 11) | 1.150 |
| 13ª (k = 12) | 1.365 |
| 14ª (k = 13) | 1.600 |
| 15ª (k = 14) | 1.850 |
| 16ª (k = 15) | 2.125 |
| 17ª (k = 16) | 2.420 |
| 18ª (k = 17) | 2.730 |

O total das 18 primeiras políticas, com 1 cidade, é **17.065 de cultura**. Com 2 cidades, cada uma custa 15% mais.

Os tipos de efeito que o Civ V usa, que é a parte que importa para o nosso código saber representar:

| Tipo de efeito | Exemplo do Civ V |
|---|---|
| Rendimento fixo por cidade | Liberdade: +1 de cultura em cada cidade |
| Rendimento fixo na capital | Tradição: +3 de cultura na capital |
| Bônus percentual de rendimento | Tradição, conclusão: +15% de crescimento e +2 de comida por cidade |
| Desconto percentual de custo | Piedade, conclusão: -10% no custo de políticas futuras |
| Bônus de combate situacional | Honra, abertura: +25% contra bárbaros |
| XP extra | Tradição Militar: +50% de XP de combate |
| Felicidade | Monarquia: -1 de infelicidade para cada 2 cidadãos na capital |
| Manutenção | Oligarquia: guarnição não custa manutenção |
| Influência de cidade-estado | Patronagem: -25% na queda de influência |
| Grande pessoa grátis | Liberdade, conclusão: grande pessoa à escolha |
| Duração de era dourada | Liberdade, conclusão: +50% na duração |
| Ouro por unidade morta | Honra, conclusão: ouro por unidade inimiga destruída |

### Adaptado à nossa escala

3 ramos de 6 políticas, 18 no total, sem ideologia e sem ramo mutuamente exclusivo. A curva de custo é a tabela abaixo, mais simples que a fórmula do Civ V e pensada para 250 turnos de partida:

| Política | Custo | Política | Custo |
|---|---|---|---|
| 1ª | 15 | 10ª | 145 |
| 2ª | 20 | 11ª | 170 |
| 3ª | 30 | 12ª | 195 |
| 4ª | 40 | 13ª | 220 |
| 5ª | 55 | 14ª | 250 |
| 6ª | 70 | 15ª | 280 |
| 7ª | 85 | 16ª | 315 |
| 8ª | 105 | 17ª | 350 |
| 9ª | 125 | 18ª | 385 |

**Total das 18: 2.855 de cultura.** Regra de cidade: **+10% no custo da próxima política por cidade além da primeira, com teto de +50%** (5 cidades extras). Comparação: o Civ V cobra 17.065 pela mesma quantidade, e a nossa conta é 6 vezes menor porque a nossa economia de cultura também é 6 vezes menor (os nossos edifícios de cultura rendem 1 a 4, não 5 a 12).

Os 3 ramos e as 18 políticas, com efeito numérico:

**Ramo da Ordem** (capital alta, poucas cidades)

| # | Política | Efeito numérico |
|---|---|---|
| 1 | Abertura | +3 de cultura na capital |
| 2 | Burocracia | +2 de produção na capital |
| 3 | Celeiro Comum | +2 de comida na capital |
| 4 | Censo | +1 de felicidade na capital para cada 4 cidadãos |
| 5 | Obras Públicas | +25% de produção ao construir maravilha |
| 6 | Conclusão | +15% de crescimento em todas as cidades e +2 de comida por cidade |

**Ramo da Fronteira** (expansão, muitas cidades)

| # | Política | Efeito numérico |
|---|---|---|
| 1 | Abertura | +1 de cultura em cada cidade |
| 2 | Colonização | -25% no custo de colono e +1 de movimento para colono |
| 3 | Oficinas | +1 de produção em cada cidade |
| 4 | Assentamento | +1 de felicidade em cada cidade com 3 ou mais cidadãos |
| 5 | Trabalho Livre | trabalhador conclui melhoria 25% mais rápido |
| 6 | Conclusão | uma grande pessoa grátis na capital, à escolha entre cientista, artista e general |

**Ramo das Armas** (guerra e defesa)

| # | Política | Efeito numérico |
|---|---|---|
| 1 | Abertura | +25% de força contra bárbaro e +5 de ouro por acampamento destruído |
| 2 | Instrução | unidade militar produzida começa com 10 de XP |
| 3 | Saque | +2 de ouro por unidade inimiga destruída |
| 4 | Guarnição | unidade em guarnição não custa manutenção e a cidade ganha +25% de defesa |
| 5 | Mobilização | -25% no custo de manutenção de unidade |
| 6 | Conclusão | +20% de força ao atacar cidade |

### O que a nossa escala obriga a simplificar

- Sem 10 ramos e sem 3 ideologias tardias: são 3 ramos, e a escolha é livre, sem exclusão mútua.
- Sem pré-requisito entre políticas do mesmo ramo: com 6 por ramo, a árvore do Civ V (que exige a política anterior em alguns casos) vira fila, não árvore. Se o dono quiser pré-requisito, cabe uma regra só: a política 6 exige 3 das outras 5.
- Sem custo por dificuldade e sem custo por velocidade de jogo, porque a nossa partida é uma só, de 250 turnos.
- Sem compra de política com ouro, sem "política grátis" por maravilha, sem cultura de cidade-estado alterando o custo.
- Sem ideologia: os efeitos de Autocracia, Ordem e Liberdade do Civ V ficam de fora, e o que era ideologia entra como 3 ramos comuns.

## 3. Doutrinas por era

### O que o Humankind faz

A [enciclopédia oficial do Humankind](https://humankind-encyclopedia.games2gether.com/en-us/fame-cultures/game-concept/eras-cultures) e a [lista de legados](https://humankind-encyclopedia.games2gether.com/en-us/fame-cultures/game-content/legacy-traits) dão a estrutura:

- São 7 eras: neolítica, antiga, clássica, medieval, moderna inicial, industrial e contemporânea.
- Em cada era o jogador escolhe **1 cultura entre 10**.
- Cada cultura traz 4 coisas: 1 **afinidade** (são 7: construtor, esteta, expansionista, agrário, mercador, cientista, militarista), 1 **traço de legado**, 1 unidade emblemática e 1 bairro emblemático.
- O traço de legado é descrito como "a unique, passive effect that stays with the civilization through the rest of the game". Ou seja, a escolha da era antiga continua rendendo na era contemporânea.
- Na era contemporânea, quem nunca transcendeu tem **6 traços de legado ativos**, porque a era neolítica não oferece cultura.
- Adotar uma cultura a tranca para os outros impérios. A alternativa é **transcender**, que mantém a cultura atual e dá +10% de fama contínua, segundo o [PC Gamer](https://www.pcgamer.com/humankind-fame-era-stars/).
- Ainda segundo o PC Gamer, cada era tem **21 estrelas de era** (3 para cada uma das 7 afinidades), são necessárias **7** para avançar de era, as estrelas zeram a cada era, estrela de afinidade vale o dobro de fama, e a estrela de consolação não vale fama.
- A [Wikipedia](https://en.wikipedia.org/wiki/Humankind_(video_game)) confirma o desenho geral: uma cultura entre dez por era, fama como pontuação persistente, vitória por mais fama.

O motivo de a escolha durar até o fim é de desenho, não de regra: o traço é passivo e cumulativo, então o jogador monta um baralho de 6 efeitos que se combinam, e a decisão da era antiga continua importando na era industrial.

### Adaptado à nossa escala

8 eras, 2 doutrinas por era, 16 doutrinas no total, escolha de uma ao entrar na era, valendo até o fim da partida. Como a era antiga é a era de abertura, a primeira escolha acontece na clássica, e o jogador termina com **7 doutrinas ativas**. É a mesma conta do Humankind, com uma era a mais e duas opções em vez de dez.

Duas travas numéricas que o Humankind não precisa e nós precisamos:

- **Teto por rendimento:** nenhum rendimento pode passar de +30% somando doutrinas, porque 7 doutrinas de +10% dariam +70% e quebrariam a economia.
- **Sem tranca:** as duas doutrinas de cada era podem ser escolhidas por mais de um jogador, porque com 2 opções a tranca deixaria jogador sem escolha.

**As 16 doutrinas, com número:**

| Era | Doutrina A | Efeito A | Doutrina B | Efeito B |
|---|---|---|---|---|
| antiga | Culto da Pedra | +1 de produção em cada cidade | Culto da Fogueira | +2 de cultura na capital |
| clássica | Legado do Fórum | +10% de cultura | Legado da Falange | +10% de força na defesa |
| medieval | Legado da Guilda | +1 de ouro em cada cidade | Legado do Monastério | +1 de ciência em cada cidade |
| renascentista | Legado da Academia | +10% de ciência | Legado do Estaleiro | +1 de movimento naval e +1 de movimento embarcado |
| industrial | Legado da Forja | +10% de produção | Legado do Banco | +10% de ouro |
| moderna | Legado da Rádio | +1 de cultura em cada cidade | Legado do Estado-Maior | +10 de XP inicial em unidade militar |
| contemporânea | Legado do Reator | +10% de produção e +1 de felicidade em cada cidade | Legado da Rede | +10% de ciência |
| futuro | Legado da Fusão | +2 de ouro em cada cidade | Legado Orbital | +10% de ciência e +1 de felicidade na capital |

Com 7 escolhas, o jogador que pegar tudo de ciência chega a +30% de ciência (teto), e quem espalhar chega a bônus pequenos em cinco rendimentos. É a decisão de baralho do Humankind, sem fama.

### O que a nossa escala obriga a simplificar

- Sem fama, sem estrela de era, sem afinidade e sem avanço de era por pontuação: a nossa era avança por tecnologia e cultura, como já está no `04-sistemas.md`.
- Sem unidade emblemática e sem bairro emblemático por doutrina: são 16 doutrinas contra 70 culturas no Humankind, e conteúdo único para cada uma não cabe no orçamento.
- Sem transcender e sem tranca: o Humankind usa os dois para dar peso à escolha em partida com 7 impérios; nós temos 2 opções por era, e a tranca só criaria jogador sem escolha.
- O efeito é sempre um número passivo e global. Nada de efeito condicional, nada de gatilho, nada de "quando X acontecer".

## 4. Era dourada

### O que o Civ V faz

O gatilho é felicidade excedente acumulada, não felicidade instantânea. O [FAQ de era dourada do Apolyton](https://apolyton.net/articles/civilization-news/civ5/info-aa/strategy-guide/9312647-civilization-5-golden-age-faq) e o [guia completo de felicidade do CivFanatics](https://forums.civfanatics.com/resources/complete-guide-to-happiness-vanilla.25584/) dão os números:

| Item | Valor |
|---|---|
| Primeira era dourada | 500 pontos de felicidade acumulada |
| Cada era dourada seguinte | +250 no limiar |
| Ajuste por cidade | +1% no limiar por cidade além da primeira |
| Duração | 3 a 10 turnos, dependendo da fonte do gatilho |
| Efeito no vanilla | +1 de ouro e +1 de produção por tile trabalhado |
| Efeito depois de patch | o bônus de produção virou +20% no total, em vez de +1 por tile |
| Grande pessoa | inicia era dourada em qualquer tipo no vanilla; a partir de G&K e BNW, só o artista |
| Outras fontes | Taj Mahal, políticas de Racionalismo e Reforma |

### O que o Civ VI faz

O [Civ6](https://civilization.fandom.com/wiki/Age_(Civ6)) trocou felicidade por pontuação de era e fez a idade durar a era inteira:

| Item | Valor |
|---|---|
| Idades | 4: normal, dourada, sombria e heroica |
| Fonte da pontuação | momentos históricos, de 1 a 3 pontos cada |
| Limiar da dourada | pontuação atual + aumento fixo da dificuldade (+30 no Deity) + 5 por era dourada anterior |
| Limiar da sombria | sobe quando a era anterior foi dourada |
| Duração | a era inteira, até a próxima troca de era mundial |
| Aviso | 10 turnos antes da troca de era |
| Dedicatórias | 4 de 11 disponíveis, escolhidas no início da era, cada uma dá +1 a +3 de era score |
| Efeito de lealdade | +1,5 de pressão de lealdade por cidadão na era dourada |
| Pontos acima do limiar | desperdiçados, não passam para a era seguinte |

### Adaptado à nossa escala

A nossa felicidade é local por cidade (decisão do `04-sistemas.md`), então o gatilho precisa de uma leitura global simples: soma da felicidade das cidades. A era dourada é de 10 turnos fixos, sem variação por fonte.

| Item | Valor proposto |
|---|---|
| Gatilho | soma da felicidade das cidades maior ou igual a 8, e nenhuma cidade com felicidade negativa |
| Verificação | uma vez por turno, no fim do turno |
| Escalada | +3 no limiar por era dourada já ocorrida: 8, 11, 14, 17, 20 |
| Duração | 10 turnos |
| Recarga | 15 turnos entre o fim de uma era dourada e o começo da contagem da próxima |
| Efeito no ouro | +20% |
| Efeito na produção | +20% |
| Efeito na cultura | +1 de cultura em cada cidade |
| Efeito na felicidade | +1 de felicidade em cada cidade |
| Aviso de fim | 3 turnos antes do fim |
| Grande artista | inicia uma era dourada de 10 turnos imediatamente, mesmo no meio da recarga |
| Maravilha | uma das 6 maravilhas dá +5 turnos de duração |

Com felicidade 8 de 8 cidades e produção média de 12 por cidade, o +20% vale 2,4 de produção por cidade, que é o mesmo tipo de grandeza do +1 por tile do Civ V no início do jogo, sem a distorção de o bônus crescer com o número de tiles trabalhados.

### O que a nossa escala obriga a simplificar

- Sem os 4 tipos de idade do Civ VI e sem era sombria, porque não temos pontuação de era nem momentos históricos.
- Sem duração variável por fonte: 10 turnos para tudo, e o que varia é o limiar, não o tempo.
- Sem +1 de produção por tile, porque o nosso tile não tem rendimento detalhado o suficiente para isso; o efeito é percentual.
- Sem acúmulo de pontos de felicidade: o gatilho é instantâneo, checou, disparou.
- Sem era dourada por maravilha obrigatória: é bônus opcional de uma das 6.

## 5. Grandes pessoas

### O que o Civ V faz

Os números que importam, das páginas [Great People (Civ5)](https://civilization.fandom.com/wiki/Great_People_(Civ5)), [Great General (Civ5)](https://civilization.fandom.com/wiki/Great_General_(Civ5)), [Academy](https://civilization.fandom.com/wiki/Academy_(Civ5)) e [Landmark (Civ5)](https://civilization.fandom.com/wiki/Landmark_(Civ5)):

| Item | Valor |
|---|---|
| Primeira grande pessoa | 100 pontos de grande pessoa (PGP) |
| General, almirante e profeta | 200 PGP na primeira |
| Grandes pessoas seguintes do mesmo tipo | o limiar dobra: 100, 200, 400, 800, 1.600 |
| Fonte de PGP | especialista, maravilha, política e combate |
| General | pontos vindos do XP de combate |
| Aura do general | +15% de força a unidades terrestres num raio de 2 hexágonos, e não acumula |
| Cidadela | +100% de defesa na tile e 30 de dano por turno em inimigo adjacente |
| Academia (cientista) | +8 de ciência por turno quando trabalhada |
| Cientista, ação instantânea | ciência equivalente a 8 turnos do rendimento atual |
| Marco (artista) | +6 de cultura por turno no vanilla e em G&K |
| Artista no BNW | cria obra de arte e era dourada; o Marco só sai em sítio de antiguidade |
| Qualquer grande pessoa no vanilla | podia iniciar era dourada |

O [guia do Carl sobre cientista](https://www.carlsguides.com/strategy/civilization5/greatpeople/greatscientist.php) confirma os dois números do cientista: "about 8x what you earn in a turn" para a ação instantânea e "at least +8 Science" para a academia.

### Adaptado à nossa escala

3 tipos, cada um com uma fonte, um limiar e duas ações. Os limiares são por cidade, como no Civ V, porque é isso que impede um império grande de cuspir grande pessoa todo turno.

| Item | Valor proposto |
|---|---|
| Primeira do tipo, na cidade | 60 PGP |
| Seguintes do mesmo tipo, na cidade | dobram: 120, 240, 480, 960 |
| Teto | 5 grandes pessoas do mesmo tipo por cidade, e a quinta custa 960 PGP |
| PGP de artista por turno | metade do rendimento de cultura do edifício, arredondado para baixo, mínimo 1 |
| PGP de cientista por turno | metade do rendimento de ciência do edifício, arredondado para baixo, mínimo 1 |
| PGP de general | 1 por XP de combate ganho, somado no império, sem prédio |
| Custo da segunda ação | nenhum: cada grande pessoa faz uma ação e desaparece, exceto o general, que fica no mapa com a aura |

Os prédios que geram PGP, com o número já calculado a partir do `edificios.json`:

| Edifício | Rendimento | PGP por turno |
|---|---|---|
| monumento | cultura 2 | 1 de artista |
| templo | cultura 2 | 1 de artista |
| teatro | cultura 3 | 1 de artista |
| catedral | cultura 4 | 2 de artista |
| imprensa | ciência 2 e cultura 2 | 1 de artista e 1 de cientista |
| escola_escribas | ciência 1 e cultura 1 | 1 de artista e 1 de cientista |
| biblioteca | ciência 2 | 1 de cientista |
| academia | ciência 3 | 1 de cientista |
| universidade | ciência 4 | 2 de cientista |
| observatorio | ciência 5 | 2 de cientista |
| escola_tecnica | ciência 5 | 2 de cientista |
| laboratorio | ciência 5 | 2 de cientista |
| laboratorio_orbital | ciência 5 | 2 de cientista |
| hospital | ciência 2 | 1 de cientista |
| porto_espacial | ciência 1 | 1 de cientista |

**As ações, com número:**

| Tipo | Ação permanente | Ação instantânea |
|---|---|---|
| cientista | Academia: melhoria nova, +5 de ciência por turno, construída na hora | pesquisar: +6 turnos do rendimento atual de ciência do império, com sobra passando para a próxima tecnologia |
| general | Cidadela: melhoria nova, +100% de defesa na tile e 20 de dano por turno em inimigo adjacente | aura passiva: +15% de força a unidade terrestre num raio de 2 hexágonos enquanto o general existir |
| artista | Marco: melhoria nova, +4 de cultura por turno | era dourada: começa uma era dourada de 10 turnos |

O general é o único que não desaparece ao usar a aura: ele vira unidade no mapa, como no Civ V, e a aura só vale enquanto ele estiver vivo.

### O que a nossa escala obriga a simplificar

- Sem especialista: os nossos prédios não têm slot de especialista, então o PGP vem do rendimento do prédio, não de população alocada.
- Sem músico, escritor, engenheiro, mercador, almirante e profeta: são 3 tipos.
- Sem obra de arte, turismo e tema: o artista gera melhoria ou era dourada.
- Sem compra de grande pessoa com fé, sem porcentagem de PGP por política além do que a política do ramo das Armas já dá.
- Sem ação de descobrir tecnologia de graça: a do cientista é +6 turnos de ciência, que é a nossa tradução do "8 turnos" do Civ V para uma partida mais curta.

## 6. Cidades-estado

### O que o Civ V faz

O [guia de cidades-estado do Carl](https://www.carlsguides.com/strategy/civilization5/citystates.php) tem quase todos os números:

| Item | Valor |
|---|---|
| Tipos no vanilla | 3: cultural, marítima e militarista |
| Tipos em G&K e BNW | mais 2: mercantil e religiosa |
| Amizade | 30 de influência |
| Aliança | 60 de influência |
| Decaimento | -1 de influência por turno |
| Redução de decaimento | Patronagem -25%; mesma religião -25%; hostil -50%; com as duas, -0,5 por turno |
| Primeiro contato | +30 de ouro se você chegou primeiro, +15 se outro chegou antes |
| Promessa de proteção | a influência descansa em +5 (+20 com Patronagem, o que a leva a 25) |
| Missão de rota de comércio | +40 de influência |
| Missão de destruir acampamento | +50 de influência |
| Missão de matar bárbaro perto da fronteira | +12 de influência |
| Presente de unidade | +5 de influência (25 com a política própria) |
| Tributo de ouro | cerca de 100 de ouro, +5 por era |
| Tributo de trabalhador | precisa vencer relutância de -140 |
| Melhoria paga em território deles | 200 de ouro |
| Cultural | +3 de cultura (amigo) e +6 (aliado) nas eras antiga e clássica; +6 e +12 na medieval e renascentista; +13 e +26 da industrial em diante |
| Marítima | +2 de comida na capital (amigo); +3 na capital e +1 em cada cidade (aliado) |
| Mercantil | +2 de felicidade nas eras antiga e clássica, +3 da medieval em diante |
| Militarista | unidade grátis a cada 20 turnos (amigo) e a cada 17 (aliado) |

O guia diz que presente de ouro dá retorno decrescente, mas **não encontrei a tabela de ouro para influência**. É o único número desta seção que fica em aberto.

### Adaptado à nossa escala

8 cidades-estado, 3 tipos, sem missão complexa. A conta de tipos: 3 culturais, 3 mercantis, 2 militaristas.

| Item | Valor proposto |
|---|---|
| Tipos | 3: cultural, mercantil e militarista |
| Distribuição | 3 culturais, 3 mercantis, 2 militaristas |
| Amizade | 10 de influência |
| Aliança | 25 de influência |
| Decaimento | -1 por turno |
| Redução por política | -25% no decaimento (política do ramo da Fronteira ou das Armas) |
| Presente de ouro | 1 de influência por 15 de ouro, teto de 20 de influência por presente |
| Missões | 3 tipos: destruir acampamento (+8), conectar recurso (+8), matar 3 bárbaros na fronteira (+8) |
| Presente de unidade | +2 de influência |
| Primeiro contato | +15 de ouro |
| Influência mínima para não ser hostil | 0 |
| Guarnição | 1 unidade da era, com força igual à do bárbaro da era |
| Território | 7 tiles, sem expansão e sem produção |
| Conquista | a cidade-estado conquistada vira cidade do conquistador, sem bônus de tipo |

**Bônus por era**, na nossa escala de 8 eras, para o tipo cultural:

| Eras | Amigo | Aliado |
|---|---|---|
| antiga e clássica | +2 de cultura | +4 de cultura |
| medieval e renascentista | +3 de cultura | +6 de cultura |
| industrial, moderna, contemporânea e futuro | +4 de cultura | +8 de cultura |

| Tipo | Amigo | Aliado |
|---|---|---|
| mercantil | +1 de felicidade | +2 de felicidade e 1 recurso de luxo |
| militarista | unidade grátis a cada 20 turnos | unidade grátis a cada 15 turnos, com a força da era |

**Como as 8 entram no mapa:**

| Regra | Valor |
|---|---|
| Quantidade | 8, definidas na geração do mapa |
| Distância mínima de capital | 6 tiles |
| Distância mínima entre duas cidades-estado | 4 tiles |
| Costa | 3 costeiras e 5 interiores |
| Recurso | cada uma tem 1 recurso de luxo no território |
| Conhecimento | só aparecem no mapa depois de avistadas, como no Civ V |

### O que a nossa escala obriga a simplificar

- Sem missão complexa: 3 tipos de missão, todas de combate ou de conexão, sem corrida de cultura, sem prazo e sem leilão de influência.
- Sem tributo: exigiria comparar força militar, que é sistema à parte.
- Sem presente de grande pessoa, sem casamento diplomático, sem compra de cidade-estado.
- Sem tipos religioso e marítimo: a nossa cidade-estado não tem fé, e a marítima exigiria sistema de comida entre cidades que não existe.
- Sem política exclusiva de Patronagem: a redução de decaimento entra em uma política de ramo comum.

## 7. Bárbaros

### O que o Civ V faz

Os números vêm do [guia do Carl](https://www.carlsguides.com/strategy/civilization5/barbarians.php) e do tópico [Barbarian camps units spawning](https://forums.civfanatics.com/threads/barbarian-camps-units-spawning.567959/):

| Item | Valor |
|---|---|
| Onde nasce acampamento | só em tile que nenhuma civilização está vendo |
| Teto de acampamento | definido por tamanho de mapa, na tag `FogTilesPerBarbarianCamp` |
| Chance de acampamento novo | 2% por tile elegível por verificação (`BARBARIAN_CAMP_ODDS_OF_NEW_CAMP_SPAWNING = 2`) |
| Teto de unidade por acampamento | 2 unidades num raio de 4 tiles; acima disso não nasce outra |
| Recurso | acampamento não nasce em tile de recurso |
| Tecnologia do bárbaro | a da civilização mais avançada do mapa |
| Limpar acampamento | 25 de ouro |
| Cura | bárbaro não cura |
| XP contra bárbaro | teto de 30 acumulados |
| Bárbaros furiosos | opção de mapa que dobra a frequência |
| Bônus de IA contra bárbaro | existe em dificuldade abaixo de Deity |
| Intervalo de nascimento | **não encontrei** número oficial para a velocidade padrão |

### Adaptado à nossa escala

1 tipo por era, 8 no total, com a força sempre abaixo da melhor unidade da era para que o jogador consiga limpar acampamento com uma unidade comum.

| Era | Bárbaro | Força | Movimento | Alcance | Papel |
|---|---|---|---|---|---|
| antiga | Saqueador | 6 | 2 | 1 | corpo a corpo |
| clássica | Pirata | 8 | 3 | 1 | naval, ataca costa |
| medieval | Mercenário | 13 | 2 | 1 | corpo a corpo |
| renascentista | Corsário | 14 | 3 | 1 | naval, ataca costa |
| industrial | Insurgente | 24 | 2 | 1 | corpo a corpo |
| moderna | Guerrilheiro | 26 | 2 | 1 | corpo a corpo |
| contemporânea | Miliciano | 30 | 2 | 2 | à distância |
| futuro | Saqueador Sintético | 34 | 3 | 2 | à distância |

**Regras de nascimento e de teto:**

| Item | Valor proposto |
|---|---|
| Onde nasce acampamento | tile sem visão de nenhuma civilização, fora de recurso e fora de território |
| Teto de acampamento | 1 para cada 12 tiles de névoa, com teto de 6 no mapa |
| Chance de acampamento novo | 2% por turno por tile elegível |
| Unidade por acampamento | no máximo 2 num raio de 4 tiles |
| Ritmo de unidade | 1 unidade a cada 8 turnos por acampamento, se estiver abaixo do teto |
| Força do bárbaro | a da tabela da era, sempre no máximo 4 abaixo da unidade militar mais forte já desbloqueada por qualquer civilização |
| Limpar acampamento | 25 de ouro |
| XP contra bárbaro | teto de 20 acumulados |
| Cura | bárbaro não cura |
| Comportamento | ataca unidade ferida ou civil desprotegida; recua para o acampamento quando está ferido |
| Opção de mapa | bárbaros furiosos dobra a chance de acampamento e reduz o ritmo de unidade para 4 turnos |

### O que a nossa escala obriga a simplificar

- Sem escala por tecnologia: 1 tipo por era, tabela fixa, porque o bárbaro do Civ V copia a unidade da civilização mais avançada e nós precisamos de um tipo por era para caber no escopo.
- Sem líder bárbaro, sem acampamento fortificado, sem navio bárbaro em toda era: só a clássica e a renascentista têm bárbaro naval, para dar uso ao embarque.
- Sem "não nasce em tile visível" com memória de mapa complexa: a regra é checada no momento do nascimento, com a visão atual.
- Sem tributo de cidade-estado, sem aliança de bárbaro com cidade-estado, sem evento de era.
- Sem intervalo oficial de nascimento: o valor de 8 turnos é desenho nosso, porque a fonte não tem número.

## 8. Embarque

### O que o Civ V faz

A página [Embarkation (Civ5)](https://civilization.fandom.com/wiki/Embarkation_(Civ5)) e a página [Movement (Civ5)](https://civilization.fandom.com/wiki/Movement_(Civ5)) dão as regras, e o fórum do CivFanatics e a Steam dão os números de movimento:

| Item | Valor |
|---|---|
| Tecnologia que libera | Optics (era clássica) |
| Água permitida no começo | só costa |
| Movimento embarcado base | 2 tiles por turno |
| Astronomy | +1 de movimento embarcado e libera oceano |
| Steam Power | +1 de movimento embarcado |
| Embarcar e desembarcar | consome todo o movimento restante do turno |
| Ataque a partir da água | -50% de força para unidade corpo a corpo; anulado por Amphibious |
| Unidade à distância | não ataca a partir da água, tem que desembarcar |
| Defesa da unidade embarcada | fraca e cresce com a era |
| Navio contra unidade embarcada | destrói ou captura com facilidade |
| Custo de movimento da água | 1 por tile |
| Exceções | Dinamarca (Viking Fury) e Polinésia têm regra própria |
| Ganho da promoção | a unidade precisa estar em território próprio ou aliado quando a tecnologia é descoberta |

### Adaptado à nossa escala

O embarque entra na era clássica, com a tecnologia `navegacao` (custo 110, e ela também destrava trirreme, galera e porto).

| Item | Valor proposto |
|---|---|
| Tecnologia | `navegacao`, era clássica, custo 110 |
| Quem embarca | unidade `militar` e `civil` |
| Água permitida | costa na clássica e na medieval; oceano a partir da renascentista |
| Movimento embarcado | 2 na clássica e na medieval; 3 na renascentista e na industrial; 4 da moderna em diante |
| Custo da água | 1 por tile |
| Embarcar | consome todo o movimento restante |
| Desembarcar | consome todo o movimento restante; só em costa ou tile aliado |
| Ataque a partir da água | -50% de força, e a unidade à distância não ataca |
| Defesa da unidade embarcada | 5 fixo, independente da era |
| Navio contra unidade embarcada | +100% de dano |
| Unidade embarcada em cidade | pode desembarcar direto na cidade |
| Ganho retroativo | unidade em território próprio ou aliado quando `navegacao` é descoberta ganha o embarque na hora; unidade fora não ganha |
| Maravilha | Farol de Alexandria (`farol_alexandria`, que já exige `navegacao`) dá +1 de movimento embarcado |
| Promoção | `Ampíbio` anula a penalidade de -50% de ataque a partir da água |
| Navio nosso | trirreme, galera e caravela têm `precisa_costa` verdadeiro, então não entram em oceano até a renascentista |

### O que a nossa escala obriga a simplificar

- Sem promoção de embarque por civilização: Dinamarca e Polinésia não existem no nosso jogo.
- Sem captura de unidade embarcada: navio que ataca unidade embarcada destrói.
- Sem movimento variável por tipo de unidade embarcada: 2, 3 ou 4, conforme a era, e não o movimento da unidade original.
- Sem oceano na clássica: a regra do Civ V libera oceano com Astronomy, e nós traduzimos para a nossa renascentista, que é quando o `observatorio` (que exige `astronomia`) aparece.
- Sem regra de "unidade que já está no mar quando o embarque é liberado": a promoção só vale para unidade em território próprio.

## O que ficou raso

Esta é a lista do que a pesquisa não fechou, com o motivo. Nenhum número abaixo foi inventado: onde está escrito proposta, é desenho nosso, e está marcado.

- **Intervalo de nascimento de bárbaro na velocidade padrão do Civ V.** Não encontrei número oficial nem na página do jogo nem no tópico do CivFanatics. A única medida de comunidade é "cerca de 1 unidade por acampamento a cada 10 turnos na velocidade rápida". A proposta de 8 turnos por acampamento é nossa.
- **Movimento base da unidade embarcada no Civ V.** A página da wiki descreve o efeito de Astronomy e de Steam Power, mas não publica o valor base. O 2 aparece em fórum do CivFanatics e em discussão da Steam, não em fonte oficial. A série 2, 3 e 4 da proposta é nossa.
- **Duração da era dourada por tipo de gatilho no Civ V.** O FAQ do Apolyton diz "3 a 10 turnos, dependendo da fonte" e não dá a tabela por fonte. Por isso a nossa é fixa em 10 turnos e o que varia é o limiar.
- **Bônus de produção da era dourada.** O vanilla dá +1 por tile; o comentário do FAQ diz que um patch trocou por +20%. As duas versões estão citadas, e a nossa proposta usa +20%.
- **Tradição Militar: +50% de XP ou o dobro?** O CivFanatics diz 50%, o well-of-souls descreve como o dobro da experiência. Provável diferença de patch. A proposta usa +50%.
- **Tabela de ouro para influência em cidade-estado.** O guia do Carl afirma que o retorno é decrescente, mas não publica a tabela. A proposta de 1 de influência por 15 de ouro é nossa.
- **Tabela de estrelas de era do Humankind.** A enciclopédia oficial confirma 7 eras, 7 afinidades e legado permanente, mas as 21 estrelas por era, as 7 necessárias para avançar e o +10% de fama do transcender vêm do PC Gamer e da Wikipedia, não da enciclopédia.
- **Pré-requisito das promoções do Civ V.** O well-of-souls lista efeito e número de cada promoção, mas não a árvore completa de pré-requisitos por unidade. A proposta assume que não há pré-requisito, o que é uma decisão nossa.
- **Cientista do vanilla: tecnologia de graça.** A página diz "Discover technology (only in vanilla)", mas não encontrei a regra de qual tecnologia e nem percentual. A proposta de +6 turnos de ciência é a tradução do "8 turnos" do BNW.
- **Marco no Brave New World.** O valor de +6 de cultura é do vanilla e de G&K, e no BNW o Marco só nasce em sítio de antiguidade. A proposta usa o +6 e não implementa sítio de antiguidade, porque arqueologia está cortada na v1.
- **Quantidade de políticas por ramo no Civ V.** A lista do CivFanatics mostra 6 por ramo (abertura mais 5), e é essa a conta que usei; em BNW os ramos mudaram de tamanho e a lista do vanilla não se aplica. Como o nosso escopo é 6 por ramo, a conta do vanilla serve, mas o número do BNW seria outro.
- **Custo de política por velocidade e dificuldade.** A fórmula tem dois multiplicadores que a nossa partida não tem (uma velocidade e uma dificuldade). Estão citados, mas a proposta usa a tabela fixa de 18 valores.

Para fechar rápido o que falta, três coisas resolvem quase tudo: a tabela de ouro para influência (não achei), a duração da era dourada por fonte no Civ V (não achei) e a árvore de pré-requisito das promoções (não achei). As outras lacunas são decisão de desenho, não falta de fonte.
