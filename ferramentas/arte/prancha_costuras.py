# -*- coding: utf-8 -*-
"""Prancha do diagnostico: o mesmo mapa com e sem a textura, e a escada de valor.

A escada de valor e a acusacao: a faixa de fronteira (72) fica acima do chao que ela
delimita (44) e logo abaixo do papel da interface (78 e 87). O elemento mais claro do
mapa nao e o que o jogador precisa olhar.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDAS = os.path.join(AQUI, "saidas")
PRANCHA = os.path.join(SAIDAS, "prancha_costuras.png")

FUNDO = (20, 17, 13)
PAPEL = (245, 238, 224)
FRACO = (150, 132, 104)
CORPO = (206, 190, 162)
LINHA = (44, 36, 25)

# medido por medir_costuras.py nesta rodada
ESCADA = [
    ("barra do topo", "#26211B", 13),
    ("terreno, chão do mapa", "#6E7563", 44),
    ("faixa de fronteira", "#6ED27F", 72),
    ("cartão de papel", "#D4C5AA", 78),
    ("árvore de tecnologia", "#E6DFD0", 87),
]

RECORTE = (360, 250, 1360, 810)
LARGURA_PAINEL = 560
ALTURA_PAINEL = round(LARGURA_PAINEL * (RECORTE[3] - RECORTE[1]) / (RECORTE[2] - RECORTE[0]))
MARGEM = 24


def fonte(tamanho, peso=560):
    caminho = os.path.normpath(os.path.join(
        AQUI, "..", "..", "assets", "ui", "fontes", "Inter-Variable.ttf"))
    f = ImageFont.truetype(caminho, tamanho)
    try:
        f.set_variation_by_axes([peso])
    except Exception:
        pass
    return f


def rgb(texto):
    return tuple(int(texto[i:i + 2], 16) for i in (1, 3, 5))


def recorte(nome):
    with Image.open(os.path.join(SAIDAS, nome)) as im:
        im = im.convert("RGB").crop(RECORTE)
        return im.resize((LARGURA_PAINEL, ALTURA_PAINEL), Image.LANCZOS)


def coluna_esquerda():
    passos = (
        ("tela_vila.png", "como está hoje",
         "textura procedural em 0,98, falso relevo em 0,30"),
        ("vila_chapada.png", "a mesma cena com --sem-textura",
         "cor por vértice, sem detalhe de superfície"),
    )
    altura = 0
    for _ in passos:
        altura += 26 + ALTURA_PAINEL + 22
    coluna = Image.new("RGB", (LARGURA_PAINEL, altura), FUNDO)
    desenho = ImageDraw.Draw(coluna)
    y = 0
    for arquivo, titulo, nota in passos:
        desenho.text((0, y), titulo, font=fonte(16, 660), fill=PAPEL)
        largura_do_titulo = desenho.textlength(titulo, font=fonte(16, 660))
        desenho.text((largura_do_titulo + 12, y + 2), "· " + nota,
                     font=fonte(13, 500), fill=FRACO)
        y += 26
        coluna.paste(recorte(arquivo), (0, y))
        y += ALTURA_PAINEL + 22
    return coluna


def coluna_direita(altura):
    largura = 620
    coluna = Image.new("RGB", (largura, altura), FUNDO)
    d = ImageDraw.Draw(coluna)
    d.text((0, 0), "Cinco valores na mesma tela", font=fonte(20, 660), fill=PAPEL)
    d.text((0, 30), "valor médio medido na captura de 1600x900",
           font=fonte(13, 500), fill=FRACO)

    y = 72
    for nome, cor, valor in ESCADA:
        d.text((0, y), nome, font=fonte(14, 600), fill=PAPEL)
        d.rectangle([0, y + 20, round(valor / 100.0 * (largura - 140)), y + 44], fill=rgb(cor))
        d.text((round(valor / 100.0 * (largura - 140)) + 10, y + 22),
               "%d   %s" % (valor, cor), font=fonte(14, 600), fill=FRACO)
        y += 66

    y += 4
    d.line([0, y, largura, y], fill=LINHA)
    y += 16
    for texto in (
            "A fronteira não recebe luz: o material dela é UNSHADED",
            "(fronteira3d.gd:156). O chão recebe o sol com exposição 0,45.",
            "",
            "Resultado: o contorno do território é o ponto mais claro e mais",
            "saturado do mapa, acima da cidade que ele delimita. O papel da",
            "interface, que deveria ser o topo da hierarquia, fica 6 pontos",
            "acima dele: tudo cola na mesma faixa de valor.",
            "",
            "A textura não muda a linguagem, só acrescenta ruído: com e sem",
            "ela, o valor do chão fica em 44 e a saturação em 45."):
        d.text((0, y), texto, font=fonte(14, 500), fill=CORPO)
        y += 22
    return coluna


def main():
    esquerda = coluna_esquerda()
    direita = coluna_direita(esquerda.height)
    folha = Image.new("RGB", (MARGEM * 3 + esquerda.width + direita.width,
                              MARGEM * 2 + esquerda.height), FUNDO)
    folha.paste(esquerda, (MARGEM, MARGEM))
    folha.paste(direita, (MARGEM * 2 + esquerda.width, MARGEM))
    folha.save(PRANCHA)
    print("prancha: %s (%dx%d)" % (PRANCHA, folha.width, folha.height))
    return 0


if __name__ == "__main__":
    sys.exit(main())
