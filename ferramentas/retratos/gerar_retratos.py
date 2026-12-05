# -*- coding: utf-8 -*-
"""Gera os retratos dos lideres em SDXL com paleta contida.

Regras que este arquivo carrega:
  - a referencia e estudo, nunca imagem de entrada: nada de img2img, nada de textura por
    cima da foto. Cada lider tem uma descricao escrita a partir do retrato oficial ou
    validado que esta em ORIGENS;
  - a cor de pele e a feicao vem escritas no pedido, porque o modelo, sem isso, branqueia
    egipcio, maia e indio (aberração que o Ramses proibiu);
  - paleta contida: o estilo pede tinta fosca e cor terrosa, e o negativo recusa saturacao;
  - semente fixa por lider: rodar de novo devolve o mesmo retrato.

Uso:
    python ferramentas/retratos/gerar_retratos.py hatshepsut nasser
    python ferramentas/retratos/gerar_retratos.py --todos
"""
import argparse
import hashlib
import json
import os
import subprocess
import sys
import time

SD = r"D:\IA\sd-cpp\sd-cli.exe"
MODELO = r"D:\IA\models\juggernaut-xl-v9-Q8_0.gguf"
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "saidas")
# ficha.json guarda a receita do busto 3D (pele, adorno, roupa) e nao se mistura com isto:
# este arquivo e a origem do retrato pintado, com hash e licenca da referencia.
FICHA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "retratos_pintados.json")

ESTILO = ("painted portrait, classical realism, oil on canvas, restrained muted palette, "
          "subdued earthen colours, low chroma, matte finish, matte skin without sheen, "
          "soft diffused north light, aged varnish, visible brushwork, head and shoulders, "
          "three quarter view facing the viewer, ")

NEGATIVO_BASE = ("oversaturated, garish colours, neon, high chroma, vivid saturated background, "
                 "glossy plastic skin, shiny skin, specular highlights, airbrushed, text, "
                 "watermark, signature, artist signature, scribble, handwriting, picture frame, "
                 "ornate frame, canvas edge, blurry, low quality, deformed, extra limbs, extra "
                 "fingers, cartoon, anime, 3d render, cgi, doll, mannequin, modern clothing, "
                 "lettering, bindi, forehead jewel, forehead dot")

# lider: (assunto, negativos proprios, semente)
LIDERES = {
    "hatshepsut": (
        "an ancient Egyptian queen of the eighteenth dynasty in her late thirties, warm olive "
        "brown Egyptian skin, long neck, fine narrow nose, high cheekbones, dark almond eyes "
        "outlined in green kohl, black hair, a linen nemes headdress of blue and gold stripes "
        "that grips the skull with a band across the forehead and two stiff lappets falling "
        "over the chest, a small gold uraeus cobra on the band, broad gold usekh collar inlaid "
        "with lapis and carnelian, pleated white linen dress, calm regal gaze",
        "headscarf, hijab, hood, shawl over the head, turban, tall hat, cone, basket, indian, "
        "south asian, bollywood, afro hair, pale skin, white skin, blonde hair, european face, "
        "roman costume, greek helmet, cleopatra style, heavy makeup, crown with cross",
        1201),
    "julio_cesar": (
        "a Roman general in his fifties, Mediterranean Italian complexion, thin aquiline face "
        "with hollow cheeks and deep lines, short receding grey brown hair, clean shaven, "
        "bronze laurel wreath, crimson wool cloak over polished segmented armour, narrow "
        "stern gaze",
        "beard, moustache, nordic pale skin, medieval plate armour, crown, fur collar",
        1202),
    "pakal": (
        "a Maya king, a man of about sixty, Mayan face: broad high forehead with a sloping "
        "profile, wide nose, thick lips, deep set dark eyes, strong jaw, long straight black "
        "hair pulled back under a red woven cloth band, large round jade ear spools, jade bead "
        "necklace, plain white cotton mantle over one shoulder, heavy calm gaze",
        "woman, female, elderly asian woman, chinese, japanese, korean, east asian face, "
        "aztec feather headdress, inca costume, pale skin, beard, moustache, turban, "
        "wrinkled old woman",
        1203),
    "thomas_jefferson": (
        "an American statesman in his late fifties, sandy reddish hair fading to grey, "
        "freckled fair skin, blue eyes, high bald forehead, dark blue coat with white cravat "
        "and powdered queue, calm intelligent gaze",
        "wig with side rolls, military uniform, beard, dark skin",
        1204),
    "infante_dom_henrique": (
        "a Portuguese prince of the fifteenth century in his fifties, weathered olive skin, "
        "dark moustache, black Burgundian chaperon hood with a long tail, dark wool tunic "
        "trimmed with fur, austere reserved gaze",
        "armour, crown, ruff collar, pale skin, red hair",
        1205),
    "ashoka": (
        "a Mauryan emperor of the third century before Christ in his fifties, north Indian "
        "brown skin, broad nose, short black hair, plain white cotton dhoti and shawl, a "
        "single pearl earring, bare head, calm severe gaze",
        "mughal costume, jewelled turban, beard, pale skin, rajput armour, sikh turban",
        1206),
    "vitoria": (
        "an elderly British queen in her early sixties, plump wrinkled face, small gold "
        "diadem over grey centre parted hair, black silk mourning dress with white lace "
        "collar and widow cap, composed severe gaze",
        "crown with jewels, young woman, tiara, colourful dress, smiling broadly",
        1207),
    "dom_pedro_ii": (
        "a Brazilian emperor in his fifties, fair ruddy complexion, full grey brown beard and "
        "moustache, blue eyes, dark hair, black frock coat with high collar and gold "
        "epaulettes, dignified weary gaze",
        "armour, crown, pale gaunt face without beard, military helmet",
        1208),
    "nasser": (
        "an Egyptian president in his forties, warm brown skin, thick dark wavy hair, clipped "
        "moustache, strong jaw, khaki military uniform with shoulder boards, confident direct "
        "gaze",
        "pale skin, turban, robe, long beard, european suit",
        1209),
    "constantino": (
        "a Roman emperor in his forties, heavy square jaw, thick neck, clean shaven, short "
        "dark hair, thin silver diadem, porphyry red paludamentum over gold studded armour, "
        "hard upward gaze",
        "beard, laurel wreath, medieval crown, pale nordic skin, toga only",
        1210),
    "kennedy": (
        "an American president in his forties, fair skin, thick reddish brown hair with grey "
        "at the temples, blue eyes, dark suit with a narrow tie, confident open gaze",
        "beard, bald, military uniform, hat, old man",
        1211),
    "marques_de_pombal": (
        "a Portuguese minister of the eighteenth century in his sixties, powdered wig with "
        "side rolls, long nose, thin tight lips, dark velvet coat with gold embroidery, white "
        "lace cravat, cold severe gaze",
        "modern suit, beard, armour, black hair without wig",
        1212),
    "gandhi": (
        "an Indian man in his sixties, gaunt thin face, bald head, round steel spectacles, "
        "plain white cotton dhoti and coarse shawl, brown skin, calm gentle gaze",
        "hair, hat, suit, beard only with moustache trimmed, pale skin, jewellery",
        1213),
    "churchill": (
        "a stout British statesman in his late sixties, bald crown with sparse grey hair, "
        "heavy jowls, deep wrinkles, dark three piece suit and bow tie, a cigar between his "
        "fingers, bulldog determined gaze",
        "full head of hair, beard, military uniform, helmet, young man, top hat",
        1214),
    "getulio_vargas": (
        "a Brazilian statesman in his late forties, fair skin, dark hair slicked back, thin "
        "moustache, dark suit with tie, calm commanding gaze",
        "beard, uniform with medals, hat, glasses",
        1215),
}

# De onde veio o estudo de cada rosto. Licenca e link conferidos na WikiCommons em 5/12/2026
# pelo script pesquisar_referencias.py; a foto nao entra no jogo.
ORIGENS = {
    "hatshepsut": ("File:Seated Statue of Hatshepsut MET Hatshepsut2012 (cropped).jpg",
                   "CC0", "Metropolitan Museum of Art", "estatua sentada, a imagem do verbete"),
    "julio_cesar": ("File:Retrato de Julio César (26724093101) (cropped).jpg",
                    "Public domain", "Angel M. Felicisimo (foto de busto romano)",
                    "busto tipo Tusculum"),
    "pakal": ("File:Maya Jade Mask of Kinich Hanab Pakal, Ruler of Palenque, 615-683 AD.jpg",
              "CC0", "Gary Todd", "mascara funeraria de jade, museu do Mexico"),
    "thomas_jefferson": ("File:Official Presidential portrait of Thomas Jefferson (by Rembrandt Peale, 1800).jpg",
                         "Public domain", "Rembrandt Peale, 1800", "retrato presidencial oficial"),
    "infante_dom_henrique": ("File:Henry the Navigator1.jpg",
                             "Public domain", "Nuno Goncalves, sec. XV",
                             "painel de Sao Vicente, unica imagem proxima da epoca"),
    "ashoka": ("File:Ashoka's visit to the Ramagrama stupa Sanchi Stupa 1 Southern gateway.jpg",
               "CC BY 2.0", "Photo Dharma (relevo do sec. I a.C.)",
               "relevo de Sanchi; nao existe retrato feito em vida"),
    "vitoria": ("File:Queen Victoria by Bassano.jpg", "Public domain", "Alexander Bassano, 1882",
                "foto oficial do jubileu"),
    "dom_pedro_ii": ("File:Pedro II of Brazil - Brady-Handy.jpg", "Public domain",
                     "Mathew Brady / Levin Handy, 1876", "foto de estudio"),
    "nasser": ("File:Stevan Kragujevic, Gamal Abdel Naser u Beogradu, 1962 (cropped).jpg",
               "CC BY-SA 3.0", "Stevan Kragujevic, 1962", "foto de imprensa"),
    "constantino": ("File:Statua di Costantino ai musei capitolini.jpg", "CC BY-SA 4.0",
                    "Merulana (foto)", "colosso dos Museus Capitolinos"),
    "kennedy": ("File:John F. Kennedy, White House color photo portrait.jpg", "Public domain",
                "Cecil W. Stoughton, 1963", "retrato oficial da Casa Branca"),
    "marques_de_pombal": ("File:Retrato do Marquês de Pombal - escola portuguesa, séc. XVIII.png",
                          "Public domain", "escola portuguesa, sec. XVIII", "retrato pintado"),
    "gandhi": ("File:Mahatma-Gandhi, studio, 1931.jpg", "Public domain",
               "Elliott & Fry, 1931", "foto de estudio em Londres"),
    "churchill": ("File:Franklin D. Roosevelt, Chiang Kai-shek, and Winston Churchill at the Cairo Conference, 1943.jpg",
                  "Public domain", "fotografo do Exercito dos EUA, 1943",
                  "Cairo, 1943; a foto de Karsh (1941) tem direito autoral e foi recusada"),
    "getulio_vargas": ("File:Getulio Vargas (1930).jpg", "Public domain",
                       "Governo do Brasil, 1930", "foto oficial"),
}

# Quem ficou de fora do lote e por que. O dado do lider continua no jogo: o que falta e o
# retrato pintado, nao o personagem.
RECUSADOS = {
    "rigoberta_menchu": ("pessoa viva: a foto oficial de 2024 e de dominio publico, mas o rosto "
                         "de uma pessoa viva em retrato pintado mexe com direito de imagem, e "
                         "nao ha retrato em dominio publico dela"),
}


def media_de_saturacao(caminho):
    """Saturacao media em 0-255, para comparar com o limite de paleta contida."""
    try:
        from PIL import Image, ImageStat
    except Exception:
        return -1.0
    with Image.open(caminho) as im:
        return ImageStat.Stat(im.convert("HSV")).mean[1]


def sha256(caminho):
    h = hashlib.sha256()
    with open(caminho, "rb") as f:
        for bloco in iter(lambda: f.read(1 << 20), b""):
            h.update(bloco)
    return h.hexdigest()


def gerar(lider, largura=832, altura=1216, passos=30, cfg=6.0, forcar=False):
    assunto, negativo, semente = LIDERES[lider]
    os.makedirs(SAIDA, exist_ok=True)
    destino = os.path.join(SAIDA, lider + ".png")
    if os.path.exists(destino) and not forcar:
        print("%-22s ja existe (%s), use --forcar" % (lider, os.path.basename(destino)))
        return destino
    cmd = [SD, "-m", MODELO, "-p", ESTILO + assunto,
           "-n", NEGATIVO_BASE + ", " + negativo,
           "-W", str(largura), "-H", str(altura),
           "--steps", str(passos), "--cfg-scale", str(cfg),
           "-s", str(semente), "-o", destino,
           "--backend", "diffusion=vulkan0", "--log-level", "warn"]
    inicio = time.time()
    r = subprocess.run(cmd, capture_output=True, text=True, errors="replace")
    segundos = time.time() - inicio
    if not os.path.exists(destino):
        print("%-22s FALHOU em %.0f s" % (lider, segundos))
        print((r.stdout or "")[-600:])
        print((r.stderr or "")[-900:])
        return ""
    s = media_de_saturacao(destino)
    print("%-22s ok %3.0f s  %dx%d  sat=%5.1f  %6.1f KB  semente %d"
          % (lider, segundos, largura, altura, s, os.path.getsize(destino) / 1024.0, semente))
    return destino


def atualizar_ficha(gerados):
    """Grava em ficha.json o que foi gerado, com origem, licenca e hash do arquivo."""
    ficha = {}
    if os.path.exists(FICHA):
        try:
            with open(FICHA, "r", encoding="utf-8") as f:
                ficha = json.load(f)
        except Exception:
            ficha = {}
    ficha.setdefault("retratos", {})
    for lider in gerados:
        origem, licenca, autor, nota = ORIGENS[lider]
        caminho = os.path.join(SAIDA, lider + ".png")
        if not os.path.exists(caminho):
            continue
        ficha["retratos"][lider] = {
            "arquivo": "ferramentas/retratos/saidas/%s.png" % lider,
            "sha256": sha256(caminho),
            "modelo": "juggernaut-xl-v9-Q8_0.gguf",
            "passos": 30, "cfg": 6.0, "tamanho": [832, 1216],
            "semente": LIDERES[lider][2],
            "saturacao_media": round(media_de_saturacao(caminho), 1),
            "referencia": {"arquivo": origem, "licenca": licenca, "autor": autor, "nota": nota},
            "regra": "referencia de estudo; nenhuma foto entrou como imagem de entrada",
        }
    ficha["recusados"] = {k: v[0] for k, v in RECUSADOS.items()}
    with open(FICHA, "w", encoding="utf-8") as f:
        json.dump(ficha, f, ensure_ascii=False, indent=1)
        f.write("\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("lideres", nargs="*")
    ap.add_argument("--todos", action="store_true")
    ap.add_argument("--forcar", action="store_true")
    args = ap.parse_args()
    alvos = sorted(LIDERES) if args.todos else args.lideres
    if not alvos:
        print("diga um lider ou --todos; disponiveis: " + ", ".join(sorted(LIDERES)))
        return 2
    gerados = []
    for lider in alvos:
        if lider not in LIDERES:
            print("%-22s nao esta no lote (%s)" % (lider, ", ".join(sorted(LIDERES))))
            continue
        if gerar(lider, forcar=args.forcar):
            gerados.append(lider)
    atualizar_ficha(gerados)
    print("gerados: %d de %d" % (len(gerados), len(alvos)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
