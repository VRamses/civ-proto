# -*- coding: utf-8 -*-
"""Gera a imagem de abertura do jogo (substitui o logo do Godot).

Uso: python -X utf8 ferramentas\gerar_abertura.py

A imagem sai em icone/Abertura.png, 1600x900, e o projeto aponta para ela em
project.godot (application/boot_splash/image). O fundo repete a cor de
boot_splash/bg_color, então a troca para o menu não pisca outra cor.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parent.parent
ICONE = RAIZ / "icone" / "CivProto.png"
SAIDA = RAIZ / "icone" / "Abertura.png"

LARGURA, ALTURA = 1600, 900
FUNDO_TOPO = (11, 15, 19)
FUNDO_BASE = (26, 34, 42)
MARCA = (244, 240, 230)

FONTES = [
    Path(r"C:\Windows\Fonts\georgia.ttf"),
    Path(r"C:\Windows\Fonts\constantia.ttf"),
    Path(r"C:\Windows\Fonts\segoeui.ttf"),
]


def fundo() -> Image.Image:
    img = Image.new("RGB", (LARGURA, ALTURA), FUNDO_TOPO)
    d = ImageDraw.Draw(img)
    for y in range(ALTURA):
        f = y / (ALTURA - 1)
        cor = tuple(round(a + (b - a) * f) for a, b in zip(FUNDO_TOPO, FUNDO_BASE))
        d.line([(0, y), (LARGURA, y)], fill=cor)
    return img


def marca(img: Image.Image) -> None:
    # O PNG do ícone é traço claro sobre fundo escuro, não tem transparência. Aqui a
    # luminância vira máscara, então só o traço entra na imagem de abertura, sem o quadrado.
    lado = 300
    brilho = Image.open(ICONE).convert("L").resize((lado, lado), Image.LANCZOS)
    mascara = brilho.point(lambda v: 0 if v < 40 else min(255, int((v - 40) * 255 / 215)))
    camada = Image.new("RGBA", (lado, lado), MARCA + (255,))
    x = (LARGURA - lado) // 2
    y = 430 - lado // 2
    img.paste(camada, (x, y), mascara)


def fonte(tamanho: int) -> ImageFont.FreeTypeFont:
    for cam in FONTES:
        if cam.exists():
            return ImageFont.truetype(str(cam), tamanho)
    return ImageFont.load_default()


def titulo(img: Image.Image) -> None:
    d = ImageDraw.Draw(img)
    letra = "CIV PROTO"
    espaco = 26
    f = fonte(92)
    larguras = [d.textlength(c, font=f) for c in letra]
    total = sum(larguras) + espaco * (len(letra) - 1)
    x = (LARGURA - total) / 2
    y = 630
    for c, w in zip(letra, larguras):
        d.text((x, y), c, font=f, fill=MARCA)
        x += w + espaco
    # Régua fina entre a marca e o título.
    d.line([(LARGURA // 2 - 90, 588), (LARGURA // 2 + 90, 588)], fill=(150, 138, 112), width=2)


def rodape(img: Image.Image) -> None:
    d = ImageDraw.Draw(img)
    texto = "protótipo em desenvolvimento"
    f = fonte(26)
    w = d.textlength(texto, font=f)
    d.text(((LARGURA - w) / 2, 762), texto, font=f, fill=(158, 152, 138))


def principal() -> None:
    img = fundo()
    marca(img)
    titulo(img)
    rodape(img)
    img.save(SAIDA, optimize=True)
    print(f"ok: {SAIDA.relative_to(RAIZ)} {img.size[0]}x{img.size[1]}")


if __name__ == "__main__":
    principal()
