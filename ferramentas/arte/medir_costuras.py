# -*- coding: utf-8 -*-
"""Mede as costuras entre camadas: quanto cada linguagem ocupa e com que valor.

Cada linha da tabela de saida e uma camada que o jogador ve na mesma tela. A pergunta
nao e "e bonito", e "duas camadas vizinhas pertencem ao mesmo sistema de cor".
"""
import os
import sys

from PIL import Image, ImageStat

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDAS = os.path.join(AQUI, "saidas")


def abrir(nome):
    return Image.open(os.path.join(SAIDAS, nome)).convert("RGB")


def media(im, caixa=None):
    if caixa:
        im = im.crop(caixa)
    hsv = ImageStat.Stat(im.convert("HSV")).mean
    return {
        "cor": tuple(int(round(c)) for c in ImageStat.Stat(im).mean),
        "sat": hsv[1],
        "valor": ImageStat.Stat(im.convert("L")).mean[0] / 2.55,
        "pixels": im.width * im.height,
    }


def hexa(cor):
    return "#%02X%02X%02X" % cor


def linha(nome, dados):
    print("%-26s %s   sat %3d   valor %3d" % (
        nome, hexa(dados["cor"]), round(dados["sat"]), round(dados["valor"])))


def fronteira(im):
    """Pixels de faixa de fronteira: verde muito acima do vermelho e do azul."""
    pequena = im.resize((400, 225), Image.LANCZOS)
    dados = list(pequena.getdata())
    quentes = [c for c in dados if c[1] - max(c[0], c[2]) > 45]
    if not quentes:
        return 0.0, (0, 0, 0), 0.0
    n = float(len(quentes))
    r = sum(c[0] for c in quentes) / n
    g = sum(c[1] for c in quentes) / n
    b = sum(c[2] for c in quentes) / n
    valor = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 2.55
    return len(quentes) / float(len(dados)), (int(r), int(g), int(b)), valor


def main():
    vila = abrir("tela_vila.png")
    chapada = abrir("vila_chapada.png")
    mapa = abrir("tela_jogo.png")
    mapa_chapado = abrir("mapa_chapado.png")
    tec = abrir("tela_tecnologia.png")

    print("=== camadas na tela de vila (1600x900) ===")
    linha("ceu e nevoa (canto)", media(vila, (1300, 640, 1560, 860)))
    linha("terreno com textura", media(vila, (700, 420, 1300, 880)))
    linha("terreno chapado", media(chapada, (700, 420, 1300, 880)))
    linha("cartao de papel", media(vila, (30, 80, 360, 210)))
    linha("barra do topo", media(vila, (0, 0, 1600, 46)))

    for nome, im in (("vila com textura", vila), ("vila chapada", chapada),
                     ("mapa aberto", mapa), ("mapa chapado", mapa_chapado)):
        fatia, cor, valor = fronteira(im)
        print("%-26s faixa %s  %.1f%% da tela  valor %3d" % (
            nome, hexa(cor), fatia * 100.0, round(valor)))

    print("=== camadas de papel ===")
    linha("arvore de tecnologia", media(tec, (60, 60, 1540, 840)))
    linha("cartao da tecnologia", media(tec, (100, 100, 300, 220)))

    print("=== ordem de grandeza: quantas cores dominantes ===")
    for nome, im in (("vila com textura", vila), ("vila chapada", chapada),
                     ("arvore de tecnologia", tec)):
        q = im.resize((240, 135), Image.LANCZOS).quantize(colors=8, dither=0)
        usadas = sorted(q.getcolors(), reverse=True)
        total = float(sum(n for n, _ in usadas))
        paleta = q.getpalette()
        partes = []
        for n, i in usadas:
            r, g, b = paleta[i * 3:i * 3 + 3]
            partes.append("%s %d%%" % (hexa((r, g, b)), round(n / total * 100)))
        print("%-22s %s" % (nome, "  ".join(partes)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
