# -*- coding: utf-8 -*-
"""Segunda passagem do piloto do SDXL: adorno na frente do pedido e um teste de gravura.

A primeira passagem perdeu justamente o que identifica o lider na placa pequena: o veu da
Hatshepsut e a coroa de louros do Cesar. O modelo priorizou o rosto porque o adorno estava no
fim da frase. Aqui o adorno abre o pedido, e um terceiro teste troca o oleo por gravura a buril,
que e a linguagem das placas de hoje.

Uso:
    python ferramentas/retratos/piloto_sdxl_v2.py
"""
import hashlib
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from piloto_sdxl import DESTINO, ESTILO, NEGATIVO, gerar  # noqa: E402
from travar_sdxl import ALTURA, LARGURA, medidas, recorte, travar  # noqa: E402

ESTILO_GRAVURA = ("hand tinted steel engraving, fine crosshatching, etched line work, sepia ink on "
                  "cream paper, restrained muted palette, low chroma, no gloss, head and shoulders, "
                  "three quarter view facing the viewer, ")

# chave: (assunto, semente, estilo)
VARIANTES = {
    "rainha_v2": (
        "a translucent linen veil with small gold beads over braided black hair, worn by Hatshepsut, "
        "ancient Egyptian pharaoh queen, 45 years old, slender face, warm light brown skin, dark "
        "brown eyes, pale linen dress, gold ornaments, calm and severe expression", 4201, ESTILO),
    "general_v2": (
        "a golden laurel wreath on the head of Julius Caesar, Roman general, 50 years old, lean and "
        "severe face, receding grey hair, pale tan skin, dark brown eyes, deep red embroidered wool "
        "toga, gold clasp, thin mouth", 4202, ESTILO),
    "general_gravura": (
        "a golden laurel wreath on the head of Julius Caesar, Roman general, 50 years old, lean and "
        "severe face, receding grey hair, deep red embroidered wool toga, thin mouth", 4202,
        ESTILO_GRAVURA),
}


def main():
    os.makedirs(DESTINO, exist_ok=True)
    fonte = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 17)
    titulo_fonte = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 22)
    registros = {}
    linhas = []
    for chave, (assunto, semente, estilo) in VARIANTES.items():
        bruto = os.path.join(DESTINO, "bruto_%s.png" % chave)
        if os.path.exists(bruto) and "--refazer" not in sys.argv:
            segundos = 0.0
        else:
            segundos = gerar(assunto, semente, bruto, estilo)
            if segundos is None:
                continue
        with Image.open(bruto) as im:
            antes = recorte(im)
        depois = travar(antes)
        depois.save(os.path.join(DESTINO, "travado_%s.png" % chave))
        sa, ga = medidas(antes)
        sd, gd = medidas(depois)
        with open(bruto, "rb") as arquivo:
            sha = hashlib.sha256(arquivo.read()).hexdigest()
        registros[chave] = {"arquivo": bruto.replace("\\", "/"), "sha256": sha,
                            "semente": semente, "segundos": segundos, "assunto": assunto,
                            "gravura": estilo == ESTILO_GRAVURA,
                            "saturacao_bruta": round(sa, 1), "saturacao_travada": round(sd, 1),
                            "acima_de_25_bruta": round(ga, 1), "acima_de_25_travada": round(gd, 1)}
        print("V2 %-16s %5.1fs s=%.1f -> %.1f alto=%.0f%% -> %.0f%%"
              % (chave, segundos or 0.0, sa, sd, ga, gd))
        linhas.append((chave, antes, depois))

    coluna = LARGURA + 24
    topo = 96
    prancha = Image.new("RGB", (coluna * 2 + 24, topo + len(linhas) * (ALTURA + 50) + 30),
                        (24, 22, 20))
    desenho = ImageDraw.Draw(prancha)
    desenho.text((20, 18), "Segunda passagem: adorno na frente", font=titulo_fonte,
                 fill=(232, 224, 208))
    desenho.text((20, 52), "bruto e travado, no recorte de 176x272 do painel", font=fonte,
                 fill=(170, 160, 146))
    for i, rotulo in enumerate(["bruto", "travado"]):
        desenho.text((20 + i * coluna, topo - 26), rotulo, font=fonte, fill=(170, 160, 146))
    for j, (chave, antes, depois) in enumerate(linhas):
        y = topo + j * (ALTURA + 50)
        prancha.paste(antes, (20, y))
        prancha.paste(depois, (20 + coluna, y))
        dados = registros[chave]
        desenho.text((20, y + ALTURA + 6), "%s  s=%.1f" % (chave, dados["saturacao_bruta"]),
                     font=fonte, fill=(206, 196, 178))
        desenho.text((20 + coluna, y + ALTURA + 6), "s=%.1f" % dados["saturacao_travada"],
                     font=fonte, fill=(216, 206, 186))
    prancha.save(os.path.join(DESTINO, "prancha_piloto_v2.png"))
    escala = 168.0 / ALTURA
    prancha.resize((int(prancha.width * escala), int(prancha.height * escala)),
                   Image.LANCZOS).save(os.path.join(DESTINO, "prancha_piloto_v2_168.png"))
    with open(os.path.join(DESTINO, "piloto_v2.json"), "w", encoding="utf-8",
              newline="\n") as arquivo:
        json.dump({"variantes": registros}, arquivo, ensure_ascii=False, indent=1)
    print("prancha %s" % os.path.join(DESTINO, "prancha_piloto_v2.png"))


if __name__ == "__main__":
    main()
