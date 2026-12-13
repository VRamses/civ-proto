# O caminho até o fim da alpha

Escrito em 12/12/2026, depois da rodada das quatro frentes. O dono decidiu que só quer testar
quando todas as features estiverem implementadas, e que o beta é polimento do que já existe. Esta
nota é a régua dessa decisão: o que conta como feature pronta, o que falta, em que ordem, e onde
termina a alpha e começa o beta.

## 1. A régua não é minha, é do projeto

`04-sistemas.md` inventariou 33 sistemas do gênero e decidiu, sistema por sistema, o que a versão 1
herda, o que simplifica e o que corta: 16 herdados, 9 simplificados e 8 cortados. Os cortados
(religião, espionagem, rotas de comércio, congresso, ideologia, projetos, arqueologia, aquecimento
global) estão declarados para a 1.5 e para a 2.0, então não entram nesta conta.

**A alpha acaba quando os 25 sistemas da versão 1 estiverem no código com prova.** Não quando o
jogo estiver bonito, nem balanceado: isso é o beta.

## 2. O que já está de pé

Tecnologias e eras (48 nós em 8 eras), produção, comida e crescimento, ouro e manutenção, ciência,
felicidade local, cidades com 34 edifícios, território e fronteira, melhorias (três de cinco),
combate com prévia, unidades (26, com as exclusivas por povo), visão e névoa, salvar e carregar em
formato versionado, diplomacia com agendas e opinião, e as três vitórias com a pontuação de Legado.
Cada um desses tem suíte própria, e o portão 1 soma 13.790 provas em 40 suítes.

## 3. O que falta, por família

### Família A, o dado já existe e o código não

1. **Recursos, os doze.** Colocação no mapa por viés de terreno, rendimento na casa trabalhada,
   luxo, estratégico e bônus, efeito na felicidade, entrada no save e leitura no HUD. O contrato
   está pronto em `78-contrato-maravilhas-e-recursos.md` e o arquivo em `data/sim/recursos.json`,
   e **nenhuma linha de `scripts/sim/` lê esse arquivo hoje**. Feito na fatia A1, registro em
   `85-a1-recursos-do-mundo.md`.
2. **Maravilhas, as seis.** Produção única, pré-requisito de tecnologia, efeito forte, pontos de
   Legado, uma por mundo, HUD e save. Mesma situação: contrato e dado prontos, simulação cega.
   Feito na fatia A2, registro em `86-a2-maravilhas-na-partida.md`.

### Família B, progressão

3. **Promoções, duas por classe.** Experiência em combate, nível, escolha do jogador, efeito na
   força, no movimento ou na cura, cartão na unidade e save.
4. **Políticas sociais e doutrinas.** Três ramos de seis políticas, gastas com cultura, mais duas
   doutrinas por era cuja escolha vale até o fim da partida, como o item 7 da régua decidiu.
5. **Era dourada.** Gatilho por felicidade alta, dez turnos de bônus, aviso no HUD e no save.
6. **Grandes pessoas.** Três tipos (cientista, general, artista), pontos por edifício e por maravilha,
   unidade especial que nasce e é consumida.

### Família C, o mundo

7. **Cidades-estado, oito.** Colocação no mapa, três tipos, influência por ouro e por cultura,
   bônus enquanto aliada, e a possibilidade de serem atacadas.
8. **Bárbaros.** Acampamento que gera unidade hostil, um tipo por era, sem diplomacia e sem
   produção de cidade.
9. **Embarque.** Unidade terrestre entra em água costeira na era clássica, com custo de movimento
   próprio, e desembarca em casa livre.

### Família D, o que o jogador toca

10. **Seleção múltipla e ordem em grupo.** Hoje o jogo trabalha uma unidade por vez; o pedido é
    selecionar com laço ou com Shift e mandar o grupo para o mesmo destino. Feito na fatia 10,
    registro em `90-d-grupo-melhorias-e-nevoa.md`.
11. **As melhorias que faltam.** Pasto, estrada e porto, com a estrada cortando o custo de
    movimento, o que hoje não existe: só fazenda, mina e serraria. Feito na fatia 11, registro em
    `90-d-grupo-melhorias-e-nevoa.md`.
12. **A prévia de movimento respeitar a névoa.** Defeito de correção, não de gosto: o caminho
    destacado é calculado com o mapa inteiro conhecido, então ele desenha por onde passa em casa
    desconhecida. As outras quatro sobras da névoa ficam como estão, porque são decisão escrita:
    o rival enxerga tudo de propósito, não há custo de manutenção de névoa, não há memória de mapa
    para o rival e a borda é corte seco. Feito na fatia 12, registro em
    `90-d-grupo-melhorias-e-nevoa.md`.

### Família E, a casca

13. **Opções de tela.** Resolução, escala da interface e volume, hoje só existe alternância entre
    janela e tela cheia. Feito na fatia 13, e a premissa estava velha: a tela completa é de
    05/12/2026, commit `557c9dd`, então esta fatia foi prova e registro, não código novo. Prova em
    `tools/prova_config_na_cena.gd`, imagem em `capturas/opcoes-de-tela.png`, registro em
    `91-e-a-casca.md`.
14. **A música inteira.** Tema por povo, passagem suave entre climas, trilha no menu e no
    carregamento, e tensão com mais de dois estados. O que existe hoje é modal, gerada e sem tema.
    Feito na fatia 14: oito povos com modo e fundamental próprios, quatro climas numa escada de
    tensão com passagem de dois compassos, cenas de menu, partida e carregamento, e um defeito de
    fiação antigo corrigido, a guerra que nunca chegava à trilha. Provas em
    `tools/teste_musica.gd` e `tools/prova_musica_jogo.gd`, registro em `91-e-a-casca.md`.

## 4. O que fica para o beta

- Arte: o fuste da besta que aponta para a câmera, a massa perdida do colono a 52 graus, a lista da
  seção 11.3 da arte da cidade, e a conferência das peças rodando no mapa com a câmera do jogo.
- Gradiente da borda da névoa.
- Balanceamento: as 20 partidas medidas hoje fecham entre os turnos 59 e 301, e a ciência fica fora
  de alcance segundo `21-relatorio-balance.md`.
- Teste de usabilidade com uma pessoa de fora, adiado pelo dono.

## 5. A ordem, e por quê

A ordem segue dependência, não gosto: primeiro o que o dado já sustenta (família A), porque
recursos e maravilhas alimentam felicidade, produção e Legado, e três famílias seguintes dependem
desses números. Depois progressão (B), que é onde o jogador gasta cultura e ganha recompensa.
Depois o mundo (C), que muda o mapa e o save de forma mais funda. Por último o que o jogador toca
(D) e a casca (E), que são independentes e podem entrar em qualquer ponto.

## 5.1. Onde a alpha fechou, em 13/12/2026

As quatorze fatias desta lista estão fechadas, na ordem A, B, C, D, E, cada uma com suíte medida e
nota em `docs/estudio`. O que fecha a etapa e o que fica aberto, para não haver dúvida na hora de
começar o beta:

- Fechado: as 14 fatias, com 14.939 provas de suíte e 888 provas de autoteste verdes nos oito
  portões do commit `ef05a04`; as 20 assinaturas de estado idênticas; o executável em
  `build/CivProto.exe` exportado desse commit, aberto e conferido na tela de título; o
  `docs/como-jogar.md` atualizado e o roteiro de teste do dono em `docs/roteiro-de-teste-do-dono.md`.
- Aberto: a meta de p95 do turno abaixo de 100 ms. O melhor número medido foi 115,48 ms e o estado
  atual mede 121 a 134 ms conforme a carga da máquina, com o comportamento provado igual pelas
  assinaturas. Fechar essa conta exige mexer no que a IA vê ou em quanto ela planeja, o que muda o
  resultado da partida e obriga rebaseline dos dois cadeados de assinatura. **Decisão do dono em
  13/12/2026: a alpha fecha com essa meta em aberto e ela é o primeiro item do beta**, com o perfil
  por fase e o veredito na nota `92-a-memoria-do-turno.md`.

## 6. A regra do portão 2, que muda com esta decisão

O portão 2 trava vinte assinaturas de estado em 200 turnos, e ele existe para pegar mudança de
comportamento sem querer, não para congelar o jogo para sempre. **Cada sistema novo muda o estado,
de propósito.** Então cada fatia desta lista move as assinaturas, e o procedimento fica sendo:
medir, comparar com a tabela antiga, justificar a diferença na nota da fatia e regravar a tabela no
mesmo commit. A metade de tempo do portão 2 continua valendo sem afrouxar: p95 do turno abaixo de
100 ms, que é o que a rodada de hoje fechou. Ressalva medida na fatia 14: em 13/12/2026 a máquina
estava com o antivírus ocupando mais de um núcleo e o p95 medido foi de 155 a 210 ms com as 20
assinaturas idênticas, então a meta de tempo precisa de uma medição de máquina parada antes de ser
declarada fechada; os números estão na nota `91-e-a-casca.md`.

O que não se afrouxa em fatia nenhuma: as 20 assinaturas antigas continuam iguais até a fatia que
mexe nelas, e nenhuma prova existente pode ficar vermelha por efeito colateral sem explicação.

## 7. O que o dono recebe no fim

1. As quatorze fatias fechadas, cada uma com suíte nova ou ampliada e nota em `docs/estudio`.
2. Os oito portões verdes no último commit, com o número de provas somado.
3. Executável exportado em `build/CivProto.exe`, com o `docs/como-jogar.md` atualizado.
4. Um roteiro de teste de uma página: o que apertar em ordem, o que deve acontecer, e o que olhar
   com atenção, para ele jogar e apontar o que está torto. É aí que a alpha fecha e o beta começa.
