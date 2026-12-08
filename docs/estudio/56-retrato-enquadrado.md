# 56 - Retrato sem corte

Contrato do enquadramento da placa do líder. O retrato da diplomacia aparecia cortado: a
coroa encostava na borda de cima e o queixo saía pela borda de baixo, nas três faixas de
opinião. Este documento diz o que estava errado, o que mudou no pipeline e o que a prova
cobra a partir de agora.

## O defeito

Duas causas somadas, e as duas empurravam o queixo para fora:

1. O recorte do PNG. O bruto do gerador é 832x1216 e o busto ocupa quase a altura inteira
   (coroa no topo, ombro no pé). O `quadrado()` do `lote_16` e do `ensaio_humor` pegava o
   quadrado de cima, 832x832, que termina no queixo: 3% de ar em cima da coroa e o queixo
   na borda.
2. O recorte da placa. O `hud.gd` desenhava só 86% da altura do PNG (`DIP_LIDER_RECORTE`),
   com 6% de deslocamento lateral, o que comia mais 14% embaixo.

Um quadrado de lado 832 não cabe coroa com ar e queixo com folga ao mesmo tempo: o busto
mede de 579 a 715 px de coroa ao queixo, e o ar necessário passa de 900 px. Por isso a saída
não foi recortar de outro jeito, e sim reduzir o busto e completar a parede em volta.

## O enquadramento

`ferramentas/retratos/enquadrar.py` refaz a composição a partir do bruto que já está no
disco, sem placa de vídeo:

- a coroa e o queixo de cada um dos 16 brutos ficam medidos em `MEDIDO`, lidos a olho na
  `regua_do_queixo.png`, porque a detecção automática do topo erra nos colares escuros;
- o busto é reduzido para ocupar 78% do lado do quadro, com 10% de papel acima da coroa;
- o que sobra em volta é preenchido com o tom da parede medido linha a linha e coluna a
  coluna (`tons_da_parede`), e não com papel chapado, que deixaria a marca de um cartão
  colado;
- depois vem a redução para 512, a trava de cor do `travar`, a conversão para duas tintas e,
  por último, o espelho dos dois canhotos.

O resultado por líder fica em `ferramentas/retratos/enquadramento.json`, versionado, com
`topo_no_quadro` e `queixo_no_quadro`: a coroa de todos fica em 0,10 e o queixo entre 0,80 e
0,88 do lado.

## A placa no jogo

`DIP_LIDER_RECORTE_X`, `DIP_LIDER_RECORTE_Y` e `DIP_LIDER_RECORTE` viraram 0, 0 e 1,0: a
placa de 168 px desenha a folha inteira. Quem enquadra é o PNG, e a placa não corta nada. O
`recorte` continua no `draw_texture_rect_region` porque é ele que aceita uma região maior que
o destino sem esticar o retrato.

## As chapas de humor

As 48 chapas (16 líderes x raiva, desconfiado, amigo) nascem de img2img sobre a placa parada,
então herdavam o enquadramento antigo: com a placa nova, o rosto pularia de lugar quando a
opinião mudasse de faixa. Foram regeradas a partir das placas novas, com a mesma força de
0,45. O espelho duplo dos dois canhotos saiu do `lote_expressoes.exportar`: o espelho agora
acontece só no `enquadrar.py --instalar`, e espelhar de novo invertia o lado do rosto apenas
nas chapas de humor.

## As chapas caem no mesmo lugar

Medido depois da instalação, com correlação de fase entre cada chapa e a placa parada: as 48
estão na mesma escala (1,00) e deslocadas no máximo 1 px. O que muda entre elas é o traço do
rosto e o tom, não a posição. Quem olha as três placas lado a lado vê o mesmo busto.

## A prova

`tools/teste_retrato.gd` passou de 69 para 150 provas. O bloco novo
(`_conferir_enquadramento`) cobra:

| prova | quantidade | o que fecha |
|---|---|---|
| as medidas cobrem os 16 povos | 1 | o arquivo versionado não fica pela metade |
| coroa com ar e queixo dentro | 16 | `topo_no_quadro` >= 0,08 e `queixo_no_quadro` <= 0,92 |
| busto inteiro e carimbo | 16 | PNG de 512, tinta chegando à base, MD5 igual ao carimbado |
| chapa de humor carimbada | 48 | PNG de 512 e MD5 igual ao carimbado |

O terceiro bloco mede a caixa da tinta no PNG que está no jogo: o papel é a mediana da
moldura de 2,5% e a tinta é o pixel 12% mais escuro que ele, o mesmo limiar do
`enquadrar.py`.

O quarto bloco não mede tinta, mede procedência. A primeira versão comparava a caixa da tinta
da chapa com a da placa parada e não serviu: o fundo de cada um entra na conta (o arco do
`forjador_do_vale` chega a 2 px do topo, o véu da `rainha_do_rio` encosta na lateral), então a
medida oscilava 6% entre chapas bem enquadradas e passava por cima de chapa cortada. Trocado
pelo carimbo: `enquadramento.json` guarda o MD5 de cada arquivo instalado, escrito pelo
`enquadrar.py --instalar` (as 16 placas paradas) e pelo `instalar_expressoes.py` (as 48 chapas
de humor). A prova lê o arquivo do jogo, calcula o MD5 e compara. Chapa gerada sobre a placa
antiga, ou trocada à mão, deixa de bater, mesmo que o corte seja sutil.

## Em aberto

- A coroa da `rainha_do_rio` encosta na borda esquerda do bruto. É do desenho original, não
  do enquadramento: só um bruto novo resolve, e ficou aceito como sangria.
- O `forjador_do_vale` tem um arco gravado no fundo que chega a 2 px do topo do quadro. A
  coroa dele está em 0,10, o arco é fundo, e a prova de geometria mede a caixa da tinta
  inteira, não só a cabeça.
- A parede de sete brutos tem emenda e vinheta fraca, e o preenchimento das laterais deixa
  uma marca de cartão que aparece só em 512 px, não na placa de 168. Um bruto novo com fundo
  mais liso resolve na origem.
