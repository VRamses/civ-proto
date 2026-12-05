# -*- coding: utf-8 -*-
"""Mede saturacao e contraste das quatro placas de retrato como elas aparecem na tela.

A placa tem 176x272 depois do recorte (montar_mockup_diplomacia.py). A medida e feita no
recorte exato que vai para a interface, nao na imagem 832x1216: e a essa escala que o
jogador ve a cor gritar ou nao.
"""
import os

from PIL import Image, ImageDraw, ImageFont, ImageOps, ImageStat

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDAS = os.path.join(AQUI, "saidas")
LARGURA, ALTURA = 176, 272

PLACAS = [
    ("A  iluminura", "registros/iluminura.png"),
    ("A' paleta travada", "registros/iluminura_travada.png"),
    ("B  oleo", "hatshepsut.png"),
    ("C  gravura", "registros/gravura.png"),
]


def recorte(caminho):
    with Image.open(caminho) as im:
        im = im.convert("RGB")
        alvo = LARGURA / float(ALTURA)
        largura_corte = im.width
        altura_corte = int(round(largura_corte / alvo))
        if altura_corte > im.height:
            altura_corte = im.height
            largura_corte = int(round(altura_corte * alvo))
        esquerda = (im.width - largura_corte) // 2
        topo = max(0, min(int(im.height * 0.02), im.height - altura_corte))
        return im.crop((esquerda, topo, esquerda + largura_corte, topo + altura_corte)).resize(
            (LARGURA, ALTURA), Image.LANCZOS)


def medidas(im):
    hsv = im.convert("HSV")
    saturacao = ImageStat.Stat(hsv).mean[1]
    cinza = im.convert("L")
    desvio = ImageStat.Stat(cinza).stddev[0]
    # Distancia media de matiz ate a cor do povo (Egito #45C4C0) so faz sentido com cor,
    # entao o que interessa aqui e quanto da area tem saturacao acima de 0,25.
    hist = hsv.split()[1].histogram()
    total = float(sum(hist))
    gritando = sum(hist[int(0.25 * 255):]) / total * 100.0
    return saturacao, desvio, gritando


def main():
    linhas = []
    for nome, relativo in PLACAS:
        caminho = os.path.join(SAIDAS, relativo.replace("/", os.sep))
        if not os.path.exists(caminho):
            print("falta %s" % caminho)
            continue
        im = recorte(caminho)
        s, d, g = medidas(im)
        linhas.append((nome, s, d, g))
        print("%-20s saturacao media %5.1f   desvio de luminancia %5.1f   "
              "area com saturacao > 25%%: %4.1f%%" % (nome, s, d, g))

    if not linhas:
        return 1
    # Cartao de conferencia com as quatro placas na escala real, lado a lado.
    passo = LARGURA + 16
    folha = Image.new("RGB", (24 + len(linhas) * passo, ALTURA + 62), (245, 238, 224))
    desenho = ImageDraw.Draw(folha)
    fonte = ImageFont.truetype(os.path.normpath(os.path.join(
        AQUI, "..", "..", "assets", "ui", "fontes", "Inter-Variable.ttf")), 12)
    for i, ((nome, relativo), linha) in enumerate(zip(PLACAS, linhas)):
        caminho = os.path.join(SAIDAS, relativo.replace("/", os.sep))
        x = 24 + i * passo
        folha.paste(recorte(caminho), (x, 16))
        desenho.text((x, ALTURA + 22), nome, font=fonte, fill=(31, 22, 13))
        desenho.text((x, ALTURA + 38), "sat %d" % round(linha[1]), font=fonte,
                     fill=(123, 99, 66))
    destino = os.path.join(SAIDAS, "medida_das_placas.png")
    folha.save(destino)
    print("cartao: %s" % destino)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
