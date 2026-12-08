# Decisão 003: direção de arte "tabuleiro impresso" e o redesenho da interface

Data: 05/12/2026
Decisor: Ramses
Registrado por: produção

## Decisão

| Item | Decisão |
|---|---|
| Direção de arte | "Tabuleiro impresso": papel, tinta e peça sobre um mapa iluminado. Fecha a colcha de retalhos de quatro tabelas de cor escritas à mão |
| Documento da direção | `docs/estudio/31-sistema-de-arte.md`, com as regras R1 a R10, cada uma com a sua prova |
| Paleta de interface | Papel. `CARTAO` `#F5EEE0` sobre `FUNDO` `#1C1711`; a barra do topo é a única superfície escura |
| Fonte dos valores | `scripts/ui/tokens.gd`, gerado por `ferramentas/paleta/paletas.py` na direção "PAPEL" com 21 provas de contraste. Hexágono solto em tela é reprovado na revisão |
| Iconografia | Desenhada em código, `scripts/ui/icones.gd`, grade de 16 e traço de 1,5. Nenhum pacote de terceiro |
| Sombra | Dura, deslocamento de 2 a 3 px, sem desfoque. Papel pousa sobre o tabuleiro |
| Lombada de cartão | 3 px na borda esquerda, na cor da família: âmbar pesquisa, verde unidade, vermelho prévia, cor do aviso nos recados |
| Fronteira em tinta | Existe como variante `--tinta` (faixa de 55 para 39 de valor e de 73 para 65 de saturação, 5,2% da área). **Ainda não é o padrão** |
| Foto de líder | Só referência. O retrato é gerado, e a referência serve para não errar traço anatômico e histórico, nunca para virar textura |

## Motivo

O dono do projeto reprovou a interface em duas frases: "a HUD ainda está bem crua e amadora" e "está parecendo jogo mobile de baixo custo". A reprovação não foi de gosto: a mesma sessão de capturas mostrou que a hierarquia da tela estava invertida. A barra do topo ficava em 13 de valor sobre um terreno de 44 e um cartão de papel de 78, ou seja, o elemento que organiza a leitura era o mais apagado da tela, e a fronteira do território, em `SHADING_MODE_UNSHADED`, era o mais claro e o mais saturado de todos.

A causa não era falta de talento, era falta de uma direção só. Quatro tabelas de cor viviam em paralelo: `data/sim/lideres.json`, `scripts/main.gd:26`, `scripts/fronteira3d.gd:41` e a paleta da interface gerada em `ferramentas/paleta/paletas.py`. Medido em CIE76, o mesmo dono chegava a ter três cores diferentes: Egito 45,4 e 47,6 de distância entre pares; Maias 84,3 e 76,6. Enquanto isso a interface era a única parte com prova de contraste, e por isso era a única parte coerente. "Colcha de retalhos" era literal: a costura ficava exatamente entre o que era gerado e o que era digitado à mão.

## O que mudou na interface

Todas as medidas abaixo foram lidas da captura `ferramentas/arte/saidas/hud_nova_vila.png`, em 1600 por 900.

1. **Barra do topo.** De cinco `Label` no mesmo peso, separados por espaço, para três degraus de tipo: legenda em caixa alta de 13 px, valor de 19 px e nota de turno de 13 px. Placa do turno de 100 px de largura com "TURNO" e o número em 23 px, em fundo um degrau mais claro que a barra. Cinco grupos com glifo: ouro, ciência, cultura, cidades e pesquisa. Risco vertical de 1 px a 22% entre grupos e fio de 1 px na base da barra. A barra ocupa 56 px de altura.
2. **Cartão de pesquisa.** De laje de creme com uma barra de ação bege de largura total, para cartão de 360 por 140 com lombada âmbar de 3 px, glifo de frasco, rótulo de 13 px, título de 19 px, trilho de 6 px com contorno e ação fantasma que mede o próprio rótulo. O botão de largura fixa com texto curto dentro lia como campo de formulário, que é o sinal mais forte de página web dentro de um jogo.
3. **Botão de turno.** De pílula ocre arredondada para 204 por 52, raio 4, chevron de 15 px à esquerda, recheio de 36 à esquerda para o glifo, e sombra dura de 3 px.
4. **Avisos.** De 544 px de frase solta, três delas em vermelho com o mesmo peso, para 360 px com lombada de 3 px na cor do aviso e texto em tinta de leitura. A cor passou a carregar o tom e o texto voltou a ser texto.
5. **Sombras.** Zero sombra em toda a interface era o que fazia o papel flutuar sobre o mapa 3D. Agora `_painel` aceita sombra dura e as três famílias de cartão usam.
6. **Lombadas.** Quatro famílias de cartão com o mesmo cromo viraram quatro famílias com o mesmo gesto e cores diferentes.

## Consequências

1. `docs/estudio/02-arte.md` e `docs/estudio/08-componentes.md` foram corrigidos: as duas páginas ainda prescreviam a paleta escura `#1B1F24` e medidas de 29/11/2026. Uma bíblia que contradiz o build é pior que bíblia nenhuma, porque a revisão seguinte reprova o que está certo.
2. `scripts/ui/icones.gd` é o primeiro conjunto de ícones do projeto, e ele nasce em código pelo mesmo motivo que emblema, marca e retrato: nada de terceiro entra, e nada depende de importação.
3. A fronteira em tinta está implementada e medida, mas continua atrás de `--tinta`. Ligar por padrão muda a leitura do mapa em todas as capturas e não foi autorizado nesta rodada.
4. O turno ainda não diz de quem é a ação. O desenho está fechado (ficha de 360 a 384 px no rodapé central, nome do povo em 12 px, ação em 17 px, risca na cor do líder) e falta o código.
5. A prova não é a captura. A bateria de 24 suítes passa sem falha com a interface nova, incluindo o contrato de `texto_da_cultura()` e as treze teclas de atalho que os testes leem no fonte do HUD.

## O que esta decisão não cobre

Textura de terreno, modelo de unidade e retrato de líder continuam nas decisões anteriores. Esta decisão trata de como a interface se parece e de quanto ela se parece com o resto do jogo, não de refazer arte de peça.
