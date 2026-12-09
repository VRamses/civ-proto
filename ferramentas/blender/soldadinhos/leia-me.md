# Os soldadinhos: as fontes que geram os seis GLB de infantaria antiga

Os arquivos `.glb` desta pasta de peças estão versionados desde a fase 14, mas os scripts que os
geram ficaram em `build/blender/`, que o `.gitignore` ignora. Quem clonasse o repositório teria as
peças e não teria como refazê-las, e a própria documentação dizia isso com todas as letras ("fora do
versionamento"). Esta pasta fecha o buraco: aqui ficam os seis scripts, um por peça, na versão que
reproduz o `.glb` instalado em `assets/modelos/`.

## Qual script gera qual peça

| Peça | Script | `.glb` instalado | Bytes | Triângulos | Largura x altura x fundura |
|---|---|---|---|---|---|
| espadachim | `espadachim_bpy.py` | `assets/modelos/espadachim.glb` | 32.016 | 776 | 0,2788 x 0,7817 x 0,2163 |
| batedor | `batedor_bpy.py` | `assets/modelos/batedor.glb` | 32.416 | 776 | 0,2842 x 0,8008 x 0,2729 |
| fundibulário | `fund_brinquedo.py` | `assets/modelos/fundibulario.glb` | 36.692 | 776 | 0,2685 x 0,7753 x 0,3307 |
| piqueiro | `piqueiro_brinquedo.py` | `assets/modelos/piqueiro.glb` | 36.892 | 776 | 0,2629 x 0,7772 x 0,5702 |
| guerreiro | `guerreiro_brinquedo.py` | `assets/modelos/guerreiro.glb` | 39.012 | 776 | 0,3024 x 0,7757 x 0,2857 |
| legião | `legiao3_bpy.py` | `assets/modelos/legiao.glb` | 37.692 | 776 | 0,3076 x 0,8161 x 0,2436 |

As três colunas de número são medidas nos dois lados, o arquivo instalado e o arquivo regerado, e
batem nas seis peças: mesma contagem de triângulos, mesmas dimensões até a quarta casa e, por
coincidência de exportação, o mesmo tamanho em bytes. O hash não bate, porque a ordem dos vértices
que o exportador do Blender escreve não é estável entre execuções; o que se promete aqui é a mesma
geometria, não o mesmo arquivo byte a byte.

## Como gerar de novo

Blender 4.5.3 portátil, em `D:\IA\blender-4.5.3-windows-x64\blender.exe`, sem interface:

```
blender.exe --background --factory-startup --python ferramentas\blender\soldadinhos\guerreiro_brinquedo.py -- assets\modelos\guerreiro.glb build\guerreiro.png
```

O primeiro argumento depois do `--` é o `.glb` de saída e o segundo é o PNG do render de estúdio
(opcional para o export, obrigatório na prática: é com ele que se julga a forma). Cada peça leva de
um a dois minutos na CPU. O script imprime `TRIANGULOS: N` e `OK <caminho>` no fim, e `corte 1: N
triangulos` no meio.

## O que a fonte não faz

Não existe módulo comum: os seis scripts repetem os ajudantes de corpo (`caixa`, `cone`, `cilindro`,
`bola`), a paleta e o rig de render, porque cada um nasceu como cópia do anterior e a cópia é o que
garante que a geometria não mude ao mexer num só. Refatorar para um `comum.py` é possível, e mudaria
o `.glb` de todas as peças de uma vez, então não se faz sem querer refazer as seis e provar de novo.

O estilo é o soldadinho pedido pelo dono em 09/12/2026: corpo de brinquedo, sem osso e sem animação,
com equipamento trocado por arquétipo.

## As outras dezessete peças de unidade

Elas não vêm daqui, e a frase que ficou escrita até 09/12/2026 dizia que elas não tinham fonte
versionada. Estava errada: as dezessete vêm do texto `.forma` de `ferramentas/forma/`, versionado como
estes scripts, com o custo em triângulos no cabeçalho de cada uma (`arqueiro.forma`, `lanceiro.forma`,
`mosquete.forma` e as outras catorze). O que faltava não era a fonte, era o mapa entre peça e fonte:
nada no repositório dizia qual `.glb` vinha da `forma` e qual vinha do Blender, e seis `.forma` de
peças que já eram Blender continuavam na pasta viva, prontos para regravar a peça nova por cima.

Esse mapa agora existe e é medido: `ferramentas/checar_fontes.py` lê os 37 `.glb`, diz qual fonte
gerou cada um, compara o custo declarado com o que o arquivo mede e reprova peça sem fonte, contagem
divergente e fonte aposentada que volta.

