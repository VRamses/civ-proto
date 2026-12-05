# Decisão 002: som gerado em código, sem arquivo de áudio de terceiro

Data: 05/12/2026
Decisor: Ramses
Registrado por: produção

## Decisão

| Item | Decisão |
|---|---|
| Origem do som | `scripts/som.gd` gera as ondas em tempo de execução, em PCM 16 bits mono a 22.050 Hz |
| Arquivo de áudio | Nenhum. A suite varre `res://` e falha se aparecer `.wav`, `.ogg`, `.mp3` ou `.flac` |
| Licença de terceiro | Não se aplica: não entra obra de fora na cadeia |
| Eventos da primeira versão | `clique`, `mover`, `ordem_recusada`, `turno`, `fundar`, `producao`, `pesquisa`, `combate`, `aviso` |
| Vozes simultâneas | Quatro. O quinto pedido no mesmo instante reaproveita a voz mais antiga |
| Interruptor | Cartão de opções do menu da partida, item "Alternar som", com o estado escrito ao lado |
| Mudo | `AudioServer` no barramento `Master`, então o silêncio vale para tudo o que o jogo toca |

## Motivo

O quadro de escopos (`docs/estudio/48-quadro-de-escopos.md:21`) já tinha fechado a linha do som como "áudio gerado em código, sem arquivo de terceiro", e a tela de título prometia um botão de som que não existia. Faltava a primeira versão.

A rota de arquivo (banco CC0 de efeitos) traria três custos que não se pagam num protótipo: escolher timbre de um pacote que não é o nosso, arrastar licença junto com cada arquivo, e carregar centenas de quilos de `.ogg` no repositório. A rota de síntese resolve os três de uma vez: o som é descrito por número, versiona como texto, e a autoria é nossa.

## Como o som é feito

Cada receita é uma curva de frequência e uma duração. O gerador monta a onda somando uma fundamental e uma oitava a 0,32 de amplitude, aplica um envelope de ataque de 4 ms e saída de 8 ms para não estalar e devolve um `AudioStreamWAV` em memória. Não há normalização: o pico do evento é o `ganho` da receita vezes a soma da fundamental com a oitava, e é por isso que a tabela de receitas é a única coisa que decide o volume de cada som. O nó mantém as quatro vozes prontas e o cache das nove receitas, montado em `preaquecer()` durante a subida da cena: gerar 200 ms de PCM no meio de uma ordem de turno apareceria como engasgo na animação.

O `clique` sai a -7 dB quando vem de botão de interface, porque ele se repete muito; os sons de jogo saem no volume da receita.

## Revisão de timbre, 05/12/2026

O autor ouviu a primeira versão e resumiu: "os efeitos sonoros são bem irritantes". O relato está certo e o motivo é medível na tabela: o clique era **880 Hz por 55 ms a 0,30 de ganho**, e nessa faixa o ouvido cansa em três repetições, porque é a mesma região do bipe de forno de micro-ondas. O `aviso` era um pio duplo em 1174 Hz, que soa como alarme de incêndio, e o `mover` era uma glissanda de 494 para 587 Hz em 130 ms: subir de tom é gesto de recompensa, e andar uma casa não é recompensa.

A revisão fez três coisas em todas as nove receitas, e nenhuma delas muda a decisão de gerar em código:

1. **Desceu a fundamental para a faixa da fala.** Clique 880 -> 494 Hz; aviso 1174 -> 587 Hz; turno 392/523 -> 349/466 Hz. Nenhum evento passa de 880 Hz, contra três que passavam.
2. **Encurtou para o som não encostar no próximo.** Clique 55 -> 40 ms; mover 130 -> 80 ms. O piso é 40 ms porque `tools/teste_som.gd` exige duração entre 40 e 450 ms: abaixo disso o evento deixa de ser percebido como som e vira estalo.
3. **Cortou o pico e trocou bipe por toque.** Onde era fundamental com oitava entrou `rasca` (fração de ruído somada à onda): 0,55 no clique, 0,28 no mover. Ruído curto o ouvido lê como toque de madeira ou papel; senoide curta ele lê como apito.

Pico medido por `SOM.pico()` antes e depois, na mesma receita de geração:

| Evento | Antes | Depois | Queda |
|---|---|---|---|
| clique | 0,277 | 0,126 | -6,8 dB |
| mover | 0,314 | 0,145 | -6,7 dB |
| aviso | 0,185 | 0,118 | -3,9 dB |
| turno | 0,278 | 0,178 | -3,9 dB |
| combate | 0,345 | 0,240 | -3,2 dB |

O clique de interface continua saindo a -7 dB por cima disso, então o que o jogador ouve num botão é 0,126 x 0,446 = **0,056 de pico**, contra 0,124 antes: 2,2 vezes mais baixo. A prova disso é `tools/teste_som.gd`, que mede pico, envelope e duração de todos os nove eventos e continua exigindo pico de 0,10 para cima, para a correção não virar silêncio.

## Consequências

1. `CREDITOS.md` não ganha linha de áudio, e não ganha porque não há obra de terceiro: isso precisa continuar verdadeiro, e a suite do som é o cadeado.
2. O timbre é sintético de propósito. Se um dia entrar gravação ou instrumento, a decisão muda de número, não de lugar.
3. Música de fundo não está nesta decisão: a primeira versão cobre efeito, não trilha.
4. O interruptor mora no cartão de opções do menu da partida e escreve o estado ("Agora: som ligado"), porque alternar sem dizer em que pé o jogo está deixa o jogador no escuro.
5. A prova não é o arquivo: `tools/teste_som.gd` mede o contrato, o PCM e a ausência de arquivo de áudio, e o `--autotest` mede o caminho de verdade dentro da cena, do clique do jogador até o barramento mudo.
