# 82 - O turno não trava mais a janela: seis quadros em vez de um

Data: 12/12/2026. Frente: o quadro do turno ainda passava do limite de 100 ms.

## O que a nota 80 deixou pendente

O corte da placa da cidade derrubou o turno de 116,83 para 83,17 ms de p50 e o quadro de 134,21 para
93,04 ms, mas o p95 do quadro ficou em 134,43 ms, acima do limite de 100 ms que o próprio
`tools/medir_trava.gd` cobra. A nota 80 escreveu por que não dava para fechar ali: para derrubar mais,
o turno tinha de deixar de rodar inteiro dentro de um quadro, repartindo a vez da IA entre quadros,
mexendo no `busy` e no autoteste que prova o turno de forma síncrona. Esta nota é essa frente.

## O desenho: três partes na simulação, e nenhuma regra nova

`jogo.avancar_turno()` era uma função só, de 139 linhas: abria o turno, jogava os cinco rivais e
fechava. Foi partida em três pelo mesmo corte natural que ela já tinha por dentro:

- `abrir_turno()` devolve `{"avisos": ..., "ataques": ...}` e não joga ninguém;
- `jogar_rival_de(dono)` joga **um** dono da IA, e é o antigo laço de dentro virando porta;
- `fechar_turno(avisos, ataques)` faz o fim do turno com o que a abertura e os rivais acumularam.

`avancar_turno()` continua existindo e continua fazendo, na mesma ordem, `abrir_turno()`, o laço dos
cinco `jogar_rival_de` e `fechar_turno(...)` com o que a abertura devolveu. Isso não é detalhe de
estilo: é o que faz o caminho de um passo só continuar idêntico. A prova disso é o portão 2, que
compara as vinte assinaturas de estado de 200 turnos com o `baseline` `9231cbc` e continuou verde com
as vinte iguais e zero divergentes.

A mudança de onde o quadro termina é toda da cena, não da simulação:

- `_virar_turno_do_jogador()` é a porta do jogador (a tecla N e o botão de Próximo turno). Com
  `fatiar_turno` ligado ela chama `jogo.abrir_turno()`, e para cada rival espera um quadro
  (`await get_tree().process_frame`) antes de chamar `jogo.jogar_rival_de(dono)`; no fim chama
  `fechar_turno` e roda `_depois_do_turno`, que é a cauda de sempre (som, avisos, sincronizar peças,
  verificar fim, pesquisa, música, autosave).
- `_next_turn()` voltou a ser estritamente de um passo. Ele é o caminho do autoteste, das suítes, do
  portão 2, do medidor e das capturas, e mexer nele teria reescrito a garantia de cinco provas de
  autosave que leem o arquivo no mesmo passo do turno.
- `busy` fica ligado do começo ao fim da fatia, então um segundo Próximo turno no meio é recusado com
  aviso em vez de rodar dois turnos ao mesmo tempo.

`scripts/sim/` continua síncrono e determinista. Só a camada de cena espera quadro, que é a regra que
o projeto já tinha.

## A prova de que fatiar não muda a regra

Suíte nova `tools/teste_turno_fatiado.gd`, na bateria do portão 1, com 13 provas. Ela monta a partida
de seis donos pelo caminho da tela de partida nova, vira um turno **pela porta do jogador** e, em
paralelo, cria outra simulação do zero com a mesma semente, o mesmo mapa e os mesmos oponentes, e a
vira com `avancar_turno`, que é exatamente a chamada do turno de um passo só. As provas medem:

- a simulação de referência nasce igual à da cena **no turno 1** (sem isso a comparação do fim não
  valeria nada);
- a porta do jogador cede o quadro uma vez por rival e volta a ficar parada no fim;
- os seis donos passam pelo turno fatiado;
- o estado depois do turno fatiado é **idêntico** ao do turno de um passo só (mesma assinatura);
- o turno fatiado muda o estado, e não passa em branco.

Também achado e consertado no caminho: a ferramenta `tools/medir_trava.gd` pedia a flag de captura da
cena por nome (`sem_nevoa_na_captura`), e depois da mudança do leitor de argumentos essa flag é
variável local do `_ready`, não membro da cena. O pedido sumia calado, a cena ficava na tela de título
e o medidor saía com `trava: a cena nao abriu partida nenhuma`. Agora ele monta a partida pelo mesmo
caminho da transição do título.

A bateria do `--autotest` roda com a fatia **desligada**, e isso é escolha declarada, não esquecimento:
ela aperta a tecla N e lê o turno na linha seguinte, então a fatia faria a leitura cair no meio do
turno. Com a fatia ligada, a primeira rodada dos portões ficou vermelha com nove falhas na bateria,
sendo seis do turno (tecla N, segundo clique do botão, turno sem unidade com movimento, e os dois
avisos de animação) e três de encaixe de texto que caíram por consequência do estado deixado para
trás. Ficou assim: a bateria prova regra pelo caminho síncrono, a suíte nova prova o caminho fatiado,
e o medidor mede os dois.

## A medida pareada

Mesma máquina, mesma janela de 3440x1440, mesma semente `20261211`, mapa 44x30 com seis povos, turnos
49 ao 60 (doze turnos), doze quadros ociosos de p50 entre 7 e 9 ms antes de cada série:

| medida | um passo só | fatiado | variação |
|---|---|---|---|
| quadro p50 | 97,28 ms | 36,71 ms | -62,3 % |
| quadro p95 | 113,48 ms | 45,26 ms | -60,1 % |
| pior quadro | 121,31 ms | 62,38 ms | -48,6 % |
| quadros acima de 100 ms | 6 de 12 | 0 de 12 | |
| quadros acima de 50 ms | 12 de 12 | 1 de 12 | |
| bloco p50 | 84,68 ms | 115,38 ms | +36,3 % |
| bloco p95 | 107,45 ms | 137,62 ms | +28,1 % |

Leitura: o turno inteiro fica mais longo (31 ms de p50) porque agora ele espera o desenho entre um
dono e outro, e o bloco mede esse relógio de parede. O que o dono vê é o contrário: o pior quadro caiu
de 121,31 para 62,38 ms e nenhum turno passou de 100 ms, então a janela não congela mais. O medidor
imprime `RESULTADO: ok` no modo fatiado e continua imprimindo
`p95 do quadro 113.48 ms passou de 100 ms` no modo de um passo só, que é o esperado: o limite não foi
afrouxado para a frente fechar.

Uma série mais curta (turnos 41 ao 48, oito turnos) deu o mesmo desenho: quadro p50 85,87 contra
37,73, p95 103,08 contra 45,84, pior 113,75 contra 51,70 ms.

Efeito colateral aceito e escrito: durante a fatia a tela pode mostrar o tabuleiro meio atualizado por
um quadro, porque `_sincronizar_pecas` só roda no fim do turno. Em 3440x1440 o quadro desenhado custa
uns 10 a 20 ms, e é isso que aparece no bloco mais longo.

## O que sobra

O turno ainda custa 115 ms de relógio de parede, agora espalhados em seis quadros desenhados. Para
encurtar o total, os pedaços são os mesmos de antes: simulação (57,31 ms de p50) e autosave (15,97 ms),
nenhum com corte barato conhecido. Fatiar melhor (dois donos por quadro, por exemplo) não muda o que o
dono sente, porque o quadro já está abaixo do limite.

## Provas

- Oito portões verdes depois da mudança: portão 1 com quarenta suítes e 13.790 provas (as 13 da suíte
  nova incluídas), portão 2 com as vinte assinaturas de estado iguais ao `baseline` `9231cbc`, portão
  3 com as 748 provas de cena, os três portões de documento, o de silhueta e o validador de dados.
- Números de quadro e de bloco medidos nesta máquina, neste dia, com a janela aberta em 3440x1440.
- A medida do medidor não entra em portão: a ferramenta abre janela, mede, não prova regra.
