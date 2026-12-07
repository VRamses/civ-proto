# -*- coding: utf-8 -*-
"""Candidatos de base: gera o mesmo lider com varias sementes e monta a folha de escolha.

Serve quando a base aprovada sai errada (chapeu que nao devia existir, rosto velho, adorno
virando caricatura) e a frase do pedido ja foi corrigida: aqui se varre a semente, nao a
frase. Nao toca em assets/retratos nem no lote: escreve em saidas/expressoes/candidatos.

Uso:
    python ferramentas/retratos/refazer_base.py reformador_do_reino 4313 4413 4513
    python ferramentas/retratos/refazer_base.py reformador_do_reino 4313 --extra="no hat, "
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from lote_expressoes import LIDERES, PREFIXO, quadrado  # noqa: E402
from ensaio_humor import chamar  # noqa: E402
from duas_tintas import duas_tintas  # noqa: E402

SAIDA = os.path.join(AQUI, "saidas", "expressoes", "candidatos")
PAPEL = (245, 238, 224)


def main():
    ident = sys.argv[1]
    extra = ""
    sementes = []
    for argumento in sys.argv[2:]:
        if argumento.startswith("--extra="):
            extra = argumento.split("=", 1)[1]
        else:
            sementes.append(int(argumento))
    assunto, _ = LIDERES[ident]
    os.makedirs(SAIDA, exist_ok=True)
    feitas = []
    for semente in sementes:
        bruto = os.path.join(SAIDA, "%s_%d_bruto.png" % (ident, semente))
        chapa = os.path.join(SAIDA, "%s_%d.png" % (ident, semente))
        segundos = chamar(extra + PREFIXO + assunto, semente, bruto)
        if segundos is None:
            continue
        quadrado(bruto, chapa)
        print("CANDIDATO %s %d %.1fs" % (ident, semente, segundos), flush=True)
        feitas.append((semente, chapa))
    if not feitas:
        print("nenhum candidato")
        return
    lado = 420
    margem = 20
    titulo = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 22)
    rotulo = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 16)
    folha = Image.new("RGB", (margem * 2 + lado * len(feitas), margem * 2 + 40 + lado + 26),
                      PAPEL)
    desenho = ImageDraw.Draw(folha)
    desenho.text((margem, margem), "%s, candidatos de rosto parado" % ident,
                 font=titulo, fill=(31, 25, 20))
    for indice, (semente, caminho) in enumerate(feitas):
        x = margem + indice * lado
        y = margem + 40
        with Image.open(caminho) as imagem:
            folha.paste(duas_tintas(imagem.convert("RGB")).resize((lado, lado), Image.LANCZOS),
                        (x, y))
        desenho.rectangle([x, y, x + lado, y + lado], outline=(120, 106, 88))
        desenho.text((x, y + lado + 4), "semente %d" % semente, font=rotulo, fill=(31, 25, 20))
    destino = os.path.join(SAIDA, "%s_candidatos.png" % ident)
    folha.save(destino)
    print("folha %s" % destino)


if __name__ == "__main__":
    main()
