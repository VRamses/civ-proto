"""Prancha de conferencia dos 16 retratos gerados no lote.

Le os quadrados de `saidas/lote/quads/` (512 px, ja com a cor travada) e monta uma folha
unica em papel creme com cada lider no tamanho real do painel de diplomacia (168 px) e no
tamanho do cartao de escolha de partida (62 px), porque e nesses dois que o dono vai julgar.
Nao escreve em assets/retratos: a prancha existe para ele aprovar antes da troca.

Uso: python ferramentas/retratos/prancha.py
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parents[2]
LOTE = RAIZ / "ferramentas" / "retratos" / "saidas" / "lote"
QUADS = LOTE / "quads"
SAIDA = LOTE / "prancha.png"

PAPEL = (245, 238, 224)
FUNDO = (232, 221, 202)
TINTA = (31, 25, 20)
FRACO = (120, 106, 88)

CELULA_L = 400
CELULA_A = 560
COLUNAS = 4
MARGEM = 24

FONTE_NOME = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 26)
FONTE_TITULO = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 18)
FONTE_MIOLO = ImageFont.truetype(r"C:\Windows\Fonts\consola.ttf", 15)


def lideres() -> list[dict]:
    with open(RAIZ / "data" / "sim" / "lideres.json", encoding="utf-8") as f:
        return json.load(f)


def recorte(img: Image.Image, lado: int) -> Image.Image:
    # A placa do HUD desenha o retrato com recorte de topo (hud.gd:336-338), entao a
    # miniatura sai do mesmo jeito que o jogo vai mostrar.
    return img.convert("RGBA").resize((lado, lado), Image.LANCZOS)


def main() -> None:
    lista = lideres()
    linhas = (len(lista) + COLUNAS - 1) // COLUNAS
    prancha = Image.new("RGB", (COLUNAS * CELULA_L + MARGEM * 2,
                                linhas * CELULA_A + MARGEM * 2), FUNDO)
    desenho = ImageDraw.Draw(prancha)
    for indice, lider in enumerate(lista):
        ident = str(lider["id"])
        caminho = QUADS / f"{ident}.png"
        if not caminho.exists():
            print(f"FALTA {ident}")
            continue
        original = Image.open(caminho)
        coluna = indice % COLUNAS
        linha = indice // COLUNAS
        x = MARGEM + coluna * CELULA_L
        y = MARGEM + linha * CELULA_A

        grande = recorte(original, 168)
        fundo_grande = Image.new("RGBA", (168, 168), PAPEL + (255,))
        fundo_grande.alpha_composite(grande)
        prancha.paste(fundo_grande.convert("RGB"), (x + 16, y + 16))
        desenho.rectangle([x + 15, y + 15, x + 184, y + 184], outline=TINTA)

        pequeno = recorte(original, 62)
        fundo_pequeno = Image.new("RGBA", (62, 62), PAPEL + (255,))
        fundo_pequeno.alpha_composite(pequeno)
        prancha.paste(fundo_pequeno.convert("RGB"), (x + 208, y + 16))
        desenho.rectangle([x + 207, y + 15, x + 270, y + 78], outline=TINTA)

        desenho.text((x + 208, y + 96), "62", font=FONTE_MIOLO, fill=FRACO)
        desenho.text((x + 16, y + 200), str(lider["nome"]), font=FONTE_NOME, fill=TINTA)
        desenho.text((x + 16, y + 234), str(lider["titulo"]), font=FONTE_TITULO, fill=TINTA)
        desenho.text((x + 16, y + 262), f"{ident}  {lider['povo']}",
                     font=FONTE_MIOLO, fill=FRACO)
        desenho.text((x + 16, y + 284), f"adorno: {lider['adorno']}",
                     font=FONTE_MIOLO, fill=FRACO)

    prancha.save(SAIDA)
    print(f"prancha {SAIDA} {prancha.width}x{prancha.height}")


if __name__ == "__main__":
    main()
