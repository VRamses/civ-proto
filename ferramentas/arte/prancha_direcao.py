# -*- coding: utf-8 -*-
"""Antes e depois do passo 1 e 2 da direcao, medido na captura real do jogo.

Esquerda: o jogo como esta hoje (textura procedural, faixa com material sem luz).
Direita: passo 1 e 2 de docs/estudio/31-sistema-de-arte.md, capturados do proprio jogo com
--tinta e --sem-textura. As duas imagens sao render do Godot, nao composicao.

A faixa e medida por isolamento: a captura chapada e a captura chapada com --tinta diferem
apenas no material da faixa, entao a mascara de diferenca entre as duas e exatamente a faixa,
sem filtro de cor que se engane com a grama e com as arvores.
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageStat

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, "..", ".."))
SAIDAS = os.path.join(AQUI, "saidas")
PRANCHA = os.path.join(SAIDAS, "prancha_direcao.png")

RECORTE = (400, 180, 1180, 619)
LARGURA_PAINEL = RECORTE[2] - RECORTE[0]
ALTURA_PAINEL = RECORTE[3] - RECORTE[1]

FUNDO = (20, 17, 13)
PAPEL = (245, 238, 224)
FRACO = (150, 132, 104)
CORPO = (206, 190, 162)
LINHA = (44, 36, 25)
SERIF = os.path.join(RAIZ, "assets", "ui", "fontes", "SourceSerif4-Variable.ttf")
INTER = os.path.join(RAIZ, "assets", "ui", "fontes", "Inter-Variable.ttf")


def fonte(caminho, tamanho):
    f = ImageFont.truetype(caminho, tamanho)
    try:
        f.set_variation_by_axes([560])
    except Exception:
        pass
    return f


def abrir(nome):
    return Image.open(os.path.join(SAIDAS, nome)).convert("RGB")


def tela(im):
    pequena = im.resize((400, 225), Image.LANCZOS)
    return (round(ImageStat.Stat(pequena.convert("HSV")).mean[1]),
            round(ImageStat.Stat(pequena.convert("L")).mean[0] / 2.55))


def mascara_da_faixa():
    a = abrir("vila_chapada.png")
    b = abrir("vila_tinta_chapada.png")
    dif = ImageChops.difference(a, b).convert("L").point(lambda v: 255 if v > 8 else 0)
    return a, b, dif


def medir_na_mascara(im, mascara):
    """valor, saturacao e area dos pixels da faixa, na imagem dada."""
    pequena = im.resize((400, 225), Image.LANCZOS)
    m = mascara.resize((400, 225), Image.NEAREST)
    dados = list(pequena.getdata())
    mapa = list(m.getdata())
    escolhidos = [c for c, k in zip(dados, mapa) if k > 0]
    if not escolhidos:
        return 0, 0, 0, (0, 0, 0)
    f = Image.new("RGB", (len(escolhidos), 1))
    f.putdata(escolhidos)
    return (round(ImageStat.Stat(f.convert("L")).mean[0] / 2.55),
            round(ImageStat.Stat(f.convert("HSV")).mean[1]),
            100.0 * len(escolhidos) / len(dados),
            f.resize((1, 1), Image.LANCZOS).getpixel((0, 0)))


def main():
    antes = abrir("tela_vila.png")
    depois = abrir("vila_tinta_chapada.png")
    chapada, tinta, mascara = mascara_da_faixa()
    # a mascara vem do par chapado, onde so a faixa muda; ela e aplicada na captura texturizada
    # para o numero do painel da esquerda ser o da imagem que esta na prancha
    val_h, sat_h, area_h, cor_h = medir_na_mascara(antes, mascara)
    val_t, sat_t, area_t, cor_t = medir_na_mascara(tinta, mascara)

    sat_a, tela_a = tela(antes)
    sat_d, tela_d = tela(depois)

    largura = 16 + LARGURA_PAINEL + 16 + LARGURA_PAINEL + 16
    altura = 58 + ALTURA_PAINEL + 104
    folha = Image.new("RGB", (largura, altura), FUNDO)
    d = ImageDraw.Draw(folha)
    f_titulo = fonte(SERIF, 22)
    f_rotulo = fonte(INTER, 14)
    f_valor = fonte(INTER, 12)

    d.text((16, 6), "A direção aplicada sobre a captura real", font=f_titulo, fill=PAPEL)
    d.text((16, 34), "as duas imagens saem do jogo com --shot; a da direita é --vila --tinta --sem-textura",
           font=f_rotulo, fill=FRACO)

    paineis = (
        (16, antes, "hoje", "textura procedural, faixa sem luz",
         tela_a, sat_a, val_h, sat_h, area_h, cor_h),
        (16 + LARGURA_PAINEL + 16, depois, "passo 1 e 2", "chapa impressa, faixa com o sol do tabuleiro",
         tela_d, sat_d, val_t, sat_t, area_t, cor_t),
    )
    for x, imagem, titulo, nota, valor, sat, val_f, sat_f, area_f, cor_f in paineis:
        y = 58
        folha.paste(imagem.crop(RECORTE), (x, y))
        d.rectangle([x, y, x + LARGURA_PAINEL - 1, y + ALTURA_PAINEL - 1], outline=LINHA)
        d.text((x, y + ALTURA_PAINEL + 8), titulo, font=f_rotulo, fill=PAPEL)
        d.text((x, y + ALTURA_PAINEL + 28), nota, font=f_valor, fill=FRACO)
        d.text((x, y + ALTURA_PAINEL + 46),
               "tela: saturação %d, valor %d" % (sat, valor), font=f_valor, fill=CORPO)
        d.text((x, y + ALTURA_PAINEL + 62),
               "faixa: valor %d, saturação %d, %.1f%% da área, #%02X%02X%02X"
               % (val_f, sat_f, area_f, cor_f[0], cor_f[1], cor_f[2]),
               font=f_valor, fill=CORPO)

    d.text((16, altura - 26),
           "A faixa desce de %d para %d de valor e perde %d de saturação: deixa de ser a coisa mais clara do mapa e passa a ler como linha impressa."
           % (val_h, val_t, sat_h - sat_t),
           font=f_valor, fill=CORPO)
    folha.save(PRANCHA)
    print("tela   antes sat %d valor %d  |  depois sat %d valor %d" % (sat_a, tela_a, sat_d, tela_d))
    print("faixa  antes valor %d sat %d %s  |  depois valor %d sat %d %s  (area %.1f%%)"
          % (val_h, sat_h, cor_h, val_t, sat_t, cor_t, area_h))
    print("prancha: %s (%dx%d)" % (PRANCHA, folha.width, folha.height))
    return 0


if __name__ == "__main__":
    sys.exit(main())
