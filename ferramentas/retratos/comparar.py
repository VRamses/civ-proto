"""Comparacao lado a lado: retrato que esta no jogo hoje e o novo do lote.

Cada linha traz o PNG de `assets/retratos/<id>.png` (o que o HUD desenha hoje) e o quadrado
novo de `saidas/lote/quads/<id>.png`, no tamanho do arquivo, sem reamostrar, para julgar
traco e enquadramento. Uso: python ferramentas/retratos/comparar.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parents[2]
QUADS = RAIZ / "ferramentas" / "retratos" / "saidas" / "lote" / "quads"
ATUAIS = RAIZ / "assets" / "retratos"
SAIDA = RAIZ / "ferramentas" / "retratos" / "saidas" / "lote" / "comparacao.png"

LADO = 512
FONTE = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 22)
TINTA = (31, 25, 20)
PAPEL = (245, 238, 224)

IDS = ["rainha_do_rio", "general_de_ferro", "forjador_do_vale", "patrono_das_artes"]


def main() -> None:
    folha = Image.new("RGB", (LADO * 2 + 96, (LADO + 48) * len(IDS)), PAPEL)
    desenho = ImageDraw.Draw(folha)
    for linha, ident in enumerate(IDS):
        y = linha * (LADO + 48)
        for coluna, pasta in enumerate((ATUAIS, QUADS)):
            caminho = pasta / f"{ident}.png"
            x = 32 + coluna * (LADO + 32)
            if not caminho.exists():
                desenho.text((x, y + 200), "falta", font=FONTE, fill=TINTA)
                continue
            img = Image.open(caminho).convert("RGB").resize((LADO, LADO), Image.LANCZOS)
            folha.paste(img, (x, y + 36))
            rotulo = "no jogo" if coluna == 0 else "lote novo"
            desenho.text((x, y + 8), f"{ident}  {rotulo}", font=FONTE, fill=TINTA)
    folha.save(SAIDA)
    print(f"comparacao {SAIDA} {folha.width}x{folha.height}")


if __name__ == "__main__":
    main()
