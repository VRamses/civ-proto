# As fontes aposentadas de infantaria antiga

Estes seis `.forma` são o texto que gerou as peças de infantaria antiga antes de 09/12/2026. Naquele
dia o dono pediu o estilo soldadinho de brinquedo, e as seis peças passaram a sair do Blender, com
script próprio em `ferramentas/blender/soldadinhos/` e 776 triângulos cada uma.

O texto da `forma` ainda gera as peças antigas, e é exatamente por isso que ele saiu da pasta viva:

| Peça | Este `.forma` gera | O `.glb` instalado hoje |
|---|---|---|
| batedor | 132 triângulos | 776, de `batedor_bpy.py` |
| espadachim | 146 triângulos | 776, de `espadachim_bpy.py` |
| fundibulário | 154 triângulos | 776, de `fund_brinquedo.py` |
| guerreiro | 152 triângulos | 776, de `guerreiro_brinquedo.py` |
| legião | 154 triângulos | 776, de `legiao3_bpy.py` |
| piqueiro | 128 triângulos | 776, de `piqueiro_brinquedo.py` |

Rodar o comando de geração de `ferramentas/forma/LEIA.md` sobre um destes arquivos grava o `.glb` de
132 a 154 triângulos por cima da peça de 776 que está na tela: o jogo perde o estilo soldadinho sem
nenhum erro aparecer, porque o `.glb` continua válido. Por isso a pasta, e por isso
`ferramentas/checar_fontes.py` reprova a volta de qualquer um destes seis nomes para a pasta viva.

Eles ficam guardados, e não apagados, por duas razões: o histórico do git já os tem, e comparar os dois
estilos numa medição futura é mais fácil com o texto à mão do que com um `git show` no meio do
trabalho. Nada do jogo lê esta pasta: `ferramentas/` tem `.gdignore`, e o `.glb` é o que o Godot
importa.

Para voltar uma destas peças para a `forma`, o caminho é o mesmo de qualquer troca de fonte: mover o
texto de volta, regerar o `.glb`, medir os triângulos e as dimensões nos dois lados, olhar a peça na
tela a 18 passos de câmera, e só então aceitar. Uma troca de fonte que ninguém olhou na tela não conta
como troca.
