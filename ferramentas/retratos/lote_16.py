# -*- coding: utf-8 -*-
"""Lote dos dezesseis lideres em gravura a buril, na placa de 512 px.

O piloto de 06/12/2026 provou a receita em tres lideres: juggernaut-xl-v9 Q8 no Vulkan da
RX 7600, 832x1216, 30 passos, cfg 6.0, adorno abrindo a frase do pedido, estilo de gravura
do piloto_sdxl_v2, e a trava de cor do travar_sdxl antes de reduzir a 512. Este arquivo
leva a mesma receita aos dezesseis, um a um, guardando o bruto, o quadrado e o registro.

Nada aqui toca assets/retratos: o lote escreve em saidas/lote, e a troca no jogo e um passo
separado, depois da prancha aprovada.

Uso:
    python ferramentas/retratos/lote_16.py            # o que falta
    python ferramentas/retratos/lote_16.py --refazer  # tudo de novo
"""
import hashlib
import json
import os
import sys
import time

from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)

from piloto_sdxl import MODELO, NEGATIVO, gerar  # noqa: E402
from piloto_sdxl_v2 import ESTILO_GRAVURA  # noqa: E402
from travar_sdxl import medidas, travar  # noqa: E402

LOTE = os.path.join(AQUI, "saidas", "lote")
QUADRADOS = os.path.join(LOTE, "quads")
REGISTRO = os.path.join(LOTE, "lote.json")
LADO = 512

# id: (assunto com o adorno na frente, semente). O adorno vem da ficha do lider em
# data/sim/lideres.json, porque e ele que sobrevive na placa de 62 px.
LIDERES = {
    "rainha_do_rio": (
        "a tall Egyptian headdress with a uraeus cobra and a translucent veil over braided black "
        "hair, worn by Hatshepsut, pharaoh queen of Egypt, 45 years old, slender face, warm light "
        "brown skin, gold collar necklace, pale linen dress, calm and severe expression", 4301),
    "general_de_ferro": (
        "a golden laurel wreath on the head of Julius Caesar, Roman general, 50 years old, lean "
        "severe face, receding grey hair, deep red embroidered wool toga, gold clasp, thin mouth",
        4302),
    "guardia_do_bosque": (
        "a tall quetzal feather headdress over long black hair, worn by K'inich Janaab Pakal, Maya "
        "king of Palenque, 60 years old, broad flat face, deep bronze skin, jade ear flares, jade "
        "bead collar, cotton mantle, grave and steady gaze", 4303),
    "senhora_das_estradas": (
        "a plain dark wool round cap on the head of Thomas Jefferson, American statesman, 55 years "
        "old, long thin face, ruddy fair skin, thin lips, grey eyes, high collar of white linen, "
        "dark coat, quiet inquiring look", 4304),
    "mestre_dos_astros": (
        "a wide brimmed black felt hat on the head of Infante Dom Henrique of Portugal, navigator "
        "prince, 45 years old, narrow weathered face, pale skin, thin mouth, plain dark tunic with "
        "a gold cross, austere gaze", 4305),
    "arauto_do_templo": (
        "a wrapped silk turban with a single gold jewel on the head of Ashoka, Mauryan emperor of "
        "India, 50 years old, round calm face, warm brown skin, short beard, plain white cotton "
        "robe, serene and heavy gaze", 4306),
    "forjador_do_vale": (
        "a small gold diamond diadem over dark hair parted in the middle, worn by Queen Victoria of "
        "England, 40 years old, round soft face, pale skin, small mouth, black lace mourning dress "
        "with a white lace collar, sober gaze", 4307),
    "patrono_das_artes": (
        "a modest imperial crown of gold leaves and a short grey beard, worn by Dom Pedro II, "
        "emperor of Brazil, 50 years old, long pale face, blue eyes, dark green military coat with "
        "gold embroidery, tired and kind expression", 4308),
    "senhor_do_canal": (
        "a plain dark military cap on the head of Gamal Abdel Nasser, Egyptian president, 45 years "
        "old, strong square face, olive skin, short black hair, broad smile held back, khaki "
        "military shirt with epaulettes, resolute gaze", 4309),
    "imperador_do_estandarte": (
        "a gold laurel diadem set with pearls over short dark hair, worn by Constantine the Great, "
        "Roman emperor, 45 years old, long strong face, pale skin, clean shaven, purple woollen "
        "cloak with gold clasp, stern and watchful expression", 4310),
    "voz_das_aldeias": (
        "a woven Maya headdress wound like a turban in red and blue thread, worn by Rigoberta "
        "Menchu, Quiche Maya woman, 35 years old, round face, warm brown skin, dark eyes, "
        "embroidered huipil blouse with red and yellow flowers, steady and defiant gaze", 4311),
    "presidente_da_lua": (
        "a grey felt hat with a narrow brim on the head of John F. Kennedy, American president, 45 "
        "years old, long thin face, fair skin, thick brown hair, dark suit, white shirt, narrow tie, "
        "calm confident look", 4312),
    "reformador_do_reino": (
        "a powdered wig with a small gold coronet on the head of the Marquis of Pombal, Portuguese "
        "statesman, 55 years old, heavy jowled face, pale skin, dark eyes, black velvet coat with "
        "gold buttons, cold determined expression", 4313),
    "peregrino_do_sal": (
        "a plain white homespun cotton cap on the head of Mahatma Gandhi, 60 years old, thin "
        "gaunt face, dark brown skin, round steel spectacles, shaved head under the cap, white "
        "cotton shawl, gentle and stubborn gaze", 4314),
    "defensor_da_ilha": (
        "a black bowler hat with a rounded brim on the head of Winston Churchill, British prime "
        "minister, 65 years old, round heavy face, pink pale skin, sparse grey hair, dark three "
        "piece suit, polka dot bow tie, bulldog scowl", 4315),
    "pai_dos_pobres": (
        "a dark felt fedora with a wide brim on the head of Getulio Vargas, Brazilian statesman, 55 "
        "years old, full round face, light brown skin, thin moustache, dark wool suit, white shirt "
        "collar, gold tie pin, composed expression", 4316),
}


def quadrado(caminho_bruto, destino):
    """Recorta quadrado pelo alto da imagem e reduz a 512, depois da trava de cor."""
    with Image.open(caminho_bruto) as im:
        im = im.convert("RGB")
        if im.width >= im.height:
            esquerda = (im.width - im.height) // 2
            caixa = (esquerda, 0, esquerda + im.height, im.height)
        else:
            caixa = (0, 0, im.width, im.width)
        quadrado_im = im.crop(caixa).resize((LADO, LADO), Image.LANCZOS)
    quadrado_im = travar(quadrado_im)
    quadrado_im.save(destino)
    return quadrado_im


def main():
    refazer = "--refazer" in sys.argv
    os.makedirs(QUADRADOS, exist_ok=True)
    registros = {}
    if os.path.exists(REGISTRO) and not refazer:
        with open(REGISTRO, encoding="utf-8") as arquivo:
            registros = json.load(arquivo).get("lideres", {})
    inicio = time.time()
    for lider, (assunto, semente) in LIDERES.items():
        bruto = os.path.join(LOTE, "bruto_%s.png" % lider)
        quad = os.path.join(QUADRADOS, "%s.png" % lider)
        if os.path.exists(quad) and os.path.exists(bruto) and not refazer:
            print("PRONTO %-26s (já existe)" % lider)
            continue
        assunto_completo = ("strict side profile facing left, head and shoulders, " + assunto)
        segundos = gerar(assunto_completo, semente, bruto, ESTILO_GRAVURA)
        if segundos is None:
            print("FALHOU %s" % lider)
            continue
        quadrado(bruto, quad)
        with Image.open(bruto) as im:
            sa, ga = medidas(im.convert("RGB"))
        with Image.open(quad) as im:
            sd, gd = medidas(im.convert("RGB"))
        with open(bruto, "rb") as arquivo:
            sha = hashlib.sha256(arquivo.read()).hexdigest()
        with open(quad, "rb") as arquivo:
            sha_quad = hashlib.sha256(arquivo.read()).hexdigest()
        registros[lider] = {
            "bruto": bruto.replace("\\", "/"),
            "quadrado": quad.replace("\\", "/"),
            "sha256_bruto": sha,
            "sha256_quadrado": sha_quad,
            "modelo": os.path.basename(MODELO),
            "passos": 30,
            "cfg": 6.0,
            "tamanho": [832, 1216],
            "semente": semente,
            "segundos": segundos,
            "assunto": assunto_completo,
            "saturacao_bruta": round(sa, 1),
            "saturacao_travada": round(sd, 1),
            "acima_de_25_bruta": round(ga, 1),
            "acima_de_25_travada": round(gd, 1),
        }
        with open(REGISTRO, "w", encoding="utf-8", newline="\n") as arquivo:
            json.dump({"lideres": registros}, arquivo, ensure_ascii=False, indent=1)
        faltam = len(LIDERES) - len(registros)
        decorrido = time.time() - inicio
        print("LOTE %-26s %5.1fs s=%.1f->%.1f alto=%.0f%%->%.0f%% faltam=%d decorrido=%.0fs"
              % (lider, segundos, sa, sd, ga, gd, max(0, faltam), decorrido), flush=True)
    print("FIM %d de %d em %.0fs" % (len(registros), len(LIDERES), time.time() - inicio))
    print("registro %s" % REGISTRO)


if __name__ == "__main__":
    main()
