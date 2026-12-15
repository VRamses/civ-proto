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

## Fatia 14, a música inteira

### O que a nota 83 pedia, e o que já estava no repositório

A linha 14 pedia quatro coisas: tema por povo, passagem suave entre climas, trilha no menu e no
carregamento, e tensão com mais de dois estados. Nenhuma das quatro existia, mas a máquina de trás
existia e funcionava: `scripts/musica.gd` gera a música inteira em código, a 22.050 Hz, quatro
vozes, um compasso de 11.025 amostras (meio segundo), no barramento `musica` em -12 dB fixos. O que
faltava era o que a música *diz*:

- **povo**: não havia. A era escolhia o modo e a fundamental ao mesmo tempo, então os povos soavam
  todos iguais e a era soava como se fosse povo;
- **tensão**: era um número com um corte só, acima de 0,7 o baixo descia uma oitava, ou seja dois
  estados, e a troca acontecia na borda do compasso, sem passagem;
- **menu e carregamento**: não havia cena nenhuma, a trilha era uma só do começo ao fim;
- e o `main.gd` perguntava a guerra do jeito errado, o que está contado abaixo.

### O que ficou

**Povo no lugar de era.** `MODOS` guarda o modo de cada um dos oito povos e `BASES` a fundamental:
egito em 103,83 Hz no modo de sete graus, roma em 110, maias em 116,54, estados unidos em 98,
portugal em 123,47, índia em 130,81, inglaterra em 138,59, brasil em 146,83, cada um com um recorte
de graus diferente. Roma fica em 110 Hz de propósito: as provas de baixo que já existiam medem
energia em 55 e 110 Hz, e mudar a fundamental de roma obrigaria a reescrever prova que estava
certas. A era passou a mexer só na **densidade** da frase, em `MELODIA_DA_EPOCA` de uma, duas, três
e quatro notas por compasso: a mesma melodia fica mais movida, o tema não troca. É essa separação que faz
"tema por povo" ser verdade sem quebrar a prova antiga de que as quatro eras diferem.

> Desde 13/12/2026 (ressalva 5 de `docs/estudio/94-ressalvas-do-dono.md`) a trilha foi refeita mais
> calma: 60 BPM, compasso de 4 s, ataque e cauda longos e sem percussão de ruído. A tabela de
> densidade virou `MELODIA_DA_EPOCA`, com as notas longas no lugar dos arpejos, e o corpo do chão
> cresce um quarto por era por `CRESCIMENTO_DO_CORPO`.

**Quatro climas em escada.** `CLIMAS` tem calma, atento, guerra e cerco, e cada degrau mexe em seis
coisas ao mesmo tempo: `golpes` (1, 2, 3, 4 tempos com percussão), `amp_percussao` (0,05 a 0,20),
`probabilidade` de percussão solta (0,15 a 0,75), `baixo_oitava` (só guerra e cerco, 110 vira 55
Hz), `segunda` (peso do harmônico do baixo, 0,20 a 0,45) e `dissonante` (0, 0, 0,06 e 0,09 de uma
segunda menor, que é o que o ouvido lê como perigo). `clima_da_tensao` transforma o número de 0 a 1
nessa escada, com cortes em 0,40, 0,70 e 0,90.

**Passagem de dois compassos.** Trocar de clima não corta: `definir_clima` abre uma transição, e os
dois compassos seguintes saem de `misturar(velho, novo, peso)` amostra por amostra, com peso de um
terço e depois de dois terços, e o terceiro compasso já é o clima novo inteiro. As duas versões são
geradas com a mesma semente, então a mistura é de duas músicas coerentes e não de dois sorteios.

**Três cenas.** `CENA_MENU`, `CENA_PARTIDA` e `CENA_CARREGAMENTO`. Menu e carregamento são a mesma
música em versão menor: metade das notas e sem percussão, e o carregamento abre mão também da
segunda voz do baixo, o que deixa o baixo sozinho atrás da cortina.

### O que o `main.gd` precisou aprender

- `_clima_da_trilha()` virou a escada inteira: cidade ferida ou inimigo a três casas de distância
  acende o perigo, e a guerra declarada sobe um degrau. `_cidade_ferida()` compara a vida de cada
  cidade do jogador com `CombateScript.vida_de_cidade(populacao)`; `_inimigo_perto()` mede com
  `VisaoScript.distancia` e conta qualquer unidade que não seja do jogador, bárbaro incluído.
- **Um defeito antigo, achado ao ligar o clima:** a pergunta de guerra era
  `jogo.em_guerra_com(DONO_HUMANO)`, e `relacao_com(0)` devolve dicionário vazio, porque o jogador
  não tem relação consigo mesmo. Resultado: a trilha nunca soube de guerra nenhuma, a tensão ficava
  em 0,2 para sempre e o clima de guerra era código morto, com a suíte verde por cima. Hoje
  `_em_guerra_agora()` pergunta pelo rival principal e varre `jogo.relacoes`, então alcança os
  outros povos também. A suíte antiga não podia ver isso: ela testa a música, não a fiação.
- **O título não tinha som nenhum.** `_setup_musica()` só era chamada de `_montar_partida`, e no
  título `_aplicar_musica()` saía cedo porque o nó era nulo. Agora a tela de título monta a trilha,
  e o nó é **reaproveitado** entre título e partida: recriar o tocador cortaria o som justo na
  troca de tela.
- **Povo e semente velhos depois da config.** `_montar_partida` cria o `jogo` antes de a
  configuração escolhida ser aplicada em `_reiniciar_partida`, então a trilha lia o povo sorteado.
  `_sincronizar_trilha_com_o_jogo()` acerta semente, povo e era no fim de `_reiniciar_partida` e de
  `_carregar_partida`, o que cobre partida nova, o R do teclado e o save carregado.
- **Erro de nulo no ponteiro do título.** `_update_hover()` rodava no título, onde há relevo e
  nenhuma partida, e escrevia erro de atribuição em `hover_marker` a cada quadro. A prova de janela
  pegou o erro; a saída agora é explícita para `jogo` nulo.

### As provas

`tools/teste_musica.gd` fechou em **68 provas, 0 falhas** (eram 40). As 28 novas cobrem: os oito
povos com modo e fundamental e compasso válido, povo desconhecido caindo no padrão, dois povos
soando diferente; os quatro degraus de `clima_da_tensao` e a garantia de que cada degrau muda o
compasso; o baixo em 55 Hz na guerra e em 110 Hz na calma, medido por energia em cada frequência;
os picos dos quatro climas abaixo do teto de 0,80; a passagem com peso 0, um terço, dois terços e um
inteiro, compasso por compasso, e o fecho da transição; as três cenas diferentes entre si. Custo
medido em 13/12/2026, com a trilha mais lenta: **7,81 ms por compasso** de meio segundo, contra o
teto de 10 ms por segundo de áudio. Impressão de determinismo: `10961328` para época 0, compasso 9,
semente 42.

`tools/prova_musica_jogo.gd` é a prova de janela, **37 provas, 0 falhas**, no motor de verdade
(`--windowed --titulo`), porque o driver de áudio do `--headless` é de mentira. Ela abre a cena no
título e confere que a trilha existe e toca antes de haver partida; escolhe o caminho do Começar
(`_fechar_tela_de_titulo`, `_montar_partida`, `_carregar_o_mundo`) e confere que a cena de
carregamento aparece enquanto a cortina cobre a tela, já opaca no primeiro quadro (prova acrescentada
em 15/12/2026, ver [nota 106](106-dois-defeitos-da-1-3-0.md)); que no mapa o nó da música é o mesmo do
título, com o mesmo tocador tocando; que o povo usado é o do dono 0, que na corrida deu
`estados_unidos`; que o contador de compasso sobe de 2 para 4 e o playback continua vivo; e a
escada de clima inteira, com a cidade do jogador ferida e curada, um inimigo trazido para a porta e
devolvido para longe, e a guerra ligada e desligada. A cidade da prova é fundada pelo comando
`fundar` do próprio jogo, porque o jogador começa com colono e não com cidade.

### O que esta fatia não faz

- Não há volume separado para a música: continua valendo o volume geral, com o barramento em -12 dB
  fixos. É a mesma dívida que a fatia 13 registrou.
- A passagem suave existe entre climas e entre cenas, não entre povos: trocar de povo corta no
  compasso. Na prática o povo só troca com partida nova, que já troca a cena.
- O ritmo é o mesmo para todos os povos: o que muda por povo é modo e fundamental, e o que muda por
  clima é percussão e harmonia.
- A música é gerada em mono e duplicada para os dois lados, sem reverberação nem filtro além dos
  envelopes de ataque e queda.

### O tempo do turno nesta rodada

O portão 2 fechou com 20 de 20 assinaturas idênticas à trava, então nada de comportamento mudou, e
esta fatia não toca em `scripts/sim`. O tempo medido, porém, subiu, e o número fica registrado porque
contraria a meta: **p95 de 209,98 ms** na rodada dos oito portões, **203,56 ms** numa medição
isolada em seguida e **155,33 ms** numa terceira, com a máquina mais livre, todas com as mesmas 20
assinaturas. A causa é carga da máquina, não código: durante a primeira medição o antivírus
(`MsMpEng`) consumia mais de um núcleo, medido em 9,22 s de CPU em 6 s de relógio, e a terceira
medição caiu junto com a carga. A referência anterior era p95 de 135,59 ms, e as duas únicas
medições abaixo de 100 ms, 71,58 e 81,78 ms, são de rodadas mais antigas. Conclusão honesta: a meta
de p95 abaixo de 100 ms **não se confirma nesta máquina hoje**, e a medição que vale é a de máquina
parada, não a de máquina em varredura.
