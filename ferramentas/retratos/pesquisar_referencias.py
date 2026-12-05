# -*- coding: utf-8 -*-
"""Levanta o retrato de referencia de cada lider do catalogo.

Nao baixa nada por conta propria: le a imagem de abertura do artigo da Wikipedia (que e a
escolha editorial do verbete, ou seja, o retrato aceito como o do personagem), confere a
licenca na WikiCommons e imprime a tabela. Referencia serve para estudar roupa, cabelo, cor
de pele e insígnia; nenhuma foto entra no jogo como textura.

Uso: python ferramentas/retratos/pesquisar_referencias.py [--json saida.json]
"""
import json
import ssl
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

try:  # No Windows o stores do Python nao acham a raiz do sistema; certifi traz a lista.
    import certifi
    SSL = ssl.create_default_context(cafile=certifi.where())
except Exception:  # sem certifi, cai no contexto padrao
    SSL = ssl.create_default_context()

UA = "CivProto-pesquisa/1.0 (ferramentas/retratos; contato: ramses)"

# Lider do data/sim/lideres.json -> verbete onde mora o retrato oficial/consagrado.
LIDERES = [
    ("hatshepsut", "en", "Hatshepsut"),
    ("julio_cesar", "en", "Julius Caesar"),
    ("pakal", "en", "Kʼinich Janaabʼ Pakal"),
    ("thomas_jefferson", "en", "Thomas Jefferson"),
    ("infante_dom_henrique", "en", "Henry the Navigator"),
    ("ashoka", "en", "Ashoka"),
    ("vitoria", "en", "Queen Victoria"),
    ("dom_pedro_ii", "pt", "Pedro II do Brasil"),
    ("nasser", "en", "Gamal Abdel Nasser"),
    ("constantino", "en", "Constantine the Great"),
    ("rigoberta_menchu", "en", "Rigoberta Menchú"),
    ("kennedy", "en", "John F. Kennedy"),
    ("marques_de_pombal", "pt", "Marquês de Pombal"),
    ("gandhi", "en", "Mahatma Gandhi"),
    ("churchill", "en", "Winston Churchill"),
    ("getulio_vargas", "pt", "Getúlio Vargas"),
]


def pegar(url, tentativas=4):
    """GET com espera entre tentativas: a API da Wikimedia devolve 429 se for atropelada."""
    espera = 6
    for tentativa in range(tentativas):
        try:
            pedido = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(pedido, timeout=60, context=SSL) as r:
                return json.loads(r.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            if e.code != 429 or tentativa == tentativas - 1:
                raise
            time.sleep(espera)
            espera *= 2
    return {}


def imagem_do_verbete(lang, titulo):
    """Arquivo da imagem de abertura do verbete, com largura e altura."""
    url = ("https://%s.wikipedia.org/w/api.php?action=query&titles=%s&prop=pageimages"
           "&piprop=name|original&format=json&redirects=1"
           % (lang, urllib.parse.quote(titulo)))
    dados = pegar(url)
    for pagina in dados.get("query", {}).get("pages", {}).values():
        nome = pagina.get("pageimage", "")
        original = pagina.get("original", {})
        if nome:
            return nome, int(original.get("width", 0)), int(original.get("height", 0))
    return "", 0, 0


def licenca_na_commons(arquivo):
    """Licenca, autor e descricao do arquivo, lidos da WikiCommons."""
    url = ("https://commons.wikimedia.org/w/api.php?action=query&titles=File:%s"
           "&prop=imageinfo&iiprop=url|size|extmetadata&format=json"
           % urllib.parse.quote(arquivo))
    dados = pegar(url)
    for pagina in dados.get("query", {}).get("pages", {}).values():
        if "missing" in pagina:
            return None
        info = pagina.get("imageinfo", [{}])[0]
        meta = info.get("extmetadata", {})
        limpar = lambda chave: (meta.get(chave, {}).get("value", "") or "").replace("\n", " ")
        return {
            "arquivo": pagina.get("title", ""),
            "url": info.get("url", ""),
            "largura": int(info.get("width", 0)),
            "altura": int(info.get("height", 0)),
            "licenca": limpar("LicenseShortName"),
            "autor": limpar("Artist"),
            "data": limpar("DateTimeOriginal"),
            "descricao": limpar("ImageDescription")[:160],
        }
    return None


def main():
    linhas = []
    for lider, lang, titulo in LIDERES:
        try:
            nome, largura, altura = imagem_do_verbete(lang, titulo)
        except Exception as e:  # rede: registra e segue, para um erro nao parar a lista
            linhas.append({"lider": lider, "erro": "verbete: %s" % e})
            continue
        if not nome:
            linhas.append({"lider": lider, "erro": "sem imagem de abertura"})
            continue
        try:
            info = licenca_na_commons(nome)
        except Exception as e:
            linhas.append({"lider": lider, "arquivo": nome, "erro": "commons: %s" % e})
            continue
        if info is None:
            # Arquivo local do verbete: foto sob uso restrito, nao serve para o jogo.
            linhas.append({"lider": lider, "arquivo": nome, "licenca": "NAO LIVRE (local)",
                           "largura": largura, "altura": altura})
            continue
        info.update({"lider": lider, "verbete": "%s:%s" % (lang, titulo)})
        linhas.append(info)
        print("%-20s %-46s %-22s %5dx%-5d %s" % (
            lider, info["arquivo"].replace("File:", "")[:46], info["licenca"],
            info["largura"], info["altura"], info["autor"][:34]))
        time.sleep(1.5)  # sem esta pausa a API responde 429 e a lista para no meio
    saida = sys.argv[sys.argv.index("--json") + 1] if "--json" in sys.argv else ""
    if saida:
        with open(saida, "w", encoding="utf-8") as f:
            json.dump(linhas, f, ensure_ascii=False, indent=1)
        print("tabela em " + saida)
    return 0


if __name__ == "__main__":
    sys.exit(main())
