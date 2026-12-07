# -*- coding: utf-8 -*-
"""Folhas de conferencia das expressoes: os dezesseis em quatro rostos, e as bases refeitas.

Le `saidas/expressoes/duas_tintas/` (512 px, duas tintas, mesmo recorte do jogo) e monta:

  folha_humores_1.png / folha_humores_2.png   oito lideres por folha, quatro humores lado a
                                              lado no tamanho real da placa (168 px)
  folha_bases.png                             as cinco bases refeitas no tamanho do cartao
                                              grande (512 px), para julgar o rosto de perto

Nao escreve em assets/retratos: folha existe para o dono aprovar antes da troca.

Uso: python ferramentas/retratos/folha_de_humores.py
"""
from __future__ import annotations

import json
import os
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[1]
SAIDA = AQUI / "saidas" / "expressoes"
TINTAS = SAIDA / "duas_tintas"
DESTINO = RAIZ / "assets" / "retratos"

PAPEL = (245, 238, 224)
TINTA = (31, 25, 20)
FRACO = (120, 106, 88)

FONTE_NOME = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 24)
FONTE_ROTULO = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 17)

HUMORES = ["base", "raiva", "desconfiado", "amigo"]
NOME_DO_HUMOR = {
    "base": "rosto parado",
    "raiva": "raiva (guerra, hostil)",
    "desconfiado": "desconfiado (cauteloso)",
    "amigo": "amigo (cordial, aliado)",
}

BASES_A_REFAZER = [
    "imperador_do_estandarte",
    "presidente_da_lua",
    "reformador_do_reino",
    "peregrino_do_sal",
    "voz_das_aldeias",
]

LADO_DA_PLACA = 168
LADO_GRANDE = 512
COLUNA = 210
LINHA = 250
MARGEM = 26


def titulos() -> dict:
    with open(RAIZ / "data" / "sim" / "lideres.json", encoding="utf-8") as arquivo:
        return {lider["id"]: str(lider.get("titulo", "")) for lider in json.load(arquivo)}


def foto(chave: str) -> Image.Image | None:
    """Chapa do lote novo; a base das onze nao refeitas vem da placa ja instalada."""
    instalada = DESTINO / ("%s.png" % chave.replace("__base", ""))
    for caminho in (TINTAS / ("%s.png" % chave), DESTINO / ("%s.png" % chave), instalada):
        if os.path.exists(caminho):
            return Image.open(caminho).convert("RGB")
    return None


def folha_dos_humores(ids: list[str], destino: Path, numero: int) -> None:
    nomes = titulos()
    # Faixa de titulo de 76 px: com 46 o titulo de 24 px encostava no rotulo da primeira coluna.
    largura = MARGEM * 2 + 300 + COLUNA * len(HUMORES)
    altura = MARGEM * 2 + 76 + LINHA * len(ids)
    folha = Image.new("RGB", (largura, altura), PAPEL)
    desenho = ImageDraw.Draw(folha)
    desenho.text((MARGEM, MARGEM), "Expressoes dos lideres, %d de 2" % numero,
                 font=FONTE_NOME, fill=TINTA)
    for coluna, humor in enumerate(HUMORES):
        x = MARGEM + 300 + coluna * COLUNA
        desenho.text((x, MARGEM + 36), NOME_DO_HUMOR[humor], font=FONTE_ROTULO, fill=FRACO)
    for linha, ident in enumerate(ids):
        y = MARGEM + 76 + linha * LINHA
        titulo = nomes.get(ident, ident)
        pessoa = titulo.split(",")[0]
        desenho.text((MARGEM, y + 8), pessoa, font=FONTE_NOME, fill=TINTA)
        desenho.text((MARGEM, y + 40), ident, font=FONTE_ROTULO, fill=FRACO)
        for coluna, humor in enumerate(HUMORES):
            chave = "%s__base" % ident if humor == "base" else "%s__%s" % (ident, humor)
            imagem = foto(chave)
            x = MARGEM + 300 + coluna * COLUNA
            if imagem is None:
                desenho.rectangle([x, y, x + LADO_DA_PLACA, y + LADO_DA_PLACA],
                                  outline=FRACO)
                desenho.text((x + 8, y + LADO_DA_PLACA + 4), "falta", font=FONTE_ROTULO,
                             fill=FRACO)
                continue
            folha.paste(imagem.resize((LADO_DA_PLACA, LADO_DA_PLACA), Image.LANCZOS), (x, y))
            desenho.rectangle([x, y, x + LADO_DA_PLACA, y + LADO_DA_PLACA], outline=FRACO)
    folha.save(destino)
    print("folha %s %dx%d" % (destino, largura, altura))


def folha_das_bases(destino: Path) -> None:
    nomes = titulos()
    lado = LADO_GRANDE
    largura = MARGEM * 2 + lado * 3
    altura = MARGEM * 2 + 46 + (lado + 40) * 2
    folha = Image.new("RGB", (largura, altura), PAPEL)
    desenho = ImageDraw.Draw(folha)
    desenho.text((MARGEM, MARGEM), "Os quatro ruins refeitos e a Maya nova, rosto parado",
                 font=FONTE_NOME, fill=TINTA)
    for indice, ident in enumerate(BASES_A_REFAZER):
        coluna = indice % 3
        linha = indice // 3
        x = MARGEM + coluna * lado
        y = MARGEM + 46 + linha * (lado + 40)
        imagem = foto("%s__base" % ident)
        if imagem is None:
            desenho.rectangle([x, y, x + lado, y + lado], outline=FRACO)
            continue
        folha.paste(imagem.resize((lado, lado), Image.LANCZOS), (x, y))
        desenho.rectangle([x, y, x + lado, y + lado], outline=FRACO)
        desenho.text((x, y + lado + 6), "%s (%s)" % (nomes.get(ident, "").split(",")[0], ident),
                     font=FONTE_ROTULO, fill=TINTA)
    folha.save(destino)
    print("folha %s %dx%d" % (destino, largura, altura))


def main() -> None:
    if not TINTAS.exists():
        print("sem duas_tintas: rode lote_expressoes.py --exportar antes")
        return
    with open(RAIZ / "data" / "sim" / "lideres.json", encoding="utf-8") as arquivo:
        ids = [lider["id"] for lider in json.load(arquivo)]
    ids.sort()
    mid = (len(ids) + 1) // 2
    folha_dos_humores(ids[:mid], SAIDA / "folha_humores_1.png", 1)
    folha_dos_humores(ids[mid:], SAIDA / "folha_humores_2.png", 2)
    folha_das_bases(SAIDA / "folha_bases.png")


if __name__ == "__main__":
    main()
