# Wireframes de baixa fidelidade

Sprint 0, tarefa E0.2. Seis telas em 76 colunas, desenho em ASCII puro dentro da caixa e texto em português fora dela. Não é arte final: serve para fechar hierarquia, posição e a pergunta que cada tela responde antes de existir pixel no motor.

Regras que valem para todas: o mapa fica no fundo quando a tela for modal, fechar no canto superior direito, ação principal no canto inferior direito, e nenhuma tela com mais de duas colunas de leitura.

## T01 Mapa e HUD

```text
+--------------------------------------------------------------------------+
|                                                                          |
|  Turno 12    Ouro +8    Ciencia +6    Cultura +3    Felicidade 4         |
|  Brasil                                    [ mapa 34 x 24 ]              |
|                                                                          |
|        [ relevo, costa, floresta e fronteira desenhados aqui ]           |
|        [ camera fixa em 52 graus, zoom no cursor, sem giro  ]            |
|                                                                          |
| +-- Selecionado ---------------+                                         |
| | Guerreiro           Forca 8  |                  Avisos: 2              |
| | Movimento 2/2                |        [ Proximo turno (N) ]            |
| | [Mover] [Fortificar] [Curar] |                                         |
| +------------------------------+                                         |
+--------------------------------------------------------------------------+
```

Primeiro olhar: o mapa ocupa o centro e a barra de recursos fica fina o bastante para não competir com ele.

- Decisão: Recursos no topo porque são consulta, não ação; o que se aperta fica embaixo.
- Decisão: Próximo turno no canto inferior direito, longe do painel de unidade, para não ser clicado por engano.
- Decisão: O painel do selecionado mostra só três números e três ações; profundidade fica na ficha que abre ao clicar.

## T04 Cidade: produção

```text
+--------------------------------------------------------------------------+
|                                                                          |
|  Cidade de Roma                                        [ Fechar ]        |
|                                                                          |
|  [ Producao ]   Cidadaos   Rendimento                                    |
|  ----------------------------------------------------------------        |
|  Fila                                                                    |
|   1. Celeiro .......................... 40 prod      2 turnos            |
|   2. Trabalhador ...................... 60 prod      4 turnos            |
|                                                                          |
|  Disponiveis                                                             |
|    Biblioteca ......................... 45 prod      3 turnos            |
|    Monumento .......................... 20 prod      2 turnos            |
|    Muralha ............................ 60 prod      4 turnos            |
|                                                                          |
|  Producao 6/turno   Comida +3   Ouro +2   Ciencia +1                     |
+--------------------------------------------------------------------------+
```

Primeiro olhar: a fila atual em cima e o catálogo embaixo, com os turnos restantes alinhados à direita para comparar de relance.

- Decisão: Custo e turnos em colunas fixas; sem isso o olho compara números de tamanhos diferentes.
- Decisão: Três abas em vez de rolagem única: produção é decisão, cidadãos e rendimento são inspeção.
- Decisão: Fechar no canto superior direito, mesma posição em toda tela modal do jogo.

## T06 Árvore de tecnologia

```text
+--------------------------------------------------------------------------+
|                                                                          |
|  Arvore de tecnologia                                [ Voltar ]          |
|                                                                          |
|  ANTIGA        CLASSICA      MEDIEVAL      RENASC.      INDUSTRIAL       |
|  [Agricultura] [Arco]        [Engenharia]  [Imprensa]   [Vapor]          |
|       |            |              |            |            |            |
|  [Ceramica]--[Escrita]--[Filosofia]--[Humanismo]--[Medicina]             |
|       |            |              |            |            |            |
|  [Alvenaria]  [Matematica]  [Mecanica]  [Sistema Bancário]  [Ferrovia]        |
|                                                                          |
|  Detalhes: Escrita                                                       |
|  Custo 45   Era antiga   Requer Ceramica                                 |
|  Desbloqueia  Biblioteca                                                 |
+--------------------------------------------------------------------------+
```

Primeiro olhar: cinco colunas de era, uma linha de nós por era, e o detalhe do nó selecionado na base.

- Decisão: O nó mostra só nome e custo; requisito vira linha entre nós, não texto solto.
- Decisão: A prévia do desbloqueio fica sempre visível, porque a pergunta real é o que eu ganho ao pesquisar.
- Decisão: Sem zoom nem arrasto na árvore na versão 1; 30 nós cabem em uma tela só.

## T07 Diplomacia

```text
+--------------------------------------------------------------------------+
|                                                                          |
|  Encontro com Cesar                                                      |
|                                                                          |
|  [Rosto]   "A sua expansao incomoda o meu povo."                         |
|                                                                          |
|  Lembrancas   Voce fundou cidade a 3 hexagonos da fronteira.             |
|  Promessas    Nao atacar Ur por 15 turnos (faltam 9).                    |
|  Quer agora   Ouro: 40 pela paz.                                         |
|                                                                          |
|  [Presentear -10]   [Propor paz +5]   [Declarar guerra -50]              |
+--------------------------------------------------------------------------+
```

Primeiro olhar: o rosto e a frase primeiro, porque a decisão aqui é sobre confiança e não sobre número.

- Decisão: Memória, promessa e desejo em três blocos fixos, sempre na mesma ordem, para comparar líderes.
- Decisão: Cada botão mostra a variação de opinião ao lado, antes do clique e não depois.
- Decisão: A frase do líder repete o motivo, então o jogador não precisa abrir histórico para entender.

## T08 Notificações

```text
+--------------------------------------------------------------------------+
|                                                                          |
|  Avisos (3 de 7)                                                         |
|                                                                          |
|  [ALTA]   Capital atacada por barbaros.     [ Ver no mapa ]              |
|  [MEDIA]  Tecnologia concluida: Escrita.    [ Ver no mapa ]              |
|  [BAIXA]  Roma cresceu para 5.              [ Ver no mapa ]              |
|                                                                          |
|  Historico do turno: 7 eventos                                           |
+--------------------------------------------------------------------------+
```

Primeiro olhar: no máximo três cartões, com a prioridade à esquerda e a ação à direita.

- Decisão: Cartão tem uma frase e um destino; o detalhe fica no mapa, não na notificação.
- Decisão: Prioridade alta sobe para o topo e interrompe o turno; média e baixa esperam a fila.
- Decisão: O contador 3 de 7 avisa que existe fila, sem empilhar cartão na tela.

## T15 Menu principal

```text
+--------------------------------------------------------------------------+
|                                                                          |
|                      C I V   P R O T O                                   |
|                      (nome provisorio)                                   |
|                                                                          |
|                          1  Novo jogo                                    |
|                          2  Continuar                                    |
|                          3  Opcoes                                       |
|                          4  Sair                                         |
|                                                                          |
|                                                versao 0.1.0              |
+--------------------------------------------------------------------------+
```

Primeiro olhar: quatro opções empilhadas no centro e nada mais, com a versão discreta no rodapé.

- Decisão: Continuar só aparece quando existe save; sem save, o menu tem três itens.
- Decisão: Sem carrossel, sem notícia, sem login. O primeiro clique leva ao jogo.
- Decisão: A versão no rodapé é requisito de suporte, e o nome provisório fica visível até a decisão do nome.

## Cobertura

| Tela | Ficha em 03-ux.md | Sprint |
|---|---|---|
| T01 Mapa e HUD | T01 | 1 |
| T04 Cidade: produção | T04 | 2 |
| T06 Árvore de tecnologia | T06 | 3 |
| T07 Diplomacia | T07 | 4 |
| T08 Notificações | T08 | 1 |
| T15 Menu principal | T15 | 1 |

## O que ficou de fora de propósito

- T02 seleção de civilização e T03 iniciar partida, que dependem do nome do jogo e dos oito líderes.
- T09 a T14, de comércio, religião, espionagem e fim de jogo, porque dependem de sistemas que ainda não têm contrato fechado.
- T16 opções, que só existe quando houver opção de verdade para colocar dentro.

