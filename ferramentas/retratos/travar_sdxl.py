# -*- coding: utf-8 -*-
"""Trava a cor dos retratos do SDXL na faixa do jogo e mostra como eles ficam na placa.

O retrato pintado por difusao foi recusado em 06/12/2026 por saturacao: 93,9 no nasser, 104,6
na hatshepsut e 125,1 no pakal, contra a faixa 28 a 68 que 31-sistema-de-arte.md fixa. A recusa
foi de cor, nao de rosto. Este arquivo mede a mesma coisa antes e depois de uma trava de
saturacao, no recorte exato que o painel de diplomacia usa (176x272), e monta a prancha de
comparacao com a placa de hoje ao lado.

Uso:
    python ferramentas/retratos/travar_sdxl.py
"""
import os

from PIL import Image, ImageDraw, ImageFont, ImageStat

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDAS = os.path.join(AQUI, "saidas")
DESTINO = os.path.join(SAIDAS, "teste-sdxl")
RAIZ = os.path.abspath(os.path.join(AQUI, "..", ".."))
PLACAS = os.path.join(RAIZ, "assets", "retratos")

LARGURA, ALTURA = 176, 272
ALVO = 48.0  # meio da faixa 28 a 68

ESTUDOS = [
    ("nasser", "nasser.png", "general_de_ferro.png"),
    ("hatshepsut", "hatshepsut.png", "rainha_do_rio.png"),
    ("pakal", "pakal.png", "arauto_do_templo.png"),
]


def recorte(im):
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
    hist = hsv.split()[1].histogram()
    total = float(sum(hist))
    gritando = sum(hist[64:]) / total * 100.0
    return saturacao, gritando


def travar(im, alvo=ALVO):
    hsv = im.convert("HSV")
    matiz, sat, valor = hsv.split()
    atual = ImageStat.Stat(hsv).mean[1]
    fator = alvo / atual if atual > 0.5 else 1.0
    nova = sat.point(lambda x: min(255, int(round(x * fator))))
    return Image.merge("HSV", (matiz, nova, valor)).convert("RGB")


def main():
    os.makedirs(DESTINO, exist_ok=True)
    fonte = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 17)
    titulo_fonte = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 22)
    linhas = []
    for nome, arquivo, placa in ESTUDOS:
        caminho = os.path.join(SAIDAS, arquivo)
        if not os.path.exists(caminho):
            print("falta %s" % caminho)
            continue
        with Image.open(caminho) as bruto:
            antes = recorte(bruto)
        depois = travar(antes)
        depois.save(os.path.join(DESTINO, "travado_%s.png" % nome))
        sa, ga = medidas(antes)
        sd, gd = medidas(depois)
        linha = {"id": nome, "antes": round(sa, 1), "depois": round(sd, 1),
                 "gritando_antes": round(ga, 1), "gritando_depois": round(gd, 1),
                 "placa": placa}
        linhas.append((linha, antes, depois))

    coluna = LARGURA + 20
    topo = 92
    largura_prancha = coluna * 4 + 20
    altura_prancha = topo + len(linhas) * (ALTURA + 46) + 30
    prancha = Image.new("RGB", (largura_prancha, altura_prancha), (24, 22, 20))
    desenho = ImageDraw.Draw(prancha)
    desenho.text((20, 18), "SDXL na placa do jogo, 176x272", font=titulo_fonte, fill=(232, 224, 208))
    desenho.text((20, 50), "original, travado na faixa 28 a 68, e a placa de hoje",
                 font=fonte, fill=(170, 160, 146))
    for i, (titulo, _, _) in enumerate([("original", 0, 0), ("travado", 0, 0), ("placa de hoje", 0, 0)]):
        desenho.text((20 + i * coluna, topo - 26), titulo, font=fonte, fill=(170, 160, 146))

    for j, (dados, antes, depois) in enumerate(linhas):
        y = topo + j * (ALTURA + 46)
        prancha.paste(antes, (20, y))
        prancha.paste(depois, (20 + coluna, y))
        caminho_placa = os.path.join(PLACAS, dados["placa"])
        if os.path.exists(caminho_placa):
            with Image.open(caminho_placa) as placa:
                prancha.paste(recorte(placa), (20 + coluna * 2, y))
        desenho.text((20, y + ALTURA + 6),
                     "%s  s=%.1f  alto=%.0f%%" % (dados["id"], dados["antes"], dados["gritando_antes"]),
                     font=fonte, fill=(206, 196, 178))
        desenho.text((20 + coluna, y + ALTURA + 6),
                     "s=%.1f  alto=%.0f%%" % (dados["depois"], dados["gritando_depois"]),
                     font=fonte, fill=(216, 206, 186))
        print("PLACA %s antes s=%.1f depois s=%.1f gritando %.0f%% -> %.0f%%"
              % (dados["id"], dados["antes"], dados["depois"],
                 dados["gritando_antes"], dados["gritando_depois"]))

    # A mesma comparacao no tamanho em que a placa aparece no painel: 168 px de altura.
    escala = 168.0 / ALTURA
    pequena = prancha.resize((int(prancha.width * escala), int(prancha.height * escala)),
                             Image.LANCZOS)
    prancha.save(os.path.join(DESTINO, "prancha_sdxl.png"))
    pequena.save(os.path.join(DESTINO, "prancha_sdxl_168.png"))
    print("prancha %s" % os.path.join(DESTINO, "prancha_sdxl.png"))
    print("prancha pequena %s" % os.path.join(DESTINO, "prancha_sdxl_168.png"))


principal = main

if __name__ == "__main__":
    main()
