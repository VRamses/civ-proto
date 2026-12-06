# -*- coding: utf-8 -*-
"""Terceira passagem: gravura a buril, de perfil, nos tres lideres.

A segunda passagem mostrou que o oleo perde a identidade (veu, coroa de louros) e que a gravura
segura o adorno e combina com a placa de hoje, que e silhueta de perfil. Aqui os tres saem em
gravura, de perfil, com o adorno escrito na primeira frase do pedido.

Uso:
    python ferramentas/retratos/piloto_sdxl_v3.py
"""
import hashlib
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from piloto_sdxl import DESTINO, gerar  # noqa: E402
from piloto_sdxl_v2 import ESTILO_GRAVURA  # noqa: E402
from travar_sdxl import ALTURA, LARGURA, medidas, recorte, travar  # noqa: E402

PLACAS = os.path.abspath(os.path.join(AQUI, "..", "..", "assets", "retratos"))

# id: (assunto, semente)
LIDERES = {
    "rainha_do_rio": (
        "tall Egyptian headdress with a uraeus cobra and a translucent veil over braided black hair, "
        "worn by Hatshepsut, pharaoh queen, 45 years old, warm light brown skin, gold collar "
        "necklace, pale linen dress", 4301),
    "general_de_ferro": (
        "a golden laurel wreath on the head of Julius Caesar, Roman general, 50 years old, lean "
        "severe face, receding grey hair, deep red embroidered wool toga, gold clasp", 4302),
    "pai_dos_pobres": (
        "a dark felt fedora with a wide brim on the head of Getulio Vargas, Brazilian statesman, "
        "55 years old, full round face, light brown skin, thin moustache, dark wool suit, white "
        "shirt collar, gold tie pin", 4303),
}


def main():
    os.makedirs(DESTINO, exist_ok=True)
    fonte = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 17)
    titulo_fonte = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 22)
    registros = {}
    linhas = []
    for lider, (assunto, semente) in LIDERES.items():
        assunto = "strict side profile facing left, head and shoulders, " + assunto
        bruto = os.path.join(DESTINO, "bruto_gravura_%s.png" % lider)
        if os.path.exists(bruto) and "--refazer" not in sys.argv:
            segundos = 0.0
        else:
            segundos = gerar(assunto, semente, bruto, ESTILO_GRAVURA)
            if segundos is None:
                continue
        with Image.open(bruto) as im:
            antes = recorte(im)
        depois = travar(antes)
        depois.save(os.path.join(DESTINO, "gravura_%s.png" % lider))
        sa, ga = medidas(antes)
        sd, gd = medidas(depois)
        with open(bruto, "rb") as arquivo:
            sha = hashlib.sha256(arquivo.read()).hexdigest()
        registros[lider] = {"arquivo": bruto.replace("\\", "/"), "sha256": sha,
                            "semente": semente, "segundos": segundos, "assunto": assunto,
                            "saturacao_bruta": round(sa, 1), "saturacao_travada": round(sd, 1),
                            "acima_de_25_bruta": round(ga, 1), "acima_de_25_travada": round(gd, 1)}
        print("V3 %-16s %5.1fs s=%.1f -> %.1f alto=%.0f%% -> %.0f%%"
              % (lider, segundos or 0.0, sa, sd, ga, gd))
        linhas.append((lider, antes, depois))

    coluna = LARGURA + 24
    topo = 96
    prancha = Image.new("RGB", (coluna * 3 + 24, topo + len(linhas) * (ALTURA + 50) + 30),
                        (24, 22, 20))
    desenho = ImageDraw.Draw(prancha)
    desenho.text((20, 18), "Gravura de perfil nos tres lideres", font=titulo_fonte,
                 fill=(232, 224, 208))
    desenho.text((20, 52), "bruto, travado, e a placa de hoje", font=fonte, fill=(170, 160, 146))
    for i, rotulo in enumerate(["bruto", "travado", "placa de hoje"]):
        desenho.text((20 + i * coluna, topo - 26), rotulo, font=fonte, fill=(170, 160, 146))
    for j, (lider, antes, depois) in enumerate(linhas):
        y = topo + j * (ALTURA + 50)
        prancha.paste(antes, (20, y))
        prancha.paste(depois, (20 + coluna, y))
        caminho_placa = os.path.join(PLACAS, "%s.png" % lider)
        if os.path.exists(caminho_placa):
            with Image.open(caminho_placa) as placa:
                prancha.paste(recorte(placa), (20 + coluna * 2, y))
        dados = registros[lider]
        desenho.text((20, y + ALTURA + 6), "%s  s=%.1f" % (lider, dados["saturacao_bruta"]),
                     font=fonte, fill=(206, 196, 178))
        desenho.text((20 + coluna, y + ALTURA + 6), "s=%.1f" % dados["saturacao_travada"],
                     font=fonte, fill=(216, 206, 186))
    prancha.save(os.path.join(DESTINO, "prancha_gravura.png"))
    escala = 168.0 / ALTURA
    prancha.resize((int(prancha.width * escala), int(prancha.height * escala)),
                   Image.LANCZOS).save(os.path.join(DESTINO, "prancha_gravura_168.png"))
    with open(os.path.join(DESTINO, "piloto_v3.json"), "w", encoding="utf-8",
              newline="\n") as arquivo:
        json.dump({"lideres": registros}, arquivo, ensure_ascii=False, indent=1)
    print("prancha %s" % os.path.join(DESTINO, "prancha_gravura.png"))


if __name__ == "__main__":
    main()
