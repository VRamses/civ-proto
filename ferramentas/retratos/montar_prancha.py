# -*- coding: utf-8 -*-
"""Monta a prancha de comparacao dos registros, com o retrato a oleo como controle.

Nao usa GPU: so recorta o mesmo enquadramento de cabeca em cada arquivo ja gerado e
reduz para os tres tamanhos em que o retrato aparece no jogo (400, 160 e 62 px).

Uso:
    python ferramentas/retratos/montar_prancha.py
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDAS = os.path.join(AQUI, "saidas")
PRANCHA = os.path.join(SAIDAS, "prancha_registros.png")

PAPEL = (245, 238, 224)
TINTA = (31, 22, 13)
BORDA = (58, 46, 28)
FRACO = (123, 99, 66)

COLUNAS = [
    ("oleo (atual)", os.path.join(SAIDAS, "hatshepsut.png")),
    ("gravura", os.path.join(SAIDAS, "registros", "gravura.png")),
    ("iluminura", os.path.join(SAIDAS, "registros", "iluminura.png")),
    ("gravura lavada", os.path.join(SAIDAS, "registros", "gravura_lavada.png")),
]
TAMANHOS = (400, 160, 62)


def _fonte(tamanho):
    for caminho in (r"C:\Windows\Fonts\segoeui.ttf", r"C:\Windows\Fonts\arial.ttf"):
        if os.path.exists(caminho):
            return ImageFont.truetype(caminho, tamanho)
    return ImageFont.load_default()


def recorte_de_cabeca(caminho):
    """Quadrado com a cabeca e os ombros, o mesmo enquadramento para todos os registros."""
    with Image.open(caminho) as im:
        im = im.convert("RGB")
        lado = int(im.width * 0.94)
        esquerda = (im.width - lado) // 2
        topo = int(im.height * 0.10)
        return im.crop((esquerda, topo, esquerda + lado, topo + lado))


def montar():
    disponiveis = [(rotulo, caminho) for rotulo, caminho in COLUNAS if os.path.exists(caminho)]
    if not disponiveis:
        print("nenhum retrato encontrado em " + SAIDAS)
        return 1

    margem, espaco, topo = 40, 24, 110
    coluna = 400
    largura = margem * 2 + len(disponiveis) * coluna + (len(disponiveis) - 1) * espaco
    altura = topo + coluna + 24 + 160 + 24 + 62 + 40 + 70
    folha = Image.new("RGB", (largura, altura), PAPEL)
    desenho = ImageDraw.Draw(folha)
    desenho.text((margem, 22), "O mesmo rosto em quatro registros, nos tres tamanhos do jogo",
                 font=_fonte(26), fill=TINTA)
    desenho.text((margem, 58), "400 px (tela de diplomacia)   ·   160 px (lista)   ·   "
                 "62 px (cartao)", font=_fonte(18), fill=FRACO)

    for i, (rotulo, caminho) in enumerate(disponiveis):
        x = margem + i * (coluna + espaco)
        desenho.text((x, topo - 30), rotulo, font=_fonte(20), fill=TINTA)
        cabeca = recorte_de_cabeca(caminho)
        y = topo
        for tamanho in TAMANHOS:
            pedaco = cabeca.resize((tamanho, tamanho), Image.LANCZOS)
            folha.paste(pedaco, (x, y))
            desenho.rectangle([x, y, x + tamanho - 1, y + tamanho - 1], outline=BORDA)
            desenho.text((x + tamanho + 10, y + tamanho - 20), str(tamanho),
                         font=_fonte(15), fill=FRACO)
            y += tamanho + 24
    folha.save(PRANCHA)
    print("prancha: %s (%dx%d)" % (PRANCHA, largura, altura))
    return 0


if __name__ == "__main__":
    sys.exit(montar())
