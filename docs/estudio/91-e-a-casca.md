# Família E, a casca

A família E é a última da nota 83 e é independente das outras quatro. São duas fatias: as opções de
tela (fatia 13) e a música inteira (fatia 14). Esta nota guarda as duas, começando pela 13.

## Fatia 13, as opções de tela

### O que a nota 83 pedia, e o que já estava no repositório

A linha 13 da nota 83 dizia que só existia alternância entre janela e tela cheia. Não era verdade
no dia em que a fatia começou: a tela completa nasceu em 05/12/2026, no commit `557c9dd`, com os
três grupos em `scripts/ui/config.gd` e `scripts/ui/configuracoes.gd`, dez ajustes, gravação em
`user://config.cfg` e as funções de aplicar no `main.gd`. A nota ficou velha, e a fatia virou prova
e registro, sem código novo de funcionalidade.

Os dez ajustes, hoje: volume geral de 0 a 100 em passos de 10; silêncio; som da interface; som do
jogo; modo da janela entre janela, tela cheia e sem borda; resolução em quatro tamanhos; sincronia
vertical; sombras; antisserrilhado entre desligado, 2x e 4x; escala da interface em 100%, 125% e
150%. A tela abre pelo menu da partida, em Configurações, e fecha com Voltar ou com Esc.

### A prova que faltava

A bateria de portões já tinha as provas de modelo e de tela em `tools/teste_config.gd`, 112 provas:
lista de ajustes, valor válido e inválido, passo, texto, gravação e leitura. O que ninguém media era
o outro lado do caminho, o ajuste chegando ao motor de verdade. Isso é o que
`tools/prova_config_na_cena.gd` faz, com 24 provas em janela:

- a cena monta o config e a tela tem os três grupos, com resolução, escala, volume e modo presentes;
- em modo janela, pedir 1280x720 deixa a janela em 1280x720, e pedir 1600x900 deixa em 1600x900;
- em tela cheia a janela fica do tamanho do sistema (aqui 3440x1440), que é a regra escrita em
  `_aplicar_tela`: resolução só vale em janela, porque em tela cheia pedir um tamanho deixaria
  barras pretas;
- escala 125 deixa o `content_scale_factor` em 1,25 e escala 150 deixa em 1,50;
- volume 30 vira -10,46 dB no barramento Master, o valor exato de `linear_to_db(0.3)`, e volume 0
  cala o Master;
- silêncio ligado desliga o som e a trilha, e desligar devolve os dois;
- o arquivo é gravado, e um `Config` novo lê resolução, escala e volume escolhidos;
- restaurar padrões volta a escala para 100 e grava o padrão.

A prova guarda o `user://config.cfg` do dono antes de começar e devolve byte por byte no fim, então
rodar a prova não deixa a resolução dele trocada. Conferido depois da corrida: o arquivo voltou com
`tela_modo="cheia"`, `tela_resolucao="2560x1440"`, `graficos_msaa="4x"` e `graficos_escala="100"`.

A leitura foi feita em dois passos, e é por isso que a prova chama os dois: a tela guarda o valor no
config e só depois avisa o `main` com `_ao_mudar_configuracao`. Chamar só o aviso aplica o valor
antigo, que foi o primeiro jeito errado de escrever a prova e deu dez falhas de uma vez. Esse é o
motivo de a prova existir em vez de confiar na leitura do código.

### A imagem

`capturas/opcoes-de-tela.png`, gerada com `tools\capturar.ps1 -Nome opcoes-de-tela.png -Flags
"--config"`, mostra a tela aberta no jogo: grupos Som, Tela e Gráficos, o volume em 80%, a tela
cheia em 2560 × 1440, a escala em 100%, e o rodapé dizendo "3 ajustes fora do padrão", que é a
contagem real dos ajustes do dono fora do padrão.

### O que esta fatia não faz

- Não existe volume separado para a música: o controle é o volume geral. A trilha tem o próprio
  barramento, em -12 dB fixos, e mexer nisso é assunto da fatia 14.
- Resolução não vale em tela cheia, e isso é decisão escrita, não sobra.
- Não há atalho de teclado para tela cheia. O caminho é o menu.
