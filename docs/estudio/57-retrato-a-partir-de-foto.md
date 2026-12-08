# 57 - Retrato a partir da foto

O `pai_dos_pobres` saiu do lote de texto parecido com qualquer velho de terno: chapéu de feltro,
gravata e rosto inventado. O dono mandou a foto do Getúlio Vargas e disse que o retrato do jogo
está bem diferente. Este documento conta o que foi medido para trazer a cara da foto sem perder
o estilo de gravura dos outros quinze, e como repetir para outro líder.

## Por que o texto não resolve

O assunto do `lote_16` descrevia a cara em palavras ("full round face, thin moustache, thick
dark eyebrows"). Palavra não carrega semelhança: cada geração escolhe um rosto novo que caiba na
descrição, e o resultado foi um senhor genérico. Foto carrega; texto não.

O caminho é img2img: a foto vira a imagem de início e o modelo repinta por cima. Quanto ele
repinta é a `--strength` (força). Tudo aqui depende dela.

## O que foi medido

Seis candidatos do mesmo líder, semente 4316, 30 passos, com o assunto sem nenhum descritor de
rosto. O assunto importa: com "thin moustache" no texto, mesmo a força baixa puxava o rosto para
um bigode de opereta.

| força | o que aconteceu |
|---|---|
| 0,60 a 0,80 com descritor de rosto | virou outro senhor, bigode de opereta, testa enorme |
| 0,35 | a foto quase intacta: semelhança total, nada de gravura |
| 0,45 | semelhança muito boa, e o fundo preto da foto veio junto |
| 0,55 | semelhança boa, fundo preto vindo junto |
| 0,60 | gravura de verdade e semelhança reconhecível |
| 0,68 | gravura mais dura, semelhança boa, escolhida |
| 0,75 | o rosto começa a se mexer: queixo e boca saem do lugar |

A conclusão é uma janela estreita: abaixo de 0,55 o modelo não desenha gravura, acima de 0,70
ele reescreve o rosto. A faixa útil é 0,60 a 0,68.

## A parede preta

A foto de estúdio tem fundo quase preto. O img2img obedece o início, então os candidatos de 0,45
a 0,55 saíram com a mesma parede preta. Depois do `enquadrar.py` isso vira uma chapa negra no
meio de quinze de papel: o `cor_do_papel` tira o tom claro do anel da borda, e com borda preta o
papel inteiro sai preto.

A solução foi trocar a parede por papel **antes** do img2img, em `sobre_papel()`. A troca é
grosseira de propósito: escuro e sem detalhe vira papel, o contorno fica serrilhado, e o próprio
img2img repinta a serra porque a força está acima de 0,6. Por isso a força baixa (que preserva a
foto) não serve: ela preservaria a serra também.

Duas tentativas anteriores foram descartadas e ficam registradas para não voltarem: preenchimento
por inundação a partir da borda (vazou por toda a foto, o degradê da vinheta não tem degrau) e
`grabCut` (devolveu máscara vazia nesta foto). A máscara por brilho e desvio local resolveu:
escuro e liso é parede.

## O que ficou no repositório

- `ferramentas/retratos/retrato_da_foto.py`: gera candidatos de um líder a partir da foto, com
  `--lider`, `--forcas`, `--semente` e `--assunto`. A foto vem de `base/fotos/`, o papel entra
  antes do img2img, e os candidatos vão para `saidas/lote/candidatos/<id>__forca<f>_s<semente>.png`
  com a versão `_limpo` sem a trava de cor.
- `ferramentas/retratos/base/fotos/getulio-vargas.jpg`: a foto do dono, 960x1445, ao lado da
  `dom-pedro-ii.jpg` que já estava lá. Só entra foto de domínio público ou enviada pelo dono.
- `saidas/lote/bruto_pai_dos_pobres.png`: o candidato escolhido, 832x1216, no mesmo lugar dos
  brutos do lote. O bruto antigo ficou guardado em
  `saidas/lote/candidatos/bruto_pai_dos_pobres_antes_da_foto.png`.
- `MEDIDO["pai_dos_pobres"]` foi remedido para o bruto novo: coroa em 35 e queixo em 655, contra
  82 e 715 do antigo. Bruto novo sempre pede medida nova, porque a régua é do bruto.

## Como repetir para outro líder

1. Salvar a foto em `ferramentas/retratos/base/fotos/` e cadastrar em `FOTOS_E_ASSUNTOS`.
2. Rodar `retrato_da_foto.py --lider <id> --forcas 0.6 0.68 0.75` e olhar os candidatos lado a
   lado com a foto. Escolher o de maior força que ainda pareça a pessoa.
3. Copiar o escolhido para `saidas/lote/bruto_<id>.png`.
4. Medir coroa e queixo na folha de 1:1 e corrigir `MEDIDO` em `enquadrar.py`.
5. `enquadrar.py --instalar`, depois as 48 chapas de humor, depois `teste_retrato`.

O passo 5 é obrigatório nesta ordem: as chapas de humor são img2img da placa instalada.

## O que a prova não cobre

Semelhança não se mede por teste automático. O `teste_retrato` cobra enquadramento,
procedência e tamanho; se o rosto é do Getúlio, quem diz é o dono olhando a captura. Por isso
o candidato escolhido foi comparado com a foto numa folha lado a lado antes de entrar no jogo.
