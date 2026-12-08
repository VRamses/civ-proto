# -*- coding: utf-8 -*-
"""Regua para medir o queixo: o bruto com linhas de 50 em 50 px a partir de 500.

Serve uma vez: ler o queixo de cada um dos dezesseis a olho, com numero na linha, e guardar o
resultado em QUEIXO_MEDIDO dentro do enquadrar.py. Deteccao automatica de queixo no bruto nao
deu conta (o colar e a barba escurecem a mesma faixa do pescoco), e o queixo digitado erra so
para baixo, que e o lado seguro: encolhe o busto, nunca corta.

Uso: python ferramentas/retratos/regua_do_queixo.py
"""
from __future__ import annotations

import os
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from enquadrar import brutos_da_base, bruto_da_base_refeita  # noqa: E402

FOLHA = os.path.join(AQUI, "saidas", "lote", "regua_do_queixo.png")
FONTE = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 18)
LARGURA = 240
TOPO = 200
BASE = 1100


def main():
    fontes = brutos_da_base()
    for ident in ("imperador_do_estandarte", "presidente_da_lua", "reformador_do_reino",
                  "peregrino_do_sal", "voz_das_aldeias"):
        nova = bruto_da_base_refeita(ident)
        if nova:
            fontes[ident] = nova
    ids = sorted(fontes)
    colunas = 4
    linhas = (len(ids) + colunas - 1) // colunas
    altura_celula = (BASE - TOPO) + 40
    folha = Image.new("RGB", (colunas * (LARGURA + 60) + 20, linhas * (altura_celula + 24) + 20),
                      (245, 238, 224))
    desenho = ImageDraw.Draw(folha)
    for indice, ident in enumerate(ids):
        coluna = indice % colunas
        linha = indice // colunas
        x = 20 + coluna * (LARGURA + 60)
        y = 20 + linha * (altura_celula + 24)
        with Image.open(fontes[ident]) as bruto:
            recorte = bruto.convert("RGB").crop((0, TOPO, bruto.width, BASE))
        recorte = recorte.resize((LARGURA, altura_celula), Image.LANCZOS)
        folha.paste(recorte, (x, y))
        escala = altura_celula / float(BASE - TOPO)
        for marca in range(TOPO, BASE + 1, 50):
            py = y + int((marca - TOPO) * escala)
            desenho.line([(x, py), (x + 8, py)], fill=(200, 40, 40), width=1)
            desenho.text((x + 10, py - 9), str(marca), font=FONTE, fill=(200, 40, 40))
        desenho.text((x, y + altura_celula + 2), ident, font=FONTE, fill=(31, 25, 20))
    folha.save(FOLHA)
    print("regua %s %dx%d" % (FOLHA, folha.width, folha.height))


if __name__ == "__main__":
    main()
