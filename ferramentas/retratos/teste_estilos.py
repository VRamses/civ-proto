"""Compara tres tratamentos de duas tintas no tamanho em que a placa desenha (168 px).

O lote que ja esta em assets/retratos usa retícula de Bayer 8x8 pintada em 512 px; a placa
encolhe para 168 px e a retícula vira uma grade visível de 2 a 3 px, como o zoom de
07/12/2026 mostrou. Esta prova gera as alternativas no mesmo enquadramento e amplia cada uma
para 672 px com vizinho mais próximo, que e o jeito de ver o pixel que o jogador vê.

Uso: python ferramentas/retratos/teste_estilos.py
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from duas_tintas import COR_TEXTO, FONTE, PAPEL, TINTA, TINTA_CLARA, baier

RAIZ = Path(__file__).resolve().parents[2]
QUADS = RAIZ / "ferramentas" / "retratos" / "saidas" / "lote" / "quads"
SAIDA = RAIZ / "ferramentas" / "retratos" / "saidas" / "lote" / "estilos.png"

PLACA = 168
IDS = ["rainha_do_rio", "general_de_ferro", "forjador_do_vale"]


def contraste(cinza: np.ndarray) -> np.ndarray:
    baixo, alto = np.percentile(cinza, 2), np.percentile(cinza, 98)
    return np.clip((cinza - baixo) / max(alto - baixo, 1e-3), 0.0, 1.0)


def rampa(img: Image.Image) -> Image.Image:
    # Sem retícula: o claro vira papel e o escuro vira tinta, com a tinta clara no meio.
    lado = img.width
    cinza = 1.0 - contraste(np.asarray(img.convert("L"), dtype=np.float32) / 255.0)
    escuro = cinza[..., None]
    claro = 1.0 - escuro
    saida = PAPEL * claro + TINTA * escuro
    meio = 1.0 - np.abs(cinza - 0.5) * 2.0
    saida = saida * (1.0 - meio[..., None] * 0.35) + TINTA_CLARA * (meio[..., None] * 0.35)
    return Image.fromarray(np.clip(saida, 0, 255).astype(np.uint8), "RGB")


def degraus(img: Image.Image, niveis: int) -> Image.Image:
    # Posteriza em poucos degraus entre as duas tintas: sem retícula e sem grade.
    lado = img.width
    cinza = 1.0 - contraste(np.asarray(img.convert("L"), dtype=np.float32) / 255.0)
    passo = np.floor(cinza * (niveis - 1) + 0.5) / (niveis - 1)
    saida = PAPEL * (1.0 - passo[..., None]) + TINTA * passo[..., None]
    return Image.fromarray(np.clip(saida, 0, 255).astype(np.uint8), "RGB")


def reticula(img: Image.Image, celula: int) -> Image.Image:
    lado = img.width
    cinza = contraste(np.asarray(img.convert("L"), dtype=np.float32) / 255.0)
    matriz = baier(lado) if celula == 8 else np.tile(baier(8)[::2, ::2], (lado // 4 + 1, lado // 4 + 1))[:lado, :lado]
    valor = (1.0 - cinza) * 2.0 + matriz
    saida = np.zeros((lado, lado, 3), dtype=np.float32)
    saida[valor < 1.0] = PAPEL
    saida[(valor >= 1.0) & (valor < 2.0)] = TINTA_CLARA
    saida[valor >= 2.0] = TINTA
    return Image.fromarray(saida.astype(np.uint8), "RGB")


ESTILOS = [
    ("retícula 8x8", lambda im: reticula(im, 8)),
    ("retícula 4x4", lambda im: reticula(im, 4)),
    ("degraus 6", lambda im: degraus(im, 6)),
    ("rampa lisa", rampa),
]

AMPLIACAO = 4
CELULA = PLACA * AMPLIACAO + 24


def main() -> None:
    folha = Image.new("RGB", (len(ESTILOS) * CELULA + 24, (CELULA + 16) * len(IDS) + 24),
                      (245, 238, 224))
    desenho = ImageDraw.Draw(folha)
    for coluna, (rotulo, tratar) in enumerate(ESTILOS):
        desenho.text((12 + coluna * CELULA, 6), rotulo, font=FONTE, fill=COR_TEXTO)
    for linha, ident in enumerate(IDS):
        original = Image.open(QUADS / f"{ident}.png").convert("RGB")
        for coluna, (_, tratar) in enumerate(ESTILOS):
            cheio = tratar(original)
            # O jogo desenha 512 px dentro de 168 px: encolher e depois ampliar de volta mostra
            # exatamente o pixel que sobra na placa.
            pequeno = cheio.resize((PLACA, PLACA), Image.LANCZOS)
            ampliado = pequeno.resize((PLACA * AMPLIACAO, PLACA * AMPLIACAO), Image.NEAREST)
            x = 12 + coluna * CELULA
            y = 28 + linha * (CELULA + 16)
            folha.paste(ampliado, (x, y))
            desenho.text((x, y + PLACA * AMPLIACAO + 2), ident, font=FONTE, fill=COR_TEXTO)
    folha.save(SAIDA)
    print(f"estilos {SAIDA} {folha.width}x{folha.height}")


if __name__ == "__main__":
    main()
