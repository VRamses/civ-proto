# 71 - Portao 2: o turno nao pode mexer no estado do jogo

Data: 11/12/2026, fim da tarde.

A bateria tinha sete portoes e nenhum deles olhava para o estado do jogo. O oitavo corte do turno
provou o buraco: ficou 24 % mais rapido e errado, a suite de equivalencia do turno passou verde, e
quem pegou foi uma comparacao que eu rodava a mao. Este e o portao que faltava, com o numero 2, que
estava vago na numeracao desde a T3.

## O que ele faz

`ferramentas/conferir_estado.py` roda o medidor de turno e compara as 20 assinaturas de estado com a
tabela `tools/assinaturas_estado.txt`:

- comando: `godot --headless --path . --script res://tools/medir_turno.gd --semente 20261211
  --tamanho 44x30 --turnos 200 --oponentes 5 --quit-after 900`;
- um ponto de controle a cada dez turnos, do 10 ao 200, cada um um resumo do estado inteiro;
- tabela travada em 11/12/2026 no commit `6ecf0b2`, depois do nono corte.

O veredito sai por duas coisas, como nos outros portoes: o codigo de saida do script e o marcador
`ESTADO: turnos 200, 20 ponto(s) de controle, 20 igual(is), 0 divergente(s)` no log inteiro, com
`DIVERGE turno` na lista de proibidos.

Decodificacao: o console do Godot redirecionado sai em UTF-16LE com NUL, e log escrito por outro
caminho sai em UTF-8. O script olha os primeiros bytes e decodifica do jeito certo, porque ler do
jeito errado finge truncamento.

## A prova de que ele tem dentes

Rodei o comparador contra os dois logs que eu ja tinha, sem rodar o jogo de novo:

| log | o que e | resultado |
|---|---|---|
| `build\par_g_opcoes.txt` | nono corte, estado correto | 20 iguais, 0 divergentes, codigo 0 |
| `build\par_c_catalogo.txt` | oitavo corte, estado errado | 2 iguais, **18 divergentes**, codigo 1 |

No log do oitavo corte a divergencia comeca no turno 30: `30` ja sai `e83dacb5afe37190` em vez de
`0573df7d53c01726`, e segue ate o 200, com `100=d1d99e147edff9b8` e `200=b8e2b9bb88c2d8ef`. Ou
seja, a suite de 540 assinaturas do turno nao pegou porque ela olha 60 turnos com outras sementes e
outros tamanhos: a divergencia estava fora do alcance dela. O portao novo olha exatamente a
configuracao em que o defeito apareceu.

## A armadilha que ele ja pegou na estreia

A primeira rodada do portao deu vermelho com 20 de 20 divergentes e p50 de 3,79 ms por turno. Nao
era o jogo: era o meu comando. Os parametros do medidor sao lidos das duas listas do Godot, mas os
que vem antes de `--` quem consome e o proprio motor, e `--oponentes` espera a lista de civilizacoes
(`roma,maias,...`), nao um numero. Eu passei `--oponentes 5`, o medidor leu `["5"]`, a partida nasceu
com **dois donos em vez de seis** e rodou em 4 ms por turno. O cabecalho da rodada entregou:
`semente 20261211 | mapa 44x30 | donos 2 | turnos pedidos 200`.

A correcao foi mandar os parametros depois de `--` e nao mandar `--oponentes`, deixando a lista
padrao. E o script passou a conferir o cabecalho antes de comparar qualquer assinatura, porque
comparar assinatura de outro jogo reprova pelo motivo errado e, pior, pode passar por acidente.

## Na bateria

Rodada completa de 11/12/2026: oito portoes, `[OK] 2 estado | codigo 0`, suites com 13.700 provas,
autoteste com 748, `RESULTADO: ok`. A suite de injecao do proprio `tools\portoes.ps1` foi de 28 para
31 casos e passou inteira: cada portao novo ganha os tres casos que todo portao tem (codigo 1, saida
vazia, falha na primeira linha) mais a rodada limpa, que agora exige oito `[OK]`.

## Custo e limite

Custa uma rodada de 200 turnos dentro da bateria, que e o mesmo comando que gera os numeros do
relatorio para o dono. Nao reprova por tempo: relogio desta maquina varia cerca de 17 % entre uma
hora e outra, entao o p95 sai no relatorio do portao e nao decide nada.

Limite honesto: a tabela so cobre um mapa, uma semente e seis povos. Uma mudanca que so apareca em
outro tamanho de mapa continua dependendo da suite de 540 assinaturas do turno, e um estado errado
que dependa de sorteio de outro turno nao esta coberto. A tabela e uma rede a mais, nao a unica.
