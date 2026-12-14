# 79 - A música nasce do código, e a era do jogador muda o clima

Data: 12/12/2026. Frente: o jogo não tinha música.

## O que o dono pediu

Música no jogo, e a pesquisa de referência antes de escrever a primeira linha, não depois. A ordem
foi essa: primeiro a ideia de como a música deveria se comportar, depois o som.

## De onde veio a ideia

Três referências, cada uma resolvendo um pedaço do problema:

1. **A música do Civilization VI por era e por civilização.** Lá cada povo entra com uma melodia
   folclórica de domínio público própria, tocada primeiro com pouca instrumentação e regravada
   mais cheia a cada era que o jogador alcança. O que interessa copiar não é a melodia: é a regra
   de que a trilha é a mesma peça que engorda com o tempo, em vez de uma lista de faixas que troca
   sem relação com o que o jogador fez.
2. **O `AudioStreamGenerator` do Godot**, documentado em
   [class_audiostreamgenerator](https://docs.godotengine.org/en/stable/classes/class_audiostreamgenerator.html):
   ele toca amostras que o jogo calcula, sem arquivo. É a peça que permite cumprir a decisão 002,
   que proíbe arquivo de áudio no projeto, sem ficar sem música. O consumo é pelo
   [AudioStreamGeneratorPlayback](https://docs.godotengine.org/en/stable/classes/class_audiostreamgeneratorplayback.html):
   o jogo pergunta quantos quadros cabem e empurra amostras.
3. **Composição por cadeia de Markov.** Em vez de sortear notas soltas, cada nota escolhe a
   seguinte por uma tabela de pesos, o que produz frases que voltam para a tônica em vez de
   passear sem destino. É o que dá para fazer em código determinístico: mesma semente, mesma
   música, sem precisar de uma biblioteca de melodias.

O que **não** foi feito, e está dito aqui para não virar promessa: nenhuma melodia folclórica de
verdade entrou no jogo. O projeto não tem um acervo de domínio público escolhido e revisado, e
inventar um à pressa seria pior que assumir a diferença. A trilha de hoje é modal, gerada, e vale
pelo clima, não pelo tema.

## O que existe agora

`scripts/musica.gd` (novo, 217 linhas, `class_name Musica`) é um nó que gera a trilha e a toca num
barramento próprio chamado `musica`, a -12 dB, para o volume dela não competir com o som de efeito.
Nada de thread, nada de arquivo: o nó empurra amostras no `AudioStreamGenerator` enquanto o
tocador pede.

- **Quatro climas, um por faixa de era.** O arquivo de tecnologias tem oito eras e a trilha tem
  quatro climas, então o clima muda mais ou menos no meio da era e não a cada pesquisa concluída.
  Cada clima tem o seu modo (dórico, maior, menor, e um modo de sete graus para o futuro) e a sua
  nota base, o que muda a cor da música sem trocar o motor.
- **Um compasso de meio segundo.** São 11.025 amostras a 22.050 Hz, com oito notas de melodia no
  compasso, um baixo com fundamental e segundo harmônico, e percussão curta marcando o pulso.
- **A tensão muda o clima da mesma peça.** Em guerra, o baixo desce uma oitava e a percussão fica
  mais presente; em paz, o baixo sobe, e a percussão rareia. É um número só, de 0 a 1, e é o mesmo
  desenho da referência 1: a peça não troca, ela aperta.
- **Determinismo.** O sorteio sai de uma semente montada com época, compasso, semente da partida e
  tensão, todos já limitados à faixa válida: pedir época 9 devolve exatamente a época 3, e pedir
  tensão 2,0 devolve exatamente a tensão 1,0. A mesma partida toca a mesma música em toda execução,
  e um mapa novo toca outra. O `main.gd` usa a semente do mapa.

## Onde ela entra no jogo

O `main.gd` monta o nó junto com o som, no fim da montagem da partida, e é ele que decide o clima:

- `_setup_musica()` cria o nó, entrega a semente do mapa e aplica o mudo. Partida nova no mesmo
  `main` desmonta o tocador antigo antes de montar outro: dois tocadores seriam duas trilhas juntas.
- `_atualizar_musica()` roda no fim de todo turno. A era só é recalculada quando o jogador fecha uma
  tecnologia; o resto é leitura de dicionário e um teste de guerra, custo desprezível dentro de um
  turno que já custa 83 ms.
- `_epoca_da_trilha()` monta uma vez, do arquivo, o mapa era -> tecnologias, e devolve o clima da era
  mais alta com pelo menos uma tecnologia concluída, já dividido por quatro.
- `_aplicar_musica()` respeita o Silêncio das Configurações e a bateria: `--autotest` roda sem trilha,
  senão o áudio entraria na conta do quadro que a bateria mede. Fim de partida também cala a trilha.
- `_desmontar_partida()` esquece o ponteiro, porque o nó era filho do `main` e foi junto com o resto.

## As provas

`tools/teste_musica.gd` (novo, registrado na lista do `rodar_testes.cmd`) dá 40 provas, e a suíte
está verde:

```
musica: impressao da época 0 compasso 9 semente 42: -615395649
musica: um compasso custa 5.61 ms (limite 10 ms por segundo de audio, dois compassos)
provas: 40 | falhas: 0
TESTE DA MUSICA OK
```

Os números acima são os da primeira versão da trilha. Em 13/12/2026 o dono pediu música mais calma e
a trilha foi refeita em 60 BPM, com notas longas, e a mesma suíte passou a imprimir:

```
musica: impressao da epoca 0 compasso 9 semente 42: 10961328
musica: um compasso custa 7.81 ms (limite 10 ms por segundo de audio, dois compassos)
provas: 82 | falhas: 0
TESTE DA MUSICA OK
```

O que as 40 provas cobrem: o contrato do script (taxa, tamanho do compasso, barramento, volume), o
PCM de cada clima (tamanho, pico abaixo do teto, nenhum valor inválido, nenhuma corrente contínua,
energia na fundamental), o contrato das bordas (época 9 é época 3, época -2 é época 0, tensão 2,0 é
tensão 1,0), o determinismo (mesmo pedido, mesmas amostras; compasso seguinte, semente diferente e
era diferente mudam a música), a tensão (0 e 1 soam diferente e as duas ficam abaixo do teto), o
baixo (a fundamental domina a região aguda, o segundo harmônico existe e a amplitude não é zero), o
custo, o nó de verdade (barramento criado, -12 dB, nasce calado, um filho, ligar e desligar sem erro)
e a ausência de arquivo de áudio no código.

A impressão de oito dígitos acima é a mesma em execução diferente, o que é a prova de determinismo
entre processos: a suíte imprime e a mesma linha se repete na execução seguinte.

### A trilha dentro do jogo, com janela e placa de som

A suíte prova a síntese, mas roda no `--headless`, onde o driver de áudio é o de mentira e ninguém
puxa amostra. Para provar que a música toca no jogo de verdade, `tools/prova_musica_jogo.gd` (novo)
monta a cena principal na janela, chama o mesmo `_montar_partida` que o título chama e confere o nó:

```
game: Godot_v4.7.2-stable_win64_console.exe --path . --windowed --script res://tools/prova_musica_jogo.gd
ok    a cena principal criou o no da musica
ok    o no se chama Musica
ok    a trilha esta ligada com a partida montada
ok    o tocador existe
ok    o tocador esta tocando
ok    o tocador esta no barramento musica
ok    o barramento musica existe no AudioServer
ok    o barramento musica esta em -12 dB
ok    o gerador entregou compasso durante a espera (1 -> 2)
ok    o tocador continua tocando depois da espera
ok    o tocador tem playback de gerador
provas: 11 | falhas: 0
MUSICA NO JOGO OK
```

O contador de compasso subindo de 1 para 2 em 45 quadros é o que separa "o nó existe" de "o gerador
está entregando som": o tocador só pede amostra quando a placa de som está puxando, e é o pedido
dele que faz o `_process` empurrar o compasso seguinte.

## O custo, e uma tentativa que piorou

Um compasso custa 5,61 ms no `--headless`. Ele é gerado uma vez a cada meio segundo, então na média
isso são 0,19 ms por quadro a 60 quadros por segundo; o pico de 5,61 ms cai num quadro só. Com o
jogo ocioso medido em 8,08 ms de mediana por quadro (ver
[80-o-turno-travava-na-placa-da-cidade](80-o-turno-travava-na-placa-da-cidade.md)), o pior quadro
com trilha fica em torno de 13,7 ms, ainda dentro dos 16,6 ms de um quadro a 60 Hz. Fica registrado
como risco medido: se a máquina do dono estiver mais apertada, a solução é gerar meio compasso por
vez, e não está feita.

A primeira versão gastava 5,91 ms e a tentativa de baixar isso trocando `sin()` por uma tabela de
seno de 4.096 pontos **piorou** para 14,97 ms: em GDScript, uma chamada nativa de `sin()` custa menos
que a soma de índices, interpolação e comparações que uma tabela escrita em GDScript exige. A tabela
foi desfeita. O que sobrou dela foi tirar a multiplicação de dentro do laço, com o ângulo somando a
cada amostra, e o custo caiu para 5,61 ms sem mudar uma amostra do resultado.

## O que ainda não existe

1. **Melodia com identidade.** A trilha é modal e gerada; não há tema folclórico por povo, como na
   referência 1. Fazer isso exige escolher um acervo de domínio público, um tema por povo, e uma
   regra de arranjo por era.
2. **Troca suave entre climas.** O clima novo entra no compasso seguinte, com corte seco. Uma
   passagem de alguns compassos misturando os dois evitaria o degrau.
3. **Trilha no menu.** Hoje a música só existe com partida montada. O menu inicial e a tela de
   carregamento ficam em silêncio.
4. **Tensão com mais de dois estados.** A guerra é sim ou não. Cercada de inimigo, com cidade
   perdida ou com exército grande na fronteira, a trilha não sabe.
