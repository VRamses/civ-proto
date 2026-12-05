# -*- coding: utf-8 -*-
"""Busca candidatos na WikiCommons com licenca e tamanho, para escolher referencia.

Uso: python ferramentas/retratos/buscar_commons.py "Pakal mask" ["outro termo" ...]

A API da Wikimedia devolve 429 quando e atropelada; aqui cada consulta espera e tenta de
novo. Nada e baixado: so o titulo, a licenca, o tamanho e o autor.
"""
import json
import re
import ssl
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

try:
    import certifi
    SSL = ssl.create_default_context(cafile=certifi.where())
except Exception:
    SSL = ssl.create_default_context()

UA = "CivProto-pesquisa/1.0 (ferramentas/retratos; ramses@localhost)"


def pegar(url, tentativas=5):
    espera = 8
    for tentativa in range(tentativas):
        try:
            pedido = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(pedido, timeout=60, context=SSL) as r:
                return json.loads(r.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            if e.code != 429 or tentativa == tentativas - 1:
                raise
            time.sleep(espera)
            espera = min(espera * 2, 40)
    return {}


def limpar(texto):
    return re.sub(r"<[^>]+>", " ", texto or "").replace("\n", " ").strip()


def buscar(termo, quantos=10):
    url = ("https://commons.wikimedia.org/w/api.php?action=query&generator=search"
           "&gsrsearch=%s&gsrlimit=%d&gsrnamespace=6&prop=imageinfo"
           "&iiprop=url|size|extmetadata&format=json"
           % (urllib.parse.quote(termo), quantos))
    dados = pegar(url)
    print("### " + termo)
    for pagina in dados.get("query", {}).get("pages", {}).values():
        info = pagina.get("imageinfo", [{}])[0]
        meta = info.get("extmetadata", {})
        print("  %-68s %-18s %5dx%-5d %s" % (
            pagina.get("title", "").replace("File:", "")[:68],
            limpar(meta.get("LicenseShortName", {}).get("value", ""))[:18],
            int(info.get("width", 0)), int(info.get("height", 0)),
            limpar(meta.get("Artist", {}).get("value", ""))[:40]))


if __name__ == "__main__":
    for termo in sys.argv[1:]:
        buscar(termo)
        time.sleep(4)
