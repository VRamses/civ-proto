"""Prova de duas tintas: o mesmo retrato do lote reduzido a uma rampa de gravura.

O jogo desenha o PNG dentro da placa como um quadrado cheio (retrato.gd:142-147), por isso a
imagem pode ser opaca. Esta prova responde uma pergunta de gosto do dono: o retrato novo deve
entrar como pintura tonal ou reduzido as duas tintas da identidade atual (tinta escura
#1F1914, tinta clara #9B8C77 sobre papel #F5EEE0), com retícula ordenada para o degrade nao
virar mancha chapada.

Uso: python ferramentas/retratos/duas_tintas.py
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps

RAIZ = Path(__file__).resolve().parents[2]
QUADS = RAIZ / "ferramentas" / "retratos" / "saidas" / "lote" / "quads"
SAIDA = RAIZ / "ferramentas" / "retratos" / "saidas" / "lote" / "duas_tintas.png"

TINTA = np.array([31, 25, 20], dtype=np.float32)
TINTA_CLARA = np.array([155, 140, 119], dtype=np.float32)
PAPEL = np.array([245, 238, 224], dtype=np.float32)
# Luminancia (0 a 1) em que a tinta escura satura. Fixo de proposito: e o que faz duas chapas
# do mesmo lider terem o mesmo peso de traco quando a placa troca com a relacao.
NIVEL_DA_TINTA = 0.09
# Zona morta do fundo: o img2img deixa um pontilhado claro em volta da cabeca, que na placa de
# 168 px aparecia como uma caixa quadrada atras do rosto. Tudo que e mais claro que 7% de tinta
# vira papel puro; a sombra do rosto fica, o pontilhado do fundo sai.
ZONA_DO_FUNDO = 0.07

LADO = 512
IDS = ["rainha_do_rio", "general_de_ferro", "forjador_do_vale", "patrono_das_artes"]
FONTE = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 22)
COR_TEXTO = (31, 25, 20)


def baier(lado: int, tamanho: int = 4) -> np.ndarray:
    # Matriz de Bayer normalizada em 0..1: a retícula que segura o degrade com duas tintas.
    # O tamanho 4 e o que ficou bom na prova de estilos (teste_estilos.py): em 8x8, depois de a
    # placa encolher 512 px para 168 px, a retícula virava uma grade visível de 2 a 3 px.
    if tamanho == 8:
        base = np.array([[0, 32, 8, 40, 2, 34, 10, 42],
                         [48, 16, 56, 24, 50, 18, 58, 26],
                         [12, 44, 4, 36, 14, 46, 6, 38],
                         [60, 28, 52, 20, 62, 30, 54, 22],
                         [3, 35, 11, 43, 1, 33, 9, 41],
                         [51, 19, 59, 27, 49, 17, 57, 25],
                         [15, 47, 7, 39, 13, 45, 5, 37],
                         [63, 31, 55, 23, 61, 29, 53, 21]], dtype=np.float32) / 64.0
    else:
        base = np.array([[0, 8, 2, 10],
                         [12, 4, 14, 6],
                         [3, 11, 1, 9],
                         [15, 7, 13, 5]], dtype=np.float32) / 16.0
    passos = lado // tamanho + 1
    return np.tile(base, (passos, passos))[:lado, :lado]


def nivel_do_papel(cinza: np.ndarray) -> float:
    """Luminancia da borda do quadro: o fundo de cada chapa medida nela mesma.

    Percentil fixo (2/98) fazia duas coisas ruins: cada chapa ganhava contraste proprio, e a
    borda media saia de 201 a 229 nas dezesseis placas, ou seja as placas nao formavam
    conjunto. Ancorar no fundo de cada uma deixa o papel identico nas 64 e ancora a tinta no
    mesmo nivel de referencia.
    """
    faixa = max(2, cinza.shape[0] // 40)
    borda = np.concatenate([cinza[:faixa, :].ravel(),
                            cinza[-faixa:, :].ravel(),
                            cinza[:, :faixa].ravel(),
                            cinza[:, -faixa:].ravel()])
    return float(np.median(borda))


def duas_tintas(img: Image.Image, peso: float = 1.0) -> Image.Image:
    """Converte para as duas tintas. `peso` abaixo de 1 carrega mais tinta, acima alivia.

    O perfil estrito segura a expressao: a raiva aparece mais no vinco da testa e na boca
    fechada do que num sorriso, e a placa de 168 px come isso. O peso do traco da o degrau que
    falta sem mexer no papel nem na cor: a chapa de guerra sai com buril mais carregado, a de
    amizade com buril mais leve, e as duas continuam a mesma gravura.
    """
    cinza = np.asarray(img.convert("L").resize((LADO, LADO), Image.LANCZOS),
                       dtype=np.float32) / 255.0
    # Tudo que e mais claro que o fundo vira papel puro (o halo claro de alguns renders
    # aparecia como caixa em volta da cabeca); a tinta escura satura em NIVEL_DA_TINTA.
    papel = nivel_do_papel(cinza)
    escuro = np.clip((papel - cinza) / max(papel - NIVEL_DA_TINTA, 1e-3), 0.0, 1.0)
    escuro = np.clip((escuro - ZONA_DO_FUNDO) / (1.0 - ZONA_DO_FUNDO), 0.0, 1.0)
    if peso != 1.0:
        escuro = np.clip(escuro, 0.0, 1.0) ** max(peso, 1e-3)
    # Rampa de tres paradas sem retícula: papel, tinta clara no meio, tinta escura. A retícula
    # de Bayer (teste_estilos.py) ficou em grade visível quando a placa encolhe 512 px para
    # 168 px, e a rampa lisa não tem escala preferida: vale de 62 px a tela cheia.
    meio = np.clip(escuro * 2.0, 0.0, 1.0)
    ponta = np.clip((escuro - 0.5) * 2.0, 0.0, 1.0)
    saida = (PAPEL * (1.0 - meio[..., None]) + TINTA_CLARA * meio[..., None])
    saida = saida * (1.0 - ponta[..., None]) + TINTA * ponta[..., None]
    return Image.fromarray(np.clip(saida, 0, 255).astype(np.uint8), "RGB")


def main() -> None:
    folha = Image.new("RGB", (LADO * 2 + 96, (LADO + 48) * len(IDS)), (245, 238, 224))
    desenho = ImageDraw.Draw(folha)
    for linha, ident in enumerate(IDS):
        y = linha * (LADO + 48)
        original = Image.open(QUADS / f"{ident}.png")
        for coluna, (rotulo, img) in enumerate((("lote tonal", original.convert("RGB")),
                                                ("duas tintas", duas_tintas(original)))):
            x = 32 + coluna * (LADO + 32)
            folha.paste(img.resize((LADO, LADO), Image.LANCZOS), (x, y + 36))
            desenho.text((x, y + 8), f"{ident}  {rotulo}", font=FONTE, fill=COR_TEXTO)
    folha.save(SAIDA)
    print(f"duas tintas {SAIDA} {folha.width}x{folha.height}")


def exportar_todos() -> None:
    # Os 16 no formato que o jogo desenha: quadrado cheio de 512 px, uma imagem por lider.
    # A placa do HUD e um perfil virado para a esquerda em todos os 16 originais, entao quem
    # saiu virado para a direita e espelhado aqui: o espelho nao muda o rosto da gravura.
    espelhar = {"general_de_ferro", "guardia_do_bosque"}
    destino = QUADS.parent / "duas_tintas"
    destino.mkdir(exist_ok=True)
    for caminho in sorted(QUADS.glob("*.png")):
        bruto = Image.open(caminho)
        if caminho.stem in espelhar:
            bruto = ImageOps.mirror(bruto)
        duas_tintas(bruto).save(destino / caminho.name)
    print(f"exportados {len(list(destino.glob('*.png')))} em {destino}")

    folha = Image.new("RGB", (4 * 220, 4 * 260), (245, 238, 224))
    desenho = ImageDraw.Draw(folha)
    for indice, caminho in enumerate(sorted(destino.glob("*.png"))):
        x = 16 + (indice % 4) * 220
        y = 16 + (indice // 4) * 260
        folha.paste(Image.open(caminho).resize((168, 168), Image.LANCZOS), (x, y))
        desenho.text((x, y + 176), caminho.stem, font=FONTE, fill=COR_TEXTO)
    prancha = destino.parent / "prancha_duas_tintas.png"
    folha.save(prancha)
    print(f"prancha {prancha}")


if __name__ == "__main__":
    import sys

    if "--todos" in sys.argv:
        exportar_todos()
    else:
        main()
