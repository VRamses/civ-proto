# -*- coding: utf-8 -*-
"""Quadrado de 512 px para a placa do jogo.

A placa do jogo e quadrada (retrato.gd desenha lado por lado, com recuo de 2 % e o medalhao
por cima). O render do SDXL e 832x1216, entao aqui ele e cortado quadrado, travado na faixa de
cor e reduzido a 512, que e o tamanho dos PNGs de assets/retratos.

Uso:
    python ferramentas/retratos/quadrado_gravura.py
"""
import os
import sys

from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from travar_sdxl import travar  # noqa: E402

DESTINO = os.path.join(AQUI, "saidas", "teste-sdxl", "piloto")
QUADRADOS = os.path.join(DESTINO, "quads")
LADO = 512

ARQUIVOS = [
    "gravura_rainha_do_rio.png",
    "gravura_general_de_ferro.png",
    "gravura_pai_dos_pobres.png",
]


def main():
    os.makedirs(QUADRADOS, exist_ok=True)
    for nome in ARQUIVOS:
        caminho = os.path.join(DESTINO, nome)
        if not os.path.exists(caminho):
            print("falta %s" % caminho)
            continue
        with Image.open(caminho) as im:
            im = im.convert("RGB")
            # O corte pega o alto da imagem, onde estao cabeca e ombros, e corta o busto
            # comprido embaixo, que na placa quadrada nao aparece.
            sobra = im.width - im.height
            topo = 0 if sobra <= 0 else 0
            if im.width >= im.height:
                esquerda = (im.width - im.height) // 2
                caixa = (esquerda, topo, esquerda + im.height, topo + im.height)
            else:
                caixa = (0, topo, im.width, topo + im.width)
            quadrado = im.crop(caixa).resize((LADO, LADO), Image.LANCZOS)
        quadrado = travar(quadrado)
        lider = nome.replace("gravura_", "")
        saida = os.path.join(QUADRADOS, lider)
        quadrado.save(saida)
        print("QUADRADO %s %dx%d" % (saida, LADO, LADO))


if __name__ == "__main__":
    main()
