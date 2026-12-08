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
mede de 579 a 869 px de coroa ao queixo, e o ar necessário passa de 900 px. Por isso a saída
não foi recortar de outro jeito, e sim reduzir o busto e completar a parede em volta.

## A medida que estava errada

A primeira versão do `enquadrar.py` já media coroa e queixo a olho numa folha de contato,
mas a folha era o bruto reduzido com as linhas etiquetadas em px do bruto. A redução
encolhia a imagem e as etiquetas não: todo queixo saiu cerca de 20% acima do lugar. O
`rainha_do_rio`, por exemplo, ficou anotado em 710 quando o queixo dela está em 880. Com o
queixo curto, o busto foi ampliado demais, e a placa de 512 terminava na boca. Foi o que o
dono viu duas vezes.

A correção foi medir numa folha de 1:1: o recorte do bruto em volta do rosto, sem redução,
com o valor em px do bruto impresso em cada linha (`regua_queixos2.png`). As dezesseis
medidas em `MEDIDO` vieram dessa folha. A detecção automática do rosto (YuNet) serve de
conferência, não de fonte: a caixa do detector fecha acima do queixo e no `general_de_ferro`,
que está de perfil, nem acha o rosto sem espelhar a imagem.

## O enquadramento

`ferramentas/retratos/enquadrar.py` refaz a composição a partir do bruto que já está no
disco, sem placa de vídeo:

- a coroa e o queixo de cada um dos 16 brutos ficam em `MEDIDO`, lidos na folha de 1:1;
- o busto é reduzido para ocupar 72% do lado do quadro, com 8% de papel acima da coroa, o
  que põe o queixo em 80% do lado: sobra pescoço e ombro abaixo dele;
- o que sobra em volta é preenchido com o tom da parede medido linha a linha e coluna a
  coluna (`tons_da_parede`), e não com papel chapado, que deixaria a marca de um cartão
  colado;
- depois vem a redução para 512, a trava de cor do `travar`, a conversão para duas tintas e,
  por último, o espelho dos dois canhotos.

O resultado por líder fica em `ferramentas/retratos/enquadramento.json`, versionado, com
`topo_no_quadro` e `queixo_no_quadro`: a coroa de todos fica em 0,08 e o queixo em 0,80 do
lado, com o `forjador_do_vale` em 0,081 e 0,782 porque o busto dele é o único que não foi
reduzido (a escala bateu no teto de 1,00).

## A placa no jogo

`DIP_LIDER_RECORTE_X`, `DIP_LIDER_RECORTE_Y` e `DIP_LIDER_RECORTE` viraram 0, 0 e 1,0: a
placa de 168 px desenha a folha inteira. Quem enquadra é o PNG, e a placa não corta nada. O
`recorte` continua no `draw_texture_rect_region` porque é ele que aceita uma região maior que
o destino sem esticar o retrato.

## As chapas de humor

As 48 chapas (16 líderes x raiva, desconfiado, amigo) nascem de img2img sobre a placa parada,
então herdavam o enquadramento antigo: com a placa nova, o rosto pularia de lugar quando a
opinião mudasse de faixa. Foram regeradas a partir das placas novas, com a mesma força de
0,65, e as cinco bases refeitas à mão saíram do caminho: o `placa_base` preferia
`saidas/expressoes/duas_tintas/<id>__base.png`, que ainda era a chapa velha, então esses cinco
voltavam ao corte por baixo. Esses arquivos foram apagados e a fonte passou a ser só a placa
instalada em `assets/retratos`.

O espelho duplo dos dois canhotos saiu do `lote_expressoes.exportar`: o espelho agora
acontece só no `enquadrar.py --instalar`, e espelhar de novo invertia o lado do rosto apenas
nas chapas de humor.

## A chapa parada do rival

As 48 chapas de humor saíram do img2img sobre a placa parada, e a parada de cada líder
continuou sendo a do lote enquadrado. Na `rainha_do_rio` isso deixou a família desunida: as
três caras ficaram firmes e a parada, que é a que mais aparece, ficou clara e menor, com o
pontilhado de papel que o `duas_tintas` só apaga quando o fundo passa pela `ZONA_DO_FUNDO`.
O gradiente do buril medido na área de tinta dizia o mesmo: 9,008 na parada contra 11,215,
11,392 e 12,006 nas três irmãs.

`ferramentas/retratos/base_neutra.py` refaz só a chapa parada pela receita das irmãs: mesma
semente do líder (4301), img2img com força 0,65 sobre a placa aprovada, cauda pedindo cara
parada e um negativo que tira raiva e sorriso, depois o quadrado de cima e as duas tintas. A
chapa nova deu 10,763 de gradiente e a caixa de tinta em x 109..389, contra 109..392 das três
irmãs: mesmo tamanho de rosto e mesmo lugar, então a cara não pula quando a opinião muda de
faixa.

Duas coisas que o script aprendeu na marra, e que estão no cabeçalho dele:

- rodar de novo sobre uma placa já refeita carrega o traço outra vez (10,763 virou 15,421,
  com mancha preta no queixo e hachura de bloco), então a receita é uma passada só;
- quem instala a placa carimba o md5, como o `enquadrar.py` faz com as placas que ele
  enquadra. O `--instalar` grava o carimbo e a receita em `enquadramento.json`, no bloco
  `base_neutra`, para a procedência ficar versionada junto da medida.

A prova de tela: `--diplomacia`, `--diplomacia-cordial` e `--diplomacia-em-guerra` geraram
`capturas/cap-dip-neutra.png`, `-cordial.png` e `-guerra.png` na mesma partida, com a placa a
168 px (268 px na captura de 2560). O log de cada uma fecha o estado que a cena armou
(`cordial na captura: ok=true opiniao=72 faixa=cordial`, `guerra na captura: ok=true
opiniao=0 faixa=hostil guerra=true`) e a chapa que o HUD escolheu (`placa na captura:
humor=amigo chapa_do_humor=true tem_png=true` e `humor=raiva`). As três imagens diferem entre
594 mil e 780 mil px, e a cara é a mesma pessoa nas três.

## A prova

`tools/teste_retrato.gd` passou de 69 para 150 provas. O bloco novo
(`_conferir_enquadramento`) cobra:

| prova | quantidade | o que fecha |
|---|---|---|
| as medidas cobrem os 16 povos | 1 | o arquivo versionado não fica pela metade |
| coroa com ar e queixo dentro | 16 | `topo_no_quadro` >= 0,04 e `queixo_no_quadro` <= 0,84 |
| busto inteiro e carimbo | 16 | PNG de 512, tinta chegando à base, MD5 igual ao carimbado |
| chapa de humor carimbada | 48 | PNG de 512 e MD5 igual ao carimbado |

Os limites de coroa e queixo são frouxos de propósito na comparação com o que o
`enquadrar.py` produz (0,08 e 0,80), e apertados contra o defeito: o queixo em 0,88 da
primeira tentativa reprova. Quem quiser mudar a composição mexe no `enquadrar.py` e roda
`--instalar`; a prova só cobra que o resultado não volte cortado.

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
  coroa dele está em 0,081, o arco é fundo, e a prova de geometria mede a caixa da tinta
  inteira, não só a cabeça.
- A parede de sete brutos tem emenda e vinheta fraca, e o preenchimento das laterais deixa
  uma marca de cartão que aparece só em 512 px, não na placa de 168. Um bruto novo com fundo
  mais liso resolve na origem.
- O cartão do líder inteiro sobe quando a relação muda: o dossiê cresce com as linhas de
  tributo e de guerra e o cartão é centrado na tela, então a linha de acento que fecha a
  placa sai de 552 px para 475 px entre a faixa neutra e a guerra (captura de 2560). A placa
  vai junto, o que é melhor do que pular dentro do cartão, mas ainda é um reflow. Congelar a
  altura do dossiê, reservando as linhas que aparecem, resolve na origem.
