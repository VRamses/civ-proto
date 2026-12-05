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

Cada receita é uma curva de frequência e uma duração. O gerador monta a onda somando uma fundamental e dois harmônicos com decaimento exponencial, aplica um envelope de ataque de 4 ms e saída de 8 ms para não estalar, normaliza o pico e devolve um `AudioStreamWAV` em memória. O nó mantém as quatro vozes prontas e o cache das nove receitas, montado em `preaquecer()` durante a subida da cena: gerar 200 ms de PCM no meio de uma ordem de turno apareceria como engasgo na animação.

O `clique` sai a -7 dB quando vem de botão de interface, porque ele se repete muito; os sons de jogo saem no volume da receita.

## Consequências

1. `CREDITOS.md` não ganha linha de áudio, e não ganha porque não há obra de terceiro: isso precisa continuar verdadeiro, e a suite do som é o cadeado.
2. O timbre é sintético de propósito. Se um dia entrar gravação ou instrumento, a decisão muda de número, não de lugar.
3. Música de fundo não está nesta decisão: a primeira versão cobre efeito, não trilha.
4. O interruptor mora no cartão de opções do menu da partida e escreve o estado ("Agora: som ligado"), porque alternar sem dizer em que pé o jogo está deixa o jogador no escuro.
5. A prova não é o arquivo: `tools/teste_som.gd` mede o contrato, o PCM e a ausência de arquivo de áudio, e o `--autotest` mede o caminho de verdade dentro da cena, do clique do jogador até o barramento mudo.
